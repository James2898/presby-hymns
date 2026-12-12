<Research — Cascadable YouTube Hymnal Player>
## Open Questions

### Blocking
- None. (All major product decisions were settled in `/design-grill` 2026-12-11; implementation will request explicit user approval before running `flutter pub get` for `youtube_player_flutter ^11.0.0`.)

### Pending Reconciliation (to be resolved by `@task-logger` against `tasks/TASK-NNN/context.md`)
- **Pending Reconciliation** — Exact production GitHub Pages base URL and existing `--dart-define` pattern (e.g., `REPORT_ENDPOINT`) used in `lib/` and `.github/workflows/deploy-pages.yml` (suggested resolution source: `lib/core/` config/constants, `.env.example`, `.github/workflows/deploy-pages.yml`).
- **Pending Reconciliation** — Exact `ReaderScreen`, `SongControlsToolbar`, `LyricsCanvas`, and `CueBar` widget structure, ScrollView hierarchy, Hymn entity field names (`id` vs `hymnId`, `number` vs `hymnNumber`, EN/TL title fields), and how `ReaderScreen` handles `EN <-> TL` language switching vs Previous/Next navigation (suggested resolution source: `lib/features/reader/`).
- **Pending Reconciliation** — Exact `ReportIssueSheet` constructor/parameter API for pre-filling `ReportCategory.bug`, hymn context, language default, and description text, plus whether `ReaderScreen` / `SongControlsToolbar` translates action labels into Tagalog (`TL`) or keeps English labels across both languages (suggested resolution source: `lib/features/report/` or `ReportIssueSheet` file and `lib/features/reader/`).
- **Pending Reconciliation** — Exact `AppColors` token names corresponding to `#2C3E50`, `#C29B48`, `#F6EED9`, `#7A5E1B`, `#F5F6F4`, `#EFECE4`, existing Riverpod 3.x style (`Notifier`/`AsyncNotifier` vs `legacy.dart`), HTTP client dependency in `pubspec.yaml` (`package:http` vs other), and existing `SharedPreferences` test/mock patterns (suggested resolution source: `lib/core/theme/`, `pubspec.yaml`, `test/`).
- **Pending Reconciliation** — Current Android `minSdk` in `android/app/build.gradle.kts` (must be `>= 24`) and current `android/app/proguard-rules.pro` rules (suggested resolution source: `android/app/build.gradle.kts`, `android/app/proguard-rules.pro`).
- **Pending Reconciliation** — Exact schema and active 161 hymn-to-video mappings in `<session-scratch>/oembed_validation_report.json` to seed `site/hymn-youtube.json` (suggested resolution source: `<session-scratch>/oembed_validation_report.json`).
- **Pending Reconciliation** — Exact `youtube_player_flutter ^11.0.0` Android/Web API constructor/flags/error callback names (including visibility-retention & `autoPlayWhenVisible` equivalent behavior across `PlatformView` and Web `<iframe>`) once `youtube_player_flutter` is approved and inspected (suggested resolution source: `youtube_player_flutter ^11.0.0` package docs/source).
