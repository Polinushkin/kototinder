import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'cat_models.dart';

enum CatFailure implements Exception {
  noKey('Для доступа к TheCatAPI добавьте ключ и запустите приложение снова.'),
  denied('TheCatAPI отклонил запрос. Проверьте ключ доступа.'),
  config('Проверьте HTTPS адрес TheCatAPI в настройках запуска.'),
  connection('Не удалось подключиться. Проверьте интернет и повторите.'),
  timeout('Ответ занял слишком много времени. Попробуйте ещё раз.'),
  server('Сервис котов пока недоступен. Попробуйте ещё раз.'),
  empty('Сервис вернул пустой список. Попробуйте ещё раз.'),
  noBreed('Для этого кота нет породы. Попробуйте загрузить другого.'),
  invalidData('Сервис прислал данные в неожиданном формате. Повторите запрос.'),
  photo('Не удалось загрузить фото. Попробуйте ещё раз.');

  const CatFailure(this.message);

  final String message;
}

class CatApi {
  CatApi({
    http.Client? client,
    String key = const String.fromEnvironment('CAT_API_KEY'),
    this.baseUrl = const String.fromEnvironment(
      'CAT_API_BASE_URL',
      defaultValue: 'https://api.thecatapi.com/v1',
    ),
    this.timeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client(),
       _key = key.trim();

  final http.Client _client;
  final String _key;
  final String baseUrl;
  final Duration timeout;

  Future<Cat> randomCat() =>
      _read('images/search', Cat.parseFirst, query: const {'has_breeds': '1'});

  Future<List<CatBreed>> breeds() => _read('breeds', CatBreed.parseCatalog);

  Future<Uint8List> photo(Cat cat) async {
    try {
      final response = await _get(cat.imageUrl);
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
        throw CatFailure.photo;
      }
      return response.bodyBytes;
    } on CatFailure {
      throw CatFailure.photo;
    }
  }

  void close() => _client.close();

  Future<T> _read<T>(
    String path,
    T Function(String) parse, {
    Map<String, String>? query,
  }) async {
    if (_key.isEmpty) throw CatFailure.noKey;
    final base = Uri.tryParse(baseUrl);
    if (base == null || base.scheme != 'https' || base.host.isEmpty) {
      throw CatFailure.config;
    }
    final uri = base.replace(
      pathSegments: [
        ...base.pathSegments.where((part) => part.isNotEmpty),
        ...path.split('/'),
      ],
      queryParameters: query ?? const <String, String>{},
    );
    final response = await _get(uri, apiRequest: true);
    switch (response.statusCode) {
      case 401 || 403:
        throw CatFailure.denied;
      case 200:
        break;
      default:
        throw CatFailure.server;
    }
    try {
      return parse(utf8.decode(response.bodyBytes));
    } on EmptyResponse {
      throw CatFailure.empty;
    } on MissingBreed {
      throw CatFailure.noBreed;
    } on FormatException {
      throw CatFailure.invalidData;
    }
  }

  Future<http.Response> _get(Uri uri, {bool apiRequest = false}) async {
    final abort = Completer<void>();
    final request = http.AbortableRequest(
      'GET',
      uri,
      abortTrigger: abort.future,
    )..followRedirects = false;
    if (apiRequest) {
      request.headers.addAll({'x-api-key': _key, 'accept': 'application/json'});
    }
    try {
      return await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(
            timeout,
            onTimeout: () {
              abort.complete();
              throw CatFailure.timeout;
            },
          );
    } on http.ClientException {
      throw CatFailure.connection;
    }
  }
}
