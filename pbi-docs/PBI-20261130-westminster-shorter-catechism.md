# PBI-20261130 — Westminster Shorter Catechism

- **Saved:** 2026-11-30
- **Source:** User request + `/design-grill` rounds-mode decisions + user-provided source text (no ticket ID; date fallback)

---

## PBI (verbatim)

> check the latest of the develop planning to start witht he short western catheticim
> will provide a md of it, /design-grill for this

### Grill decisions (2026-11-30)

| # | Decision | Answer | Source | Spec section |
|---|---|---|---|---|
| Q1.1 | Language scope & schema | English-only (`en`) in this PR, with a `language` column in the DB table for future Tagalog support | recommendation accepted · code `lib/data/database/app_database.dart:38` | Scope / Data model |
| Q1.2 | Scripture proof texts | Parse parenthesized references-only line per question and display in a collapsible `"Scripture Proofs"` section below the Answer | recommendation accepted | Data model / AC |
| Q1.3 | Home screen card | Enable existing `"Westminster Shorter Catechism"` `CatalogCard` with `AppColors.primary`, remove `"Coming soon"` badge, omit item count, wire `"Browse Catechism"` to Catechism List | recommendation accepted · code `lib/features/home/presentation/home_screen.dart:122-144` | AC |
| Q1.4 | Browsing & reading UX | List → Detail flow mirroring `ReadingsListScreen` / `ReadingDetailScreen`: searchable numbered list (`Q1`–`Q107`) → detail screen with `A-`/`A+`, `WakelockPlus`, Prev/Next (with scroll reset & boundary disabling), and missing-question fallback | recommendation accepted · code `lib/features/readings/presentation/reading_detail_screen.dart:19-45` | Scope / AC |
| Q1.5 | Home search scope | Keep Home search bar hymns-only; catechism search lives inside the Catechism List screen | recommendation accepted · code `lib/features/home/presentation/home_screen.dart:86-107` | Scope / Non-goals |
| Q2.1 | Catechism list search fields | Real-time trimmed, case-insensitive match on question number, question text, and answer text (with empty-state + clear button) | recommendation accepted | AC |
| Q2.2 | Proof texts default state | Collapsed by default under the Answer on the detail screen; expands cleanly to show the Scripture references | recommendation accepted | AC |
| Q2.3 | Study / hide-answer toggle | Out of scope for this PR (clean reader only) | recommendation accepted | Scope / Non-goals |
| Q2.4 | Palette & font-size persistence | `AppColors.canvasEn` + `AppColors.primary`; separate persisted font-size preference (`catechism_font_size`, `12.0`–`28.0`) | recommendation accepted · code `lib/core/theme/app_colors.dart:8,20` | NFR / AC |
| Q2.5 | Source file & parser validation | Save provided text verbatim to `raw_content/Westminster Shorter Catechism.md`; strict build-time validation in `tool/build_content.dart` (contiguous `1..107`, non-empty Q, A, and proof line); bump Drift `schemaVersion` 2 → 3 and `kAppDbVersion` 4 → 5 (`connection_native.dart:10`) | recommendation accepted · code `lib/data/database/connection/connection_native.dart:10` | Data model / Integration |

### Source MD excerpt (verbatim opening of the 107-question text provided by user)

```
WESTMINSTER SHORTER CATECHISM
Text and Scripture Proofs

Q. 1. What is the chief end of man?
A. Man’s chief end is to glorify God, and to enjoy him for ever.
(1 Cor. 10:31; Rom. 11:36; Ps. 73:25-28)

Q. 2. What rule hath God given to direct us how we may glorify and enjoy him?
A. The Word of God, which is contained in the Scriptures of the Old and New Testaments, is the only rule to direct us how we may glorify and enjoy him.
(2 Tim. 3:16; Eph. 2:20; 1 John 1:3-4)

Q. 3. What do the Scriptures principally teach?
A. The Scriptures principally teach, what man is to believe concerning God, and what duty God requires of man.
(2 Tim. 1:13; 2 Tim. 3:16)
```

*(Full verbatim text for `Q. 1.` through `Q. 107.` was provided in session and will be saved to `raw_content/Westminster Shorter Catechism.md`.)*

---

## Analysis

### Acceptance Criteria

**Home screen**
- [ ] The `"Westminster Shorter Catechism"` `CatalogCard` on `HomeScreen` is enabled (`enabled: true`, `onTap` wired), uses `AppColors.primary` styling (`primaryColor` and `topBarColor`), has no `"Coming soon"` badge, and omits any item count.
- [ ] Tapping the `"Westminster Shorter Catechism"` card or its `"Browse Catechism"` button opens the Catechism List screen.
- [ ] Home search remains hymns-only; catechism questions never appear in Home search results.
- [ ] Existing Home cards (`"Hymns"` and `"Tugunang Pagbasa"`) and AppBar remain unchanged. (derived)

**Content pipeline & database**
- [ ] `raw_content/Westminster Shorter Catechism.md` stores the user-provided 107-question text verbatim.
- [ ] A dedicated parser parses all 107 entries (`Q. 1.`–`Q. 107.`), extracting `number`, `question`, `answer`, and `scriptureProofs` (outer parentheses stripped, trimmed), with `language = 'EN'` (matching uppercase convention in `HymnTexts`/`ResponsiveReadings` — see Ambiguities).
- [ ] `tool/build_content.dart` runs strict fail-fast validation (contiguous numbering `1..107`, no duplicates, non-empty question, non-empty answer, non-empty proof text) and populates the new Drift table in `assets/db/hymns.db`.
- [ ] `AppDatabase` bumps `schemaVersion` from `2` to `3` with regenerated `app_database.g.dart`, and `connection_native.dart` bumps `kAppDbVersion` from `4` to `5` so existing native installs refresh the bundled SQLite asset.
- [ ] Existing hymn data (173 hymns) and responsive readings data (57 readings, 571 lines) remain intact and pass `test/data/database_integrity_test.dart` along with new catechism integrity assertions. (derived)

**Catechism list screen**
- [ ] Displays all 107 questions ordered ascending by number (`1`–`107`), showing each question's number and question text.
- [ ] Provides a real-time search input that filters by trimmed, case-insensitive match against question number (e.g., `1`, `Q1`, `Q. 1`), question text, and answer text.
- [ ] Shows a clear-search button when the query is non-empty and an empty-state message with a clear action when no questions match. (derived)
- [ ] Tapping a row opens the Catechism Detail screen for that question.
- [ ] Uses the English Nordic Chapel palette (`AppColors.canvasEn`, `AppColors.primary`).

**Catechism detail screen**
- [ ] Displays the question number, question text, and answer text clearly at the persisted font size.
- [ ] Displays `"Scripture Proofs"` in a collapsible section below the Answer, **collapsed by default**, expanding on tap to display the question's Scripture references.
- [ ] Provides `A-` / `A+` text-size controls bounded to `12.0`–`28.0` and persisted under a dedicated preference key (`catechism_font_size`) independent of `reading_font_size`.
- [ ] Enables `WakelockPlus` on mount and disables it on dispose.
- [ ] Provides Previous / Next navigation between adjacent questions, disabling Previous on Q1 and Next on Q107, and resetting scroll position (and proof-text expansion state — see Ambiguities) on navigation.
- [ ] Handles a missing/invalid question ID gracefully with a fallback message and Back navigation. (derived)
- [ ] Uses the English Nordic Chapel palette (`AppColors.canvasEn`, `AppColors.primary`), with no music controls or hide-answer study toggle.
- [ ] Works completely offline on Android and Flutter Web. (derived)

### Scope & Out-of-Scope
- **In scope:** Saving `raw_content/Westminster Shorter Catechism.md`; parser + strict validation in `tool/build_content.dart`; Drift `CatechismQuestions` table (`schemaVersion` 3, `kAppDbVersion` 5) + rebuilt `assets/db/hymns.db`; enabling Home's WSC `CatalogCard` and wiring `HomeNavigationHost`; net-new `lib/features/catechism/` (list screen, detail screen, repository, providers, models); unit, DB integrity, and widget tests.
- **Out of scope:** Tagalog catechism translation/content; full Scripture verse text lookup/embedding; Hide-Answer / study / quiz / bookmarking modes; topic/section grouping headers; Home search integration; changes to Hymns or Responsive Readings behavior.

### Ambiguities & Risks
- **Language code casing (`'EN'` vs `'en'`):** Grill Q1.1 noted `en`, whereas `HymnTexts` and `ResponsiveReadings` store uppercase (`'EN'` / `'TL'`) in `assets/db/hymns.db`. Standardize on uppercase `'EN'` in DB/queries for consistency with existing tables, and verify during implementation.
- **Scripture proof punctuation variations:** The source text has minor punctuation inconsistencies in proof lines — e.g., comma instead of semicolon in Q8 (`Acts 4:24-28, Rev. 4:11`), `with` joiners in Q23/Q95/Q99 (`Heb. 12:25 with 2 Cor. 13:3`), `Ps. 92 title` in Q60, and whole-chapter refs (`Gen. 1`, `Ex. 12`, `Ps. 83`). Avoid brittle verse-level regex parsing; store the cleaned parenthesized string verbatim (and split on `;` only for display formatting if rendered as items/chips).
- **Proof-text expansion state across Prev/Next navigation:** When a user expands `"Scripture Proofs"` on Q1 and taps Next to Q2, decide whether Q2 resets to collapsed (recommended, matching default-collapsed AC) or stays expanded.
- **Search query prefix matching (`Q1` vs `1`):** Users typing `Q1`, `Q. 1`, or `1` should match question 1 cleanly; normalize leading `q`/`q.` prefixes when checking number matches so `Q1` doesn't miss.
- **Smart apostrophes & quotes in source text:** The provided text uses typographic curly apostrophes (`’`, e.g., `Man’s`, `God’s`, `Lord’s`) alongside straight double quotes (`"before me"`). Search normalization should normalize apostrophes (`’` → `'`) so typing `Man's` or `God's` matches `Man’s` / `God’s`.
- **Pre-built DB & Web asset sync:** Rebuilding `assets/db/hymns.db` updates both native (via `kAppDbVersion` bump) and web (bundled asset). Verify `test/data/database_integrity_test.dart` passes and `dart run build_runner build` regenerates `app_database.g.dart` cleanly.

### Codebase-Aware Notes
- `lib/features/home/presentation/home_screen.dart` — add `onBrowseCatechism` callback; enable the existing `"Westminster Shorter Catechism"` `CatalogCard` (lines 133–144), switch colors to `AppColors.primary`, remove `badgeText: 'Coming soon'`.
- `lib/main.dart` — wire `onBrowseCatechism` in `HomeNavigationHost` to push the Catechism List screen via `MaterialPageRoute`.
- `lib/data/database/app_database.dart` (+ generated `lib/data/database/app_database.g.dart`) — add `CatechismQuestions` table (with `language`, `number`, `question`, `answer`, `scriptureProofs`, unique key `{language, number}`) and bump `schemaVersion` from `2` to `3`.
- `lib/data/database/connection/connection_native.dart` — bump `kAppDbVersion` from `4` to `5`.
- `tool/build_content.dart` — add catechism MD ingestion and strict validation alongside hymns and responsive readings; rebuild `assets/db/hymns.db`.
- `lib/core/search/search_normalizer.dart` (check existing normalizer, tested in `test/core/search_normalizer_test.dart`) — reuse/extend for apostrophe & case normalization if appropriate.
- `lib/features/readings/data/readings_repository.dart`, `lib/features/readings/providers/readings_providers.dart`, `lib/features/readings/presentation/readings_list_screen.dart`, `lib/features/readings/presentation/reading_detail_screen.dart` — structural and UX reference for list filtering, persisted `A-`/`A+` font size, `WakelockPlus`, Prev/Next navigation, and missing-item fallback.
- `lib/core/theme/app_colors.dart` — use `canvasEn`, `primary`, `primaryTint`, `surface`, `border`, `textPrimary`, `textMuted`.
- `test/features/screens_test.dart`, `test/widget_test.dart`, `test/data/database_integrity_test.dart` — update Home WSC card assertions (enabled, no `"Coming soon"` badge) and add catechism DB integrity checks.
- **Net-new:** `raw_content/Westminster Shorter Catechism.md`, `lib/core/catechism/` (parser), `lib/features/catechism/` (`data/`, `models/`, `providers/`, `presentation/`), `test/core/catechism_parser_test.dart`, `test/features/catechism_screens_test.dart`.
