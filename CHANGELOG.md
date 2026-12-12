# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.5.0] — 2026-12-13

### Added
- **Cascadable YouTube Hymnal Player & Remote Link Catalog (`TASK-20261211-nwf`)**:
  - Added `site/hymn-youtube.json` containing **171/173** verified playable hymn-to-YouTube video ID mappings (`#145` -> `Xjev9he3rt4`; `#123` and `#146` omitted) hosted via GitHub Pages at `/presby-hymns/hymn-youtube.json` while leaving `assets/db/hymns.db`, Drift schemas, `kAppDbVersion`, and `tool/build_content.dart` unchanged.
  - Added the self-contained Disposable Island module under `lib/features/reader/youtube/` (`hymn_youtube_catalog.dart`, `youtube_player_adapter.dart`, `youtube_providers.dart`, `hymn_youtube_player_island.dart`) implementing defensive JSON parsing, `--dart-define=YOUTUBE_LINKS_URL` configuration (with `.env.example` documentation), `SharedPreferences` caching with 6-hour TTL Stale-While-Revalidate + conditional `If-None-Match` (`304`/`200`), 8-second request timeout, 60-second passive failure cooldown, and `youtube_player_flutter: ^11.0.0` 16:9 playback (`privacyEnhancedMode: false` standard `youtube.com` embed, `showFullscreenButton: false`, `autoPlayWhenVisible: false`, `autoFullScreen: false`).
  - Added collapsed `"Play YouTube"` + `"Uses mobile data"` idle controls below `SongControlsToolbar` in `ReaderScreen` (`lib/features/reader/reader_screen.dart`), manual `"Hide video"` / `"Playing • Show video"` / `"Paused • Show video"` audio-retaining surface toggle, `"Stop"` teardown, `EN <-> TL` same-hymn playback preservation (disposing cleanly on missing counterpart, Prev/Next navigation, or screen exit), 15-second initialization timeout, and inline error card with force-refresh `"Retry"`, `"Report broken link"`, and `"Stop"`.
  - Added `youtube_player_android` R8 ProGuard keep rules in `android/app/proguard-rules.pro`, aligned Android toolchain versions (`AGP 9.3.1`, `Kotlin 2.4.20`, `Gradle 9.5.0`), and added schema-invariant catalog and widget test suites in `test/features/youtube_catalog_test.dart` and `test/features/youtube_player_island_test.dart`.
  - Affected files: `site/hymn-youtube.json`, `lib/features/reader/youtube/`, `lib/features/reader/reader_screen.dart`, `pubspec.yaml`, `pubspec.lock`, `macos/Flutter/GeneratedPluginRegistrant.swift`, `.env.example`, `android/settings.gradle.kts`, `android/gradle/wrapper/gradle-wrapper.properties`, `android/app/proguard-rules.pro`, `test/features/youtube_catalog_test.dart`, `test/features/youtube_player_island_test.dart`
- **Westminster Confession of Faith (1647) Content Pipeline, Searchable List & Detail Reader (`TASK-20261210-364`)**:
  - Extracted the full 33-chapter, 172-section 1647 Westminster Confession of Faith into `raw_content/Westminster Confession of Faith.md` with external hyperlinks stripped, HTML/markup defects repaired (Chapter I deduplicated, Chapter XIX ordered `VI.`/`VII.`, Chapter II §II proofs `a`–`m`, missing superscripts restored, and 4 apparent Scripture citation fixes queued for owner verification), and Chapter I §II's 66-book Canon formatted into `Of the Old Testament` and `Of the New Testament` sub-blocks.
  - Added `ConfessionParser` (`lib/core/confession/confession_parser.dart`), normalized `ConfessionChapters` / `ConfessionSections` tables (`language = 'EN'`) in `AppDatabase` (`schemaVersion` `3` → `4` with `onUpgrade` migration and regenerated `app_database.g.dart`), strict build-time validation and seeding in `tool/build_content.dart` (`PRAGMA user_version = 4`, `meta.schema_version = '4'`, and WCF counts in `build/content-report.md`), and `kAppDbVersion` `5` → `6` in `lib/data/database/connection/connection_native.dart`.
  - Added `lib/features/confession/` (`ConfessionRepository`, Riverpod 3.x providers via `appDatabaseProvider`, `ConfessionSearchHelper` supporting Arabic/Roman chapter numbers + apostrophe-safe title/body search, English-only `ConfessionListScreen` with plain `32px` Space Grotesk chapter numerals, and `ConfessionDetailScreen` with `ReadingDetailScreen`-style single-language AppBar, `TEXT SIZE` `12.0`–`28.0` persisted under `confession_font_size`, inline superscripts, Option A Canon sub-blocks, per-section collapsible `Scripture Proofs`, boundary nav with scroll/proof collapse reset, `safeSetWakelock`, and not-found/error fallbacks).
  - Added `ReportSource.confession` / `ReportContext.confession(...)` in `lib/features/report/models/report_models.dart` (defaulting Report Sheet to English) and `'confession'` allowlist/label support in `report-api/api/report.ts`.
  - Added/updated parser, search, DB integrity (`OpenMode.readOnly`), report, and widget tests across `test/` and `report-api/tests/report.test.ts`.
  - Affected files: `raw_content/Westminster Confession of Faith.md`, `lib/core/confession/confession_parser.dart`, `lib/data/database/app_database.dart`, `lib/data/database/app_database.g.dart`, `lib/data/database/connection/connection_native.dart`, `tool/build_content.dart`, `assets/db/hymns.db`, `lib/features/confession/`, `lib/features/report/models/report_models.dart`, `report-api/api/report.ts`, `report-api/tests/report.test.ts`, `test/core/confession_parser_test.dart`, `test/features/confession_screens_test.dart`, `test/data/database_integrity_test.dart`, `test/features/report_service_test.dart`, `test/features/report_sheet_and_entrypoints_test.dart`
- **Modular Landing Page Showcases & Branded Favicon (`TASK-20261204-ta9`)**:
  - Added dedicated non-tabbed showcase sections in `site/index.html` for **Tagalog Responsive Readings (`#readings`)** (`57` readings, `571` lines, verbatim Reading #1 *Ang Daan Ng Buhay* with leader/people/all formatting) and the **Westminster Shorter Catechism (`#catechism`)** (`107` EN & `107` TL Q&As with interactive `English | Tagalog` segmented pill, Q1 verbatim text, collapsible Scripture Proofs, and Tagalog review notice), plus an on-page `#sources-license` attribution section linking to `README.md#license--ministry-use`.
  - Copied verified 64×64 Nordic Chapel branded icon (`web/favicon.png`) to `site/favicon.png` and added `<title>`, `<meta name="description">`, and `<link rel="icon" type="image/png" href="./favicon.png">`.
  - Affected files: `site/index.html`, `site/favicon.png`
- **Landing Page Growth & Maintenance Guide (`TASK-20261204-ta9`)**:
  - Created `docs/05-landing-page-guide.md` documenting the Draft Growth Checklist for upcoming unshipped modules/improvements, Repeatable Module Showcase Pattern (`GUARD-009`-compliant skeleton), Manual Stats Sync Checklist, and GitHub Pages subpath deployment safety notes.
  - Affected files: `docs/05-landing-page-guide.md`

### Changed
- **Fresh-User Default Hidden Chords (`TASK-20261211-nwf`)**:
  - Defaulted `ReaderPreferences.hideChords` to `true` when `settings.hideChords` is unset in `SharedPreferences` (`lib/features/reader/models/reader_models.dart`, `lib/features/reader/providers/reader_providers.dart`), preserving existing users' saved preferences.
  - Affected files: `lib/features/reader/models/reader_models.dart`, `lib/features/reader/providers/reader_providers.dart`, `test/features/screens_test.dart`, `test/features/youtube_player_island_test.dart`
- **`ReportIssueSheet` Optional Category & Description Pre-Fill (`TASK-20261211-nwf`)**:
  - Extended `showReportIssueSheet` and `ReportIssueSheet` in `lib/features/report/widgets/report_issue_sheet.dart` with optional `initialCategory` and `initialDescription` parameters so broken YouTube link reports pre-select `ReportCategory.bug`, default the bilingual UI to the active `ReaderScreen` language, and pre-fill hymn/video context without modifying `report-api/` or adding `url_launcher`.
  - Affected files: `lib/features/report/widgets/report_issue_sheet.dart`
- **4-Card Home Screen Layout & Custom Vector Catalog Icons (`TASK-20261210-364`)**:
  - Added dependency-free 24×24 `CustomPainter` catalog icons (`CatalogIcon` in `lib/features/home/presentation/widgets/catalog_icons.dart`) and optional `leadingIcon` / nullable `description` support on `CatalogCard` (`lib/features/home/presentation/widgets/catalog_card.dart`).
  - Added the 4th `Westminster Confession of Faith` (`Browse Confession`) card on `HomeScreen` (`lib/features/home/presentation/home_screen.dart`) wired via `HomeNavigationHost` (`lib/main.dart`) while keeping Home search Hymns-only, and wrapped the Home card + footer section in a scrollable `SingleChildScrollView` + `ConstrainedBox`/`IntrinsicHeight` layout so tall viewports pin the footer while compact phones (`360×640`) scroll cleanly without overflow.
  - Affected files: `lib/features/home/presentation/widgets/catalog_icons.dart`, `lib/features/home/presentation/widgets/catalog_card.dart`, `lib/features/home/presentation/home_screen.dart`, `lib/main.dart`, `test/features/screens_test.dart`, `test/features/report_sheet_and_entrypoints_test.dart`, `test/widget_test.dart`
- **Worship Companion Positioning, Hymn #1 Mockup & Inline SVG QR Code (`TASK-20261204-ta9`)**:
  - Refreshed `site/index.html` hero, quick stats strip, features, specifications, and FAQ copy to reflect shipped capabilities (`173` EN & `115` TL hymns with 100% ChordPro markup across all `288` texts, `57` Tagalog Responsive Readings, `107` EN & `107` TL Shorter Catechism Q&As, and optional anonymous in-app issue reporting with zero dangerous Android permissions).
  - Replaced the Hymn #1 preview mockup with verified `content/en/001.cho` (*Doxology*) and `content/tl/001.cho` (*Ang Ama ay Papurihan*) in Key `G` alongside a mathematically accurate `CAGED G-shape` (`3-2-0-0-0-3`, Capo `0`) inline SVG diagram and `GUARD-009` plain bold `32px` Space Grotesk numbering; updated the Interactive Workbench Demo Score to Hymn #6 (*Praise to the Lord, the Almighty*) in Key `F` (`F C Dm Bb C F`).
  - Replaced the external `api.qrserver.com` QR `<img>` with an ISO/IEC 18004 Version 5-M inline static `<svg>` QR code for `https://github.com/James2898/presby-hymns/releases/latest/download/presby-hymns.apk` alongside co-primary **Download APK** and **Open Web App** (`./app/`) CTAs and intact `.release-tag`/`.release-size`/`.apk-download-btn` release fetcher hooks.
  - Affected files: `site/index.html`

### Fixed
- **Stale Facts, Broken Anchors & Metadata Cleanup (`TASK-20261204-ta9`)**:
  - Removed stale `520`/`380` hymn counts, `"chords where available"`, `"TG ONLY"`, `"ENG | TGL"`, unnumbered canticles copy, invented `Meter`/`NICAEA` mockup metadata, hardcoded `Target SDK: Android 34`, duplicate `Material+Symbols+Outlined` stylesheet request, `14px–26px` font range (corrected to `12px–28px`), wrong package ID (`com.badzbordz.hymns` corrected to `com.badzbordz.presby_hymns`), broken `#download` header href (fixed to `#download-box`), fake `mailto:maintainer@presbyhymns.local` link (replaced with `./app/` and GitHub Issues feedback links), and stale `© 2025` copyright year (updated to `2026`).
  - Affected files: `site/index.html`

## [0.4.0] — 2026-12-04

### Added
- **Shared Wake-Lock Error Resilience Helper & Tests (`TASK-20261203-9g6`)**:
  - Added `safeSetWakelock(bool enable)` in `lib/core/utils/wakelock_helper.dart` to swallow both synchronous exceptions and rejected async futures when toggling screen wake lock on unsupported browsers or contexts (e.g., iOS Safari, non-HTTPS previews, headless tests).
  - Added unit and widget tests in `test/core/wakelock_helper_test.dart` covering normal toggling, synchronous throws, and rejected async futures across `safeSetWakelock`, `ReaderScreen`, and `ReadingDetailScreen`.
  - Affected files: `lib/core/utils/wakelock_helper.dart`, `test/core/wakelock_helper_test.dart`
- **Anonymous In-App Error Reporting & Private Email Relay (`TASK-20261202-y34`)**:
  - Added `lib/features/report/` (`report_models.dart`, `report_service.dart`, Riverpod 3.x `report_providers.dart`, `ReportIssueSheet`, and `ReportOverflowMenu`) implementing 100% anonymous, one-way issue reporting with context summary card, 6 `ChoiceChip` categories, trimmed `5–2000` character validation, `15s` request timeout, in-flight submission lock, post-dismissal floating `SnackBar`, failure preservation with in-sheet **Retry**, unconfigured-build (`REPORT_ENDPOINT` empty) disabled-**Submit** hint fallback, and **Copy Report** clipboard summary with inline confirmation.
  - Added standalone zero-dependency Vercel Node.js Fluid Compute serverless relay (`report-api/api/report.ts`, `package.json`, `vercel.json`, `.env.example`, `README.md`) supporting `POST`, `OPTIONS` CORS (`ALLOWED_ORIGINS` or `*`), `405` rejection on unsupported methods, optional constant-time `X-Report-Key` verification (`REPORT_CLIENT_KEY`), `16 KB` body limit (`413`), strict payload validation (`400`), silent honeypot (`website`) drop, per-instance burst rate limiting (`429`), CRLF/HTML sanitization, and Resend REST API email delivery with zero secret or upstream body leaks.
  - Added unit and widget tests in `test/features/report_service_test.dart`, `test/features/report_sheet_and_entrypoints_test.dart`, and `report-api/tests/report.test.ts` (`node:test`).
  - Affected files: `lib/features/report/`, `report-api/`, `test/features/report_service_test.dart`, `test/features/report_sheet_and_entrypoints_test.dart`
- **Westminster Shorter Catechism (English & Tagalog) Content Pipeline, Searchable List & Detail Reader (`TASK-20261130-v7u`)**:
  - Saved the verbatim 107-question English text to `raw_content/Westminster Shorter Catechism.md` and added the 107-question Tagalog translation (*Maikling Katesismo ng Westminster*, marked under review) to `raw_content/Tagalog Westminster Shorter Catechism.md`, parsed and strictly validated via `CatechismParser` (`lib/core/catechism/catechism_parser.dart`) and `tool/build_content.dart` (214 rows total: 107 `EN` + 107 `TL`, contiguous `1..107`, non-empty question/answer/scripture proofs).
  - Added the `CatechismQuestions` Drift table (`UNIQUE (language, number)`), bumped `AppDatabase.schemaVersion` from `2` to `3` with `onCreate` and `2 -> 3` `onUpgrade` migration, regenerated `lib/data/database/app_database.g.dart`, and rebuilt `assets/db/hymns.db` with `PRAGMA user_version = 3` and `meta.schema_version = '3'` while preserving all 173 hymns and 57 responsive readings (571 lines).
  - Added `lib/features/catechism/` (models, `CatechismRepository`, `CatechismSearchHelper`, Riverpod 3.x providers, `CatechismListScreen`, and `CatechismDetailScreen`) with English (`AppColors.canvasEn` + `AppColors.primary`) and Tagalog (`AppColors.canvasTl` + `AppColors.accent`) palettes, Hymnal-style `English | Tagalog` segmented AppBar toggle on the viewer, Tagalog translation under-review preface banners (`Paunawa sa Salin`), real-time trimmed case-insensitive search (`1`/`Q1`/`T1` prefixes, curly-apostrophe normalization, question & answer text), collapsed-by-default `"Scripture Proofs"` / `"Mga Patunay sa Kasulatan"` drawer (reset on Prev/Next), `A-`/`A+` text-size bounds (`12.0`–`28.0`, default `18.0`, step `2.0`, persisted under `'catechism_font_size'`), `WakelockPlus` lifecycle, Previous/Next navigation (with boundary buttons omitted on Q1/Q107 and scroll reset), and missing-question fallback.
  - Added unit, database integrity, and widget tests in `test/core/catechism_parser_test.dart`, `test/data/database_integrity_test.dart`, and `test/features/catechism_screens_test.dart`.
  - Affected files: `raw_content/Westminster Shorter Catechism.md`, `raw_content/Tagalog Westminster Shorter Catechism.md`, `lib/core/catechism/catechism_parser.dart`, `lib/data/database/app_database.dart`, `lib/data/database/app_database.g.dart`, `tool/build_content.dart`, `assets/db/hymns.db`, `lib/features/catechism/`, `test/core/catechism_parser_test.dart`, `test/data/database_integrity_test.dart`, `test/features/catechism_screens_test.dart`
- **Tagalog Responsive Readings Content Pipeline & Reader (`TASK-20261129-vy1`)**:
  - Added `ResponsiveReadingParser` (`lib/core/readings/responsive_reading_parser.dart`) and build-time ingestion in `tool/build_content.dart` to parse and strictly validate all 57 Tagalog responsive readings (571 lines) from `raw_content/Tagalog Responsive Readings.md`.
  - Added `ResponsiveReadings` and `ResponsiveReadingLines` Drift tables (`schemaVersion` `2`) and rebuilt `assets/db/hymns.db` (`PRAGMA user_version = 2`), preserving existing ChordPro hymn data and validation reports.
  - Added `ReadingsListScreen` (`"Tugunang Pagbasa"`) with real-time trimmed number and diacritic-normalized title filtering and `ReadingDetailScreen` featuring the Tagalog Sanctuary Gold palette, `WakelockPlus`, role-formatted lines (`leader`, `people`, `all`), `A-`/`A+` text-size bounds and persistence (`12.0`–`28.0`), sequential previous/next navigation with scroll reset, and missing-reading fallback.
  - Affected files: `raw_content/Tagalog Responsive Readings.md`, `lib/core/readings/responsive_reading_parser.dart`, `lib/data/database/app_database.dart`, `lib/data/database/app_database.g.dart`, `tool/build_content.dart`, `assets/db/hymns.db`, `lib/features/readings/`, `lib/main.dart`, `test/core/responsive_reading_parser_test.dart`, `test/features/readings_screens_test.dart`, `test/data/database_integrity_test.dart`

### Changed
- **Deployed Flutter Web Version & GitHub Pages Pipeline (`TASK-20261203-9g6`)**:
  - Updated `.github/workflows/deploy-pages.yml` to trigger on all pushes to `main` and `workflow_dispatch`, run `flutter pub get`, `dart run tool/build_content.dart`, `flutter analyze --no-fatal-infos`, and `flutter test`, build single-origin Flutter Web (`--release --base-href /presby-hymns/app/ --no-web-resources-cdn`) with `env:`-bound `REPORT_ENDPOINT` / `REPORT_CLIENT_KEY` secrets, and stage `site/` at `/` alongside `build/web/` at `/app/` and `.nojekyll`.
  - Enabled `viewport-fit=cover` and added a Nordic Chapel (`#F5F6F4` / `#2C3E50`, `prefers-reduced-motion`-aware) HTML/CSS `#app-loader` in `web/index.html` that removes itself on `flutter-first-frame`.
  - Updated `site/index.html` with **"Open Web App"** (`./app/`) CTAs in the hero and download sections, iOS Safari **Share → Add to Home Screen** hints, and `v0.4.0` static fallback version text while preserving `fetchLatestRelease()`.
  - Hardened `WakelockPlus` lifecycle calls in `lib/features/reader/reader_screen.dart` and `lib/features/readings/presentation/reading_detail_screen.dart`, and refactored `lib/features/catechism/presentation/catechism_detail_screen.dart` to reuse `safeSetWakelock`.
  - Affected files: `.github/workflows/deploy-pages.yml`, `web/index.html`, `site/index.html`, `lib/features/reader/reader_screen.dart`, `lib/features/readings/presentation/reading_detail_screen.dart`, `lib/features/catechism/presentation/catechism_detail_screen.dart`
- **Report Entry Points, Dependencies, Android Permissions, CI & Docs (`TASK-20261202-y34`)**:
  - Wired `ReportOverflowMenu` (`⋮` -> `Report a problem`) into `ReaderHeader` (replacing legacy `mailto:` / `url_launcher` handler and handling unnumbered hymns cleanly), `ReadingDetailScreen`, and `CatechismDetailScreen` (using `question.question` inside the `data:` branch), and added a subtle `"Report an Issue / Feedback"` action below the 3rd `CatalogCard` on `HomeScreen` (preserving no `AppBar` and 3 `CatalogCard`s).
  - Swapped `url_launcher` for `http: ^1.6.0` in `pubspec.yaml` / `pubspec.lock`, declared `android.permission.INTERNET` in `android/app/src/main/AndroidManifest.xml`, passed `--dart-define=REPORT_ENDPOINT` and `--dart-define=REPORT_CLIENT_KEY` into `.github/workflows/release.yml`, and updated `docs/01-project-overview.md` and `docs/02-technical-architecture.md` to document the Vercel + Resend relay.
  - Affected files: `lib/features/reader/widgets/reader_header.dart`, `lib/features/readings/presentation/reading_detail_screen.dart`, `lib/features/catechism/presentation/catechism_detail_screen.dart`, `lib/features/home/presentation/home_screen.dart`, `pubspec.yaml`, `pubspec.lock`, `macos/Flutter/GeneratedPluginRegistrant.swift`, `android/app/src/main/AndroidManifest.xml`, `.github/workflows/release.yml`, `docs/01-project-overview.md`, `docs/02-technical-architecture.md`
- **Home Screen WSC Card, Unified Card Number Display & Cache Version Sync (`TASK-20261130-v7u`)**:
  - Enabled the `"Westminster Shorter Catechism"` `CatalogCard` on `HomeScreen` with `AppColors.primary` styling (no `"Coming soon"` badge or item count), wired `onBrowseCatechism` through `HomeNavigationHost` in `lib/main.dart`, kept Home search hymns-only, and bumped `kAppDbVersion` from `4` to `5` in `lib/data/database/connection/connection_native.dart`.
  - Standardized list card number displays across Hymns (`lib/features/index/widgets/song_card.dart`) and Catechism (`lib/features/catechism/presentation/catechism_list_screen.dart`) to match Responsive Readings (plain bold number with no background box, border, or `NO.`/`Q` prefix).
  - Updated Home card and app smoke tests in `test/features/screens_test.dart` and `test/widget_test.dart`.
  - Affected files: `lib/features/home/presentation/home_screen.dart`, `lib/features/index/widgets/song_card.dart`, `lib/main.dart`, `lib/data/database/connection/connection_native.dart`, `test/features/screens_test.dart`, `test/widget_test.dart`
- **Home Screen Navigation Redesign & Cache Sync (`TASK-20261129-vy1`)**:
  - Consolidated separate English/Tagalog hymn cards into a single `"Hymns"` `CatalogCard` showing the unique hymn count (`173`) and opening the Hymn Index on `IndexTab.all`, added the `"Tugunang Pagbasa"` navigation card and disabled `"Westminster Shorter Catechism"` (`"Coming soon"`) placeholder card, and removed the AppBar `"Hymn Index"` icon button while keeping Home search hymns-only.
  - Extended `CatalogCard` with optional count, styled badge pill (`badgeBackgroundColor`/`badgeTextColor`), and disabled visual/semantic state; removed stale `520`/`380` defaults from `CatalogStats` and `HomeRepository`.
  - Bumped `kAppDbVersion` to `4` in `lib/data/database/connection/connection_native.dart` so existing installs refresh cached SQLite assets.
  - Affected files: `lib/features/home/domain/models/catalog_stats.dart`, `lib/features/home/data/home_repository.dart`, `lib/features/home/presentation/widgets/catalog_card.dart`, `lib/features/home/presentation/home_screen.dart`, `lib/data/database/connection/connection_native.dart`, `test/features/screens_test.dart`, `test/widget_test.dart`

## [0.3.0] — 2026-11-26

### Added
- **Complete 173-Hymn Musical Chord Catalog (`PR #11`)**:
  - Annotated all 173 English hymns (`content/en/001.cho`–`173.cho`) and all 115 Tagalog hymns (`content/tl/001.cho`–`115.cho`) with ChordPro chord progressions.
  - Validated 11,225 musical chord tokens across 288 hymn texts with 0 syntax or verse continuity anomalies.
- **Traditional Hymnal Concert Key Alignment (`PR #12`)**:
  - Aligned Hymns `#002` and `#011`–`#173` (EN & TL pairs) to their traditional hymnal keys (`G`, `Eb`, `Ab`, `F`, `Bb`, `D`, `C`, `Db`) with proper enharmonic spelling and 100% EN/TL key parity.

### Changed
- **Android App Display Label (`PR #12`)**:
  - Updated `android:label` in `android/app/src/main/AndroidManifest.xml` from `presby_hymns` to `Presbyterian Hymns`.
- **Database Asset & Cache Invalidation**:
  - Rebuilt `assets/db/hymns.db` with the full 288-text chord catalog and FTS5 index.
  - Bumped `kAppDbVersion` to `3` in `lib/data/database/app_database.dart` so existing installs automatically refresh their local database cache.
- **Build & Tooling (`PR #11`)**:
  - Bumped Android Gradle Plugin (AGP) to `9.1.1` in `android/settings.gradle.kts` for Flutter stable compatibility.

## [0.2.0] — 2026-10-19

### Added
- **Draft 1 App Branding & Adaptive Launcher Icons (`TASK-20261018-8d1`)**:
  - Implemented approved Draft 1 branding icon across Android adaptive launcher mipmap densities (`mdpi`, `hdpi`, `xhdpi`, `xxhdpi`, `xxxhdpi`) with pure white background (`#FFFFFF`), solid blue cross (`#004AAD`), radiant sunburst rays (`#FED65B`), and gold accent (`#D4AF37`).
  - Updated `HeroBanner` (`lib/features/home/presentation/widgets/hero_banner.dart`) to render high-resolution Draft 1 branding asset `assets/images/app_logo.png` with graceful church icon fallback.
  - Affected files: `android/app/src/main/res/`, `assets/images/app_logo.png`, `lib/features/home/presentation/widgets/hero_banner.dart`
- **100% Offline Typography Asset Bundling (`TASK-20261018-8d1`)**:
  - Physically bundled 11 TrueType Font files in `assets/fonts/` for Space Grotesk, Source Serif 4, and Inter across standard weights (regular, italic, medium, bold).
  - Declared local font families and assets in `pubspec.yaml`, ensuring 100% offline rendering with zero network/CDN dependencies.
  - Affected files: `assets/fonts/`, `pubspec.yaml`
- **Audio Cue Tone Generator & Direct Asset Playback (`TASK-20261018-8d1`)**:
  - Added standalone CLI synthesis tool `tool/render_cue_tones.dart` generating 12 equal-temperament chromatic OGG tones spanning C4–B4 with raised-cosine click-free amplitude envelope ramps.
  - Updated `CueBar` (`lib/features/reader/widgets/cue_bar.dart`) for resilient direct asset playback, removing synthetic delays and adding non-blocking SnackBar error feedback.
  - Affected files: `tool/render_cue_tones.dart`, `assets/audio/cue/`, `lib/features/reader/widgets/cue_bar.dart`
- **Strict Content Integrity Checker Tooling (`TASK-20261018-8d1`)**:
  - Implemented `tool/build_content.dart` validation pass verifying BUG-008 chord regex, contiguous verse numbering (1..N), bilingual EN/TL key matching, and BUG-005 raw ChordPro preservation before compiling `assets/db/hymns.db`.
  - Added automated Markdown reporting to `build/content-report.md`.
  - Corrected verse continuity anomalies in `content/en/038.cho`, `082.cho`, `121.cho`, and `169.cho`.
  - Affected files: `tool/build_content.dart`, `build/content-report.md`, `assets/db/hymns.db`, `content/en/`
- **Distribution Documentation Standardization (`TASK-20261018-8d1`)**:
  - Removed all references to Firebase App Distribution across project documentation, standardizing test APK distribution on GitHub Actions CI artifact (`presby-hymns-apk`) on PRs (GUARD-006) and GitHub Releases (`v*` tags).
  - Affected files: `docs/01-project-overview.md`, `docs/02-technical-architecture.md`, `docs/03-implementation-plan.md`
- **Musical Chord Token Regex Integrity Verification (`TASK-20261018-8c1`)**:
  - Enforced musical chord token validation in `test/data/database_integrity_test.dart` against `^[A-G](?:b|#)?(?:m|maj|min|dim|aug|sus|add)?[0-9]*(?:\/[A-G](?:b|#)?)?$` for all hymns with chord annotations.

### Changed
- **Database Asset Cache Invalidation (`TASK-20261018-8c1`)**:
  - Added `kAppDbVersion` and `SharedPreferences` version tracking to `AppDatabase` (`lib/data/database/app_database.dart`), automatically invalidating and reloading bundled assets whenever the content version advances without redundant asset reads.
- **Universal Key Transposition (`TASK-20261018-8c1`)**:
  - Decoupled key transposition controls (`-1`, `+1`, key picker, reset) in `SongControlsToolbar` from `hasChords == 1`, enabling tonic pitch cues and vocal transposition across all hymns (including lyrics-only Tagalog hymns).
  - Maintained strict chord gating (`hasChords == 1`) for Capo selection, CAGED voicings, and the Hide Chords toggle.
  - Updated toolbar header summary text to format `'Key $soundingKey • Text Size ...'` on lyrics-only hymns.
  - Added comprehensive widget test in `test/features/screens_test.dart` verifying Tagalog hymn key transposition.

## [0.1.0-m1] — 2026-10-17

### Added
- **Milestone 1 Core Screens (`TASK-20261017-8b2`)**:
  - **Home Screen**: Presbyterian Blue hero branding (`#002F6C`), 150ms debounced search with exact numeric matching and FTS5 full-text lookup, grouped English and Tagalog search results dropdown, and live catalog counts.
  - **Index Screen**: Comprehensive hymn index with "All Hymns", "English", and "Tagalog" filtering tabs; numeric and title alphabetical sorting; sticky A-Z jump rail on title sort; "EN ONLY" badges for untranslated hymns; and dedicated "Unnumbered Songs" section for liturgical items.
  - **Hymn Reader Screen**: Reader canvas with language-based background tinting (`#FBF9F5` for English, `#F5EFE6` for Tagalog); synchronized ChordPro chord-over-lyric layout; collapsible song controls toolbar with semitone transposition, Capo selector (0–7), CAGED voicings, font resizing (default 19px), and "Hide Chords" toggle; bottom slim pitch cue bar sounding tonic pitch; screen wake lock management via `wakelock_plus`; and empty state fallback view.
  - **Test Suite**: Widget and integration test suite covering Home, Index, and Reader screen criteria in `test/features/screens_test.dart`.
