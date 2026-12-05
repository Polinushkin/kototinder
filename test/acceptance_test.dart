import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kototinder/cat_api.dart';
import 'package:kototinder/main.dart';

void main() {
  testWidgets(
    'one action during loading, same photo in details, catalog stays',
    (tester) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final pending = Completer<http.Response>();
      var searches = 0;
      var catalogRequests = 0;
      final api = CatApi(
        key: 'test-key',
        client: MockClient((request) async {
          if (request.url.host == 'photos.example.test') {
            expect(request.headers, isNot(contains('x-api-key')));
            return http.Response.bytes(_photo, 200);
          }
          expect(request.headers['x-api-key'], 'test-key');
          if (request.url.path == '/v1/breeds') {
            catalogRequests++;
            return _json([_breed('Siamese')]);
          }
          expect(request.url.path, '/v1/images/search');
          expect(request.url.queryParameters['has_breeds'], '1');
          searches++;
          if (searches == 2) return pending.future;
          return _cat(searches == 1 ? 'Abyssinian' : 'Siberian');
        }),
      );

      await tester.pumpWidget(Kototinder(api: api));
      await _waitForCard(tester, 'Abyssinian');
      final card = _byKey('cat_card');
      final mainPhoto = tester.widget<Image>(
        find.descendant(of: card, matching: find.byType(Image)),
      );
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(
        tester.widget<Image>(_byKey('cat_details_photo')).image,
        mainPhoto.image,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Abyssinian'), findsOneWidget);
      expect(find.text('Лайки: 0'), findsOneWidget);
      expect(searches, 1);

      await tester.tap(_byKey('like_button'));
      await tester.tap(_byKey('like_button'));
      await tester.pump();
      expect(find.text('Лайки: 1'), findsOneWidget);
      expect(searches, 2);
      expect(
        tester.widget<FilledButton>(_byKey('like_button')).onPressed,
        isNull,
      );

      await tester.tap(_byKey('breeds_tab'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('Siamese'));
      await tester.pumpAndSettle();
      expect(find.text('A breed description.'), findsOneWidget);
      expect(find.text('Ласковость'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      pending.complete(_cat('Bengal'));
      await tester.tap(find.text('Коты'));
      await _waitForCard(tester, 'Bengal');
      await tester.drag(card, const Offset(-160, 0));
      await _waitForCard(tester, 'Siberian');
      expect(find.text('Лайки: 1'), findsOneWidget);
      await tester.drag(card, const Offset(160, 0));
      await _waitForCard(tester, 'Siberian');
      expect(find.text('Лайки: 2'), findsOneWidget);
      await tester.tap(_byKey('dislike_button'));
      await _waitForCard(tester, 'Siberian');
      expect(find.text('Лайки: 2'), findsOneWidget);
      expect(searches, 5);
      expect(catalogRequests, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a failed photo retries for the same cat and can be skipped', (
    tester,
  ) async {
    var searches = 0;
    var photos = 0;
    final api = CatApi(
      key: 'test-key',
      client: MockClient((request) async {
        if (request.url.host == 'photos.example.test') {
          photos++;
          return photos.isOdd
              ? http.Response('broken', 200)
              : http.Response.bytes(_photo, 200);
        }
        searches++;
        return _cat(searches < 3 ? 'Bengal' : 'Siberian');
      }),
    );
    await tester.pumpWidget(Kototinder(api: api));
    await _waitFor(tester, _byKey('retry_button'));
    expect(find.text(CatFailure.photo.message), findsOneWidget);
    await tester.tap(_byKey('retry_button'));
    await _waitForCard(tester, 'Bengal');
    expect(searches, 1);
    expect(photos, 2);

    await tester.tap(_byKey('like_button'));
    await _waitFor(tester, _byKey('skip_broken_photo'));
    await tester.tap(_byKey('skip_broken_photo'));
    await _waitForCard(tester, 'Siberian');
    expect(searches, 3);
    expect(photos, 4);
    expect(find.text('Лайки: 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('offline retry preserves the like and the loaded catalog', (
    tester,
  ) async {
    var network = false;
    var catalogRequests = 0;
    var searches = 0;
    final pending = Completer<http.Response>();
    final api = CatApi(
      key: 'test-key',
      client: MockClient((request) async {
        if (!network) throw http.ClientException('offline');
        if (request.url.host == 'photos.example.test') {
          return http.Response.bytes(_photo, 200);
        }
        if (request.url.path == '/v1/breeds') {
          catalogRequests++;
          return _json([_breed('Siamese')]);
        }
        searches++;
        if (searches == 3) return pending.future;
        return _cat(searches == 1 ? 'Abyssinian' : 'Bengal');
      }),
    );

    await tester.pumpWidget(Kototinder(api: api));
    await _waitFor(tester, _byKey('retry_button'));
    expect(find.text(CatFailure.connection.message), findsOneWidget);
    expect(_byKey('like_button'), findsNothing);
    expect(_byKey('dislike_button'), findsNothing);
    network = true;
    await tester.tap(_byKey('retry_button'));
    await _waitForCard(tester, 'Abyssinian');
    await tester.tap(_byKey('breeds_tab'));
    await _waitFor(tester, find.text('Siamese'));
    await tester.tap(find.text('Коты'));
    await tester.pumpAndSettle();

    network = false;
    await tester.tap(_byKey('like_button'));
    await _waitFor(tester, _byKey('retry_button'));
    expect(find.text('Лайки: 1'), findsOneWidget);
    await tester.tap(_byKey('breeds_tab'));
    await tester.pumpAndSettle();
    expect(find.text('Siamese'), findsOneWidget);
    expect(catalogRequests, 1);
    await tester.tap(find.text('Коты'));
    await tester.pumpAndSettle();
    network = true;
    await tester.tap(_byKey('retry_button'));
    await _waitForCard(tester, 'Bengal');
    expect(find.text('Лайки: 1'), findsOneWidget);

    await tester.tap(_byKey('dislike_button'));
    await tester.pump();
    expect(find.text('Ищем кота'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    pending.complete(_cat('Siberian'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  test(
    'timeouts, offline, access errors, and empty or malformed data',
    () async {
      for (final (body, status, failure) in [
        ('[]', 200, CatFailure.empty),
        (
          '[{"id":"cat","url":"https://photos.example.test/cat.png"}]',
          200,
          CatFailure.noBreed,
        ),
        ('not JSON', 200, CatFailure.invalidData),
        ('{}', 403, CatFailure.denied),
        ('{}', 503, CatFailure.server),
      ]) {
        final api = CatApi(
          key: 'test-key',
          client: MockClient((_) async => http.Response(body, status)),
        );
        await expectLater(api.randomCat(), throwsA(failure));
        api.close();
      }
      final offline = CatApi(
        key: 'test-key',
        client: MockClient((_) async => throw http.ClientException('offline')),
      );
      await expectLater(offline.breeds(), throwsA(CatFailure.connection));
      offline.close();

      final timeout = CatApi(
        key: 'test-key',
        timeout: const Duration(milliseconds: 15),
        client: MockClient((_) => Completer<http.Response>().future),
      );
      await expectLater(timeout.randomCat(), throwsA(CatFailure.timeout));
      timeout.close();

      final noKey = CatApi(
        key: '',
        client: MockClient(
          (_) async => throw StateError('Unexpected HTTP request'),
        ),
      );
      await expectLater(noKey.breeds(), throwsA(CatFailure.noKey));
      noKey.close();
    },
  );
}

Finder _byKey(String key) => find.byKey(ValueKey(key));

Future<void> _waitForCard(WidgetTester tester, String name) =>
    _waitFor(tester, find.text(name));

Future<void> _waitFor(WidgetTester tester, Finder target) async {
  for (var attempt = 0; attempt < 30; attempt++) {
    await tester.pump(const Duration(milliseconds: 30));
    if (target.evaluate().isNotEmpty) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
  }
  expect(target, findsOneWidget);
}

http.Response _json(Object body) => http.Response(jsonEncode(body), 200);

http.Response _cat(String name) => _json([
  {
    'id': name,
    'url': 'https://photos.example.test/cat.png',
    'breeds': [_breed(name)],
  },
]);

Map<String, Object> _breed(String name) => {
  'id': name,
  'name': name,
  'description': 'A breed description.',
  'affection_level': 4,
  'energy_level': 3,
  'intelligence': 5,
  'child_friendly': 3,
};

final _photo = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAYAAACp8Z5+AAAAAXNSR0IArs4c6QAAAARnQU1BAACxjwv8YQUAAAAJcEhZcwAADsMAAA7DAcdvqGQAAAASSURBVBhXYzjbav8fGTOQLgAAcA8pAXal9JMAAAAASUVORK5CYII=',
);
