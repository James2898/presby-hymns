import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:presby_hymns/features/report/models/report_models.dart';
import 'package:presby_hymns/features/report/services/report_service.dart';

void main() {
  group('ReportContext & ReportPayload', () {
    test('builds numbered and unnumbered hymn contexts without "#null"', () {
      final numbered = ReportContext.hymn(
        hymnNumber: 12,
        isUnnumbered: false,
        hymnTitle: 'Amazing Grace',
        language: 'en',
        soundingKey: 'G',
        originalKey: 'F',
        capo: 2,
      );
      expect(numbered.source, equals(ReportSource.hymn));
      expect(numbered.label, equals('Hymn #12 (EN) – Amazing Grace'));
      expect(numbered.itemNumber, equals(12));
      expect(numbered.isUnnumbered, isFalse);
      expect(numbered.language, equals('EN'));
      expect(numbered.soundingKey, equals('G'));
      expect(numbered.originalKey, equals('F'));
      expect(numbered.capo, equals(2));

      final unnumbered = ReportContext.hymn(
        hymnNumber: null,
        isUnnumbered: true,
        hymnTitle: 'Doxology',
        language: 'TL',
        soundingKey: 'C',
        originalKey: 'C',
        capo: 0,
      );
      expect(unnumbered.label, equals('Hymn (Unnumbered, TL) – Doxology'));
      expect(unnumbered.label.contains('#null'), isFalse);
      expect(unnumbered.itemNumber, isNull);
      expect(unnumbered.isUnnumbered, isTrue);
    });

    test('builds reading, catechism, and general contexts', () {
      final reading = ReportContext.reading(
        number: 1,
        title: 'Ang Daan Ng Buhay',
        scriptureReference: 'Awit 1:1-6',
      );
      expect(reading.source, equals(ReportSource.reading));
      expect(reading.label, equals('Tugunang Pagbasa #1 – Ang Daan Ng Buhay'));
      expect(reading.language, equals('TL'));
      expect(reading.scriptureReference, equals('Awit 1:1-6'));

      final catechism = ReportContext.catechism(
        number: 1,
        questionText: 'What is the chief end of man?',
        language: 'EN',
      );
      expect(catechism.source, equals(ReportSource.catechism));
      expect(
        catechism.label,
        equals('Shorter Catechism Q.1 (EN) – What is the chief end of man?'),
      );
      expect(catechism.title, equals('What is the chief end of man?'));

      final confession = ReportContext.confession(
        chapterNumber: 1,
        chapterTitle: 'Of the Holy Scripture',
        language: 'EN',
      );
      expect(confession.source, equals(ReportSource.confession));
      expect(confession.source.wireValue, equals('confession'));
      expect(confession.source.defaultCategory, equals(ReportCategory.typo));
      expect(
        confession.label,
        equals('Westminster Confession Ch.1 (EN) – Of the Holy Scripture'),
      );
      expect(confession.itemNumber, equals(1));
      expect(confession.title, equals('Of the Holy Scripture'));
      expect(confession.language, equals('EN'));

      const general = ReportContext.general();
      expect(general.source, equals(ReportSource.general));
      expect(general.label, equals('General / App-wide'));
      expect(general.source.defaultCategory, equals(ReportCategory.bug));
    });

    test(
      'serializes strictly anonymous JSON payload and formatted clipboard text',
      () {
        final payload = ReportPayload(
          context: ReportContext.hymn(
            hymnNumber: 1,
            isUnnumbered: false,
            hymnTitle: 'Holy, Holy, Holy',
            language: 'EN',
            soundingKey: 'D',
            originalKey: 'Eb',
            capo: 2,
          ),
          category: ReportCategory.chords,
          description: '  Verse 2 chord should be Bm instead of B.  ',
          appVersion: '0.3.0+3',
          platform: 'android',
        );

        final json = payload.toJson();
        expect(json['source'], equals('hymn'));
        expect(json['category'], equals('chords'));
        expect(
          json['description'],
          equals('Verse 2 chord should be Bm instead of B.'),
        );
        expect(json['website'], equals(''));
        expect(json['appVersion'], equals('0.3.0+3'));
        expect(json['platform'], equals('android'));
        expect(json.containsKey('email'), isFalse);
        expect(json.containsKey('replyTo'), isFalse);
        expect(json.containsKey('userId'), isFalse);

        final clipboard = payload.toClipboardText();
        expect(clipboard, contains('Hymn #1 (EN) – Holy, Holy, Holy'));
        expect(clipboard, contains('Musical Key: D (Original Eb, Capo 2)'));
        expect(clipboard, contains('Category: Chord / Music Mistake'));
        expect(clipboard, contains('Platform: android'));
        expect(clipboard, contains('App Version: 0.3.0+3'));
        expect(clipboard, contains('Verse 2 chord should be Bm instead of B.'));
        expect(clipboard.contains('@'), isFalse);
      },
    );
  });

  group('ReportService', () {
    final samplePayload = ReportPayload(
      context: const ReportContext.general(),
      category: ReportCategory.bug,
      description: 'Search bar did not clear after tapping reset.',
      appVersion: '0.3.0+3',
      platform: 'web',
    );

    test(
      'returns unconfigured failure when endpoint is empty or invalid',
      () async {
        var invoked = false;
        final mockClient = MockClient((_) async {
          invoked = true;
          return http.Response('{"ok":true}', 200);
        });

        for (final badEndpoint in [
          '',
          '   ',
          'not-a-url',
          'ftp://example.com/a',
        ]) {
          final service = ReportService(
            endpoint: badEndpoint,
            client: mockClient,
          );
          expect(service.isConfigured, isFalse);
          final result = await service.submitReport(samplePayload);
          expect(result, isA<ReportFailure>());
          expect(
            (result as ReportFailure).kind,
            equals(ReportFailureKind.unconfigured),
          );
        }
        expect(invoked, isFalse);
      },
    );

    test(
      'sends JSON payload and attaches X-Report-Key only when configured',
      () async {
        final capturedHeaders = <Map<String, String>>[];
        Map<String, dynamic>? capturedBody;

        final mockClient = MockClient((request) async {
          capturedHeaders.add(Map<String, String>.from(request.headers));
          capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response('{"ok":true}', 200);
        });

        final serviceWithKey = ReportService(
          endpoint: 'https://relay.example.test/api/report',
          clientKey: 'test-client-key',
          client: mockClient,
        );
        final res1 = await serviceWithKey.submitReport(samplePayload);
        expect(res1, isA<ReportSuccess>());
        expect(capturedHeaders.last['X-Report-Key'], equals('test-client-key'));
        expect(capturedHeaders.last['Accept'], equals('application/json'));
        expect(capturedBody?['source'], equals('general'));
        expect(capturedBody?['category'], equals('bug'));

        final serviceWithoutKey = ReportService(
          endpoint: 'https://relay.example.test/api/report',
          clientKey: '',
          client: mockClient,
        );
        final res2 = await serviceWithoutKey.submitReport(samplePayload);
        expect(res2, isA<ReportSuccess>());
        expect(capturedHeaders.last.containsKey('X-Report-Key'), isFalse);
      },
    );

    test(
      'accepts HTTP 200, 201, 202 and maps error status codes accurately',
      () async {
        Future<ReportResult> sendWithStatus(int status, {String body = ''}) {
          final service = ReportService(
            endpoint: 'https://relay.example.test/api/report',
            client: MockClient((_) async => http.Response(body, status)),
          );
          return service.submitReport(samplePayload);
        }

        expect(
          await sendWithStatus(200, body: '{"ok":true}'),
          isA<ReportSuccess>(),
        );
        expect(
          await sendWithStatus(201, body: '{"ok":true}'),
          isA<ReportSuccess>(),
        );
        expect(await sendWithStatus(202), isA<ReportSuccess>());

        final okFalse = await sendWithStatus(200, body: '{"ok":false}');
        expect(
          (okFalse as ReportFailure).kind,
          equals(ReportFailureKind.serverError),
        );

        for (final code in [400, 413]) {
          final res = await sendWithStatus(code);
          expect(
            (res as ReportFailure).kind,
            equals(ReportFailureKind.validation),
          );
          expect(res.statusCode, equals(code));
        }

        for (final code in [401, 403]) {
          final res = await sendWithStatus(code);
          expect(
            (res as ReportFailure).kind,
            equals(ReportFailureKind.unauthorized),
          );
          expect(res.statusCode, equals(code));
        }

        final rateLimited = await sendWithStatus(429);
        expect(
          (rateLimited as ReportFailure).kind,
          equals(ReportFailureKind.rateLimited),
        );

        for (final code in [405, 500, 502, 503]) {
          final res = await sendWithStatus(code);
          expect(
            (res as ReportFailure).kind,
            equals(ReportFailureKind.serverError),
          );
          expect(res.statusCode, equals(code));
        }
      },
    );

    test('maps timeout and network ClientException cleanly', () async {
      final timeoutService = ReportService(
        endpoint: 'https://relay.example.test/api/report',
        timeout: const Duration(milliseconds: 30),
        client: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 200));
          return http.Response('{"ok":true}', 200);
        }),
      );
      final timeoutResult = await timeoutService.submitReport(samplePayload);
      expect(
        (timeoutResult as ReportFailure).kind,
        equals(ReportFailureKind.timeout),
      );

      final networkService = ReportService(
        endpoint: 'https://relay.example.test/api/report',
        client: MockClient((_) async {
          throw http.ClientException('Offline');
        }),
      );
      final networkResult = await networkService.submitReport(samplePayload);
      expect(
        (networkResult as ReportFailure).kind,
        equals(ReportFailureKind.network),
      );
    });

    test(
      'falls back safely to unknown appVersion when loader throws',
      () async {
        final service = ReportService(
          appVersionLoader: () async => throw StateError('No plugin'),
        );
        expect(await service.loadAppVersion(), equals('unknown'));
      },
    );
  });
}
