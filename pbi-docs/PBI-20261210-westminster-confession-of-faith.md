# PBI-20261210 — Westminster Confession of Faith

- **Saved:** 2026-12-10
- **Source:** User request + `/design-grill` rounds-mode decisions + user-provided source HTML (`thewestminsterstandard.org/the-westminster-confession/`, 1646–1647 edition; no ticket ID — date fallback)

---

## PBI (verbatim)

> fetch latest of the develop what i want now is for you to design grill i want to add the westminister confession, attached is an html of the page where it contains all, it will follow the same
> format of the catheticism

### User follow-up clarifications (verbatim)

> 2. expand on this will verify manually
>
> 4. let's remove the oneliner text that explain this regarding the page, on the home screen catalog card, will it make it, goal is to not make the screen vertically scrollable
>
> yes to others

> 2. could we move them at the detailed screenm, example on the hymn page, it will have the description before the list, as that page is vertical scrolalble
> 3. provide a sample html design mockup no i just want to visualize
>
> 5. did we do this also on the others if yes do it also
>
> others are yes

> 2. option a

### Settled Grill Decisions (2026-12-10)

| # | Decision | Answer | Source | Spec section |
|---|---|---|---|---|
| Q1.1 | Language scope | English-only UI for now (no language toggle), with a `language` (`'EN'`) column in the DB schema so Tagalog can be added later without a migration | recommendation accepted | Scope / Data model |
| Q1.2 / Q2.1 | Source edition & HTML defect cleanup | Keep the **1647** WCF text from the attached HTML; automatically fix all structural/HTML bugs (deduplicate Ch. I, reorder Ch. XIX `VI`→`VII`, realign Ch. II §II proof letters `a–m`, restore missing `<sup>` tags in Ch. V §I, VI §VI, XIII §II–III, XXI §VI, XXVIII §II, normalize superscript spacing); fix the 4 apparent citation typos (`Ezra 10:5`, remove duplicate `, 19` in Ch. XXVII §IV, `1 Cor 10:16`, `Mark 14:23`) and flag them in the PR for manual verification | recommendation accepted | Data model / AC |
| Q1.3 | Chapter detail layout & Scripture Proofs | One card per section (`SECTION I`, `SECTION II`, …) with inline superscript letters and a **per-section collapsible `Scripture Proofs` toggle** (collapsed by default), matching Catechism's reading flow (`wakelock`, `TEXT SIZE` A-/A+, prev/next chapter nav) | recommendation accepted | Scope / AC |
| Q1.4 / Q3.1 | Home screen layout & card descriptions | Keep **4 uniform full-width `CatalogCard`s** on `HomeScreen` with descriptions removed (adjusting `compact < 730`, landscape fallback `< 600`) so portrait phones stay non-scrollable; move each catalog's one-line description to the **top of its scrollable list screen** (`IndexScreen`, `ReadingsListScreen`, `CatechismListScreen`, `ConfessionListScreen`) | user + recommendation accepted | Scope / AC / NFR |
| Q1.5 | Chapter & section numbering | Arabic numerals (`1`–`33`) on list cards (`Space Grotesk` `32px` in `44×48` `FittedBox`) and chapter headers (`Chapter 1`), Roman numerals (`I`–`X`) for sections inside each chapter | recommendation accepted · rule `AGENTS.md` | AC |
| Q1.6 | Issue reporting | Add `ReportSource.confession` (`'confession'`) to both Flutter (`ReportOverflowMenu` / `report_models.dart`) and `report-api/api/report.ts` | recommendation accepted · code `report-api/api/report.ts:49` | Integration |
| Q2.3 / Q3.2 | Ch. I §II 66-book Canon formatting | **Option A:** Render as two clean labeled sub-blocks (`Of the Old Testament` / `Of the New Testament`) between the opening and closing sentences inside the Section II card | user | AC |
| Q2.4 | Confession list search | In-screen search matching chapter number (Arabic `1`–`33` and Roman `I`–`XXXIII`, e.g. `1`, `Ch 1`, `IV`), chapter title, and section body text (Home search remains Hymns-only) | recommendation accepted · code `lib/features/catechism/utils/catechism_search_helper.dart:29-43` | AC |
| Q2.5 | Raw content format & DB pipeline | Convert attached HTML once into clean Markdown at `raw_content/Westminster Confession of Faith.md`, parse & seed in `tool/build_content.dart`, and bump `AppDatabase.schemaVersion` (`3` → `4`) + `kAppDbVersion` (`5` → `6`) together | recommendation accepted · rule `AGENTS.md` | Data model |

*(Full 33-chapter HTML source from `thewestminsterstandard.org/the-westminster-confession/` was provided in session and will be converted to `raw_content/Westminster Confession of Faith.md`.)*

---

## Analysis

### Acceptance Criteria

**Home screen & catalog descriptions**
- [ ] `HomeScreen` renders 4 uniform full-width `CatalogCard`s: `Hymns`, `Tugunang Pagbasa`, `Westminster Shorter Catechism`, and `Westminster Confession of Faith` (`AppColors.primary`, `Browse Confession` button, no count metadata row).
- [ ] The one-line description text is removed from all 4 `CatalogCard`s on `HomeScreen`, and layout thresholds are tuned (`compact < 730`, landscape/short-viewport scroll fallback `< 600`) so standard portrait phones (e.g. 375×667, 390×844) display all 4 cards + footer with zero vertical scrolling.
- [ ] Tapping the `Westminster Confession of Faith` card or its button opens `ConfessionListScreen`.
- [ ] Each catalog's one-line description is rendered as the top intro item inside its scrollable list (`IndexScreen`, `ReadingsListScreen`, `CatechismListScreen`, and `ConfessionListScreen`) so it scrolls away cleanly while browsing without shrinking sticky search controls.
- [ ] Home search remains hymns-only; Confession chapters never appear in Home search results. (derived)

**Content pipeline & database**
- [ ] `raw_content/Westminster Confession of Faith.md` stores all 33 chapters (1647 edition) in clean Markdown with all HTML/markup defects repaired: Chapter I deduplicated; Chapter XIX ordered `VI.` then `VII.`; Chapter II §II proofs realigned `a`–`m`; missing `<sup>` markers restored in Ch. V §I, Ch. VI §VI, Ch. XIII §II–III, Ch. XXI §VI, and Ch. XXVIII §II; missing spaces after superscripts normalized; and the 4 citation typos (`Ezra 10:5`, stray `, 19` in Ch. XXVII §IV, `1 Cor 10:16`, `Mark 14:23`) fixed and flagged in the PR description for manual verification.
- [ ] A dedicated parser (`lib/core/confession/confession_parser.dart`) parses all 33 chapters and all their sections, extracting chapter number (`1`–`33`), chapter title, section number (`1`–`N`), section body (preserving inline footnote markers and Ch. I §II Canon blocks), and per-section scripture proofs, with `language = 'EN'`. (derived)
- [ ] `tool/build_content.dart` runs strict fail-fast validation (contiguous chapter numbering `1..33`, contiguous section numbering `1..N` per chapter, non-empty titles/bodies/proofs) and seeds the new Drift table(s) in `assets/db/hymns.db`.
- [ ] `AppDatabase` bumps `schemaVersion` from `3` to `4` (with `onUpgrade` migration and regenerated `app_database.g.dart`), `tool/build_content.dart` updates `PRAGMA user_version = 4` and DDL to match Drift, and `connection_native.dart` bumps `kAppDbVersion` from `5` to `6`.
- [ ] Existing hymns, responsive readings, and shorter catechism data remain intact and pass `test/data/database_integrity_test.dart` alongside new Confession integrity assertions. (derived)

**Confession list screen**
- [ ] Displays all 33 chapters ordered ascending (`1`–`33`) using the `AGENTS.md` list card number convention: plain bold `Space Grotesk` `32px` (`w700`) Arabic numeral inside `SizedBox(width: 44, height: 48)` with `FittedBox(fit: BoxFit.scaleDown)`, followed by the chapter title and trailing chevron.
- [ ] Uses the English Nordic Chapel palette (`AppColors.canvasEn`, `AppColors.primary`) with no language toggle (English-only UI).
- [ ] Provides a real-time search input that filters by trimmed, case-insensitive, curly-apostrophe-safe match on Arabic chapter number (`1`, `Ch 1`, `Ch. 1`), Roman numeral (`I`, `Ch IV`, `XXXIII`), chapter title, and section body text.
- [ ] Shows a clear-search button when the query is non-empty and an empty-state message with a clear action when no chapters match. (derived)
- [ ] Tapping a chapter card opens `ConfessionDetailScreen` for that chapter.

**Confession detail screen**
- [ ] Displays the chapter header card (`Chapter N` badge + chapter title), `TEXT SIZE` (`A-`/`A+`) control bar bounded to `12.0`–`28.0` and persisted under a dedicated preference key (`confession_font_size`), and one card per section (`SECTION I`, `SECTION II`, …).
- [ ] Renders inline superscript footnote markers (`a`, `b`, `c`…) cleanly in each section's body text.
- [ ] Renders Chapter I, Section II's 66-book Canon list as two clean labeled sub-blocks (`Of the Old Testament` and `Of the New Testament`) between the opening and closing sentences (Option A).
- [ ] Displays a per-section collapsible `Scripture Proofs` toggle at the bottom of each section card, **collapsed by default**, expanding on tap to show that section's lettered proofs (`a.`, `b.`, …).
- [ ] Provides Previous / Next chapter navigation in both the AppBar chevrons and bottom `OutlinedButton`s, obeying `AGENTS.md` boundary rules (disabled `<`/`>` AppBar chevron and omitted invalid bottom button on Chapter 1 and Chapter 33), resetting scroll position and collapsing all expanded proofs on chapter navigation.
- [ ] Enables `WakelockPlus` (`safeSetWakelock`) on mount and disables it on dispose, and shows a clean not-found fallback if an invalid chapter number is requested. (derived)
- [ ] Includes `ReportOverflowMenu` in the AppBar wired to `ReportContext.confession(chapterNumber, chapterTitle, language: 'EN')`.

**Report API & verification**
- [ ] `ReportSource.confession` (`'confession'`) is added to both `lib/features/report/models/report_models.dart` and `report-api/api/report.ts` (including source label mapping and allowlist validation), with unit tests updated.
- [ ] `flutter analyze --no-fatal-infos`, `flutter test`, and `flutter build web` all pass. (derived)

---

### Scope & Out-of-Scope

- **In scope:**
  - Converting the provided 1647 WCF HTML into `raw_content/Westminster Confession of Faith.md` with documented markup/citation fixes.
  - Database schema (`ConfessionChapters` + `ConfessionSections` or equivalent normalized tables with `language` column), Drift migration (`3` → `4`), `kAppDbVersion` bump (`5` → `6`), and `tool/build_content.dart` seeding + integrity validation.
  - New `lib/features/confession/` feature (models, repository, providers, search helper, list screen, detail screen) wired from `HomeScreen` and `lib/main.dart`.
  - Removing card descriptions from `HomeScreen` `CatalogCard`s (adjusting `compact`/`allowLandscapeScroll` thresholds for 4 non-scrolling portrait cards) and moving each catalog's description to the top of its scrollable list screen (`IndexScreen`, `ReadingsListScreen`, `CatechismListScreen`, `ConfessionListScreen`).
  - Adding `ReportSource.confession` in Flutter and `report-api/api/report.ts`.
  - Parser, search helper, DB integrity, widget, and report tests.
- **Out of scope:**
  - Tagalog translation of the Westminster Confession of Faith and any EN/TL toggle in Confession UI.
  - Adding Confession chapters to the Home screen global search bar (remains hymns-only).
  - Tappable Scripture proof popovers, full Bible verse text embedding, or external Bible links (`biblia.com` / `bib.ly` links from the source HTML are stripped to plain references).
  - Bookmarks, reading progress tracking, or study/memorization modes.
  - Deploying `report-api` to Vercel (code change is in scope; production deploy is a separate manual/release step).

---

### Ambiguities & Risks

1. **Manual verification of 4 source-site Scripture citation fixes (Q2.1):** Four apparent typos in the provided HTML (`Ezra 10:25` → `Ezra 10:5` in Ch. XXII §II; duplicate `, 19` in Ch. XXVII §IV; `1 Cor 10:6` → `1 Cor 10:16` and `Mark 4:23` → `Mark 14:23` in Ch. XXIX §IV) and the unusually brief proofs in Ch. XXIII §III must be highlighted in the PR description so the owner can verify them against a print WCF before merging.
2. **Existing widget tests on `HomeScreen` and list screens:** Moving descriptions off `HomeScreen` `CatalogCard`s into `IndexScreen`, `ReadingsListScreen`, and `CatechismListScreen` may break existing assertions in `test/features/screens_test.dart`, `test/features/readings_screens_test.dart`, or `test/features/catechism_screens_test.dart` that expect those description strings on `HomeScreen`. Plan to inspect and update those tests cleanly.
3. **`IndexScreen` jump-to-letter scroll offset:** `IndexScreen` ([`lib/features/index/index_screen.dart`](lib/features/index/index_screen.dart)) computes approximate scroll offsets for the alphabet sidebar (`index * 115.0`); prepending an intro description item at the top of the list shifts indices by 1 unless accounted for.
4. **Live `report-api` deployment lag:** Until `report-api/api/report.ts` is redeployed to Vercel, submitting an issue report from `ConfessionDetailScreen` against the live endpoint will return a validation error for `source: 'confession'` (clipboard fallback still works).
5. **Ch. I §II structured representation:** Storing Ch. I §II's Canon blocks cleanly in Markdown/DB without brittle ad-hoc string parsing (e.g., using a simple deterministic delimiter or Markdown subheadings inside the section body that the renderer recognizes) will keep both `confession_parser.dart` and `ConfessionDetailScreen` lean and testable.

---

### Codebase-Aware Notes

**Existing files expected to be modified:**
- `lib/data/database/app_database.dart` & `lib/data/database/app_database.g.dart` — add Confession table(s) (`ConfessionChapters`, `ConfessionSections` with `language` column), bump `schemaVersion` `3` → `4`, add `from < 4` migration.
- `lib/data/database/connection/connection_native.dart` — bump `kAppDbVersion` `5` → `6`.
- `tool/build_content.dart` — parse `raw_content/Westminster Confession of Faith.md`, validate 33 chapters & sections, update DDL + `PRAGMA user_version = 4`, seed `assets/db/hymns.db`, and include Confession count in `ContentReport`.
- `assets/db/hymns.db` — regenerated via `dart run tool/build_content.dart`.
- `lib/features/home/presentation/home_screen.dart` & `lib/features/home/presentation/widgets/catalog_card.dart` — make `CatalogCard.description` optional/nullable, remove descriptions on all 4 Home cards, add 4th `Westminster Confession of Faith` card + `onBrowseConfession` callback, tune `compact < 730` and `allowLandscapeScroll < 600`.
- `lib/main.dart` — wire `onBrowseConfession` → `ConfessionListScreen` → `ConfessionDetailScreen`.
- `lib/features/index/index_screen.dart`, `lib/features/readings/presentation/readings_list_screen.dart`, `lib/features/catechism/presentation/catechism_list_screen.dart` — display each catalog's moved one-line description as the top scrollable intro item inside the list.
- `lib/features/report/models/report_models.dart` — add `ReportSource.confession` and `ReportContext.confession(...)`.
- `report-api/api/report.ts` — add `'confession'` to `ReportSource` union and source label map.
- `test/data/database_integrity_test.dart`, `test/features/screens_test.dart`, `test/features/report_service_test.dart`, `test/features/report_sheet_and_entrypoints_test.dart` — update/add tests for Confession DB integrity, Home 4-card non-scrolling layout, moved list descriptions, and `ReportSource.confession`.

**Net-new files expected:**
- `raw_content/Westminster Confession of Faith.md` — clean 33-chapter Markdown source converted from the attached HTML.
- `lib/core/confession/confession_parser.dart` — Markdown parser + validation for WCF chapters, sections, superscripts, and proofs.
- `lib/features/confession/models/confession_models.dart` — chapter/section/adjacent view models.
- `lib/features/confession/data/confession_repository.dart` — Drift queries for chapters, sections, and adjacent navigation.
- `lib/features/confession/providers/confession_providers.dart` — Riverpod providers + `ConfessionFontSizeNotifier` (`confession_font_size`, `12.0`–`28.0`, step `2.0`).
- `lib/features/confession/utils/confession_search_helper.dart` — Arabic + Roman numeral extraction and text matching across chapter title and section bodies.
- `lib/features/confession/presentation/confession_list_screen.dart` — searchable 33-chapter list mirroring `CatechismListScreen` (English-only).
- `lib/features/confession/presentation/confession_detail_screen.dart` — chapter reader with per-section cards, inline superscripts, Ch. I §II Option A Canon blocks, per-section collapsible `Scripture Proofs`, `TEXT SIZE` bar, boundary-safe Prev/Next, wakelock, and `ReportOverflowMenu`.
- `test/core/confession_parser_test.dart` & `test/features/confession_screens_test.dart` — unit and widget tests.

**Reusable patterns to follow (do not reinvent):**
- `lib/features/catechism/presentation/catechism_list_screen.dart` & `catechism_detail_screen.dart` — card geometry, `TEXT SIZE` bar, collapsible `Scripture Proofs`, boundary nav, not-found fallback.
- `lib/core/utils/wakelock_helper.dart` — `safeSetWakelock(true/false)`.
- `lib/features/report/widgets/report_overflow_menu.dart` — detail-screen AppBar report menu.
- `lib/features/catechism/utils/catechism_search_helper.dart` — curly-apostrophe normalization and number-prefix extraction pattern.
