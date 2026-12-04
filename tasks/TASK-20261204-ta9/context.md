# Context Bundle — Landing Page Refresh & Growth Checklist (`PBI-20261204`)

## Relevant Files
| File | Why It's Relevant |
|------|------------------|
| `pbi-docs/PBI-20261204-landing-page-refresh.md` | Authoritative PBI scope, settled `/design-grill` decisions (#1–#8), ACs, and ambiguities |
| `site/index.html` | Primary target (967 lines): Tailwind CDN landing page, interactive workbench JS, GitHub release fetcher, and footer |
| `web/favicon.png` | Verified 64x64 Nordic Chapel branded favicon (`4,934` bytes) to copy/reuse as `site/favicon.png` |
| `web/manifest.json` | Confirms web branding metadata (`#F5F6F4` background, `#2C3E50` theme, app description) |
| `.github/workflows/deploy-pages.yml` | Confirms `cp -r site/. _site/` stages all `site/` files at `/` alongside `build/web/` at `_site/app/` |
| `pubspec.yaml` | Truth source for current release version (`0.4.0+4`) |
| `CHANGELOG.md` | Truth source for all shipped v0.4.0 features (Readings, Catechism, Anonymous Error Reporting, Web App, Wakelock helper) |
| `build/content-report.md` | Verified hymn metrics (`173` unique/EN, `115` TL, `115` paired, `11,225` chords, `0` anomalies) |
| `tool/build_content.dart` | Confirms `57` Tagalog Responsive Readings (`571` lines), `107` EN + `107` TL Catechism questions, `0` unnumbered songs, and 100% chord validation |
| `android/app/build.gradle.kts` | Truth source for `applicationId = "com.badzbordz.presby_hymns"` (lines 8, 19) |
| `android/app/src/main/AndroidManifest.xml` | Truth source for `<uses-permission android:name="android.permission.INTERNET" />` (line 2) and app label `"Presbyterian Hymns"` |
| `lib/core/theme/app_colors.dart` | Exact Nordic Chapel hex palette (`#2C3E50`, `#F5F6F4`, `#EFECE4`, `#C29B48`, `#7A5E1B`, `#F6EED9`, `#E4E7E3`, `#E0E2DC`, `#1E2429`, `#646E78`) |
| `lib/core/music/key_speller.dart` | Exact CAGED Capo resolver (`capoFor`) & enharmonic chord transposition rules |
| `lib/features/reader/providers/reader_providers.dart` | Confirms Hymn Reader font size bounds (`12.0`–`28.0`, default `19.0`) and Capo bounds (`0`–`7`) |
| `lib/features/reader/widgets/reader_header.dart` | Reference AppBar segmented `English | Tagalog` toggle, prev/next chevrons, and `ReportOverflowMenu` (`⋮`) |
| `lib/features/reader/widgets/cue_bar.dart` | Confirms `[♪ <key> Cue]` bar behavior and `audio/cue/<key>4.ogg` tonic audio playback |
| `lib/features/index/widgets/song_card.dart` | Confirms `GUARD-009` plain bold `32px` number display and `'EN ONLY'` badge (no `ENG | TGL` or `TG ONLY`) |
| `lib/features/home/presentation/home_screen.dart` | Confirms 3 home modules (`Hymns`, `Tugunang Pagbasa`, `Westminster Shorter Catechism`), `"Report an Issue / Feedback"` link, and `© 2026 Presbyterian Hymns` |
| `lib/features/readings/presentation/readings_list_screen.dart` | Reference `Tugunang Pagbasa` list UI, search bar, and number styling |
| `lib/features/readings/presentation/reading_detail_screen.dart` | Reference role styling (`leader`, `people`, `all`), `Tugunang Pagbasa Bilang N` badge, `A-`/`A+` bar, and sequential nav |
| `lib/features/readings/providers/readings_providers.dart` | Confirms Readings font bounds (`12.0`–`28.0`, default `19.0`) and diacritic-insensitive search |
| `lib/features/catechism/presentation/catechism_list_screen.dart` | Reference Catechism list UI, `English | Tagalog` switcher, and Tagalog review notice banner |
| `lib/features/catechism/presentation/catechism_detail_screen.dart` | Reference Q&A card (`QUESTION`/`ANSWER`, `TANONG`/`SAGOT`), collapsible `Scripture Proofs` / `Mga Patunay sa Kasulatan`, `Paunawa` notice, and AppBar toggle |
| `lib/features/catechism/providers/catechism_providers.dart` | Confirms Catechism font bounds (`12.0`–`28.0`, default `18.0`, step `2.0`) |
| `lib/features/catechism/utils/catechism_search_helper.dart` | Confirms numeric & `Q`/`T` prefix search (`1`, `Q1`, `T1`, `Q. 1`) and curly-apostrophe normalization |
| `lib/features/report/models/report_models.dart` | Confirms 6 report categories, `5–2000` char validation, and 4 entry contexts (`hymn`, `reading`, `catechism`, `general`) |
| `content/en/001.cho` & `content/tl/001.cho` | Real Hymn #1 (*Doxology* / *Ang Ama ay Papurihan*, Key `G`) |
| `content/en/005.cho` & `content/tl/005.cho` | Real Hymn #5 (*Holy, Holy, Holy, Lord God Almighty!* / *Kabanal-banalang Diyos*, Key `Eb`) |
| `content/en/006.cho` & `content/tl/006.cho` | Real Hymn #6 (*Praise to the Lord, the Almighty* / *Purihin Ang Diyos At Hari*, Key `F`) |
| `raw_content/Tagalog Responsive Readings.md` | Verbatim text for Reading #1 (*Ang Daan Ng Buhay*, `Awit 1:1-6`) |
| `raw_content/Westminster Shorter Catechism.md` | Verbatim EN Q1 + Scripture Proofs (`1 Cor. 10:31; Rom. 11:36; Ps. 73:25-28`) |
| `raw_content/Tagalog Westminster Shorter Catechism.md` | Verbatim TL Q1 + translation review header (`Salin sa Tagalog — Kasalukuyang Sinusuri`) |
| `README.md` | Checked for footer target (`## 📄 License & Ministry Use`, lines 211–213); confirms no `LICENSE` file in repo root |
| `docs/01-project-overview.md` .. `docs/04-design-alignment.md` | House Markdown style/structure conventions for net-new `docs/05-landing-page-guide.md` and candidate future roadmap items |
| `MEMORY.md` | Sole reader extraction of workflow, UI consistency, web preview, and build rules |

## Reuse Candidates
- `web/favicon.png` — Copy directly to `site/favicon.png` (and reference `./favicon.png` in `<link rel="icon" type="image/png" href="./favicon.png">`); `.github/workflows/deploy-pages.yml` automatically copies `site/.` to `_site/`, so both local `site/` preview and GitHub Pages work cleanly.
- **Exact CSS/Tailwind tokens in `site/index.html` (line 2)** — Already mapped to `AppColors` (`lib/core/theme/app_colors.dart`):
  - **Colors:** `background` / `surface`: `#f5f6f4` (`canvasEn`); `surface-container-lowest`: `#ffffff`; `surface-container-low`: `#eef0ec`; `surface-container`: `#e4e7e3` (`surfaceSubtle`); `surface-container-high`: `#dce0da`; `outline-variant`: `#e0e2dc` (`border`); `on-surface`: `#1e2429` (`textPrimary`); `on-surface-variant`: `#646e78` (`textMuted`); `primary`: `#2c3e50`; `primary-container`: `#1f2d3a` (`primaryDark`); `primary-fixed`: `#e6ecf1` (`primaryTint`); `secondary` / `tertiary` / `on-secondary-container`: `#7a5e1b` (`accentText`); `secondary-container`: `#f6eed9` (`accentSoft`); `secondary-fixed` / `tertiary-container`: `#c29b48` (`accent`). Tagalog parchment surface uses `bg-[#efece4]` (`AppColors.canvasTl`) and `#e5e0d5` subtle chips.
  - **Typography classes:** `font-display-lg text-display-lg` (`Space Grotesk` 36/44 w700), `font-headline-title text-headline-title` (`Space Grotesk` 24/32 w600), `font-headline-title-mobile text-headline-title-mobile` (`Space Grotesk` 20/28 w600), `font-headline-hymn-num text-headline-hymn-num` (`Space Grotesk` 22/28 w700), `font-body-stanza text-body-stanza` (`Source Serif 4` 19/32 w400), `font-body-reading text-body-reading` (`Source Serif 4` 16/26 w400), `font-subheading-meter text-subheading-meter` (`Inter` 13/18 w500), `font-label-ui text-label-ui` (`Inter` 14/20 w500), `font-label-badge text-label-badge` (`Inter` 11/14 w700), `font-caption-meta text-caption-meta` (`Inter` 12/16 w400).
- **Dynamic GitHub release script (`site/index.html` lines 950–965)** — Keep `.release-tag`, `.release-size`, and `.apk-download-btn` selectors intact with `v0.4.0` / `~20 MB` fallback so future releases continue auto-updating links and metadata.
- **Inline SVG QR code (no external runtime dependency)** — Standard static inline `<svg>` QR matrix encoding `https://github.com/James2898/presby-hymns/releases/latest/download/presby-hymns.apk` (generated offline during implementation with pure `shape-rendering="crispEdges"`, matching the existing `"Scan to Download APK"` caption and removing `https://api.qrserver.com/...`).
- **Valid Footer Link Targets:**
  - GitHub Repository: `https://github.com/James2898/presby-hymns`
  - Release Notes: `https://github.com/James2898/presby-hymns/releases`
  - Report an Issue / In-App Feedback: `./app/` (anonymous in-app `⋮ → Report a problem` / Home `"Report an Issue / Feedback"`) + `https://github.com/James2898/presby-hymns/issues`
  - Liturgical Text Sources & License: No root `LICENSE` file exists; either add a concise `#sources` section on `site/index.html` (recommended, anchored to `#sources`) or link directly to `https://github.com/James2898/presby-hymns/blob/main/README.md#license--ministry-use`.

## Patterns to Follow
- **Section Rhythm & Header Pattern (`site/index.html` lines 231–239, 369–378, 491–499, 673–681):** Alternate `bg-surface` (`#f5f6f4`) and `bg-surface-container-low` (`#eef0ec`) sections (`w-full px-6 lg:px-12 py-20`), centered header (`max-w-3xl mx-auto mb-16`) with `font-subheading-meter text-secondary uppercase font-semibold tracking-widest` eyebrow + `font-display-lg text-primary mt-2` H2 + `font-body-reading text-on-surface-variant mt-4`.
- **Two-Column Showcase Pattern (`site/index.html` lines 371–486):** Inside `max-w-7xl mx-auto`, `bg-surface-container-lowest rounded-2xl p-8 lg:p-12 shadow-md` containing a 12-column (`lg:col-span-5` narrative + `check_circle` bullets + spec pill; `lg:col-span-7` app preview card) or 2-column grid. Use the exact app card chrome: `rounded-xl border border-outline-variant overflow-hidden` with a `h-1` (`4px`) top bar (`bg-secondary-fixed` `#c29b48` for Tagalog / `bg-primary` `#2c3e50` for English).
- **Verified Real Content Snippets for the 3 Preview Mockups:**
  1. **Hymn Preview Mockup (`#app-preview`) — Two Verified Options:**
     - *Option A (Hymn #1 — concise, Key G):* `content/en/001.cho` (`{number: 1}`, `{title: Doxology}`, `{key: G}`: `[G] Praise God, / From whom all blessings flow / [G] Praise Him, / [C][D] All creatures here below / [E][D] Praise Him above, / [C][D][Em] Ye heav’nly host / [G] Praise Father, / [D][C][D][G] Son and Holy Ghost. / Amen.`) + `content/tl/001.cho` (`{number: 1}`, `{title: Ang Ama ay Papurihan}`, `{key: G}`: `[G] Ang Ama ay papurihan, / [C] Anak, [D] espiritung [G] banal; / [G] Ng mga taong nilalang, / [C] At ng [D] tanang [G] kalangitan. / Amen`). At Key `G` & `Capo 0`, true CAGED shape is **`CAGED G-shape`** (not `E-shape`).
     - *Option B (Hymn #5 — fuller 4-line bilingual stanza, Key Eb):* `content/en/005.cho` (`{number: 5}`, `{title: Holy, Holy, Holy, Lord God Almighty!}`, `{key: Eb}`: `[Eb] Holy, holy, [Cm] holy! [Bb] Lord [Eb] God Al-[Ab] migh-[Eb] ty! / [Bb] Early [Eb] in the [Bb] mor-[Cm] ning our [Bb] song shall [F7] rise to [Bb] Thee; [Bb7] / [Eb] Holy, holy, [Cm] holy! [Bb] mer-[Eb] ciful and [Ab] migh-[Eb] ty! / [Cm] God in Three [Eb] Per-[Ab] sons, [Fm] blessed [Bb7] Trini-[Eb] ty!`) + `content/tl/005.cho` (`{number: 5}`, `{title: Kabanal-banalang Diyos}`, `{key: Eb}`: `[Eb] Kabanal-ba-[Cm] nalang [Bb] Diyos [Eb] na ma-[Ab] a-[Eb] lam, / [Bb] Maaga [Eb] Ka na-[Bb] ming [Cm] pina-[Bb] pupu-[F7] ri-[Bb] han; [Bb7] / [Eb] Batis ng pag-[Cm] ibig [Bb] at ka-[Eb] a-[Ab] wa-[Eb] an, / [Cm] Tatlong Per-[Eb] so-[Ab] na, [Fm] Diyos na [Bb7] maran-[Eb] gal.`). At Key `Eb`, `Capo 1 = D-shape`, `Capo 3 = C-shape`, `Capo 6 = A-shape`; at `Capo 0`, display `Capo 0 (Concert Pitch)` without an inaccurate CAGED open shape.
     - *Note for Interactive Workbench Demo Score (lines 451–478):* Currently shows *Praise to the Lord, the Almighty* in Key `G` (`G Em C D G`). In `content/en/006.cho`, Hymn #6 *Praise to the Lord, the Almighty* is actually in **Key `F`** (`[F] Praise to the [C] Lord, the Al-[Dm] mighty, the [Bb] King of cre-[C] a-[F] tion! / [F] O my soul, [C] praise Him, for [Dm] He is thy [Bb] health and sal-[C] va-[F] tion!`), or switch the Demo Score title/lyrics to Hymn #1 *Doxology* if keeping Key `G`.
     - *GUARD-009 Card Number Display:* Render plain bold `Space Grotesk` `32px` (`font-bold text-[32px] leading-none`) number without a square background fill/border.
  2. **Tagalog Responsive Readings (*Tugunang Pagbasa*) Showcase Card (`raw_content/Tagalog Responsive Readings.md` lines 1–29):**
     - Canvas: `bg-[#efece4]` (`AppColors.canvasTl`), 4px `#c29b48` top bar, pill `Tugunang Pagbasa Bilang 1`, title `Ang Daan Ng Buhay`, scripture box `Awit 1:1-6`, `TEXT SIZE` `A- 19px A+` (`12px–28px`), and real role-formatted lines:
       - `leader` (bold Source Serif 4, left, `#1e2429`): `Mapalad ang tao na hindi lumalakad sa payo ng masama,`
       - `people` (Inter regular, right, `#9a792f`): `Ni tumatayo man sa daan ng mga makasalanan, Ni nauupo man sa upuan ng mga manglilibak.`
       - `leader`: `Kundi ang kanyang kasayahan ay nasa kautusan ng Panginoon;`
       - `people`: `At sa kautusan niya nagbubulay-bulay siya araw at gabi.`
       - ...
       - `leader`: `Sapagka’t nalalaman ng Panginoon ang lakad ng mga matuwid:`
       - `all` (bold italic Space Grotesk, center, `#7a5e1b`): `Nguni’t ang lakad ng masama ay mapapahamak.`
  3. **Westminster Shorter Catechism Showcase Card (`raw_content/Westminster Shorter Catechism.md` & `Tagalog Westminster Shorter Catechism.md` lines 4–6):**
     - AppBar segmented pill: `English | Tagalog` (`bg-[#e4e7e3]` track, `bg-primary` `#2c3e50` active pill), `12px–28px` text sizing (default `18px`), collapsible drawer (`Scripture Proofs` / `Mga Patunay sa Kasulatan`, collapsed by default), and Tagalog review banner (`Paunawa: Ang salin sa Tagalog ay kasalukuyang sinusuri pa.`).
     - EN Q1: Badge `Question 1`, header `Westminster Shorter Catechism`, `QUESTION`: `What is the chief end of man?`, `ANSWER`: `Man’s chief end is to glorify God, and to enjoy him for ever.`, proofs: `(1 Cor. 10:31; Rom. 11:36; Ps. 73:25-28)`.
     - TL Q1: Badge `Tanong 1`, header `Maikling Katesismo ng Westminster`, `TANONG`: `Ano ang pangunahing layunin ng tao?`, `SAGOT`: `Ang pangunahing layunin ng tao ay luwalhatiin ang Diyos, at magalak sa Kanya magpakailanman.`, proofs: `(1 Cor. 10:31; Rom. 11:36; Ps. 73:25-28)`.
- **Docs Style (`docs/01-`..`04-`) for `docs/05-landing-page-guide.md`:**
  - Start with `# Title`, `> **Status:** ...` + `> **Companion docs:** ...`, numbered `## 1.` sections, Markdown tables (`| Col | Col |` with `:---`), checkboxes (`- [ ]`), and reusable HTML/CSS section skeleton. Include future candidate modules (MIDI Accompaniment Phase 2, native iOS App Store build, Dark Mode "Vespers", Favorites/Setlists/Themes, expanding hymnal to 520 EN / 380 TL + `content/extra/` unnumbered songs, English Responsive Readings, build-time stats sync) strictly inside `docs/05-landing-page-guide.md` (NOT on `site/index.html`).

## Anti-Patterns Flagged
- `site/index.html` line 1: Missing `<title>`, `<meta name="description">`, and `<link rel="icon">` — add all three.
- `site/index.html` lines 1–2: Duplicate `<link>` tags loading `Material+Symbols+Outlined` twice — deduplicate to one request.
- `site/index.html` line 2: Header CTA uses `href="#download"`, which does not match `id="download-box"` (line 611) — change to `#download-box`.
- `site/index.html` lines 19 & 590: `"chords where available"` — false; all `173` EN and `115` TL (`288/288`) texts are 100% ChordPro-annotated (`11,225` validated chords).
- `site/index.html` lines 65–137 & 154–215: Hymn preview mockups mix Hymn #1 number with *Holy, Holy, Holy* (#5 in `Eb`), invent Key `G` + `CAGED E-shape` at `Capo 0` (impossible: Key `G` at `Capo 0` is `G-shape`, `E-shape` requires `Capo 3`), invent `Meter 11.12.12.10` / `NICAEA` metadata not in `.cho` files, and wrap card numbers in colored square boxes violating `GUARD-009` plain bold `32px` number convention — replace with verified real hymn data and plain bold numbers.
- `site/index.html` line 250: Stale `"520 hymns"` / `"380 hymns"` counts — replace with **`173 English & 115 Tagalog hymns`**.
- `site/index.html` line 259: `"Complete unnumbered liturgical canticles, Gloria Patri, & Doxologies"` — inaccurate (`content/extra/` does not exist; 0 unnumbered songs in DB; *Doxology* is #1 and *Glory Be to the Father* is #2).
- `site/index.html` line 263: `"ENG | TGL"` and `"TG ONLY"` badges do not exist in `SongCard` (`lib/features/index/widgets/song_card.dart`) — only **`EN ONLY`** exists for the 58 English-only hymns.
- `site/index.html` line 325: Font scaling says `14px–26px` — actual bounds across Hymns, Readings, and Catechism are **`12px–28px`**.
- `site/index.html` line 451: Interactive Workbench claims `"Demo Score: Praise to the Lord, the Almighty"` in Key `G` (`G Em C D G`), whereas `content/en/006.cho` is in Key `F` (`F C Dm Bb C F`).
- `site/index.html` line 562: Claims zero device permissions — clarify that `AndroidManifest.xml` declares only `android.permission.INTERNET` for optional anonymous in-app issue reporting (`report-api`) while the core catalog is 100% offline with zero dangerous permissions.
- `site/index.html` line 655: External `https://api.qrserver.com/v1/create-qr-code/...` `<img src>` — replace with inline static `<svg>` QR code (PBI Decision #8).
- `site/index.html` line 664: Wrong Android package `com.badzbordz.hymns` — fix to **`com.badzbordz.presby_hymns`**; avoid hardcoding `Target SDK: Android 34` since `build.gradle.kts` uses `flutter.targetSdkVersion`.
- `site/index.html` lines 722–725: `"Send Feedback via Email"` button points to the GitHub repo URL — align label & target with Web App anonymous reporting (`./app/`) and/or GitHub Issues.
- `site/index.html` line 945: Footer uses invalid `mailto:maintainer@presbyhymns.local`, dead `href="#"` for `"Liturgical Text Sources & License"`, and stale copyright `© 2025` (app uses `© 2026 Presbyterian Hymns`).

## MEMORY.md Notes
- **GUARD-001 (Git Push Authorization):** Do NOT run `git push` without explicit user permission. Stage and commit locally only until the user tests and approves pushing.
- **GUARD-003 (PR & Main Merge Workflow):** Default feature/fix PR target is `develop` (`gh pr create --base develop`); releases promote `develop` → `main` via PR on GitHub. Never merge feature branches directly into local `main` or `develop` without explicit override.
- **GUARD-004 (Pull Request Assignment):** Always assign PRs to `@me` (`--assignee "@me"`) upon creation.
- **GUARD-005 (Targeted PR Scope Isolation):** Branch off `develop` before editing tracked files. Stage strictly task-relevant files (`site/index.html`, `site/favicon.png`, `docs/05-landing-page-guide.md`, etc.); never run `git checkout -- <file>`, `git restore`, or `git clean` on pre-existing untouched/untracked files (`pbi-docs/PBI-20261204-landing-page-refresh.md` is currently untracked).
- **GUARD-006 (Release Tag Gate):** Never create or push a `v*` release tag without explicit user confirmation after physical Android APK verification (do not alter release tags in this task; keep `v0.4.0` fallback).
- **GUARD-008 (Visual Previews for Palette/UI Changes):** Follow existing Nordic Chapel colors (`#F5F6F4`, `#2C3E50`, `#C29B48`) aligned with `lib/core/theme/app_colors.dart`.
- **GUARD-009 (UI Consistency Conventions):**
  - List card numbers: plain bold `Space Grotesk` `32px` (`w700`) in `44x48` box — no background fill, border, or `NO.`/`Q` prefix.
  - Bilingual viewers/sheets: segmented `English | Tagalog` pill (`#E4E7E3` track, `#2C3E50` active pill).
  - Boundary nav: omit disabled first/last button rather than rendering placeholder text.
  - Web branding: use `assets/images/app_logo.png` / `web/favicon.png` with Nordic Chapel colors (`#F5F6F4` / `#2C3E50`), never default Flutter placeholders.
- **GUARD-010 (Static Preview & Live Verification):** Serve static files via `python3 -m http.server` (e.g., `site/` on `:8081` for `@live-verifier`, or `build/web` on `:8080` for app testing) instead of DWDS `flutter run -d web-server`.
- **GUARD-011 (`.env.local` & Vercel Public API):** Applies to Flutter web/APK builds when compiling `REPORT_ENDPOINT` / `REPORT_CLIENT_KEY` (not modified by this static site task, though relevant context for `./app/` issue reporting copy).
- **BUG-015 (Prevent Unintended `assets/db/hymns.db` Churn):** Since `content/` and DB schema are untouched, do not leave accidental `assets/db/hymns.db` binary modifications in git if running verification scripts/tests; check `git status` after checks.
- **BUG-016 (Android Release HTTPS Permission):** Explains why `android.permission.INTERNET` is explicitly declared in `AndroidManifest.xml` (required for release APK anonymous reporting over HTTPS).
- **BUG-018 (GitHub Pages Subpath Web Build):** `.github/workflows/deploy-pages.yml` stages `site/` at `_site/` and Flutter Web (`--base-href /presby-hymns/app/ --no-web-resources-cdn`) at `_site/app/` with `_site/.nojekyll`; relative `./app/` links in `site/index.html` must stay preserved.
