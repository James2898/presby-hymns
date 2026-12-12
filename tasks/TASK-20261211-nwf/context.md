<Context Bundle — Cascadable YouTube Hymnal Player>
## Relevant Files
| File | Why It's Relevant |
|------|------------------|
| `pbi-docs/PBI-20261211-youtube-hymnal-player.md` | Authoritative PBI spec, settled `/design-grill` decisions, ACs, and scope boundaries |
| `lib/features/reader/reader_screen.dart` | Hosts `SongControlsToolbar`, `LyricsCanvas`, `CueBar`, `_currentHymnId`, `_currentLanguage`, and Prev/Next navigation |
| `lib/features/reader/widgets/song_controls_toolbar.dart` | Widget directly above the new YouTube island; defines reader card spacing, radius, and collapsible header styling |
| `lib/features/reader/widgets/cue_bar.dart` | Bottom `Scaffold.bottomNavigationBar` pitch pipe; must remain untouched and decoupled |
| `lib/features/reader/widgets/lyrics_canvas.dart` | Pure stateless lyrics/chords renderer; must remain decoupled from YouTube providers |
| `lib/features/reader/widgets/reader_header.dart` | Invokes `ReportContext.hymn(...)` and models `English \| Tagalog` segmented pill styling |
| `lib/features/reader/widgets/reader_metadata_card.dart` | Reference for reader card border, radius (`12`), padding, and `Space Grotesk`/`Inter` typography |
| `lib/features/reader/providers/reader_providers.dart` | Defines `sharedPreferencesProvider` (`FutureProvider<SharedPreferences>`) and reader state lifecycle |
| `lib/features/report/widgets/report_issue_sheet.dart` | Existing `showReportIssueSheet` / `ReportIssueSheet` modal reused by the "Report broken link" action |
| `lib/features/report/models/report_models.dart` | Defines `ReportContext.hymn(...)`, `ReportCategory`, and `ReportSource` wire types |
| `lib/features/report/services/report_service.dart` | Reference pattern for `--dart-define` `String.fromEnvironment`, injectable `http.Client`, timeouts, and `dispose()` |
| `lib/features/report/providers/report_providers.dart` | Reference pattern for Riverpod 3.x `NotifierProvider.autoDispose`, `ref.onDispose`, and `ref.mounted` checks |
| `lib/features/readings/providers/readings_providers.dart` | Reference pattern for Riverpod 3.x `Notifier` with `SharedPreferences.getInstance()` |
| `lib/core/theme/app_colors.dart` | Nordic Chapel palette tokens (`primary`, `accent`, `accentSoft`, `accentText`, `surface`, `border`, `textMuted`, etc.) |
| `lib/core/utils/wakelock_helper.dart` | Existing `safeSetWakelock(bool)` already called by `ReaderScreen` (`initState`/`dispose`) |
| `lib/data/database/app_database.dart` | Canonical `appDatabaseProvider` and `schemaVersion == 3` (must stay unchanged) |
| `lib/data/database/connection/connection_native.dart` | Defines `kAppDbVersion = 5` (must stay unchanged since DB/content do not change) |
| `pubspec.yaml` | Lists installed packages (`flutter_riverpod: ^3.4.3`, `http: ^1.6.0`, `shared_preferences: ^2.5.6`); lacks `youtube_player_flutter: ^11.0.0` (needs user approval before install) |
| `.env.example` | Documents `--dart-define-from-file=.env.local` pattern; target for optional `YOUTUBE_LINKS_URL` docs |
| `.github/workflows/deploy-pages.yml` | Stages `site/.` into `_site/` root alongside Flutter Web at `_site/app/`, automatically publishing `site/hymn-youtube.json` |
| `.github/workflows/release.yml` | Runs `dart run tool/build_content.dart`, `flutter test`, and builds PR `presby-hymns-apk` artifact |
| `android/app/src/main/AndroidManifest.xml` | Already declares `android.permission.INTERNET` |
| `android/app/build.gradle.kts` | Already configures `minSdk = flutter.minSdkVersion` and `proguard-rules.pro` |
| `android/app/proguard-rules.pro` | Existing Kotlin coroutine and `shared_preferences` R8 keep rules |
| `web/index.html` | Clean Flutter Web host with no restrictive CSP blocking YouTube iframes |
| `report-api/api/report.ts` | Server allowlists (`CATEGORY_LABELS` / `SOURCE_LABELS`) confirming `ReportCategory.bug` works with zero backend changes |
| `test/features/report_service_test.dart` | Reference for `package:http/testing.dart` `MockClient` unit tests |
| `test/features/report_sheet_and_entrypoints_test.dart` | Reference for `ReportIssueSheet` & `ReaderHeader` widget tests + `SharedPreferences.setMockInitialValues({})` |
| `test/features/screens_test.dart` | Reference for `ReaderScreen` widget tests with `AppDatabase(NativeDatabase.memory())` |
| `<session-scratch>/oembed_validation_report.json` | Staged oEmbed validation dataset (173 hymns: 161 active, 5 missing/placeholder, 7 dead, `#145` -> `Xjev9he3rt4`) |
| `<session-scratch>/youtube-player-mockup.html` | Approved interactive 5-state HTML design mockup (`idle`, `expanded`, `hidden-playing`, `error`, `phase2`) |

## Reuse Candidates
- `lib/features/report/widgets/report_issue_sheet.dart` (`showReportIssueSheet`, `ReportIssueSheet`) & `lib/features/report/models/report_models.dart` (`ReportContext.hymn`, `ReportCategory.bug`) — Reuse directly for the error card's "Report broken link" action. Add optional `ReportCategory? initialCategory` and `String? initialDescription` parameters to `showReportIssueSheet`/`ReportIssueSheet` (defaulting to current behavior when omitted) so broken-link reports pre-select `ReportCategory.bug` and pre-fill the hymn/video context without altering `report-api/api/report.ts` allowlists.
- `lib/core/theme/app_colors.dart` (`AppColors`) — Reuse `primary`, `primaryDark`, `surface`, `surfaceSubtle`, `accentSoft`, `accent`, `accentText`, `border`, `borderStrong`, `textPrimary`, `textMuted` directly; for error card styling, reuse `Theme.of(context).colorScheme.errorContainer` / `error` / `onErrorContainer` (matching `ReportIssueSheet` lines 369–396).
- `lib/core/utils/wakelock_helper.dart` (`safeSetWakelock`) — Already wired into `ReaderScreen` (`initState` / `dispose`), so keeping the screen awake during reader playback requires zero extra wakelock code.
- `lib/features/reader/providers/reader_providers.dart` (`sharedPreferencesProvider` at line 14) — Reuse `sharedPreferencesProvider` (or pass `Future<SharedPreferences>` / `SharedPreferences` into the YouTube catalog repository) rather than adding a new storage plugin.
- `pubspec.yaml` installed packages — Reuse `http: ^1.6.0` (plus `package:http/testing.dart` `MockClient` for tests), `shared_preferences: ^2.5.6`, and `flutter_riverpod: ^3.4.3`. Do **not** add `url_launcher` or `flutter_svg`. Note: `youtube_player_flutter: ^11.0.0` is **not yet installed** and requires explicit user approval before editing `pubspec.yaml` / running `flutter pub get`.
- `dart:convert` (`jsonDecode` / `jsonEncode`) & `dart:async` (`TimeoutException`) — Standard library JSON parsing and HTTP timeouts (no JSON codegen packages needed).

## Patterns to Follow
- **`ReaderScreen` insertion & lifecycle keying:** See `lib/features/reader/reader_screen.dart` lines 161–192 — insert the isolated YouTube widget directly after `SongControlsToolbar` (which has `margin: const EdgeInsets.only(bottom: 12)`) and before `LyricsCanvas`, keyed by `ValueKey(_currentHymnId)` so switching `_currentLanguage` (`EN ↔ TL`) preserves playback while `_navigateToHymn(...)` or `dispose()` disposes and resets the player. Note the `isMissingCounterpart` branch (lines 112, 137–142): when a language counterpart is missing (`EmptyCounterpartView`), `SingleChildScrollView` unmounts; account for whether switching to a missing counterpart should dispose/hide the player cleanly.
- **`--dart-define` & HTTP service pattern:** See `lib/features/report/services/report_service.dart` lines 10–58 & 100–140 — define `const String kDefaultYoutubeLinksUrl = String.fromEnvironment('YOUTUBE_LINKS_URL', defaultValue: 'https://james2898.github.io/presby-hymns/hymn-youtube.json')`, validate with `Uri.tryParse`, inject `http.Client? client` (`_ownsClient = client == null`, closed in `dispose()` and `ref.onDispose`), apply `.timeout(...)`, and handle `TimeoutException` and `http.ClientException` explicitly.
- **Riverpod 3.x providers without `legacy.dart`:** See `lib/features/report/providers/report_providers.dart` lines 6–10 & 46–123 and `lib/features/readings/providers/readings_providers.dart` lines 24–40 — use `Provider`, `FutureProvider`, `Notifier`, or `AsyncNotifier` (with `ref.onDispose` and `if (!ref.mounted)` guards after `await`) instead of `StateNotifierProvider`.
- **Reader UI card & button styling:** See `lib/features/reader/widgets/song_controls_toolbar.dart` lines 118–124 & 405–433 and `youtube-player-mockup.html` lines 259–459 & 687–723 — `BorderRadius.circular(12)` cards, `AppColors.border` / `AppColors.borderStrong`, `Space Grotesk` (`w700`) / `Inter` (`w500`–`w600`), gold `AppColors.accentSoft` + `AppColors.accent` + `AppColors.accentText` pill when hidden-while-playing.
- **GitHub Pages static hosting:** See `.github/workflows/deploy-pages.yml` lines 54–59 — committing `site/hymn-youtube.json` stages it automatically to GitHub Pages root (`https://james2898.github.io/presby-hymns/hymn-youtube.json`) via `cp -r site/. _site/`.
- **Test isolation & HTTP mocking:** See `test/features/report_service_test.dart` (uses `MockClient`), `test/features/report_sheet_and_entrypoints_test.dart`, and `test/features/screens_test.dart` — use `SharedPreferences.setMockInitialValues({})` and `AppDatabase(NativeDatabase.memory())` overridden on canonical `appDatabaseProvider`.

## Anti-Patterns Flagged
- `lib/features/reader/providers/reader_providers.dart` line 11 (`final databaseProvider = appDatabaseProvider;`) — Creates a duplicate provider alias (`BUG-001` warning against overriding aliased vs canonical providers). New providers/tests must reference `appDatabaseProvider` directly.
- `lib/features/reader/providers/reader_providers.dart` lines 3, 64, 178–186 (`StateNotifierProvider` from `flutter_riverpod/legacy.dart` and reading `prefsAsync.value` synchronously, which passes `null` before `SharedPreferences.getInstance()` completes) — Do not replicate; use Riverpod 3.x `AsyncNotifier` / `FutureProvider` / awaited `SharedPreferences` instead.
- `lib/features/readings/providers/readings_providers.dart` lines 100 & 117 (and `lib/features/catechism/providers/catechism_providers.dart` lines 103 & 120) — Calling `SharedPreferences.getInstance()` directly inside `Notifier` methods bypasses provider injection; inject `SharedPreferences` (or `sharedPreferencesProvider`) + `http.Client` into the YouTube catalog repository for clean unit testing.

## MEMORY.md Notes
- **GUARD-001 | Git Push Authorization:** Never run `git push` without explicit user permission; stage and commit locally only until the user verifies and approves pushing.
- **GUARD-003 | PR & Main Merge Workflow:** Default feature PR target is `develop` (`gh pr create --base develop`). Releases promote `develop` -> `main` via GitHub PR. Never merge feature branches directly into local `main` or `develop` without explicit user override.
- **GUARD-004 | Pull Request Assignment:** Always pass `--assignee "@me"` when running `gh pr create`.
- **GUARD-005 | Targeted PR Scope Isolation:** Switch to a feature branch before modifying tracked files. Stage strictly task-relevant files; never run `git checkout -- <file>`, `git restore`, or `git clean` on unrelated workspace files; list any remaining unstaged/untracked files in commit summaries.
- **GUARD-006 | Mandatory Physical Android Device Verification Before Release Tagging:** Never create/push a `v*` release tag without explicit user sign-off after installing and live-testing the PR `presby-hymns-apk` artifact on a physical Android device (real touch, wakelock, audio/playback, DB cache).
- **GUARD-007 | Dart MCP Tool Diagnostics:** Initialize `roots(command: "add", ...)` or connect `dtd(command: "connect")` before invoking `dart-mcp-server` diagnostic tools.
- **GUARD-008 | Visual Previews for Design, Palette & Layout Choices:** Visual layout is already mocked at `<session-scratch>/youtube-player-mockup.html`; any further layout/palette changes require an HTML preview served on `0.0.0.0` with Local + Network URLs.
- **GUARD-009 | Presby Hymns UI Consistency Conventions:** Reuse Nordic Chapel `AppColors`; user-facing bilingual modals/sheets (`ReportIssueSheet`) must keep the segmented `English | Tagalog` pill inline in the top header row opposite the close button and auto-default to `TL` when launched from Tagalog contexts (automatically preserved by passing `language: _currentLanguage` into `ReportContext.hymn(...)`).
- **GUARD-010 | Static `build/web` for LAN Preview & Live Verification:** Serve compiled `build/web` statically (`python3 -m http.server 8080 --directory build/web --bind 0.0.0.0`, or `:8081` for `@live-verifier`) instead of `flutter run -d web-server` (DWDS stalls multi-client/LAN browsers). Restart `http.server` after every `flutter build web` because rebuilds recreate the directory inode.
- **GUARD-011 | Local `.env.local` Defines & Vercel Public API Deployment:** Keep `.env.local` gitignored (mirroring `.env.example`); build locally with `--dart-define-from-file=.env.local` when secret defines are needed.
- **GUARD-012 | Post-Live-Verifier Task File Commit:** When committing for PR after orchestration completes, include `@live-verifier`'s appended `tasks/TASK-NNN.md` `## Live Verification` section and any untracked `pbi-docs/PBI-*.md` hardcopy in a final docs commit before pushing.
- **GUARD-013 | Stage Pasted Source Content Before Subagent Chains:** Staged source validation data (`oembed_validation_report.json`) and mockup (`youtube-player-mockup.html`) are at the exact scratch paths listed in Relevant Files.
- **BUG-001 | Riverpod 3.x State Management:** `StateNotifier` / `StateNotifierProvider` / `StateProvider` live in `package:flutter_riverpod/legacy.dart`; prefer `Notifier` / `AsyncNotifier` for new state and never duplicate provider aliases in `ProviderScope.overrides`.
- **BUG-002 | Database Provider Architecture:** Never instantiate `AppDatabase` directly; always consume canonical `appDatabaseProvider` (`lib/data/database/app_database.dart`).
- **BUG-003 | SQLite Asset Test Isolation:** Always override `appDatabaseProvider` with `AppDatabase(NativeDatabase.memory())` in widget/unit tests.
- **BUG-004 | SQLite Asset Cache & Schema Synchronization:** Because `connection_web.dart` sets `enableMigrations: false`, never alter Drift tables or `assets/db/hymns.db` without updating `tool/build_content.dart` DDL + `PRAGMA user_version` + `kAppDbVersion` — for this PBI, `assets/db/hymns.db`, `schemaVersion`, and `kAppDbVersion` must remain untouched.
- **BUG-006 | Hymn Viewer Transposition & Chord Controls:** Keep vocal pitch cues (`CueBar`) and key transposition decoupled from other reader controls (`CueBar` must stay untouched and independent of YouTube playback).
- **BUG-007 | Bundled SQLite Asset Cold-Start Optimization:** Prefer lightweight `SharedPreferences` metadata/timestamp checks before allocating heavier resources or network bodies.
- **BUG-009 | Android Release R8 ProGuard / SharedPreferences JNI NoSuchMethodError:** Keep `shared_preferences_android: ">=2.4.28 <2.5.0"` and Kotlin coroutines/JNI rules in `android/app/proguard-rules.pro` intact; verify Android release APK via CI artifact (`presby-hymns-apk`), especially if adding `youtube_player_flutter` / `webview_flutter` plugins (check if ProGuard rules are needed for release R8 minification).
- **BUG-010 | CI Build & Gitignored Test Artifacts:** Always run `dart run tool/build_content.dart` before `flutter test` (because `test/features/offline_branding_cue_test.dart` checks `build/content-report.md`); never use `Platform.resolvedExecutable` inside `flutter test`.
- **BUG-014 | GitHub Actions Secret Injection Safety:** Never interpolate `${{ secrets.* }}` directly inside workflow `run:` strings; bind via step `env:` and quote `"$VAR"`.
- **BUG-015 | Content DB Non-Deterministic Rebuild & Test Read-Write Churn:** After running `dart run tool/build_content.dart` and `flutter test` on non-content tasks, check `git status` and restore `assets/db/hymns.db` to `HEAD` (`git checkout HEAD -- assets/db/hymns.db`) if `content/` and the DB schema did not change.
- **BUG-016 | Android Release HTTPS Permission:** Explicitly declare `android.permission.INTERNET` in `android/app/src/main/AndroidManifest.xml` (already present at line 2).
- **BUG-017 | Web & Cross-Platform Screen Wakelock:** Never call `WakelockPlus.enable()`/`disable()` directly; always use `safeSetWakelock(bool)` from `lib/core/utils/wakelock_helper.dart` (already used by `ReaderScreen`).
- **BUG-018 | GitHub Pages Subpath Flutter Web Build:** Keep `--base-href /presby-hymns/app/ --no-web-resources-cdn` (without `--wasm`) and root `_site/.nojekyll` intact in `.github/workflows/deploy-pages.yml`.
- **BUG-019 | GitHub Pages Single-Job Artifact Race & Rerun Duplicate:** Keep `upload-pages-artifact` and `deploy-pages` in separate `build` and `deploy` (`needs: build`) jobs in `.github/workflows/deploy-pages.yml`.
- **BUG-021 | Web Pitch Pipe Sharp-Key 404 & LyricsCanvas Transposition Wiring:** Never include literal `#` in Web Flutter asset paths, and pair logic unit tests with widget tests verifying rendered output.
</Context Bundle — Cascadable YouTube Hymnal Player>
