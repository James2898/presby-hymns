# Context Bundle — Westminster Shorter Catechism

## Relevant Files
| File | Why It's Relevant |
|------|------------------|
| `pbi-docs/PBI-20261130-westminster-shorter-catechism.md` | Authoritative PBI spec, grill decisions Q1.1–Q2.5, ACs, and edge-case notes (`EN` casing, proof punctuation, apostrophes, `Q1` prefix search) |
| `lib/features/home/presentation/home_screen.dart` | Add `onBrowseCatechism` callback (lines 12–23), enable the WSC `CatalogCard` (lines 133–144), and keep `homeSearchProvider` hymns-only (lines 86–107) |
| `lib/features/home/presentation/widgets/catalog_card.dart` | Existing card widget (lines 4–197); omitting `count`/`countLabel` and `badgeText` hides the top meta row automatically |
| `lib/main.dart` | `HomeNavigationHost` (lines 45–110) routes Home actions via `MaterialPageRoute`; mirror `_openReadingsList`/`_openReadingDetail` for Catechism |
| `lib/data/database/app_database.dart` | Drift schema (`schemaVersion => 2` at line 70) and canonical `appDatabaseProvider` (lines 73–77); add `CatechismQuestions` table and bump `schemaVersion => 3` |
| `lib/data/database/app_database.g.dart` | Generated Drift bindings (`part 'app_database.g.dart'`); must be regenerated via `dart run build_runner build --delete-conflicting-outputs` |
| `lib/data/database/connection/connection_native.dart` | Defines `kAppDbVersion = 4` (line 10); must bump to `5` so native installs overwrite cached `assets/db/hymns.db` |
| `lib/data/database/connection/connection_web.dart` | Opens bundled SQLite with `enableMigrations: false` (line 27); requires exact Drift DDL and `PRAGMA user_version = 3` in `tool/build_content.dart` |
| `tool/build_content.dart` | Compiles `assets/db/hymns.db` and `build/content-report.md`; add catechism MD parse/validate pass, `catechism_questions` DDL + index, and `PRAGMA user_version = 3` |
| `lib/core/readings/responsive_reading_parser.dart` | Pure-Dart parser + strict validator pattern (`parse`, `validate`, issue objects, CRLF/BOM/whitespace normalization) to mirror in `lib/core/catechism/` |
| `lib/core/search/search_normalizer.dart` | Shared search normalizer (lines 1–60); strips curly `’` to space (`_punctuationRegex` line 3) but omits ASCII `'` and collapses hyphens (`line 16`) |
| `lib/core/theme/app_colors.dart` | Defines English Nordic Chapel palette (`canvasEn`, `primary`, `primaryDark`, `primaryTint`, `surface`, `surfaceSubtle`, `border`, `borderStrong`, `textPrimary`, `textMuted`) |
| `lib/features/readings/data/readings_repository.dart` | Repository query pattern (`getReadings`, `getReadingById`, `getAdjacentReadings`) using Drift `AppDatabase` |
| `lib/features/readings/models/reading_models.dart` | Record typedef pattern (`AdjacentReadings`) to mirror for `AdjacentQuestions` |
| `lib/features/readings/providers/readings_providers.dart` | Riverpod 3.x `Notifier` / `FutureProvider` / `FutureProvider.family` patterns, search filtering, and async `SharedPreferences` font-size loading with `_userModified` guard |
| `lib/features/readings/presentation/readings_list_screen.dart` | List screen UX pattern (AppBar, search box with clear button, empty/error states, `ListView.builder` cards) — switch palette to `canvasEn`/`primary` and add clear button in empty search state |
| `lib/features/readings/presentation/reading_detail_screen.dart` | Detail screen UX pattern (`WakelockPlus`, `_scrollController.jumpTo(0.0)` on Prev/Next, `A-`/`A+` bar, boundary-disabled buttons, missing-ID fallback) |
| `lib/features/reader/widgets/cue_bar.dart` | Collapsible card/drawer pattern (`_isExpanded = false`, `InkWell` header with `Icons.expand_less`/`Icons.expand_more`) |
| `lib/features/reader/widgets/song_controls_toolbar.dart` | Inline collapsible card header + `Divider` + expanded body pattern (lines 51, 128–170) |
| `test/features/screens_test.dart` | HomeScreen test (lines 137–238) currently asserts disabled WSC card and `'Coming soon'` badge; must be updated for enabled card + `onBrowseCatechism` |
| `test/widget_test.dart` | App smoke test (line 40) asserts `find.text('Coming soon'), findsOneWidget`; must be updated |
| `test/data/database_integrity_test.dart` | Asserts `PRAGMA user_version` and `meta.schema_version` equal `2` (lines 105–119); update to `3` and add Q1–Q107 integrity checks |
| `test/features/readings_screens_test.dart` | Reference widget test suite using `AppDatabase(NativeDatabase.memory())` and `SharedPreferences.setMockInitialValues({})` |
| `test/features/offline_branding_cue_test.dart` | Asserts `build/content-report.md` contains `Validation Status:** **PASS**` and `Total Unique Hymns:** 173` (lines 138–139); keep these report lines intact |
| `test/core/responsive_reading_parser_test.dart` | Reference parser test suite (full raw file validation + edge cases + synthetic failure validation) |
| `test/core/search_normalizer_test.dart` | Existing `SearchNormalizer` unit tests (lines 1–21) |

## Reuse Candidates
- `lib/features/home/presentation/widgets/catalog_card.dart` — Reuse directly on `HomeScreen` for `"Westminster Shorter Catechism"` with `enabled: true` (default), `primaryColor: AppColors.primary`, `topBarColor: AppColors.primary`, `buttonLabel: 'Browse Catechism'`, omitting `count`, `countLabel`, and `badgeText`.
- `lib/core/theme/app_colors.dart` — Reuse `AppColors.canvasEn`, `AppColors.primary`, `AppColors.primaryTint`, `AppColors.surface`, `AppColors.surfaceSubtle`, `AppColors.border`, `AppColors.borderStrong`, `AppColors.textPrimary`, and `AppColors.textMuted` (do not add ad-hoc hex colors).
- `lib/data/database/app_database.dart` (`appDatabaseProvider`, line 73) — Reuse canonical `appDatabaseProvider` across all new Catechism repositories/providers and test overrides.
- `lib/features/readings/data/readings_repository.dart`, `lib/features/readings/models/reading_models.dart`, `lib/features/readings/providers/readings_providers.dart` — Mirror directly for `lib/features/catechism/` (`CatechismRepository`, `AdjacentQuestions`, `catechismListProvider`, `catechismSearchQueryProvider`, `filteredCatechismQuestionsProvider`, `catechismDetailProvider`, `adjacentCatechismQuestionsProvider`, `CatechismFontSizeNotifier` with key `'catechism_font_size'`, bounds `12.0`–`28.0`, default `19.0`).
- `lib/features/readings/presentation/readings_list_screen.dart` & `lib/features/readings/presentation/reading_detail_screen.dart` — Mirror screen structure, AppBar navigation, `WakelockPlus` lifecycle, scroll reset, `A-`/`A+` bar, Prev/Next boundary disabling, and missing-ID fallback (switching from `canvasTl`/`accent` to `canvasEn`/`primary`).
- `lib/features/reader/widgets/song_controls_toolbar.dart` (lines 118–170) & `lib/features/reader/widgets/cue_bar.dart` (lines 190–248) — Reuse the lightweight `_isExpanded = false` `InkWell` + `Icons.expand_more`/`expand_less` + `Divider` pattern (or Flutter's built-in `ExpansionTile` / `AnimatedCrossFade`) for the collapsible `"Scripture Proofs"` section, resetting `_isExpanded = false` when `_navigateToQuestion` switches questions.
- `lib/core/search/search_normalizer.dart` — Reuse `SearchNormalizer.removeDiacritics` / normalization ideas, noting apostrophe handling gap below (`’` stripped to space while `'` is preserved).
- Installed dependencies already in `pubspec.yaml` (`drift`, `sqlite3`, `flutter_riverpod`, `shared_preferences`, `wakelock_plus`) — no new dependencies needed.

## Patterns to Follow
- **Drift + Prebuilt SQLite Sync:** See `lib/data/database/app_database.dart`, `lib/data/database/connection/connection_native.dart`, `lib/data/database/connection/connection_web.dart`, and `tool/build_content.dart` — Drift `schemaVersion`, `PRAGMA user_version`, and `meta.schema_version` must match (`3`), `tool/build_content.dart` must emit identical SQL DDL (`CREATE TABLE catechism_questions ...`, `UNIQUE (language, number)`, `idx_catechism_lang_num`), and `kAppDbVersion` in `connection_native.dart` must increment (`4 -> 5`).
- **Uppercase Language Codes:** See `lib/data/database/app_database.dart` (`HymnTexts`, `ResponsiveReadings`), `tool/build_content.dart:421,448`, and `readings_repository.dart:11,43` — store and query `'EN'` (uppercase) in `catechism_questions.language` with `CHECK (language IN ('EN', 'TL'))` for future Tagalog parity.
- **Strict Build-Time Parser + Validator:** See `lib/core/readings/responsive_reading_parser.dart` & `tool/build_content.dart:333–390` — keep parser/validator pure Dart in `lib/core/catechism/` so both `tool/build_content.dart` and `test/core/catechism_parser_test.dart` import it; fail `tool/build_content.dart` with exit code `1` on any missing/non-contiguous question (`1..107`), duplicate, or empty `question`/`answer`/`scriptureProofs`.
- **Home Navigation Wiring:** See `lib/main.dart:76–108` & `lib/features/home/presentation/home_screen.dart:12–23,122–131` — pass callback (`onBrowseCatechism`) from `HomeNavigationHost` into `HomeScreen`, pushing `CatechismListScreen` and `CatechismDetailScreen` via `MaterialPageRoute`.
- **Riverpod 3.x Modern Providers:** See `lib/features/readings/providers/readings_providers.dart` — use `Notifier` / `NotifierProvider` / `FutureProvider` / `FutureProvider.family` (no `legacy.dart`), keep `_userModified` guard on async `SharedPreferences` hydration, and clear search state on screen entry via `addPostFrameCallback` (`readings_list_screen.dart:24–29`).
- **Headless Isolated Widget Tests:** See `test/features/readings_screens_test.dart` — use `AppDatabase(NativeDatabase.memory())`, override `appDatabaseProvider.overrideWithValue(db)`, and initialize `SharedPreferences.setMockInitialValues({})`.
- **CI Build Order:** See `.github/workflows/release.yml:39–43` — run `dart run tool/build_content.dart` before `flutter test` so `assets/db/hymns.db` and `build/content-report.md` stay current.

## Anti-Patterns Flagged
- `lib/features/index/providers/index_provider.dart:18` and `lib/features/reader/providers/reader_providers.dart:11` (`final databaseProvider = appDatabaseProvider;`) — violates `MEMORY.md` `BUG-001` / `BUG-002` (provider aliasing risk in `ProviderScope` overrides); consume `appDatabaseProvider` directly as in `readings_providers.dart:15`.
- `lib/features/index/providers/index_provider.dart:3,20-22` and `lib/features/reader/providers/reader_providers.dart:3,64` — imports `package:flutter_riverpod/legacy.dart` for `StateProvider` / `StateNotifier`; do not replicate in new `catechism_providers.dart` (use Riverpod 3.x `Notifier` / `NotifierProvider`).
- `lib/features/readings/providers/readings_providers.dart:12` (`kReadingFontSizePrefKey = 'settings.fontSize'`) — shares the exact `SharedPreferences` key with Hymn Reader (`reader_providers.dart:77,130`). For Catechism, use the dedicated key `'catechism_font_size'` per PBI Q2.4; do not reuse `'settings.fontSize'`.
- `lib/features/index/index_screen.dart:142` (`_searchController.text.isNotEmpty`) — reads controller text directly instead of watching the Riverpod search query state; prefer `readings_list_screen.dart:52,113` (`query.isNotEmpty`) so clear buttons stay reactive across programmatic clears.
- `lib/core/search/search_normalizer.dart:3` (`_punctuationRegex` includes curly `’` -> space, but omits straight `'`) — calling `SearchNormalizer.normalize("Man's")` yields `"man's"` while `SearchNormalizer.normalize("Man’s")` yields `"man s"`, causing apostrophe searches to miss curly-apostrophe text unless apostrophes (`’`, `‘`, `'`) are normalized identically.

## MEMORY.md Notes
- **GUARD-001 (Git Push Authorization):** Do NOT push to remote without explicit user permission; stage and commit locally only until user verifies and confirms.
- **GUARD-003 (PR Base Branch):** Default feature PR target is `develop` (`gh pr create --base develop`); promote `develop` -> `main` via PR for releases.
- **GUARD-004 (PR Assignment):** Always assign PRs to `@me` upon creation (`gh pr create --assignee "@me"`).
- **GUARD-005 (Targeted PR Scope Isolation):** Work on a dedicated feature branch before modifying tracked files; stage strictly the task's files; never run `git checkout -- <file>`, `git restore`, or `git clean` on files not modified in the current session.
- **GUARD-006 (Physical Android Verification Before Release Tagging):** Do not tag (`v*`) or publish a release without explicit user sign-off after physical Android device verification.
- **GUARD-007 (Dart MCP Diagnostics):** Initialize project root via `roots(command: "add", uris: ["file://..."])` or connect to active DTD before invoking `dart-mcp-server` diagnostic tools.
- **GUARD-008 (Visual Previews for Design/Palette Changes):** Render a PNG mockup before proposing new palette/style choices (note: PBI Q2.4 already locks existing `AppColors.canvasEn` + `AppColors.primary`).
- **BUG-001 (Riverpod 3.x State Management):** `StateNotifier`/`StateProvider` live in `package:flutter_riverpod/legacy.dart`; prefer `Notifier`/`AsyncNotifier` and never override duplicate provider aliases in `ProviderScope`.
- **BUG-002 (Database Provider Architecture):** Never instantiate `AppDatabase` directly in feature code; always consume canonical `appDatabaseProvider` from `lib/data/database/app_database.dart`.
- **BUG-003 (SQLite Asset Test Isolation):** Always override `appDatabaseProvider` with `AppDatabase(NativeDatabase.memory())` in unit/widget tests instead of loading `assets/db/hymns.db` via `rootBundle`.
- **BUG-004 (SQLite Asset Cache & Schema Synchronization):** Whenever `tool/build_content.dart` updates `assets/db/hymns.db`, increment `kAppDbVersion` in `lib/data/database/connection/connection_native.dart` (`4 -> 5`) in the same commit; whenever Drift tables/schema change, update `tool/build_content.dart` to emit exact Drift DDL and matching `PRAGMA user_version = 3` (required because `connection_web.dart` sets `enableMigrations: false`).
- **BUG-007 (Cold-Start Asset Optimization):** Preserve `SharedPreferences` version check (`kDbVersionPrefKey` vs `kAppDbVersion`) in `connection_native.dart` before calling `rootBundle.load()`.
- **BUG-009 (Android Release ProGuard / SharedPreferences):** Keep `shared_preferences_android: ">=2.4.28 <2.5.0"` and existing ProGuard rules untouched when adding `catechism_font_size`.
- **BUG-010 (CLI Execution Inside `flutter test`):** Never use `Platform.resolvedExecutable` inside `flutter test` to run Dart CLI scripts; run `dart run tool/build_content.dart` before `flutter test` or spawn `'dart'` explicitly.
