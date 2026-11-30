<Spec — Westminster Shorter Catechism>
## Feature Summary
Add complete offline support for the English Westminster Shorter Catechism (`Q. 1.` through `Q. 107.`, each with question, answer, and parenthesized Scripture proof references) to the Presby Hymns application. The feature saves the verbatim 107-question source text to `raw_content/Westminster Shorter Catechism.md`, parses and strictly validates it at build time in `tool/build_content.dart` into `assets/db/hymns.db` (bumping Drift `AppDatabase.schemaVersion` from `2` to `3`, setting `PRAGMA user_version = 3` for Web compatibility, and incrementing `kAppDbVersion` from `4` to `5` for native cache refresh), enables the existing `"Westminster Shorter Catechism"` `CatalogCard` on `HomeScreen` with `AppColors.primary`, and introduces dedicated searchable Catechism List and Catechism Detail screens following the `ReadingsListScreen` / `ReadingDetailScreen` UX pattern and English Nordic Chapel palette (`AppColors.canvasEn` + `AppColors.primary`).

## Acceptance Criteria

### Content Asset, Parser & Build Pipeline
1. `raw_content/Westminster Shorter Catechism.md` exists and contains the complete, verbatim user-provided Westminster Shorter Catechism text covering `Q. 1.` through `Q. 107.`, with each entry's question (`Q.`), answer (`A.`), and parenthesized Scripture proof line.
2. A dedicated catechism parser parses `raw_content/Westminster Shorter Catechism.md` into `107` ordered entries, each containing `language = 'EN'` (uppercase to match existing DB convention), integer `number` (`1`–`107`), trimmed `question` text (without the `Q. <n>.` prefix), trimmed `answer` text (without the `A.` prefix), and trimmed `scriptureProofs` text (outer parentheses `(` and `)` stripped).
3. The parser skips preamble/title lines (`WESTMINSTER SHORTER CATECHISM`, `Text and Scripture Proofs`) cleanly and preserves all internal punctuation and text variations—including typographic curly apostrophes (`’`), straight double quotes, multi-line wrapping if present, and varied Scripture proof formatting (such as `,` separators, `with` joiners, `Ps. 92 title`, and chapter-only references)—without dropping or corrupting proof content.
4. `tool/build_content.dart` runs fail-fast validation on the parsed catechism data and exits non-zero with a clear error message if any of the following fail:
   - Missing source file or parsed entry count not equal to `107`.
   - Non-contiguous numbering (must start at `1`, increment by `1`, and end at `107` with no gaps, out-of-order entries, or duplicates).
   - Any entry with an empty `question`, empty `answer`, or missing/empty `scriptureProofs` line.
5. Running `dart run tool/build_content.dart` populates all `107` `'EN'` catechism entries into `assets/db/hymns.db` while keeping all existing hymn rows (`173` hymns) and responsive reading rows (`57` readings, `571` lines) intact.

### Database Schema, Versioning & Architecture
6. `AppDatabase` in `lib/data/database/app_database.dart` defines the catechism table (`<must match Drift-generated table/column DDL conventions in app_database.dart — see context.md "Patterns to Follow">`) with `language`, `number`, `question`, `answer`, and `scriptureProofs` fields plus a unique constraint on `(language, number)`, bumps `schemaVersion` from `2` to `3`, handles schema creation and `2` → `3` upgrade in `AppDatabase.migration` (supporting in-memory test DBs and native migrations), and regenerates `lib/data/database/app_database.g.dart`.
7. `tool/build_content.dart` emits exact Drift-compatible SQLite DDL for the catechism table matching `app_database.g.dart` and sets `PRAGMA user_version = 3` on `assets/db/hymns.db` (required because `connection_web.dart` opens the bundled database with `enableMigrations: false`, per MEMORY.md BUG-004).
8. `kAppDbVersion` in `lib/data/database/connection/connection_native.dart` is bumped from `4` to `5` in the same change so existing native installs overwrite stale cached SQLite files on startup (per MEMORY.md BUG-004 and BUG-007).
9. Feature data access consumes the canonical `appDatabaseProvider` (never instantiating `AppDatabase` directly, per MEMORY.md BUG-002), uses Riverpod 3.x-compatible provider declarations (per MEMORY.md BUG-001), and operates completely offline on both Android and Flutter Web.

### Home Screen Integration
10. On `HomeScreen`, the `"Westminster Shorter Catechism"` `CatalogCard` is enabled and interactive (`<must match CatalogCard enabled/callback parameters — see context.md "Patterns to Follow">`), styled with `AppColors.primary`, displays no `"Coming soon"` badge, and omits any item count.
11. Tapping the `"Westminster Shorter Catechism"` card or its `"Browse Catechism"` action invokes `onBrowseCatechism` wired through `HomeNavigationHost` in `lib/main.dart` and opens `CatechismListScreen`.
12. Existing `"Hymns"` and `"Tugunang Pagbasa"` cards and the `HomeScreen` AppBar remain visually and functionally unchanged.
13. Home screen search remains hymns-only: searching catechism phrases or question numbers (e.g., `"chief end"`, `"glorify God"`, `"Westminster"`, `"Q1"`) in Home search never returns catechism entries.

### Catechism List Screen
14. `CatechismListScreen` loads all `107` English (`'EN'`) questions ordered ascending by `number` (`1`–`107`), rendering each item's question number and question text using the English Nordic Chapel palette (`AppColors.canvasEn`, `AppColors.primary`, and `<must match AppColors surface/border/text tokens — see context.md "Patterns to Follow">`).
15. Typing in the search bar filters the displayed questions in real time using trimmed, case-insensitive matching across:
    - Question number (supporting numeric and prefixed inputs such as `1`, `Q1`, `q1`, `Q. 1`, `Q.1`, `1.`, with exact vs prefix/substring number semantics `<must match ReadingsListScreen convention — see context.md "Patterns to Follow">`),
    - Question text, and
    - Answer text (so a query matching words present only in an answer still surfaces that question in the list).
16. Search normalization maps typographic curly apostrophes (`’`) to ASCII apostrophes (`'`) on both query and searchable fields so ASCII input such as `Man's` or `God's` matches source text containing `Man’s` or `God’s`.
17. When the search query is empty or whitespace-only, all `107` questions are shown in ascending order (`1`–`107`).
18. When the search field is non-empty, a clear-search button is visible; tapping it clears the search field and restores all `107` questions.
19. When a non-empty trimmed search query produces zero matches, an empty-state message with a clear-search action button is displayed; tapping the clear action resets the query and restores all `107` questions.
20. Tapping any question row navigates to `CatechismDetailScreen` for that question.

### Catechism Detail Screen
21. `CatechismDetailScreen` renders using the English Nordic Chapel palette (`AppColors.canvasEn`, `AppColors.primary`, and `<must match AppColors surface/border/text tokens — see context.md "Patterns to Follow">`) and displays the question number, question text, and answer text at the persisted font size.
22. Below the Answer, `CatechismDetailScreen` displays a collapsible `"Scripture Proofs"` section that is collapsed by default on initial load and expands/collapses on tap to show/hide the question's Scripture proof references cleanly.
23. `CatechismDetailScreen` provides `A-` and `A+` text-size controls bounded strictly to `[12.0, 28.0]` (using `<must match ReadingDetailScreen default font size, step increment, and boundary button disable/clamp behavior — see context.md "Patterns to Follow">`) and persists changes under `SharedPreferences` key `'catechism_font_size'`, remaining completely independent of `'reading_font_size'`.
24. `CatechismDetailScreen` enables `WakelockPlus` on mount (`initState`) and disables `WakelockPlus` on `dispose` without throwing unhandled exceptions in widget test environments.
25. `CatechismDetailScreen` provides Previous / Next controls to navigate between adjacent questions (`1`–`107`), disabling Previous on Question `1` and disabling Next on Question `107`.
26. On Previous or Next navigation, the detail view updates to the adjacent question, resets scroll position to the top (`0.0`), and resets the `"Scripture Proofs"` section back to collapsed.
27. When opened with a missing or invalid question number (e.g., `0`, `108`, or a missing database row), `CatechismDetailScreen` renders a graceful fallback message and Back navigation control without throwing an unhandled error.
28. `CatechismDetailScreen` excludes all music/chord/pitch/transposition/tempo controls and excludes any hide-answer / study / quiz / bookmark toggle.

### Automated Tests & Integrity Verification
29. Unit tests validate the catechism parser on valid inputs (including typographic apostrophes and proof punctuation variations) and assert fail-fast rejection on malformed inputs (count != 107, gaps, duplicates, out-of-order numbers, or empty question/answer/proof fields).
30. `test/data/database_integrity_test.dart` asserts `assets/db/hymns.db` has `PRAGMA user_version = 3`, contains `107` contiguous `'EN'` catechism questions (`1`–`107`) with non-empty `question`, `answer`, and `scriptureProofs`, and preserves all `173` hymns and `57` responsive readings (`571` lines).
31. Widget tests (overriding `appDatabaseProvider` with `AppDatabase(NativeDatabase.memory())` per MEMORY.md BUG-003) verify: Home WSC card enabled with `AppColors.primary`, no `"Coming soon"` badge, no item count, and navigation to Catechism List; Home search excluding catechism items; Catechism List ordering, trimmed case-insensitive Q/A/number/`’` search, clear button, and empty state; Catechism Detail rendering, collapsed-by-default `"Scripture Proofs"` toggle + collapse reset on Prev/Next, `A-`/`A+` `[12.0, 28.0]` bounds & `'catechism_font_size'` independence from `'reading_font_size'`, Prev/Next boundary disabling & scroll reset, and missing-question fallback.

## Out of Scope
- Tagalog catechism translation or Tagalog catechism UI content (the `language` column prepares schema extensibility only).
- Full Scripture verse text lookup, Bible embedding, or external verse API integration.
- Hide-answer / memorization / study toggle, quiz mode, or bookmarking/favorites.
- Topic/section headings grouping questions (e.g., Man's Chief End, Ten Commandments, Lord's Prayer).
- Surfacing catechism questions inside the Home screen hymns search bar.
- Music, pitch, chord, transposition, or audio cue controls on Catechism screens.
- Behavioral or visual changes to existing Hymns or Responsive Readings screens.

## Fallback Behaviors
- **No remote HTTP APIs:** The entire feature runs offline against bundled SQLite (`assets/db/hymns.db`); no network endpoints are required.
- **Missing or invalid question ID on Detail screen:** Display a graceful fallback message and Back navigation control rather than throwing an error or rendering blank content.
- **Zero search matches on List screen:** Display an empty-state message paired with a clear-search button to restore all `107` questions.
- **Unpopulated / empty DB query on List screen:** If `0` rows exist in the DB table (e.g., empty in-memory test DB), render a graceful empty state rather than crashing.
- **Navigation and font-size bounds:** Previous is disabled on Q1; Next is disabled on Q107; `A-` / `A+` cannot go below `12.0` or above `28.0`.
- **Platform plugin / preferences unavailability:** Uninitialized `SharedPreferences` falls back to default font size cleanly; `WakelockPlus` calls do not crash in headless test environments.

## Resolved Ambiguities
- **Language code casing (`'EN'` vs `'en'`):** Resolved to uppercase `'EN'` in DB storage and queries to match existing `HymnTexts`/`ResponsiveReadings` conventions (per PM handoff decision & PBI).
- **Scripture proof punctuation variations:** Resolved by storing cleaned parenthesized proof strings verbatim (outer `(` `)` stripped) rather than brittle verse-level regex splitting, preserving `,` separators, `with` joiners, `Ps. 92 title`, and chapter-only refs intact (per PBI Ambiguities).
- **Proof-text expansion state across Prev/Next:** Resolved to reset `"Scripture Proofs"` back to collapsed whenever navigating via Previous or Next (per PM handoff decision).
- **Search query normalization (`Q1`, `Q. 1`, `1`, `’`):** Resolved to normalize leading `Q`/`Q.` prefixes for number matching and normalize typographic apostrophes (`’` → `'`) across query and searchable fields (per PM handoff decision & PBI).
- **Web SQLite migration requirement:** Resolved via `MEMORY.md` BUG-004—`tool/build_content.dart` must emit exact Drift DDL and `PRAGMA user_version = 3` alongside bumping `kAppDbVersion` (`4` → `5`) because `connection_web.dart` disables Drift runtime migrations.

## Open Questions (Pending Reconciliation)
- **Pending Reconciliation** — `raw_content/Westminster Shorter Catechism.md` is not yet present in `raw_content/`; confirm parent session supplies the full 107-question verbatim text to `@fullstack-developer` (or saves it before implementation). *(Suggested resolution source: parent orchestrator session / `raw_content/`)*
- **Pending Reconciliation** — Confirm exact Drift table/column naming (`CatechismQuestions`, `catechism_questions`, `scripture_proofs`), primary key convention, and `AppDatabase.migration` (`onCreate`/`onUpgrade`) pattern. *(Suggested resolution source: `lib/data/database/app_database.dart`, `tool/build_content.dart`, `context.md`)*
- **Pending Reconciliation** — Confirm exact `CatalogCard` parameter names (`enabled`, `badgeText`, `itemCount`/`subtitle`, `primaryColor`, `topBarColor`, `onTap`) and `HomeNavigationHost` route wiring pattern. *(Suggested resolution source: `lib/features/home/presentation/home_screen.dart`, `lib/main.dart`, `context.md`)*
- **Pending Reconciliation** — Confirm `ReadingsListScreen` / `ReadingDetailScreen` conventions: default initial font size, `A-`/`A+` step increment, boundary button disable vs clamp behavior, exact number-search semantics (exact vs substring/prefix), AppBar/search/empty/fallback copy style, and `WakelockPlus`/`SharedPreferences` provider pattern. *(Suggested resolution source: `lib/features/readings/presentation/readings_list_screen.dart`, `reading_detail_screen.dart`, `readings_providers.dart`, `context.md`)*
- **Pending Reconciliation** — Confirm exact `AppColors` secondary token names (`primaryTint`, `surface`, `border`, `textPrimary`, `textMuted`) and whether `SearchNormalizer` should house apostrophe normalization (`’` → `'`) globally or in a catechism helper. *(Suggested resolution source: `lib/core/theme/app_colors.dart`, `lib/core/search/search_normalizer.dart`, `context.md`)*
- **Pending Reconciliation** — Confirm existing Home WSC badge test assertions (`test/features/screens_test.dart`, `test/widget_test.dart`) and whether `tool/build_content.dart` updates `build/content-report.md` (per `MEMORY.md` BUG-010). *(Suggested resolution source: `test/features/screens_test.dart`, `test/widget_test.dart`, `tool/build_content.dart`, `context.md`)*
</Spec — Westminster Shorter Catechism>
