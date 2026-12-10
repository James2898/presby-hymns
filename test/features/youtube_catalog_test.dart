import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:presby_hymns/features/reader/youtube/hymn_youtube_catalog.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('site/hymn-youtube.json seeded asset & parser', () {
    test('parses site/hymn-youtube.json with 161 active links, #145 -> Xjev9he3rt4, and 12 omitted hymns', () {
      final file = File('site/hymn-youtube.json');
      expect(file.existsSync(), isTrue);

      final raw = file.readAsStringSync();
      final catalog = HymnYoutubeCatalog.tryParseJson(raw);
      expect(catalog, isNotNull);
      expect(catalog!.links.length, equals(161));
      expect(catalog.videoIdForHymn(145), equals('Xjev9he3rt4'));
      expect(catalog.videoIdForHymn(5), equals('GVQpwjHOFuI'));

      const omitted = [10, 19, 62, 66, 123, 136, 146, 151, 152, 164, 166, 170];
      for (final num in omitted) {
        expect(
          catalog.videoIdForHymn(num),
          isNull,
          reason: 'Hymn #$num should be omitted from initial mapping',
        );
      }

      expect(
        catalog.links.values.contains(kYoutubePlaceholderVideoId),
        isFalse,
      );
      final validIdRegex = RegExp(r'^[A-Za-z0-9_-]{11}$');
      for (final entry in catalog.links.entries) {
        expect(entry.key, greaterThan(0));
        expect(validIdRegex.hasMatch(entry.value), isTrue);
      }
    });

    test(
      'defensively handles malformed payloads and filters invalid entries',
      () {
        expect(HymnYoutubeCatalog.tryParseJson(''), isNull);
        expect(HymnYoutubeCatalog.tryParseJson('not-json'), isNull);
        expect(HymnYoutubeCatalog.tryParseJson('[]'), isNull);
        expect(HymnYoutubeCatalog.tryParseJson('{"version":1}'), isNull);
        expect(
          HymnYoutubeCatalog.tryParseJson('{"version":1,"links":"invalid"}'),
          isNull,
        );

        final mixed = jsonEncode({
          'version': 1,
          'links': {
            '1': 'Mk4p3rihONU',
            '0': 'Mk4p3rihONU',
            '-2': 'Mk4p3rihONU',
            'abc': 'Mk4p3rihONU',
            '2': 'ZC6dN8cN52s', // placeholder excluded
            '3': 'short',
            '4': 'waytoolongvideoid123',
            '5': 'bad!chars!!',
            '6': '',
            '7': 12345678901,
            '145': ' Xjev9he3rt4 ',
          },
        });

        final catalog = HymnYoutubeCatalog.tryParseJson(mixed);
        expect(catalog, isNotNull);
        expect(catalog!.links, equals({1: 'Mk4p3rihONU', 145: 'Xjev9he3rt4'}));
        expect(catalog.videoIdForHymn(null), isNull);
        expect(catalog.videoIdForHymn(0), isNull);
        expect(catalog.videoIdForHymn(-1), isNull);
      },
    );
  });

  group('HymnYoutubeRepository cache, SWR, ETag, and retry', () {
    const samplePayloadV1 =
        '{"version":1,"updatedAt":"2026-12-11T00:00:00Z","links":{"1":"Mk4p3rihONU","5":"GVQpwjHOFuI"}}';
    const samplePayloadV2 =
        '{"version":1,"updatedAt":"2026-12-11T06:00:00Z","links":{"1":"Mk4p3rihONU","5":"Xjev9he3rt4"}}';

    test(
      'falls back to default GitHub Pages URL when endpoint is empty',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final repo = HymnYoutubeRepository(
          prefs: prefs,
          endpointUrl: '   ',
          client: MockClient((_) async => http.Response(samplePayloadV1, 200)),
        );
        addTearDown(repo.dispose);

        expect(
          repo.endpointUri.toString(),
          equals('https://james2898.github.io/presby-hymns/hymn-youtube.json'),
        );
      },
    );

    test(
      'fresh cache (< 6 hours) returns immediately with zero HTTP requests',
      () async {
        final now = DateTime.utc(2026, 12, 11, 10, 0);
        final twoHoursAgo = now.subtract(const Duration(hours: 2));

        SharedPreferences.setMockInitialValues({
          HymnYoutubeRepository.prefsPayloadKey: samplePayloadV1,
          HymnYoutubeRepository.prefsEtagKey: '"etag-v1"',
          HymnYoutubeRepository.prefsFetchedAtMsKey:
              twoHoursAgo.millisecondsSinceEpoch,
        });
        final prefs = await SharedPreferences.getInstance();

        var requestCount = 0;
        final repo = HymnYoutubeRepository(
          prefs: prefs,
          clock: () => now,
          client: MockClient((_) async {
            requestCount += 1;
            return http.Response(samplePayloadV2, 200);
          }),
        );
        addTearDown(repo.dispose);

        final catalog = await repo.loadInitial();
        expect(catalog?.videoIdForHymn(5), equals('GVQpwjHOFuI'));
        expect(requestCount, equals(0));
      },
    );

    test('stale cache (>= 6 hours) serves cached data immediately and handles 304 Not Modified with If-None-Match', () async {
      final now = DateTime.utc(2026, 12, 11, 12, 0);
      final sevenHoursAgo = now.subtract(const Duration(hours: 7));

      SharedPreferences.setMockInitialValues({
        HymnYoutubeRepository.prefsPayloadKey: samplePayloadV1,
        HymnYoutubeRepository.prefsEtagKey: '"etag-v1"',
        HymnYoutubeRepository.prefsFetchedAtMsKey:
            sevenHoursAgo.millisecondsSinceEpoch,
      });
      final prefs = await SharedPreferences.getInstance();

      String? receivedIfNoneMatch;
      final completer = Completer<void>();
      final repo = HymnYoutubeRepository(
        prefs: prefs,
        clock: () => now,
        client: MockClient((request) async {
          receivedIfNoneMatch = request.headers['If-None-Match'];
          return http.Response('', 304, headers: {'etag': '"etag-v1b"'});
        }),
      );
      addTearDown(repo.dispose);

      final initial = await repo.loadInitial(
        onRevalidated: (_) {
          if (!completer.isCompleted) completer.complete();
        },
      );
      // Immediate return from stale cache
      expect(initial?.videoIdForHymn(5), equals('GVQpwjHOFuI'));

      await completer.future.timeout(const Duration(seconds: 2));
      expect(receivedIfNoneMatch, equals('"etag-v1"'));
      expect(repo.readCachedEtag(), equals('"etag-v1b"'));
      expect(repo.readFetchedAtUtc(), equals(now));
      expect(
        repo.readCachedCatalog()?.videoIdForHymn(5),
        equals('GVQpwjHOFuI'),
      );
    });

    test('stale cache (>= 6 hours) persists updated payload and notifies on HTTP 200 OK (including missing CORS ETag)', () async {
      final now = DateTime.utc(2026, 12, 11, 12, 0);
      final eightHoursAgo = now.subtract(const Duration(hours: 8));

      SharedPreferences.setMockInitialValues({
        HymnYoutubeRepository.prefsPayloadKey: samplePayloadV1,
        HymnYoutubeRepository.prefsEtagKey: '"etag-old"',
        HymnYoutubeRepository.prefsFetchedAtMsKey:
            eightHoursAgo.millisecondsSinceEpoch,
      });
      final prefs = await SharedPreferences.getInstance();

      final revalidatedCompleter = Completer<HymnYoutubeCatalog>();
      final repo = HymnYoutubeRepository(
        prefs: prefs,
        clock: () => now,
        client: MockClient((request) async {
          expect(request.headers['If-None-Match'], equals('"etag-old"'));
          // Simulate cross-origin Web dev where ETag is not exposed by CORS
          return http.Response(samplePayloadV2, 200);
        }),
      );
      addTearDown(repo.dispose);

      final initial = await repo.loadInitial(
        onRevalidated: (updated) {
          if (!revalidatedCompleter.isCompleted) {
            revalidatedCompleter.complete(updated);
          }
        },
      );
      expect(initial?.videoIdForHymn(5), equals('GVQpwjHOFuI'));

      final updated = await revalidatedCompleter.future.timeout(
        const Duration(seconds: 2),
      );
      expect(updated.videoIdForHymn(5), equals('Xjev9he3rt4'));
      expect(repo.readCachedEtag(), isNull);
      expect(repo.readFetchedAtUtc(), equals(now));
    });

    test('stale cache retains existing payload and fetchedAt when revalidation fails or returns invalid JSON', () async {
      final now = DateTime.utc(2026, 12, 11, 12, 0);
      final sevenHoursAgo = now.subtract(const Duration(hours: 7));

      SharedPreferences.setMockInitialValues({
        HymnYoutubeRepository.prefsPayloadKey: samplePayloadV1,
        HymnYoutubeRepository.prefsFetchedAtMsKey:
            sevenHoursAgo.millisecondsSinceEpoch,
      });
      final prefs = await SharedPreferences.getInstance();

      var calls = 0;
      final repo = HymnYoutubeRepository(
        prefs: prefs,
        clock: () => now,
        client: MockClient((_) async {
          calls += 1;
          return http.Response('{"broken": true}', 200);
        }),
      );
      addTearDown(repo.dispose);

      final initial = await repo.loadInitial();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(initial?.videoIdForHymn(5), equals('GVQpwjHOFuI'));
      expect(
        repo.readCachedCatalog()?.videoIdForHymn(5),
        equals('GVQpwjHOFuI'),
      );
      expect(repo.readFetchedAtUtc(), equals(sevenHoursAgo));
      expect(calls, equals(1));

      // Passive background retry within 60s cooldown does not spam network
      repo.revalidateInBackgroundIfNeeded();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(calls, equals(1));
    });

    test('cold start with no cache fails silently offline, respects >= 60s cooldown, and succeeds once online', () async {
      var currentTime = DateTime.utc(2026, 12, 11, 10, 0, 0);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      var shouldFail = true;
      var calls = 0;
      final repo = HymnYoutubeRepository(
        prefs: prefs,
        clock: () => currentTime,
        client: MockClient((_) async {
          calls += 1;
          if (shouldFail) {
            throw http.ClientException('Offline');
          }
          return http.Response(samplePayloadV1, 200, headers: {'etag': '"v1"'});
        }),
      );
      addTearDown(repo.dispose);

      expect(await repo.loadInitial(), isNull);
      expect(calls, equals(1));

      // Still inside 60s cooldown -> skipped silently
      currentTime = currentTime.add(const Duration(seconds: 30));
      expect(await repo.loadInitial(), isNull);
      expect(calls, equals(1));

      // After 60s cooldown and back online -> succeeds & caches
      shouldFail = false;
      currentTime = currentTime.add(const Duration(seconds: 35));
      final loaded = await repo.loadInitial();
      expect(calls, equals(2));
      expect(loaded?.videoIdForHymn(1), equals('Mk4p3rihONU'));
      expect(repo.readCachedEtag(), equals('"v1"'));
    });

    test('forceRefresh bypasses both 6h TTL and passive failure cooldown and sends If-None-Match', () async {
      final now = DateTime.utc(2026, 12, 11, 10, 0);
      SharedPreferences.setMockInitialValues({
        HymnYoutubeRepository.prefsPayloadKey: samplePayloadV1,
        HymnYoutubeRepository.prefsEtagKey: '"etag-fresh"',
        HymnYoutubeRepository.prefsFetchedAtMsKey: now
            .subtract(const Duration(minutes: 5))
            .millisecondsSinceEpoch,
      });
      final prefs = await SharedPreferences.getInstance();

      String? capturedIfNoneMatch;
      var calls = 0;
      final repo = HymnYoutubeRepository(
        prefs: prefs,
        clock: () => now,
        client: MockClient((request) async {
          calls += 1;
          capturedIfNoneMatch = request.headers['If-None-Match'];
          return http.Response(
            samplePayloadV2,
            200,
            headers: {'etag': '"etag-v2"'},
          );
        }),
      );
      addTearDown(repo.dispose);

      // Passive load skips because cache is only 5 minutes old
      expect(
        (await repo.loadInitial())?.videoIdForHymn(5),
        equals('GVQpwjHOFuI'),
      );
      expect(calls, equals(0));

      // Force refresh immediately fetches with If-None-Match
      final refreshed = await repo.forceRefresh();
      expect(calls, equals(1));
      expect(capturedIfNoneMatch, equals('"etag-fresh"'));
      expect(refreshed?.videoIdForHymn(5), equals('Xjev9he3rt4'));
      expect(repo.readCachedEtag(), equals('"etag-v2"'));
    });

    test('isCacheFresh validates timestamp TTL first and rejects corrupted cached payload', () async {
      final now = DateTime.utc(2026, 12, 11, 10, 0);

      // Corrupted payload with fresh timestamp -> not fresh
      SharedPreferences.setMockInitialValues({
        HymnYoutubeRepository.prefsPayloadKey: '{not-valid-json',
        HymnYoutubeRepository.prefsFetchedAtMsKey: now
            .subtract(const Duration(minutes: 10))
            .millisecondsSinceEpoch,
      });
      var prefs = await SharedPreferences.getInstance();
      var repo = HymnYoutubeRepository(
        prefs: prefs,
        clock: () => now,
        client: MockClient((_) async => http.Response(samplePayloadV1, 200)),
      );
      expect(repo.isCacheFresh(), isFalse);
      repo.dispose();

      // Valid payload with stale timestamp (>= 6h) -> not fresh
      SharedPreferences.setMockInitialValues({
        HymnYoutubeRepository.prefsPayloadKey: samplePayloadV1,
        HymnYoutubeRepository.prefsFetchedAtMsKey: now
            .subtract(const Duration(hours: 6))
            .millisecondsSinceEpoch,
      });
      prefs = await SharedPreferences.getInstance();
      repo = HymnYoutubeRepository(
        prefs: prefs,
        clock: () => now,
        client: MockClient((_) async => http.Response(samplePayloadV1, 200)),
      );
      expect(repo.isCacheFresh(), isFalse);
      repo.dispose();

      // Valid payload within TTL -> fresh across repeated checks
      SharedPreferences.setMockInitialValues({
        HymnYoutubeRepository.prefsPayloadKey: samplePayloadV1,
        HymnYoutubeRepository.prefsFetchedAtMsKey: now
            .subtract(const Duration(hours: 1))
            .millisecondsSinceEpoch,
      });
      prefs = await SharedPreferences.getInstance();
      repo = HymnYoutubeRepository(
        prefs: prefs,
        clock: () => now,
        client: MockClient((_) async => http.Response(samplePayloadV1, 200)),
      );
      expect(repo.isCacheFresh(), isTrue);
      expect(repo.isCacheFresh(), isTrue);
      repo.dispose();
    });
  });
}
