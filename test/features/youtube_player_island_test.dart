import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:presby_hymns/data/database/app_database.dart';
import 'package:presby_hymns/features/reader/reader_screen.dart';
import 'package:presby_hymns/features/reader/youtube/hymn_youtube_player_island.dart';
import 'package:presby_hymns/features/reader/youtube/youtube_player_adapter.dart';
import 'package:presby_hymns/features/reader/youtube/youtube_providers.dart';
import 'package:presby_hymns/features/report/providers/report_providers.dart';
import 'package:presby_hymns/features/report/services/report_service.dart';
import 'package:presby_hymns/features/report/widgets/report_issue_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

class _FakeYoutubePlayerController extends Fake
    implements YoutubePlayerController {
  final _valueController = StreamController<YoutubePlayerValue>.broadcast();
  final _videoStateController = StreamController<YoutubeVideoState>.broadcast();

  PlayerState _playerState = PlayerState.buffering;
  double _currentTime = 0;
  double _duration = 0;

  int playCount = 0;
  int pauseCount = 0;
  double? lastSeekSeconds;

  @override
  PlayerState get playerState => _playerState;

  @override
  double get currentTime => _currentTime;

  @override
  double get duration => _duration;

  @override
  Stream<YoutubePlayerValue> get stream => _valueController.stream;

  @override
  Stream<YoutubeVideoState> get videoStateStream =>
      _videoStateController.stream;

  void emitValue(YoutubePlayerValue value) {
    _playerState = value.playerState;
    if (value.metaData.duration > Duration.zero) {
      _duration = value.metaData.duration.inMilliseconds / 1000.0;
    }
    _valueController.add(value);
  }

  void emitPosition(Duration position) {
    _currentTime = position.inMilliseconds / 1000.0;
    _videoStateController.add(YoutubeVideoState(position: position));
  }

  @override
  void playVideo() {
    playCount += 1;
  }

  @override
  void pauseVideo() {
    pauseCount += 1;
  }

  @override
  void seekTo({required double seconds, bool allowSeekAhead = false}) {
    lastSeekSeconds = seconds;
    _currentTime = seconds;
  }

  void dispose() {
    _valueController.close();
    _videoStateController.close();
  }
}

class _FakePlayerHarness {
  int mountCount = 0;
  int disposeCount = 0;
  final List<String> mountedVideoIds = [];
  bool autoReady = true;

  VoidCallback? _onReady;
  ValueChanged<bool>? _onPausedChanged;
  ValueChanged<String>? _onError;

  void emitReady() => _onReady?.call();
  void emitPaused(bool paused) => _onPausedChanged?.call(paused);
  void emitError(String reason) => _onError?.call(reason);

  YoutubePlayerViewBuilder get builder =>
      ({
        required Key key,
        required String videoId,
        required VoidCallback onReady,
        required ValueChanged<bool> onPausedChanged,
        required ValueChanged<String> onError,
      }) {
        return _FakePlayerWidget(
          key: key,
          videoId: videoId,
          harness: this,
          onReady: onReady,
          onPausedChanged: onPausedChanged,
          onError: onError,
        );
      };
}

class _FakePlayerWidget extends StatefulWidget {
  final String videoId;
  final _FakePlayerHarness harness;
  final VoidCallback onReady;
  final ValueChanged<bool> onPausedChanged;
  final ValueChanged<String> onError;

  const _FakePlayerWidget({
    super.key,
    required this.videoId,
    required this.harness,
    required this.onReady,
    required this.onPausedChanged,
    required this.onError,
  });

  @override
  State<_FakePlayerWidget> createState() => _FakePlayerWidgetState();
}

class _FakePlayerWidgetState extends State<_FakePlayerWidget> {
  @override
  void initState() {
    super.initState();
    widget.harness.mountCount += 1;
    widget.harness.mountedVideoIds.add(widget.videoId);
    widget.harness._onReady = widget.onReady;
    widget.harness._onPausedChanged = widget.onPausedChanged;
    widget.harness._onError = widget.onError;
    if (widget.harness.autoReady) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onReady();
      });
    }
  }

  @override
  void dispose() {
    widget.harness.disposeCount += 1;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF16212C),
      child: Center(
        child: Text(
          'FAKE_YT_SURFACE:${widget.videoId}',
          style: const TextStyle(color: Colors.white),
        ),
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());

    // Hymn #1 (both EN and TL)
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
            verseCount: 4,
            hasChords: 1,
            chordproBody:
                '{title: Holy}\n{key: D}\n[D]Holy, [Bm]Holy, [A]Holy!\n',
            lyricsText: 'Holy, Holy, Holy!\n',
            firstLine: 'Holy, Holy, Holy!',
          ),
        );
    await db
        .into(db.hymnTexts)
        .insert(
          HymnTextsCompanion.insert(
            hymnId: 1,
            language: 'TL',
            title: 'Banal, Banal, Banal!',
            sortTitle: 'BANAL BANAL BANAL',
            verseCount: 4,
            hasChords: 1,
            chordproBody:
                '{title: Banal}\n{key: D}\n[D]Banal, [Bm]Banal, [A]Banal!\n',
            lyricsText: 'Banal, Banal, Banal!\n',
            firstLine: 'Banal, Banal, Banal!',
          ),
        );

    // Hymn #2 (EN only — missing TL counterpart, tests Prev/Next + AM-5)
    await db
        .into(db.hymns)
        .insert(
          HymnsCompanion.insert(
            id: const Value(2),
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
            hymnId: 2,
            language: 'EN',
            title: 'O God, Our Help in Ages Past',
            sortTitle: 'O GOD OUR HELP',
            verseCount: 2,
            hasChords: 1,
            chordproBody:
                '{title: O God}\n{key: C}\n[C]O God, our help in ages past\n',
            lyricsText: 'O God, our help in ages past\n',
            firstLine: 'O God, our help in ages past',
          ),
        );

    // Hymn #10 (omitted / unmapped)
    await db
        .into(db.hymns)
        .insert(
          HymnsCompanion.insert(
            id: const Value(3),
            hymnNumber: const Value(10),
            originalKey: 'G',
          ),
        );
    await db
        .into(db.hymnTexts)
        .insert(
          HymnTextsCompanion.insert(
            hymnId: 3,
            language: 'EN',
            title: 'O Worship the King',
            sortTitle: 'O WORSHIP THE KING',
            verseCount: 2,
            hasChords: 1,
            chordproBody:
                '{title: O Worship}\n{key: G}\n[G]O worship the King\n',
            lyricsText: 'O worship the King\n',
            firstLine: 'O worship the King',
          ),
        );

    // Unnumbered song (hymnNumber == null)
    await db
        .into(db.hymns)
        .insert(
          HymnsCompanion.insert(
            id: const Value(4),
            hymnNumber: const Value.absent(),
            originalKey: 'G',
          ),
        );
    await db
        .into(db.hymnTexts)
        .insert(
          HymnTextsCompanion.insert(
            hymnId: 4,
            language: 'EN',
            title: 'Doxology Unnumbered',
            sortTitle: 'DOXOLOGY UNNUMBERED',
            verseCount: 1,
            hasChords: 1,
            chordproBody: '{title: Doxology}\n{key: G}\n[G]Praise God\n',
            lyricsText: 'Praise God\n',
            firstLine: 'Praise God',
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  MockClient buildCatalogClient(
    Map<String, String> links, {
    String etag = '"v1"',
  }) {
    return MockClient((_) async {
      return http.Response(
        jsonEncode({
          'version': 1,
          'updatedAt': '2026-12-11T00:00:00Z',
          'links': links,
        }),
        200,
        headers: {'etag': etag},
      );
    });
  }

  testWidgets(
    'hides toggle with zero player mounts on unnumbered hymn, unmapped hymn, and offline cold start',
    (tester) async {
      final harness = _FakePlayerHarness();

      // 1) Unnumbered hymn
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('scope-unnumbered'),
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            youtubeHttpClientProvider.overrideWithValue(
              buildCatalogClient({'1': 'Mk4p3rihONU'}),
            ),
            youtubePlayerViewBuilderProvider.overrideWithValue(harness.builder),
          ],
          child: const MaterialApp(
            home: ReaderScreen(hymnId: 4, initialLanguage: 'EN'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Play YouTube'), findsNothing);
      expect(harness.mountCount, equals(0));

      // 2) Unmapped numbered hymn (#10)
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('scope-unmapped'),
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            youtubeHttpClientProvider.overrideWithValue(
              buildCatalogClient({'1': 'Mk4p3rihONU'}),
            ),
            youtubePlayerViewBuilderProvider.overrideWithValue(harness.builder),
          ],
          child: const MaterialApp(
            home: ReaderScreen(
              key: ValueKey('unmapped-10'),
              hymnId: 3,
              initialLanguage: 'EN',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Play YouTube'), findsNothing);
      expect(harness.mountCount, equals(0));

      // 3) Offline cold start with no cache -> fails silently, zero banners/snackbars
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('scope-offline'),
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            youtubeHttpClientProvider.overrideWithValue(
              MockClient((_) async => throw http.ClientException('Offline')),
            ),
            youtubePlayerViewBuilderProvider.overrideWithValue(harness.builder),
          ],
          child: const MaterialApp(
            home: ReaderScreen(
              key: ValueKey('offline-cold-start'),
              hymnId: 1,
              initialLanguage: 'EN',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Play YouTube'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.textContaining('Video unavailable'), findsNothing);
      expect(harness.mountCount, equals(0));
    },
  );

  testWidgets(
    'supports lazy expand, manual Hide/Show keeping player mounted, Paused label, Stop teardown, and CueBar/Lyrics isolation',
    (tester) async {
      final harness = _FakePlayerHarness();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            youtubeHttpClientProvider.overrideWithValue(
              buildCatalogClient({'1': 'Mk4p3rihONU', '2': '_V1N3k3uIBo'}),
            ),
            youtubePlayerViewBuilderProvider.overrideWithValue(harness.builder),
          ],
          child: const MaterialApp(
            home: ReaderScreen(hymnId: 1, initialLanguage: 'EN'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Idle collapsed state: zero player mounted
      expect(find.text('Play YouTube'), findsOneWidget);
      expect(find.text('Uses mobile data'), findsOneWidget);
      expect(harness.mountCount, equals(0));

      // Tap Play YouTube -> lazy mounts 16:9 player with Hide video & Stop
      await tester.tap(find.text('Play YouTube'));
      await tester.pumpAndSettle();
      expect(harness.mountCount, equals(1));
      expect(harness.mountedVideoIds, equals(['Mk4p3rihONU']));
      expect(find.text('Hide video'), findsOneWidget);
      expect(find.text('Stop'), findsOneWidget);
      expect(find.text('FAKE_YT_SURFACE:Mk4p3rihONU'), findsOneWidget);

      // Tap Hide video -> player stays mounted (no dispose/remount), pill switches to Playing • Show video
      await tester.tap(find.text('Hide video'));
      await tester.pumpAndSettle();
      expect(harness.mountCount, equals(1));
      expect(harness.disposeCount, equals(0));
      expect(find.text('Playing • Show video'), findsOneWidget);
      expect(find.text('Stop'), findsOneWidget);

      // Player paused while hidden -> label switches to Paused • Show video
      harness.emitPaused(true);
      await tester.pumpAndSettle();
      expect(find.text('Paused • Show video'), findsOneWidget);

      // Re-show video -> same mounted player revealed without reload
      await tester.tap(find.text('Paused • Show video'));
      await tester.pumpAndSettle();
      expect(harness.mountCount, equals(1));
      expect(harness.disposeCount, equals(0));
      expect(find.text('Hide video'), findsOneWidget);

      // CueBar and LyricsCanvas stay decoupled & functional
      expect(find.text('Holy, Holy, Holy! Lord God Almighty!'), findsOneWidget);
      await tester.tap(find.text('PITCH PIPE / TONIC CUE'));
      await tester.pumpAndSettle();
      expect(find.text('♪ D Cue'), findsOneWidget);

      // Stop tears down player and returns to idle Play YouTube pill
      await tester.tap(find.text('Stop'));
      await tester.pumpAndSettle();
      expect(harness.disposeCount, equals(1));
      expect(find.text('Play YouTube'), findsOneWidget);
      expect(find.text('FAKE_YT_SURFACE:Mk4p3rihONU'), findsNothing);
    },
  );

  testWidgets(
    'preserves active playback across EN <-> TL switch, disposes on missing counterpart, Prev/Next navigation, and screen exit',
    (tester) async {
      final harness = _FakePlayerHarness();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            youtubeHttpClientProvider.overrideWithValue(
              buildCatalogClient({'1': 'Mk4p3rihONU', '2': '_V1N3k3uIBo'}),
            ),
            youtubePlayerViewBuilderProvider.overrideWithValue(harness.builder),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ReaderScreen(
                          hymnId: 1,
                          initialLanguage: 'EN',
                        ),
                      ),
                    );
                  },
                  child: const Text('Open Reader'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Reader'));
      await tester.pumpAndSettle();

      // Start playing on Hymn #1 EN, then hide video
      await tester.tap(find.text('Play YouTube'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hide video'));
      await tester.pumpAndSettle();
      expect(harness.mountCount, equals(1));
      expect(harness.disposeCount, equals(0));

      // Switch EN -> TL on Hymn #1 -> lyrics update to Tagalog while player stays mounted & hidden
      await tester.tap(find.text('Tagalog'));
      await tester.pumpAndSettle();
      expect(find.text('Banal, Banal, Banal!'), findsOneWidget);
      expect(find.text('Playing • Show video'), findsOneWidget);
      expect(harness.mountCount, equals(1));
      expect(harness.disposeCount, equals(0));

      // Switch back TL -> EN -> still uninterrupted
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.text('Holy, Holy, Holy! Lord God Almighty!'), findsOneWidget);
      expect(harness.mountCount, equals(1));
      expect(harness.disposeCount, equals(0));

      // Navigate Next to Hymn #2 -> disposes Hymn #1 player and resets to idle (no auto-play)
      await tester.tap(find.byTooltip('Next Hymn (#2)'));
      await tester.pumpAndSettle();
      expect(find.text('O God, Our Help in Ages Past'), findsOneWidget);
      expect(harness.disposeCount, equals(1));
      expect(harness.mountCount, equals(1));
      expect(find.text('Play YouTube'), findsOneWidget);

      // Start playing on Hymn #2 EN, then switch to missing TL counterpart (AM-5) -> disposes cleanly
      await tester.tap(find.text('Play YouTube'));
      await tester.pumpAndSettle();
      expect(harness.mountCount, equals(2));
      await tester.tap(find.text('Tagalog'));
      await tester.pumpAndSettle();
      expect(harness.disposeCount, equals(2));

      // Return to EN, start playing again, then pop ReaderScreen -> disposes immediately
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Play YouTube'));
      await tester.pumpAndSettle();
      expect(harness.mountCount, equals(3));

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(harness.disposeCount, equals(3));
      expect(find.text('Open Reader'), findsOneWidget);
    },
  );

  testWidgets(
    'inline error card supports Retry force-refresh (including removed link cleanup), Report broken link pre-fill in active language, and init timeout',
    (tester) async {
      final harness = _FakePlayerHarness();
      var refreshStep = 0;
      final receivedIfNoneMatches = <String?>[];

      final mockClient = MockClient((request) async {
        receivedIfNoneMatches.add(request.headers['If-None-Match']);
        refreshStep += 1;
        if (refreshStep == 1) {
          return http.Response(
            jsonEncode({
              'version': 1,
              'links': {'1': 'Mk4p3rihONU'},
            }),
            200,
            headers: {'etag': '"etag-1"'},
          );
        }
        if (refreshStep == 2) {
          // Retry #1 returns updated hotfix video ID
          return http.Response(
            jsonEncode({
              'version': 1,
              'links': {'1': 'Xjev9he3rt4'},
            }),
            200,
            headers: {'etag': '"etag-2"'},
          );
        }
        // Retry #2 removes hymn #1 link completely
        return http.Response(
          jsonEncode({'version': 1, 'links': <String, String>{}}),
          200,
          headers: {'etag': '"etag-3"'},
        );
      });

      final fakeReportService = ReportService(
        endpoint: '',
        client: MockClient((_) async => http.Response('{"ok":true}', 200)),
        appVersionLoader: () async => '0.4.0+4',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            youtubeHttpClientProvider.overrideWithValue(mockClient),
            youtubePlayerViewBuilderProvider.overrideWithValue(harness.builder),
            youtubeInitTimeoutProvider.overrideWithValue(
              const Duration(seconds: 2),
            ),
            reportServiceProvider.overrideWithValue(fakeReportService),
          ],
          child: const MaterialApp(
            home: ReaderScreen(hymnId: 1, initialLanguage: 'TL'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Play YouTube on Tagalog hymn, then simulate player error
      await tester.tap(find.text('Play YouTube'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      harness.emitError('Embedding disabled by uploader (code 101)');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text('Video unavailable or no internet connection'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('Report broken link'), findsOneWidget);
      expect(find.text('Stop'), findsOneWidget);

      // Tap Report broken link -> opens ReportIssueSheet in Tagalog with ReportCategory.bug & pre-filled description
      await tester.tap(find.text('Report broken link'));
      await tester.pumpAndSettle();
      expect(find.byType(ReportIssueSheet), findsOneWidget);
      expect(find.text('Mag-ulat ng Problema'), findsOneWidget);
      final bugChip = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'Problema sa App'),
      );
      expect(bugChip.selected, isTrue);
      final descField = tester.widget<TextField>(find.byType(TextField));
      expect(
        descField.controller?.text,
        contains(
          'Broken YouTube link for Hymn #1 (Banal, Banal, Banal!, TL) — Video ID: Mk4p3rihONU',
        ),
      );
      expect(descField.controller?.text, contains('code 101'));

      // Close sheet
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.byType(ReportIssueSheet), findsNothing);

      // Tap Retry -> forces conditional GET (If-None-Match: "etag-1") & reloads with hotfixed ID Xjev9he3rt4
      harness.autoReady = false; // Next mount will test init timeout!
      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(receivedIfNoneMatches.last, equals('"etag-1"'));
      expect(find.text('FAKE_YT_SURFACE:Xjev9he3rt4'), findsOneWidget);

      // Init timeout (2s override) triggers inline error card automatically
      await tester.pump(const Duration(seconds: 2, milliseconds: 50));
      await tester.pumpAndSettle();
      expect(
        find.text('Video unavailable or no internet connection'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Timed out initializing player'),
        findsOneWidget,
      );

      // Retry again when remote JSON removes hymn #1 -> panel hides cleanly
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(receivedIfNoneMatches.last, equals('"etag-2"'));
      expect(find.text('Play YouTube'), findsNothing);
      expect(
        find.text('Video unavailable or no internet connection'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'HymnYoutubePlayerIsland fits cleanly within a 360px mobile viewport across all states with zero overflow',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final harness = _FakePlayerHarness();

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('scope-360'),
          overrides: [
            youtubeHttpClientProvider.overrideWithValue(
              buildCatalogClient({'5': 'GVQpwjHOFuI'}),
            ),
            youtubePlayerViewBuilderProvider.overrideWithValue(harness.builder),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: HymnYoutubePlayerIsland(
                  hymnId: 5,
                  hymnNumber: 5,
                  hymnTitle: 'Holy, Holy, Holy! Lord God Almighty!',
                  language: 'EN',
                  soundingKey: 'Eb',
                  originalKey: 'Eb',
                  capo: 0,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Play YouTube'), findsOneWidget);

      // Expanded 16:9
      await tester.tap(find.text('Play YouTube'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Hide video'), findsOneWidget);

      // Hidden while playing
      await tester.tap(find.text('Hide video'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Playing • Show video'), findsOneWidget);

      // Inline error card
      harness.emitError('Video unavailable (code 100)');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Report broken link'), findsOneWidget);

      // Stop dismisses error card back to idle
      await tester.tap(find.text('Stop'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Play YouTube'), findsOneWidget);
    },
  );

  testWidgets(
    'InlineMobileControls wins taps over competing inner GestureDetector, auto-hides only on entering playing, and swaps buffering spinner with Play/Pause',
    (tester) async {
      final controller = _FakeYoutubePlayerController();
      addTearDown(controller.dispose);
      var innerPlayerTaps = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                height: 180,
                child: InlineMobileControls(
                  controller: controller,
                  // Mimics youtube_player_flutter's internal `_ControlsLayer`
                  // GestureDetector over SizedBox.expand().
                  player: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => innerPlayerTaps += 1,
                    child: const SizedBox.expand(
                      child: ColoredBox(color: Colors.black),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      double overlayOpacity() =>
          tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;

      // 1) While buffering, center slot shows spinner and hides Play/Pause button
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(IconButton), findsNothing);
      expect(overlayOpacity(), equals(1.0));

      // 2) Transition into playing swaps spinner for Pause button and starts 3s auto-hide
      controller.emitValue(
        const YoutubePlayerValue(
          playerState: PlayerState.playing,
          isReady: true,
          metaData: YoutubeMetaData(duration: Duration(seconds: 120)),
        ),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byTooltip('Pause'), findsOneWidget);
      expect(overlayOpacity(), equals(1.0));

      // 3) Mid-playback metadata/quality value tick while already playing must NOT reset 3s timer
      await tester.pump(const Duration(seconds: 2));
      controller.emitValue(
        const YoutubePlayerValue(
          playerState: PlayerState.playing,
          isReady: true,
          playbackQuality: 'hd720',
          metaData: YoutubeMetaData(duration: Duration(seconds: 120)),
        ),
      );
      await tester.pump();
      expect(overlayOpacity(), equals(1.0));

      // 1.1s later (3.1s total since entering playing) -> controls auto-hide
      await tester.pump(const Duration(milliseconds: 1100));
      await tester.pump(const Duration(milliseconds: 250));
      expect(overlayOpacity(), equals(0.0));

      // 4) Tap after auto-hide reveals controls without inner GestureDetector stealing the tap
      final controlsBox = find.byType(InlineMobileControls);
      await tester.tap(controlsBox);
      await tester.pump(const Duration(milliseconds: 250));
      expect(overlayOpacity(), equals(1.0));
      expect(innerPlayerTaps, equals(0));

      // 5) Tap on empty video corner while visible hides controls without inner tap leak
      final topLeft = tester.getTopLeft(controlsBox) + const Offset(20, 20);
      await tester.tapAt(topLeft);
      await tester.pump(const Duration(milliseconds: 250));
      expect(overlayOpacity(), equals(0.0));
      expect(innerPlayerTaps, equals(0));

      // 6) Tap to show again, then tap Pause button -> invokes controller.pauseVideo()
      await tester.tap(controlsBox);
      await tester.pump(const Duration(milliseconds: 250));
      expect(overlayOpacity(), equals(1.0));

      await tester.tap(find.byTooltip('Pause'));
      await tester.pump();
      expect(controller.pauseCount, equals(1));
      expect(innerPlayerTaps, equals(0));

      // 7) Entering paused state keeps controls visible past the 3s auto-hide window
      controller.emitValue(
        const YoutubePlayerValue(
          playerState: PlayerState.paused,
          isReady: true,
          metaData: YoutubeMetaData(duration: Duration(seconds: 120)),
        ),
      );
      await tester.pump(const Duration(seconds: 5));
      expect(overlayOpacity(), equals(1.0));
      expect(find.byTooltip('Play'), findsOneWidget);
    },
  );
}
