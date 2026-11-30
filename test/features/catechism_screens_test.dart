import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:presby_hymns/core/theme/app_colors.dart';
import 'package:presby_hymns/data/database/app_database.dart';
import 'package:presby_hymns/features/catechism/presentation/catechism_detail_screen.dart';
import 'package:presby_hymns/features/catechism/presentation/catechism_list_screen.dart';
import 'package:presby_hymns/features/catechism/providers/catechism_providers.dart';
import 'package:presby_hymns/features/readings/providers/readings_providers.dart';
import 'package:presby_hymns/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());

    // Seed Q.1, Q.2 (with long answer for scroll test), and Q.107
    await db
        .into(db.catechismQuestions)
        .insert(
          CatechismQuestionsCompanion.insert(
            language: 'EN',
            number: 1,
            question: 'What is the chief end of man?',
            answer:
                'Man’s chief end is to glorify God, and to enjoy him for ever.',
            scriptureProofs: '1 Cor. 10:31; Rom. 11:36; Ps. 73:25-28',
          ),
        );
    await db
        .into(db.catechismQuestions)
        .insert(
          CatechismQuestionsCompanion.insert(
            language: 'EN',
            number: 2,
            question: 'What rule hath God given to direct us how we may glorify and enjoy him?',
            answer:
                'The Word of God, which is contained in the Scriptures of the Old and New Testaments, is the only rule to direct us how we may glorify and enjoy him. '
                '${List.filled(25, 'Additional study paragraph text to ensure vertical scrollability for testing scroll reset on navigation.').join(' ')}',
            scriptureProofs: '2 Tim. 3:16; Eph. 2:20; 1 John 1:3-4',
          ),
        );
    await db
        .into(db.catechismQuestions)
        .insert(
          CatechismQuestionsCompanion.insert(
            language: 'EN',
            number: 107,
            question: 'What doth the conclusion of the Lord’s Prayer teach us?',
            answer: 'The conclusion of the Lord’s Prayer, which is, "For thine is the kingdom, and the power, and the glory, for ever. Amen," teacheth us to take our encouragement in prayer from God only.',
            scriptureProofs: 'Matt. 6:13; Dan. 9:4-9, 16-19; 1 Chr 29:10-13; 1 Cor. 14:16; Rev. 22:20-21',
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  group('HomeNavigationHost -> CatechismListScreen Navigation', () {
    testWidgets(
      'tapping Westminster Shorter Catechism card on Home opens CatechismListScreen',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: const PresbyHymnsApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Browse Catechism'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Browse Catechism'));
        await tester.pumpAndSettle();

        expect(find.byType(CatechismListScreen), findsOneWidget);
        expect(find.text('What is the chief end of man?'), findsOneWidget);
      },
    );
  });

  group('CatechismListScreen', () {
    testWidgets(
      'lists ordered EN questions, supports number/Q-prefix/question/answer/curly-apostrophe search, clear button, empty state, and detail navigation',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: const MaterialApp(home: CatechismListScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // English Nordic Chapel palette
        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(scaffold.backgroundColor, equals(AppColors.canvasEn));

        // Ordered items visible with plain number display (no Q prefix)
        expect(find.text('1'), findsOneWidget);
        expect(find.text('Q1'), findsNothing);
        expect(find.text('What is the chief end of man?'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(find.text('107'), findsOneWidget);
        expect(find.byTooltip('Clear search'), findsNothing);

        // Numeric and Q/T-prefixed searches
        for (final query in ['1', 'Q1', 'q1', 'Q. 1', 'Q.1', 'T1', ' 1. ']) {
          await tester.enterText(find.byType(TextField), query);
          await tester.pumpAndSettle();
          expect(
            find.text('What is the chief end of man?'),
            findsOneWidget,
            reason: 'Query "$query" should match Q.1',
          );
          expect(find.text('2'), findsNothing);
          expect(find.byTooltip('Clear search'), findsOneWidget);
        }

        // Clear search button restores all items
        await tester.tap(find.byTooltip('Clear search'));
        await tester.pumpAndSettle();
        expect(find.text('1'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(find.text('107'), findsOneWidget);
        expect(find.byTooltip('Clear search'), findsNothing);

        // ASCII apostrophe matches curly apostrophe in answer text ("Man’s")
        await tester.enterText(find.byType(TextField), "  man's chief end  ");
        await tester.pumpAndSettle();
        expect(find.text('What is the chief end of man?'), findsOneWidget);
        expect(find.text('2'), findsNothing);

        // Answer-only phrase search ("Old and New Testaments" only in Q.2 answer)
        await tester.enterText(
          find.byType(TextField),
          'Old and New Testaments',
        );
        await tester.pumpAndSettle();
        expect(find.text('2'), findsOneWidget);
        expect(find.text('1'), findsNothing);

        // Zero-match empty state with clear-search action button
        await tester.enterText(find.byType(TextField), 'nonexistent-xyz-query');
        await tester.pumpAndSettle();
        expect(
          find.text('No questions found matching "nonexistent-xyz-query".'),
          findsOneWidget,
        );
        final clearActionBtn = find.widgetWithText(
          OutlinedButton,
          'Clear search',
        );
        expect(clearActionBtn, findsOneWidget);
        await tester.tap(clearActionBtn);
        await tester.pumpAndSettle();
        expect(find.text('1'), findsOneWidget);
        expect(find.text('107'), findsOneWidget);

        // Tapping Q1 navigates to CatechismDetailScreen
        await tester.tap(find.text('What is the chief end of man?'));
        await tester.pumpAndSettle();
        expect(find.byType(CatechismDetailScreen), findsOneWidget);
        expect(find.text('Question 1'), findsOneWidget);
      },
    );

    testWidgets(
      'switches between English and Tagalog and displays Tagalog under-review notice on list and detail',
      (WidgetTester tester) async {
        await db.into(db.catechismQuestions).insert(
              CatechismQuestionsCompanion.insert(
                language: 'TL',
                number: 1,
                question: 'Ano ang pangunahing layunin ng tao?',
                answer:
                    'Ang pangunahing layunin ng tao ay luwalhatiin ang Diyos, at magalak sa Kanya magpakailanman.',
                scriptureProofs: '1 Cor. 10:31; Rom. 11:36; Ps. 73:25-28',
              ),
            );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: const MaterialApp(home: CatechismListScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // Notice is hidden on English
        expect(find.text('Paunawa sa Salin'), findsNothing);

        // Switch to Tagalog
        await tester.tap(find.text('Tagalog'));
        await tester.pumpAndSettle();

        final tlScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(tlScaffold.backgroundColor, equals(AppColors.canvasTl));
        expect(find.text('Paunawa sa Salin'), findsOneWidget);
        expect(find.text('Ano ang pangunahing layunin ng tao?'), findsOneWidget);

        // Open Q1 detail in Tagalog -> shows compact review notice and localized labels
        await tester.tap(find.text('Ano ang pangunahing layunin ng tao?'));
        await tester.pumpAndSettle();

        expect(find.byType(CatechismDetailScreen), findsOneWidget);
        expect(find.text('Tanong 1'), findsOneWidget);
        expect(
          find.text('Paunawa: Ang salin sa Tagalog ay kasalukuyang sinusuri pa.'),
          findsOneWidget,
        );
        expect(find.text('Mga Patunay sa Kasulatan'), findsOneWidget);

        // Toggle back to English inside Detail screen
        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();
        expect(find.text('Question 1'), findsOneWidget);
        expect(
          find.text('Paunawa: Ang salin sa Tagalog ay kasalukuyang sinusuri pa.'),
          findsNothing,
        );
      },
    );

    testWidgets('shows graceful empty state when DB has 0 questions', (
      WidgetTester tester,
    ) async {
      await db.delete(db.catechismQuestions).go();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: const MaterialApp(home: CatechismListScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No catechism questions available.'), findsOneWidget);
    });
  });

  group('CatechismDetailScreen', () {
    testWidgets(
      'renders English palette, collapsed-by-default Scripture Proofs + collapse reset on Prev/Next, scroll reset, boundary disabling, and zero music/study controls',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: const MaterialApp(
              home: CatechismDetailScreen(questionNumber: 1),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // English Nordic Chapel palette
        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(scaffold.backgroundColor, equals(AppColors.canvasEn));

        // Question & Answer visible at default 18.0 font size
        expect(find.text('Question 1'), findsOneWidget);
        final qText = tester.widget<Text>(
          find.text('What is the chief end of man?'),
        );
        expect(qText.style?.fontSize, equals(kCatechismDefaultFontSize));
        expect(
          find.text(
            'Man’s chief end is to glorify God, and to enjoy him for ever.',
          ),
          findsOneWidget,
        );

        // Scripture Proofs collapsed by default
        expect(find.text('Scripture Proofs'), findsOneWidget);
        expect(
          find.text('1 Cor. 10:31; Rom. 11:36; Ps. 73:25-28'),
          findsNothing,
        );

        // Expand Scripture Proofs on tap
        await tester.tap(find.text('Scripture Proofs'));
        await tester.pumpAndSettle();
        expect(
          find.text('1 Cor. 10:31; Rom. 11:36; Ps. 73:25-28'),
          findsOneWidget,
        );

        // Zero music/study/quiz/bookmark controls
        expect(find.text('SONG CONTROLS'), findsNothing);
        expect(find.text('PITCH PIPE / TONIC CUE'), findsNothing);
        expect(find.text('Hide Answer'), findsNothing);
        expect(find.text('Quiz'), findsNothing);
        expect(find.byIcon(Icons.bookmark), findsNothing);

        // Previous disabled on Question 1 (no First Question bottom button)
        final prevAppBarBtn = tester.widget<IconButton>(
          find.ancestor(
            of: find.byTooltip('No Previous Question'),
            matching: find.byType(IconButton),
          ),
        );
        expect(prevAppBarBtn.onPressed, isNull);
        expect(find.text('First Question'), findsNothing);
        expect(find.text('Question 2'), findsOneWidget);

        // Navigate Next to Q.2 -> Scripture Proofs resets to collapsed
        await tester.tap(find.byTooltip('Next Question (Q.2)'));
        await tester.pumpAndSettle();
        expect(find.text('Question 2'), findsOneWidget);
        expect(find.text('2 Tim. 3:16; Eph. 2:20; 1 John 1:3-4'), findsNothing);

        // Scroll down on Q.2, expand proofs, then navigate Next to Q.107 -> scroll resets to 0.0 and proofs collapse
        final scrollableFinder = find.byType(SingleChildScrollView);
        await tester.drag(scrollableFinder, const Offset(0, -400));
        await tester.pumpAndSettle();
        final scrollView = tester.widget<SingleChildScrollView>(
          scrollableFinder,
        );
        expect(scrollView.controller!.offset, greaterThan(0.0));

        await tester.tap(find.byTooltip('Next Question (Q.107)'));
        await tester.pumpAndSettle();
        expect(scrollView.controller!.offset, equals(0.0));
        expect(find.text('Question 107'), findsOneWidget);
        expect(
          find.text(
            'Matt. 6:13; Dan. 9:4-9, 16-19; 1 Chr 29:10-13; 1 Cor. 14:16; Rev. 22:20-21',
          ),
          findsNothing,
        );

        // Next disabled on Question 107 (no Last Question bottom button)
        final nextAppBarBtn = tester.widget<IconButton>(
          find.ancestor(
            of: find.byTooltip('No Next Question'),
            matching: find.byType(IconButton),
          ),
        );
        expect(nextAppBarBtn.onPressed, isNull);
        expect(find.text('Last Question'), findsNothing);
        expect(find.text('Question 2'), findsOneWidget);
      },
    );

    testWidgets(
      'A- / A+ bounded strictly to [12.0, 28.0] with step 2.0 and persists under catechism_font_size independently of settings.fontSize',
      (WidgetTester tester) async {
        // Seed Readings/Reader shared key with a distinct value
        SharedPreferences.setMockInitialValues({
          kReadingFontSizePrefKey: 22.0,
          kCatechismFontSizePrefKey: 14.0,
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: const MaterialApp(
              home: CatechismDetailScreen(questionNumber: 1),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Hydrates 14.0 from catechism_font_size, not 22.0 from settings.fontSize
        expect(find.text('14px'), findsOneWidget);

        // Tap A- once -> 12px and A- becomes disabled
        await tester.tap(find.widgetWithText(OutlinedButton, 'A-'));
        await tester.pumpAndSettle();
        expect(find.text('12px'), findsOneWidget);
        final decreaseAtMin = tester.widget<OutlinedButton>(
          find.widgetWithText(OutlinedButton, 'A-'),
        );
        expect(decreaseAtMin.onPressed, isNull);

        // Tap A+ 8 times (12 + 8*2 = 28) -> 28px and A+ becomes disabled
        for (int i = 0; i < 8; i++) {
          await tester.tap(find.widgetWithText(OutlinedButton, 'A+'));
          await tester.pump();
        }
        await tester.pumpAndSettle();
        expect(find.text('28px'), findsOneWidget);
        final increaseAtMax = tester.widget<OutlinedButton>(
          find.widgetWithText(OutlinedButton, 'A+'),
        );
        expect(increaseAtMax.onPressed, isNull);

        // Verify SharedPreferences persistence & independence
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getDouble(kCatechismFontSizePrefKey), equals(28.0));
        expect(prefs.getDouble(kReadingFontSizePrefKey), equals(22.0));
      },
    );

    testWidgets(
      'displays graceful fallback for missing or invalid question numbers (0, 108)',
      (WidgetTester tester) async {
        for (final invalidNumber in [0, 108]) {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [appDatabaseProvider.overrideWithValue(db)],
              child: MaterialApp(
                home: CatechismDetailScreen(questionNumber: invalidNumber),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Question Not Found'), findsOneWidget);
          expect(
            find.text(
              'This catechism question does not exist in the database.',
            ),
            findsOneWidget,
          );
          expect(find.byTooltip('Back'), findsOneWidget);
        }
      },
    );
  });
}
