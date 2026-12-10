import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:presby_hymns/data/database/app_database.dart';
import 'package:presby_hymns/features/catechism/presentation/catechism_detail_screen.dart';
import 'package:presby_hymns/features/confession/presentation/confession_detail_screen.dart';
import 'package:presby_hymns/features/home/presentation/home_screen.dart';
import 'package:presby_hymns/features/home/presentation/widgets/catalog_card.dart';
import 'package:presby_hymns/features/reader/widgets/reader_header.dart';
import 'package:presby_hymns/features/readings/presentation/reading_detail_screen.dart';
import 'package:presby_hymns/features/report/models/report_models.dart';
import 'package:presby_hymns/features/report/providers/report_providers.dart';
import 'package:presby_hymns/features/report/services/report_service.dart';
import 'package:presby_hymns/features/report/widgets/report_issue_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeReportService extends ReportService {
  final Future<ReportResult> Function(ReportPayload payload) onSubmit;
  final bool configuredOverride;
  final List<ReportPayload> submittedPayloads = [];

  _FakeReportService({required this.onSubmit, this.configuredOverride = true})
    : super(
        endpoint: configuredOverride
            ? 'https://relay.example.test/api/report'
            : '',
        client: MockClient((_) async => http.Response('{"ok":true}', 200)),
        appVersionLoader: () async => '0.3.0+3',
        platformOverride: 'android',
      );

  @override
  Future<ReportResult> submitReport(ReportPayload payload) async {
    submittedPayloads.add(payload);
    if (!configuredOverride) {
      return const ReportFailure(
        kind: ReportFailureKind.unconfigured,
        message: kUnconfiguredReportHint,
      );
    }
    return onSubmit(payload);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  String? lastClipboardText;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    lastClipboardText = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<dynamic, dynamic>;
            lastClipboardText = args['text'] as String?;
            return null;
          }
          if (call.method == 'Clipboard.getData') {
            return <String, dynamic>{'text': lastClipboardText};
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  group('ReportIssueSheet behavior', () {
    testWidgets(
      'validates trimmed length, locks in-flight submission, dismisses with floating SnackBar, and resets on reopen',
      (tester) async {
        final completer = Completer<ReportResult>();
        final fakeService = _FakeReportService(
          onSubmit: (_) => completer.future,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [reportServiceProvider.overrideWithValue(fakeService)],
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () {
                      showReportIssueSheet(
                        context,
                        reportContext: ReportContext.hymn(
                          hymnNumber: 1,
                          isUnnumbered: false,
                          hymnTitle: 'Holy, Holy, Holy',
                          language: 'EN',
                          soundingKey: 'D',
                          originalKey: 'Eb',
                          capo: 2,
                        ),
                      );
                    },
                    child: const Text('Open Sheet'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Sheet'));
        await tester.pumpAndSettle();

        // Strictly anonymous: notice shown, single TextField (description only)
        expect(
          find.text('Reports are sent anonymously and one-way.'),
          findsOneWidget,
        );
        expect(find.byType(TextField), findsOneWidget);
        expect(find.text('Hymn #1 (EN) – Holy, Holy, Holy'), findsOneWidget);
        expect(find.text('Key: D (Original Eb) · Capo 2'), findsOneWidget);

        // Trimmed < 5 characters blocks submission
        await tester.enterText(find.byType(TextField), '   abc   ');
        await tester.tap(find.text('Submit'));
        await tester.pump();
        expect(find.textContaining('at least 5 characters'), findsOneWidget);
        expect(fakeService.submittedPayloads, isEmpty);

        // Select another category chip & enter valid description
        await tester.tap(find.text('Chord / Music Mistake'));
        await tester.pump();
        await tester.enterText(
          find.byType(TextField),
          '  Bridge chord says G instead of Gm.  ',
        );
        await tester.pump();

        // Tap Submit and verify in-flight lock ignores duplicate taps
        await tester.tap(find.text('Submit'));
        await tester.pump();
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(
          tester.widget<TextField>(find.byType(TextField)).enabled,
          isFalse,
        );
        expect(fakeService.submittedPayloads.length, equals(1));
        expect(
          fakeService.submittedPayloads.single.category,
          equals(ReportCategory.chords),
        );
        expect(
          fakeService.submittedPayloads.single.description,
          equals('Bridge chord says G instead of Gm.'),
        );

        // Complete submission -> dismisses sheet & displays floating SnackBar
        completer.complete(const ReportSuccess());
        await tester.pumpAndSettle();

        expect(find.byType(ReportIssueSheet), findsNothing);
        expect(
          find.text('Anonymous report sent. Thank you for your feedback.'),
          findsOneWidget,
        );
        final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
        expect(snackBar.behavior, equals(SnackBarBehavior.floating));

        // Re-opening starts with an empty description
        await tester.tap(find.text('Open Sheet'));
        await tester.pumpAndSettle();
        final reopenedField = tester.widget<TextField>(find.byType(TextField));
        expect(reopenedField.controller?.text, isEmpty);
      },
    );

    testWidgets(
      'preserves input on error, enables Retry, and supports Copy Report inline confirmation',
      (tester) async {
        var attempt = 0;
        final fakeService = _FakeReportService(
          onSubmit: (_) async {
            attempt += 1;
            if (attempt == 1) {
              return const ReportFailure(
                kind: ReportFailureKind.rateLimited,
                statusCode: 429,
                message: 'Too many reports were sent recently. Please wait a moment before retrying, or copy the report.',
              );
            }
            return const ReportSuccess();
          },
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [reportServiceProvider.overrideWithValue(fakeService)],
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () {
                      showReportIssueSheet(
                        context,
                        reportContext: const ReportContext.general(),
                      );
                    },
                    child: const Text('Open General'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open General'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Suggestion / Feedback'));
        await tester.pump();
        await tester.enterText(
          find.byType(TextField),
          'Could we support tablet split view later?',
        );
        await tester.pump();

        await tester.tap(find.text('Submit'));
        await tester.pumpAndSettle();

        // Error banner visible, inputs preserved, button now says Retry
        expect(find.textContaining('Too many reports'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller?.text,
          equals('Could we support tablet split view later?'),
        );

        // Copy Report writes formatted summary and shows inline confirmation
        await tester.ensureVisible(find.text('Copy Report'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Copy Report'));
        await tester.pumpAndSettle();
        expect(find.text('Report copied to clipboard'), findsOneWidget);
        expect(lastClipboardText, contains('General / App-wide'));
        expect(lastClipboardText, contains('Suggestion / Feedback'));
        expect(
          lastClipboardText,
          contains('Could we support tablet split view later?'),
        );

        // Retry re-submits preserved payload and succeeds
        await tester.ensureVisible(find.text('Retry'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
        expect(find.byType(ReportIssueSheet), findsNothing);
        expect(fakeService.submittedPayloads.length, equals(2));
        expect(
          fakeService.submittedPayloads.last.category,
          equals(ReportCategory.suggestion),
        );
      },
    );

    testWidgets(
      'disables Submit with explanatory hint and keeps Copy Report active when REPORT_ENDPOINT is unconfigured',
      (tester) async {
        final unconfiguredService = _FakeReportService(
          configuredOverride: false,
          onSubmit: (_) async => const ReportSuccess(),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              reportServiceProvider.overrideWithValue(unconfiguredService),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () {
                      showReportIssueSheet(
                        context,
                        reportContext: const ReportContext.general(),
                      );
                    },
                    child: const Text('Open Unconfigured'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Unconfigured'));
        await tester.pumpAndSettle();

        expect(find.text(kUnconfiguredReportHint), findsOneWidget);

        final submitButton = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Submit'),
        );
        expect(submitButton.onPressed, isNull);

        await tester.enterText(
          find.byType(TextField),
          'Offline feedback captured in local build.',
        );
        await tester.ensureVisible(find.text('Copy Report'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Copy Report'));
        await tester.pumpAndSettle();
        expect(find.text('Report copied to clipboard'), findsOneWidget);
        expect(
          lastClipboardText,
          contains('Offline feedback captured in local build.'),
        );
      },
    );

    testWidgets(
      'scrolls cleanly on small mobile viewport with open keyboard without RenderFlex overflow',
      (tester) async {
        final fakeService = _FakeReportService(
          onSubmit: (_) async => const ReportSuccess(),
        );

        tester.view.physicalSize = const Size(360, 520);
        tester.view.devicePixelRatio = 1.0;
        tester.view.viewInsets = const FakeViewPadding(bottom: 220);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.view.resetViewInsets();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [reportServiceProvider.overrideWithValue(fakeService)],
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () {
                      showReportIssueSheet(
                        context,
                        reportContext: const ReportContext.general(),
                      );
                    },
                    child: const Text('Open Small'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Small'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(ReportIssueSheet), findsOneWidget);
      },
    );
  });

  group('All 4 entry points', () {
    late AppDatabase db;
    late int readingId;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());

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

      await db
          .into(db.catechismQuestions)
          .insert(
            CatechismQuestionsCompanion.insert(
              language: 'EN',
              number: 1,
              question: 'What is the chief end of man?',
              answer: 'Man’s chief end is to glorify God, and to enjoy him for ever.',
              scriptureProofs: '1 Cor. 10:31',
            ),
          );
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets(
      'ReaderHeader opens ReportIssueSheet with unnumbered hymn context (no "#null")',
      (tester) async {
        final fakeService = _FakeReportService(
          onSubmit: (_) async => const ReportSuccess(),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [reportServiceProvider.overrideWithValue(fakeService)],
            child: MaterialApp(
              home: Scaffold(
                appBar: ReaderHeader(
                  currentLang: 'EN',
                  isUnnumbered: true,
                  onLanguageChanged: (_) {},
                  hymnNumber: null,
                  hymnTitle: 'Doxology',
                  soundingKey: 'G',
                  originalKey: 'G',
                  capo: 0,
                ),
                body: const SizedBox.shrink(),
              ),
            ),
          ),
        );

        await tester.tap(find.byIcon(Icons.more_vert));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Report a problem'));
        await tester.pumpAndSettle();

        expect(find.byType(ReportIssueSheet), findsOneWidget);
        expect(find.text('Hymn (Unnumbered, EN) – Doxology'), findsOneWidget);
        expect(find.textContaining('#null'), findsNothing);
        expect(find.text('Key: G (Original G) · Capo 0'), findsOneWidget);
      },
    );

    testWidgets(
      'ReadingDetailScreen overflow menu opens ReportIssueSheet with reading context',
      (tester) async {
        final fakeService = _FakeReportService(
          onSubmit: (_) async => const ReportSuccess(),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              reportServiceProvider.overrideWithValue(fakeService),
            ],
            child: MaterialApp(home: ReadingDetailScreen(readingId: readingId)),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.more_vert));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Report a problem'));
        await tester.pumpAndSettle();

        expect(find.byType(ReportIssueSheet), findsOneWidget);
        expect(
          find.text('Tugunang Pagbasa #1 – Ang Daan Ng Buhay'),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(ReportIssueSheet),
            matching: find.text('Awit 1:1-6'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'CatechismDetailScreen overflow menu opens ReportIssueSheet with question.question in data branch and omits menu when missing',
      (tester) async {
        final fakeService = _FakeReportService(
          onSubmit: (_) async => const ReportSuccess(),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              reportServiceProvider.overrideWithValue(fakeService),
            ],
            child: const MaterialApp(
              home: CatechismDetailScreen(questionNumber: 1),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.more_vert));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Report a problem'));
        await tester.pumpAndSettle();

        expect(find.byType(ReportIssueSheet), findsOneWidget);
        expect(
          find.text(
            'Shorter Catechism Q.1 (EN) – What is the chief end of man?',
          ),
          findsOneWidget,
        );

        // Missing question (null data branch) must NOT show overflow menu
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              reportServiceProvider.overrideWithValue(fakeService),
            ],
            child: const MaterialApp(
              home: CatechismDetailScreen(
                key: ValueKey('missing-question'),
                questionNumber: 999,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.more_vert), findsNothing);
      },
    );

    testWidgets(
      'HomeScreen preserves no-AppBar and 4-CatalogCard invariants while opening general ReportIssueSheet',
      (tester) async {
        final fakeService = _FakeReportService(
          onSubmit: (_) async => const ReportSuccess(),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              reportServiceProvider.overrideWithValue(fakeService),
            ],
            child: const MaterialApp(home: HomeScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AppBar), findsNothing);
        expect(find.byType(CatalogCard), findsNWidgets(4));
        expect(find.text('© 2026 Presbyterian Hymns'), findsOneWidget);
        expect(find.text('v0.3.0+3'), findsOneWidget);

        final reportButton = find.text('Report an Issue / Feedback');
        await tester.ensureVisible(reportButton);
        await tester.pumpAndSettle();
        await tester.tap(reportButton);
        await tester.pumpAndSettle();

        expect(find.byType(ReportIssueSheet), findsOneWidget);
        expect(find.text('General / App-wide'), findsOneWidget);
      },
    );

    testWidgets(
      'HomeScreen renders all 4 catalog cards and footer cleanly without overflow on a compact 360x640 phone screen',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final fakeService = _FakeReportService(
          onSubmit: (_) async => const ReportSuccess(),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              reportServiceProvider.overrideWithValue(fakeService),
            ],
            child: const MaterialApp(home: HomeScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SingleChildScrollView), findsOneWidget);
        expect(find.byType(CatalogCard), findsNWidgets(4));
        expect(find.text('Report an Issue / Feedback'), findsOneWidget);
        expect(find.text('© 2026 Presbyterian Hymns'), findsOneWidget);
        expect(find.text('v0.3.0+3'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ReportIssueSheet English | Tagalog toggle switches labels while preserving input and defaults to Tagalog on ReadingDetailScreen',
      (tester) async {
        final fakeService = _FakeReportService(
          onSubmit: (_) async => const ReportSuccess(),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              reportServiceProvider.overrideWithValue(fakeService),
            ],
            child: MaterialApp(home: ReadingDetailScreen(readingId: readingId)),
          ),
        );
        await tester.pumpAndSettle();

        // ReadingDetailScreen is Tagalog-only -> sheet defaults to Tagalog
        await tester.tap(find.byIcon(Icons.more_vert));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Report a problem'));
        await tester.pumpAndSettle();

        expect(find.text('Mag-ulat ng Problema'), findsOneWidget);
        expect(find.text('Mali sa Teksto / Baybay'), findsOneWidget);
        expect(find.text('Ipadala'), findsOneWidget);

        // Type details, switch to English, verify typed text preserved & labels switch
        await tester.enterText(
          find.byType(TextField),
          'Mali ang baybay sa talata 2.',
        );
        await tester.pump();
        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();

        expect(find.text('Report an Issue'), findsOneWidget);
        expect(find.text('Typo / Text Mistake'), findsOneWidget);
        expect(find.text('Submit'), findsOneWidget);
        expect(find.text('Mali ang baybay sa talata 2.'), findsOneWidget);

        // Switch back to Tagalog and submit -> Tagalog confirmation SnackBar
        await tester.tap(find.text('Tagalog'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ipadala'));
        await tester.pumpAndSettle();

        expect(find.byType(ReportIssueSheet), findsNothing);
        expect(
          find.text('Naipadala na ang ulat. Salamat sa iyong tulong.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'ConfessionDetailScreen overflow menu opens ReportIssueSheet defaulted to English with confession source',
      (tester) async {
        final chapterId = await db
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
                chapterId: chapterId,
                sectionNumber: 1,
                body: 'Although the light of nature.^[a]',
                scriptureProofs: 'a. Psa 19:1-3.',
              ),
            );

        final fakeService = _FakeReportService(
          onSubmit: (_) async => const ReportSuccess(),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              reportServiceProvider.overrideWithValue(fakeService),
            ],
            child: const MaterialApp(
              home: ConfessionDetailScreen(chapterNumber: 1),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.more_vert));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Report a problem'));
        await tester.pumpAndSettle();

        expect(find.byType(ReportIssueSheet), findsOneWidget);
        expect(find.text('Report an Issue'), findsOneWidget);
        expect(
          find.text('Westminster Confession Ch.1 (EN) – Of the Holy Scripture'),
          findsOneWidget,
        );

        await tester.enterText(
          find.byType(TextField),
          'Scripture reference typo in section 1.',
        );
        await tester.pump();
        await tester.tap(find.text('Submit'));
        await tester.pumpAndSettle();

        expect(fakeService.submittedPayloads.length, equals(1));
        expect(
          fakeService.submittedPayloads.single.context.source,
          equals(ReportSource.confession),
        );
        expect(
          fakeService.submittedPayloads.single.context.language,
          equals('EN'),
        );
      },
    );
  });
}
