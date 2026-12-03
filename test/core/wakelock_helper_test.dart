import 'dart:async';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:presby_hymns/core/utils/wakelock_helper.dart';
import 'package:presby_hymns/data/database/app_database.dart';
import 'package:presby_hymns/features/reader/providers/reader_providers.dart'
    as reader;
import 'package:presby_hymns/features/reader/reader_screen.dart';
import 'package:presby_hymns/features/readings/presentation/reading_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class _FakeWakelockPlatform extends WakelockPlusMacOSPlugin {
  final Future<void> Function(bool enable) onToggle;
  final List<bool> calls = [];

  _FakeWakelockPlatform(this.onToggle);

  @override
  Future<void> toggle({required bool enable}) {
    calls.add(enable);
    return onToggle(enable);
  }

  @override
  Future<bool> get enabled async => calls.isNotEmpty && calls.last;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final originalPlatform = wakelockPlusPlatformInstance;

  tearDown(() {
    wakelockPlusPlatformInstance = originalPlatform;
  });

  group('safeSetWakelock', () {
    test('delegates enable and disable to WakelockPlus platform', () {
      final fake = _FakeWakelockPlatform((_) async {});
      wakelockPlusPlatformInstance = fake;

      safeSetWakelock(true);
      safeSetWakelock(false);

      expect(fake.calls, [true, false]);
    });

    test('swallows synchronous exceptions', () {
      final fake = _FakeWakelockPlatform((_) {
        throw UnsupportedError('Screen Wake Lock API unavailable');
      });
      wakelockPlusPlatformInstance = fake;

      expect(() => safeSetWakelock(true), returnsNormally);
      expect(() => safeSetWakelock(false), returnsNormally);
      expect(fake.calls, [true, false]);
    });

    test('swallows rejected async futures without uncaught errors', () async {
      final uncaught = <Object>[];

      await runZonedGuarded(
        () async {
          final fake = _FakeWakelockPlatform(
            (_) => Future<void>.error(StateError('NotAllowedError')),
          );
          wakelockPlusPlatformInstance = fake;

          safeSetWakelock(true);
          safeSetWakelock(false);

          await Future<void>.delayed(Duration.zero);
          expect(fake.calls, [true, false]);
        },
        (error, _) {
          uncaught.add(error);
        },
      );

      expect(uncaught, isEmpty);
    });
  });

  group('Detail screens wakelock resilience', () {
    late AppDatabase db;
    late int readingId;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());

      await db
          .into(db.hymns)
          .insert(
            HymnsCompanion.insert(
              id: const Value(1),
              hymnNumber: const Value(1),
              tuneName: const Value('NICAEA'),
              meter: const Value('11.12.12.10'),
              originalKey: 'D',
            ),
          );
      await db
          .into(db.hymnTexts)
          .insert(
            HymnTextsCompanion.insert(
              hymnId: 1,
              language: 'EN',
              title: 'Holy, Holy, Holy!',
              sortTitle: 'HOLY HOLY HOLY',
              verseCount: 1,
              hasChords: 1,
              chordproBody: '{title: Holy, Holy, Holy}\n[D]Holy, Holy, Holy!\n',
              lyricsText: 'Holy, Holy, Holy!\n',
              firstLine: 'Holy, Holy, Holy!',
            ),
          );

      readingId = await db
          .into(db.responsiveReadings)
          .insert(
            ResponsiveReadingsCompanion.insert(
              language: 'TL',
              number: 1,
              title: 'Ang Daan Ng Buhay',
              sortTitle: 'ang daan ng buhay',
              scriptureReference: 'Awit 1:1-6',
            ),
          );
      await db
          .into(db.responsiveReadingLines)
          .insert(
            ResponsiveReadingLinesCompanion.insert(
              readingId: readingId,
              lineOrder: 1,
              role: 'leader',
              textContent: 'Mapalad ang tao.',
            ),
          );
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets(
      'ReaderScreen handles sync throws and async rejections on enter/exit',
      (tester) async {
        for (final mode in ['sync', 'async']) {
          final fake = _FakeWakelockPlatform(
            (_) => mode == 'sync'
                ? throw UnsupportedError('Wake lock unsupported')
                : Future<void>.error(Exception('NotAllowedError')),
          );
          wakelockPlusPlatformInstance = fake;

          await tester.pumpWidget(
            ProviderScope(
              overrides: [reader.databaseProvider.overrideWithValue(db)],
              child: const MaterialApp(
                home: ReaderScreen(hymnId: 1, initialLanguage: 'EN'),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();

          expect(fake.calls, [true, false]);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'ReadingDetailScreen handles sync throws and async rejections on enter/exit',
      (tester) async {
        for (final mode in ['sync', 'async']) {
          final fake = _FakeWakelockPlatform(
            (_) => mode == 'sync'
                ? throw UnsupportedError('Wake lock unsupported')
                : Future<void>.error(Exception('NotAllowedError')),
          );
          wakelockPlusPlatformInstance = fake;

          await tester.pumpWidget(
            ProviderScope(
              overrides: [appDatabaseProvider.overrideWithValue(db)],
              child: MaterialApp(
                home: ReadingDetailScreen(readingId: readingId),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();

          expect(fake.calls, [true, false]);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
