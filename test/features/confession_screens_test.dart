import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:presby_hymns/data/database/app_database.dart';
import 'package:presby_hymns/features/confession/models/confession_models.dart';
import 'package:presby_hymns/features/confession/presentation/confession_detail_screen.dart';
import 'package:presby_hymns/features/confession/presentation/confession_list_screen.dart';
import 'package:presby_hymns/features/confession/providers/confession_providers.dart';
import 'package:presby_hymns/features/confession/utils/confession_search_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _seedSampleConfession(AppDatabase db) async {
  final ch1Id = await db
      .into(db.confessionChapters)
      .insert(
        ConfessionChaptersCompanion.insert(
          language: 'EN',
          chapterNumber: 1,
          title: 'Of the Holy Scripture',
        ),
      );
  await db
      .into(db.confessionSections)
      .insert(
        ConfessionSectionsCompanion.insert(
          chapterId: ch1Id,
          sectionNumber: 1,
          body: 'Although the light of nature, and the works of creation and providence, do so far manifest the goodness of God.^[a]',
          scriptureProofs: 'a. Psa 19:1-3; Rom 1:19-20.',
        ),
      );
  await db
      .into(db.confessionSections)
      .insert(
        ConfessionSectionsCompanion.insert(
          chapterId: ch1Id,
          sectionNumber: 2,
          body:
              'Under the name of holy Scripture, or the Word of God written, are now contained all the books of the Old and New Testaments, which are these:\n\n'
              '#### Of the Old Testament\n'
              'Genesis. Exodus. Leviticus.\n\n'
              '#### Of the New Testament\n'
              'The Gospels according to Matthew, Mark, Luke, John.\n\n'
              'All which are given by inspiration of God, to be the rule of faith and life.^[a]',
          scriptureProofs: 'a. Luke 16:29, 31; 2 Tim 3:16.',
        ),
      );

  final ch3Id = await db
      .into(db.confessionChapters)
      .insert(
        ConfessionChaptersCompanion.insert(
          language: 'EN',
          chapterNumber: 3,
          title: 'Of God’s Eternal Decree',
        ),
      );
  await db
      .into(db.confessionSections)
      .insert(
        ConfessionSectionsCompanion.insert(
          chapterId: ch3Id,
          sectionNumber: 1,
          body: 'God from all eternity did freely and unchangeably ordain whatsoever comes to pass.^[a]',
          scriptureProofs: 'a. Eph 1:11; Rom 11:33.',
        ),
      );

  final ch33Id = await db
      .into(db.confessionChapters)
      .insert(
        ConfessionChaptersCompanion.insert(
          language: 'EN',
          chapterNumber: 33,
          title: 'Of the Last Judgment',
        ),
      );
  await db
      .into(db.confessionSections)
      .insert(
        ConfessionSectionsCompanion.insert(
          chapterId: ch33Id,
          sectionNumber: 1,
          body: 'God hath appointed a day, wherein he will judge the world in righteousness by Jesus Christ.^[a]',
          scriptureProofs: 'a. Acts 17:31; John 5:22.',
        ),
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ConfessionSearchHelper', () {
    final sampleChapter = ConfessionChapterWithSections(
      chapter: const ConfessionChapter(
        id: 3,
        language: 'EN',
        chapterNumber: 3,
        title: 'Of God’s Eternal Decree',
      ),
      sections: const [
        ConfessionSection(
          id: 10,
          chapterId: 3,
          sectionNumber: 1,
          body: 'God from all eternity did freely ordain whatsoever comes to pass.^[a]',
          scriptureProofs: 'a. Eph 1:11.',
        ),
      ],
    );

    test('matches Arabic and Roman chapter numbers with optional prefixes', () {
      for (final q in [
        '3',
        'Ch 3',
        'Ch. 3',
        'Chapter 3',
        'III',
        'iii',
        'Ch III',
        'Chapter III',
      ]) {
        expect(
          ConfessionSearchHelper.matchesChapter(sampleChapter, q),
          isTrue,
          reason: 'Expected "$q" to match Chapter 3',
        );
      }
      expect(
        ConfessionSearchHelper.matchesChapter(sampleChapter, 'IV'),
        isFalse,
      );
      expect(
        ConfessionSearchHelper.matchesChapter(sampleChapter, '33'),
        isFalse,
      );
    });

    test('falls back to plain text on invalid Roman strings and normalizes curly apostrophes', () {
      expect(ConfessionSearchHelper.extractChapterNumber('IIII'), isNull);
      expect(
        ConfessionSearchHelper.matchesChapter(sampleChapter, 'IIII'),
        isFalse,
      );
      expect(
        ConfessionSearchHelper.matchesChapter(sampleChapter, "God's Eternal"),
        isTrue,
      );
      expect(
        ConfessionSearchHelper.matchesChapter(sampleChapter, 'unchangeably'),
        isFalse,
      );
      expect(
        ConfessionSearchHelper.matchesChapter(sampleChapter, 'freely ordain'),
        isTrue,
      );
      expect(
        ConfessionSearchHelper.matchesChapter(sampleChapter, '   '),
        isTrue,
      );
    });
  });

  group('ConfessionListScreen & ConfessionDetailScreen', () {
    late AppDatabase db;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
      await _seedSampleConfession(db);
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets(
      'ConfessionListScreen renders intro description, Arabic numerals, English-only AppBar, search, clear, and empty state',
      (tester) async {
        int? selectedChapter;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: MaterialApp(
              home: ConfessionListScreen(
                onChapterSelected: (n) => selectedChapter = n,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Westminster Confession of Faith'), findsOneWidget);
        expect(find.text('Tagalog'), findsNothing);
        expect(
          find.text(
            'Historic 1647 Reformed confession of Christian doctrine in 33 chapters with Scripture proofs.',
          ),
          findsNothing,
        );
        expect(find.text('1'), findsOneWidget);
        expect(find.text('Of the Holy Scripture'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('Of God’s Eternal Decree'), findsOneWidget);
        expect(find.text('33'), findsOneWidget);
        expect(find.text('Of the Last Judgment'), findsOneWidget);

        // Search by Roman numeral III
        await tester.enterText(find.byType(TextField), 'III');
        await tester.pumpAndSettle();
        expect(find.text('Of God’s Eternal Decree'), findsOneWidget);
        expect(find.text('Of the Holy Scripture'), findsNothing);
        expect(find.byTooltip('Clear search'), findsOneWidget);

        // Empty state with Clear search action
        await tester.enterText(find.byType(TextField), 'nonexistent phrase');
        await tester.pumpAndSettle();
        expect(
          find.text('No chapters found matching "nonexistent phrase".'),
          findsOneWidget,
        );
        await tester.tap(find.text('Clear search'));
        await tester.pumpAndSettle();
        expect(find.text('Of the Holy Scripture'), findsOneWidget);

        // Tap chapter card
        await tester.tap(find.text('Of the Holy Scripture'));
        await tester.pump();
        expect(selectedChapter, equals(1));
      },
    );

    testWidgets(
      'ConfessionDetailScreen renders Ch 1 §II Canon blocks, collapsible proofs, font size persistence, and boundary nav',
      (tester) async {
        tester.view.physicalSize = const Size(375, 812);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: const MaterialApp(
              home: ConfessionDetailScreen(chapterNumber: 1),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Single-language AppBar (no EN/TL toggle)
        expect(find.text('Westminster Confession'), findsOneWidget);
        expect(find.text('Tagalog'), findsNothing);
        expect(find.text('Chapter 1'), findsOneWidget);
        expect(find.text('Of the Holy Scripture'), findsOneWidget);
        expect(find.text('SECTION I'), findsOneWidget);
        expect(find.text('SECTION II'), findsOneWidget);

        // Chapter I §II Option A Canon blocks
        expect(find.text('Of the Old Testament'), findsOneWidget);
        expect(find.text('Of the New Testament'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Proofs collapsed by default; expand section I independently
        expect(find.textContaining('Psa 19:1-3'), findsNothing);
        expect(find.textContaining('Luke 16:29'), findsNothing);
        await tester.tap(find.text('Scripture Proofs').first);
        await tester.pumpAndSettle();
        expect(find.textContaining('Psa 19:1-3'), findsOneWidget);
        expect(find.textContaining('Luke 16:29'), findsNothing);

        // Font size A+ persists to SharedPreferences under confession_font_size
        await tester.tap(find.text('A+'));
        await tester.pumpAndSettle();
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getDouble(kConfessionFontSizePrefKey), equals(20.0));

        // Boundary rule on Chapter 1: AppBar '<' disabled, bottom Previous omitted, Next present
        final prevAppBarBtn = tester.widget<IconButton>(
          find.ancestor(
            of: find.byIcon(Icons.arrow_back_ios_new),
            matching: find.byType(IconButton),
          ),
        );
        expect(prevAppBarBtn.onPressed, isNull);
        expect(find.text('Chapter 3'), findsOneWidget);

        // Navigate to next chapter (3) -> proofs collapse
        await tester.ensureVisible(find.text('Chapter 3'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Chapter 3'));
        await tester.pumpAndSettle();
        expect(find.text('Of God’s Eternal Decree'), findsOneWidget);
        expect(find.textContaining('Eph 1:11'), findsNothing);

        // Navigate to last chapter (33) -> AppBar '>' disabled, bottom Next omitted
        await tester.ensureVisible(find.text('Chapter 33'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Chapter 33'));
        await tester.pumpAndSettle();
        expect(find.text('Of the Last Judgment'), findsOneWidget);
        final nextAppBarBtn = tester.widget<IconButton>(
          find.ancestor(
            of: find.byIcon(Icons.arrow_forward_ios),
            matching: find.byType(IconButton),
          ),
        );
        expect(nextAppBarBtn.onPressed, isNull);
      },
    );

    testWidgets(
      'ConfessionDetailScreen renders clean not-found fallback for missing chapter',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: const MaterialApp(
              home: ConfessionDetailScreen(chapterNumber: 99),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Chapter Not Found'), findsOneWidget);
        expect(
          find.text('This confession chapter does not exist in the database.'),
          findsOneWidget,
        );
        expect(find.text('Back'), findsOneWidget);
      },
    );
  });
}
