import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:presby_hymns/core/theme/app_colors.dart';
import 'package:presby_hymns/data/database/app_database.dart';
import 'package:presby_hymns/features/home/presentation/home_screen.dart';
import 'package:presby_hymns/features/home/presentation/widgets/catalog_card.dart';
import 'package:presby_hymns/features/index/index_screen.dart';
import 'package:presby_hymns/features/index/providers/index_provider.dart';
import 'package:presby_hymns/features/reader/reader_screen.dart';
import 'package:presby_hymns/features/reader/providers/reader_providers.dart'
    as reader;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());

    // Seed test hymn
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
            title: 'Holy, Holy, Holy! Lord God Almighty!',
            sortTitle: 'HOLY HOLY HOLY LORD GOD ALMIGHTY',
            author: const Value('Reginald Heber'),
            year: const Value('1826'),
            verseCount: 4,
            hasChords: 1,
            chordproBody: '{title: Holy, Holy, Holy}\n{key: D}\n[D]Holy, [Bm]Holy, [A]Holy!\n',
            lyricsText: 'Holy, Holy, Holy!\n',
            firstLine: 'Holy, Holy, Holy! Lord God Almighty!',
          ),
        );

    await db
        .into(db.hymnTexts)
        .insert(
          HymnTextsCompanion.insert(
            hymnId: 1,
            language: 'TL',
            title: 'Banal, Banal, Banal! Makapangyarihan!',
            sortTitle: 'BANAL BANAL BANAL MAKAPANGYARIHAN',
            author: const Value('Reginald Heber'),
            year: const Value('1826'),
            verseCount: 4,
            hasChords: 1,
            chordproBody: '{title: Banal, Banal, Banal}\n{key: D}\n[D]Banal, [Bm]Banal, [A]Banal!\n',
            lyricsText: 'Banal, Banal, Banal!\n',
            firstLine: 'Banal, Banal, Banal! Makapangyarihan!',
          ),
        );

    // Seed unnumbered song (AC-10)
    await db
        .into(db.hymns)
        .insert(
          HymnsCompanion.insert(
            id: const Value(2),
            hymnNumber: const Value.absent(),
            tuneName: const Value('OLD HUNDREDTH'),
            meter: const Value('L.M.'),
            originalKey: 'G',
          ),
        );

    await db
        .into(db.hymnTexts)
        .insert(
          HymnTextsCompanion.insert(
            hymnId: 2,
            language: 'EN',
            title: 'Doxology',
            sortTitle: 'DOXOLOGY',
            verseCount: 1,
            hasChords: 1,
            chordproBody: '{title: Doxology}\n{key: G}\n[G]Praise God from whom all blessings flow\n',
            lyricsText: 'Praise God from whom all blessings flow\n',
            firstLine: 'Praise God from whom all blessings flow',
          ),
        );

    // Seed Hymn #2 (for next/prev navigation testing)
    await db
        .into(db.hymns)
        .insert(
          HymnsCompanion.insert(
            id: const Value(3),
            hymnNumber: const Value(2),
            tuneName: const Value('ST ANNE'),
            meter: const Value('C.M.'),
            originalKey: 'C',
          ),
        );

    await db
        .into(db.hymnTexts)
        .insert(
          HymnTextsCompanion.insert(
            hymnId: 3,
            language: 'EN',
            title: 'O God, Our Help in Ages Past',
            sortTitle: 'O GOD OUR HELP IN AGES PAST',
            verseCount: 2,
            hasChords: 1,
            chordproBody: '{title: O God Our Help}\n{key: C}\n[C]O God, our help in ages past\n',
            lyricsText: 'O God, our help in ages past\n',
            firstLine: 'O God, our help in ages past',
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets(
    'Home Screen displays navigation cards, unique hymn count, enabled WSC card, and hymns-only search',
    (WidgetTester tester) async {
      // Seed a Tagalog Responsive Reading and a Catechism Question to confirm Home search stays hymns-only
      final readingId = await db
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
              textContent:
                  'Mapalad ang tao na hindi lumalakad sa payo ng masama,',
            ),
          );
      await db
          .into(db.catechismQuestions)
          .insert(
            CatechismQuestionsCompanion.insert(
              language: 'EN',
              number: 1,
              question: 'What is the chief end of man?',
              answer: 'Man’s chief end is to glorify God, and to enjoy him for ever.',
              scriptureProofs: '1 Cor. 10:31; Rom. 11:36; Ps. 73:25-28',
            ),
          );
      final confessionChapterId = await db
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
              chapterId: confessionChapterId,
              sectionNumber: 1,
              body: 'Although the light of nature, and the works of creation and providence, do so far manifest the goodness of God.^[a]',
              scriptureProofs: 'a. Psa 19:1-3.',
            ),
          );

      String? browsedCatalog;
      bool browsedReadings = false;
      bool browsedCatechism = false;
      bool browsedConfession = false;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            home: HomeScreen(
              onBrowseCatalog: (lang) => browsedCatalog = lang,
              onBrowseReadings: () => browsedReadings = true,
              onBrowseCatechism: () => browsedCatechism = true,
              onBrowseConfession: () => browsedConfession = true,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // HomeScreen omits top AppBar and displays HeroBanner heading
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('PRESBYTERIAN HYMNS'), findsOneWidget);
      expect(find.byTooltip('Hymn Index'), findsNothing);

      // Separate EN/TL cards removed (AC-1)
      expect(find.text('English Hymnal'), findsNothing);
      expect(find.text('Tagalog Himnaryo'), findsNothing);

      // Strictly 4 CatalogCards in order with descriptions and leading icons
      final cards = tester
          .widgetList<CatalogCard>(find.byType(CatalogCard))
          .toList();
      expect(cards.length, equals(4));
      expect(cards[0].title, equals('Hymns'));
      expect(cards[1].title, equals('Tugunang Pagbasa'));
      expect(cards[2].title, equals('Westminster Shorter Catechism'));
      expect(cards[3].title, equals('Westminster Confession of Faith'));
      for (final card in cards) {
        expect(card.description, isNotNull);
        expect(card.description!.trim(), isNotEmpty);
        expect(card.leadingIcon, isNotNull);
        expect(card.count, isNull);
      }

      // Unified Hymns card shows no count metadata row
      expect(find.text('3 Hymns'), findsNothing);

      // Tugunang Pagbasa card shows Tagalog button
      expect(find.text('Tingnan ang mga Pagbasa'), findsOneWidget);

      // Westminster Shorter Catechism & Confession cards use AppColors.primary
      expect(cards[2].enabled, isTrue);
      expect(cards[2].primaryColor, equals(AppColors.primary));
      expect(cards[2].topBarColor, equals(AppColors.primary));
      expect(cards[3].enabled, isTrue);
      expect(cards[3].primaryColor, equals(AppColors.primary));
      expect(cards[3].topBarColor, equals(AppColors.primary));
      expect(find.text('Coming soon'), findsNothing);
      final wscButton = tester.widget<ElevatedButton>(
        find.descendant(
          of: find.byWidget(cards[2]),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(wscButton.onPressed, isNotNull);

      // Tapping Hymns card opens Index on ALL
      await tester.tap(find.text('Browse Hymns'));
      await tester.pump();
      expect(browsedCatalog, equals('ALL'));

      // Tapping Tugunang Pagbasa card invokes onBrowseReadings
      await tester.ensureVisible(find.text('Tingnan ang mga Pagbasa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tingnan ang mga Pagbasa'));
      await tester.pump();
      expect(browsedReadings, isTrue);

      // Tapping Westminster Shorter Catechism card invokes onBrowseCatechism
      await tester.ensureVisible(find.text('Browse Catechism'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Browse Catechism'));
      await tester.pump();
      expect(browsedCatechism, isTrue);

      // Tapping Westminster Confession card invokes onBrowseConfession
      await tester.ensureVisible(find.text('Browse Confession'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Browse Confession'));
      await tester.pump();
      expect(browsedConfession, isTrue);

      // Home search stays hymns-only: searching reading, catechism, or confession returns no results
      await tester.ensureVisible(find.byType(TextField));
      await tester.pumpAndSettle();
      for (final query in [
        'Ang Daan Ng Buhay',
        'chief end',
        'glorify God',
        'Westminster',
        'Q1',
        'Holy Scripture',
        'light of nature',
      ]) {
        await tester.enterText(find.byType(TextField), query);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
        expect(
          find.text('What is the chief end of man?'),
          findsNothing,
          reason: 'Home search must not return catechism entries for "$query"',
        );
        expect(
          find.text('Of the Holy Scripture'),
          findsNothing,
          reason:
              'Home search must not return confession chapters for "$query"',
        );
      }
    },
  );

  testWidgets(
    'Index Screen supports All/English/Tagalog filter tabs and sort toggle without sort label (AC-6, AC-7, AC-8, AC-10)',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const MaterialApp(home: IndexScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // AC-6 Filter tabs exist (descriptions live on HomeScreen cards, not IndexScreen)
      expect(find.text('All Hymns'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(
        find.text(
          'English and Tagalog liturgical hymns with lyrics and chords where available.',
        ),
        findsNothing,
      );
      expect(find.text('Tagalog'), findsOneWidget);

      // AC-7 Sort toggle exists
      expect(find.text('Number'), findsOneWidget);
      expect(find.text('Title'), findsOneWidget);

      // "Sorted by ..." label removed per user feedback (Item 5)
      expect(find.textContaining('Sorted by'), findsNothing);

      // Leading back button exists on IndexScreen (Item 1)
      expect(find.byTooltip('Back'), findsOneWidget);

      // ENG | TGL badge removed per user feedback (Item 4)
      expect(find.text('ENG | TGL'), findsNothing);

      // In Number sort (default), unnumbered section exists (AC-10)
      await tester.pumpAndSettle();
      expect(find.text('UNNUMBERED SONGS'), findsOneWidget);
      expect(find.text('Doxology'), findsOneWidget);
    },
  );

  testWidgets(
    'Hymn Reader Screen displays header, controls toolbar, ChordPro lyrics, and adjacent navigation (AC-11, AC-13, AC-14, AC-15)',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [reader.databaseProvider.overrideWithValue(db)],
          child: const MaterialApp(
            home: ReaderScreen(hymnId: 1, initialLanguage: 'EN'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // AC-11 Language toggle (without icons)
      expect(find.text('English'), findsOneWidget);
      expect(find.text('Tagalog'), findsOneWidget);
      expect(find.byIcon(Icons.menu_book), findsNothing);
      expect(find.byIcon(Icons.translate), findsNothing);

      // AC-13 Synchronized ChordPro layout (chords hidden by default for fresh users)
      expect(find.text('Holy, Holy, Holy! Lord God Almighty!'), findsWidgets);
      expect(find.text('D'), findsNothing);

      // AC-14 Controls summary
      expect(find.textContaining('Capo 0'), findsOneWidget);

      // AC-15 Bottom Pitch Cue Drawer (collapsed/hidden by default, non-floating)
      expect(find.text('PITCH PIPE / TONIC CUE'), findsOneWidget);
      expect(find.text('Key D • 2s tone'), findsOneWidget);
      expect(find.text('♪ D Cue'), findsNothing);

      // Expand the Pitch Pipe / Tonic Cue drawer and verify body appears
      await tester.tap(find.text('PITCH PIPE / TONIC CUE'));
      await tester.pumpAndSettle();
      expect(find.text('♪ D Cue'), findsOneWidget);

      // Collapse the Pitch Pipe / Tonic Cue drawer again
      await tester.tap(find.text('PITCH PIPE / TONIC CUE'));
      await tester.pumpAndSettle();
      expect(find.text('♪ D Cue'), findsNothing);

      // Previous and Next Hymn Navigation (Item 2)
      await tester.pumpAndSettle();
      expect(find.text('Hymn #2'), findsWidgets);

      // Tap Next Hymn button to navigate to Hymn #2
      final nextBtn = find.widgetWithText(OutlinedButton, 'Hymn #2');
      expect(nextBtn, findsOneWidget);
      await tester.ensureVisible(nextBtn);
      await tester.pumpAndSettle();
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      // Now reader displays Hymn #2
      expect(find.text('O God, Our Help in Ages Past'), findsOneWidget);
      expect(
        find.text('Hymn #1'),
        findsWidgets,
      ); // Can navigate back to Hymn #1

      // Expand SONG CONTROLS to reveal advanced formatting buttons
      await tester.tap(find.text('SONG CONTROLS'));
      await tester.pumpAndSettle();

      // Text Alignment controls & Show/Hide Chords toggle in SongControlsToolbar
      expect(find.byIcon(Icons.format_align_left), findsOneWidget);
      expect(find.byIcon(Icons.format_align_center), findsOneWidget);
      expect(find.byIcon(Icons.format_align_right), findsOneWidget);
      expect(find.byIcon(Icons.format_align_justify), findsOneWidget);
      expect(find.text('Show Chords'), findsOneWidget);
      await tester.tap(find.text('Show Chords'));
      await tester.pumpAndSettle();
      expect(find.text('Hide Chords'), findsOneWidget);
    },
  );

  testWidgets(
    'Reader Screen allows key transposition and shows key indicator for hymns without chords',
    (WidgetTester tester) async {
      // Seed Hymn #4: Lyrics-only Tagalog hymn without chords (hasChords = 0)
      await db
          .into(db.hymns)
          .insert(
            HymnsCompanion.insert(
              id: const Value(4),
              hymnNumber: const Value(4),
              tuneName: const Value('AMAZING GRACE'),
              meter: const Value('C.M.'),
              originalKey: 'G',
            ),
          );

      await db
          .into(db.hymnTexts)
          .insert(
            HymnTextsCompanion.insert(
              hymnId: 4,
              language: 'TL',
              title: 'Dakilang Biyaya',
              sortTitle: 'DAKILANG BIYAYA',
              verseCount: 3,
              hasChords: 0,
              chordproBody: '{title: Dakilang Biyaya}\n{key: G}\nDakilang biyaya, kay tamis ng tunog\n',
              lyricsText: 'Dakilang biyaya, kay tamis ng tunog\n',
              firstLine: 'Dakilang biyaya, kay tamis ng tunog',
            ),
          );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [reader.databaseProvider.overrideWithValue(db)],
          child: const MaterialApp(
            home: ReaderScreen(hymnId: 4, initialLanguage: 'TL'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Summary displays Key and Text Size without Capo
      expect(find.textContaining('Key G • Text Size'), findsOneWidget);
      expect(find.textContaining('Capo'), findsNothing);

      // Bottom pitch cue drawer is collapsed by default and shows summary key
      expect(find.text('Key G • 2s tone'), findsOneWidget);
      expect(find.text('♪ G Cue'), findsNothing);

      // Expand bottom pitch cue drawer to see cue button
      await tester.tap(find.text('PITCH PIPE / TONIC CUE'));
      await tester.pumpAndSettle();
      expect(find.text('♪ G Cue'), findsOneWidget);

      // Expand SONG CONTROLS
      await tester.tap(find.text('SONG CONTROLS'));
      await tester.pumpAndSettle();

      // Universal KEY row is visible even though hasChords == 0
      expect(find.text('KEY'), findsOneWidget);
      expect(find.text('-1'), findsOneWidget);
      expect(find.text('+1'), findsOneWidget);
      expect(find.text('Reset'), findsOneWidget);

      // Capo, CAGED, and Hide Chords are NOT visible
      expect(find.text('CAPO'), findsNothing);
      expect(find.text('CAGED'), findsNothing);
      expect(find.text('Hide Chords'), findsNothing);

      // Tap '+1' to transpose from G to G# (sharpKey)
      await tester.tap(find.text('+1'));
      await tester.pumpAndSettle();

      // Key indicator in toolbar updates to G#
      expect(find.text('G#'), findsWidgets);
      // Bottom pitch cue updates to G# Cue
      expect(find.text('♪ G# Cue'), findsOneWidget);
    },
  );
}
