import 'dart:convert';

typedef BreedTrait = ({String name, int score});

class CatBreed {
  CatBreed._(Map<String, Object?> json)
    : id = _requiredText(json, 'id'),
      name = _requiredText(json, 'name'),
      description = _text(json['description']),
      origin = _text(json['origin']),
      temperament = _text(json['temperament']),
      lifespan = _text(json['life_span']),
      weightKg = switch (json['weight']) {
        {'metric': final String metric} => _text(metric),
        _ => null,
      },
      traits = List.unmodifiable([
        for (final (key, name) in _traitLabels)
          if (json[key] case final int score when score >= 1 && score <= 5)
            (name: name, score: score),
      ]);

  final String id;
  final String name;
  final String? description;
  final String? origin;
  final String? temperament;
  final String? lifespan;
  final String? weightKg;
  final List<BreedTrait> traits;

  static const _traitLabels = [
    ('affection_level', 'Ласковость'),
    ('energy_level', 'Активность'),
    ('intelligence', 'Сообразительность'),
    ('child_friendly', 'Дружелюбие к детям'),
    ('dog_friendly', 'Дружелюбие к собакам'),
    ('adaptability', 'Адаптивность'),
    ('social_needs', 'Потребность в общении'),
    ('stranger_friendly', 'Дружелюбие к незнакомцам'),
    ('grooming', 'Потребность в уходе'),
    ('shedding_level', 'Линька'),
    ('health_issues', 'Склонность к болезням'),
    ('vocalisation', 'Разговорчивость'),
  ];

  static List<CatBreed> parseCatalog(String body) {
    final catalog = _readList(body).map(CatBreed._).toList();
    return List.unmodifiable(catalog);
  }
}

class Cat {
  Cat._(Map<String, Object?> json)
    : id = _requiredText(json, 'id'),
      imageUrl = _photoUri(_requiredText(json, 'url')),
      breed = switch (json['breeds']) {
        [final Map<String, Object?> breed, ...] => CatBreed._(breed),
        _ => throw const MissingBreed(),
      };

  final String id;
  final Uri imageUrl;
  final CatBreed breed;

  static Cat parseFirst(String body) => Cat._(_readList(body).first);

  static Uri _photoUri(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw const FormatException('Expected an HTTPS image URL');
    }
    return uri;
  }
}

class MissingBreed implements Exception {
  const MissingBreed();
}

class EmptyResponse implements Exception {
  const EmptyResponse();
}

Iterable<Map<String, Object?>> _readList(String body) sync* {
  final decoded = jsonDecode(body);
  if (decoded is! List) {
    throw const FormatException('Expected an array');
  }
  if (decoded.isEmpty) throw const EmptyResponse();
  for (final entry in decoded) {
    if (entry is! Map<String, Object?>) {
      throw const FormatException('Expected a JSON object');
    }
    yield entry;
  }
}

String? _text(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  return value.trim();
}

String _requiredText(Map<String, Object?> json, String key) =>
    _text(json[key]) ?? (throw FormatException('Missing string field $key'));
