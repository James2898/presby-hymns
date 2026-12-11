# PBI-20261211 — Cascadable YouTube Hymnal Player

- **Saved:** 2026-12-11
- **Source:** Pasted PBI text (+ settled `/design-grill` decisions from 2026-12-11)

---

## PBI (verbatim)

```text
what i want is to add a youtube player on the app, that could be cascaded so it could play a music, this feature will require mobile data so no need to save offline first, to reduce also the initial app size, then i have a list of youtube links that corresponds to the hymnal no, document is old not confirmed is all videos are still active, this feature will complement the future realse where teh app will have a option to play instrumentl. for now this will be used
```

Settled `/design-grill` answers (verbatim):

```text
1. attached image is my repo of the saliw, where a song could have an attached youtube link where it could be played and hidden to play wihle reading the lyrics.  current answer is okay
3. will use the option a
2. the current setup is that there will be a need of data or being online to access this feature, i'm thinking that b is good, so if there are report regarding the broken youtube link, no need for app update
4. validate now in parallel while brainstorming (for the remaining to do here, will be done before teh pr merge)
2 (UX). design is okay, question regardingt the ux, after playing the youtube video will it autoamtically hide? it should show and the hiding is manually be done
3 (host & caching). okay will use the suggesdted
aside from this all are okay
```

---

## Analysis

### Settled Design Decisions (from `/design-grill` 2026-12-11)

| # | Decision | Settled Answer |
|---|---|---|
| 1 | UI pattern & visibility | Inline collapsible 16:9 YouTube panel (**Saliw style**) below `SongControlsToolbar`, lazy-loaded on tap (`Play YouTube`). Playing keeps the video visible; hiding is **strictly manual** via `Hide video` |
| 2 | Data storage & hosting | Remote static JSON (`site/hymn-youtube.json`) hosted on existing **GitHub Pages (Fastly CDN)**, configurable via `--dart-define` (`YOUTUBE_LINKS_URL` with production default). Zero changes to `assets/db/hymns.db` or `schemaVersion` |
| 2.2 | Client caching | **Stale-While-Revalidate + HTTP `ETag` (`If-None-Match` → `304 Not Modified`)** in `SharedPreferences` (6–24h TTL); force-refresh on Retry; offline cold start fails silently and hides the pill |
| 3 | Platform & package | `youtube_player_flutter ^11.0.0` targeting **both Android (`minSdk >= 24`) and Web** (matches Flutter 3.50.1 / Dart 3.14.0; requires explicit install approval before adding to `pubspec.yaml`) |
| 4 | Source CSV validation | Pre-validated via YouTube oEmbed: **161/173 active**, **5 missing** (`#123, #136, #146, #151, #164` — placeholder `ZC6dN8cN52s` excluded), **7 dead/embed-disabled** (`#10, #19, #62, #66, #152, #166, #170`), **#145** uses `Xjev9he3rt4`. Remaining 12 links to be filled/verified before PR merge |
| 5 | Hide-video behavior | **Saliw parity:** manually tapping `Hide video` keeps the player mounted so audio continues while reading lyrics, showing a gold `● Playing • Show video` + `■ Stop` pill (`autoPlayWhenVisible: false`) |
| 6 | Coexistence & Phase 2 replacement | **Disposable Island** isolated in `lib/features/reader/youtube/` with `showFullscreenButton: false` (no `YoutubePlayerScaffold` wrapper). Bottom `CueBar` stays untouched for the future Phase 2 Instrumental Player; `LyricsCanvas` never watches player providers |
| 7 | Hymns without a link | Hide the YouTube toggle completely (zero WebView/iframe created) |
| 8 | Offline / playback error UX | Compact inline error card with **Retry** (forces conditional JSON refresh) + **Report broken link** (opens existing `ReportIssueSheet` pre-filled with hymn context). No `url_launcher` dependency added |
| 9 | Navigation & language lifecycle | Key player state by `hymnId` so **EN ↔ TL** switch keeps playing uninterrupted; **Prev/Next hymn** or exiting `ReaderScreen` stops, disposes, and resets to collapsed/lazy state |
| 10 | Link cardinality | 1-to-1 per `hymnNumber`, shared across EN and TL |

---

### Acceptance Criteria

#### Remote JSON Catalog & Caching
- [ ] `site/hymn-youtube.json` is committed in `site/` (staged into `_site/` by `.github/workflows/deploy-pages.yml`) mapping `hymnNumber` strings (`"1"`–`"173"`) to validated 11-character YouTube video IDs, excluding the 5 placeholder rows (`#123, #136, #146, #151, #164`) and 7 dead/unembeddable rows (`#10, #19, #62, #66, #152, #166, #170`) unless replaced with verified active IDs before PR merge.
- [ ] Hymn `#145` (*There is Sunshine*) maps to `Xjev9he3rt4` (*Ministers Hub* piano accompaniment).
- [ ] The client fetches the JSON from the configured endpoint (`--dart-define=YOUTUBE_LINKS_URL=...` with a default pointing to the GitHub Pages URL) using `http`, caches the JSON payload, `ETag`, and `fetchedAt` timestamp in `SharedPreferences`, and sends `If-None-Match` on revalidation so `304 Not Modified` avoids re-downloading the body. (derived)
- [ ] On subsequent opens within the TTL window (6–24h), the cached map is used immediately with zero network request; on an offline cold start with no cache, the fetch fails silently and the YouTube pill is hidden without error banners or blocking lyrics/pitch cue. (derived)
- [ ] `assets/db/hymns.db`, `AppDatabase.schemaVersion`, and `kAppDbVersion` remain unchanged. (derived)

#### Reader UI & Cascadable Playback (Android + Web)
- [ ] For any hymn with a mapped `videoId`, a compact `[▶ Play YouTube]` toggle pill (with a subtle `"Uses mobile data"` hint when idle) renders inline below `SongControlsToolbar` in `ReaderScreen`, styled in the Nordic Chapel palette (`AppColors`).
- [ ] No YouTube WebView/iframe is instantiated and zero YouTube network traffic occurs until the user taps `[▶ Play YouTube]` (lazy-loaded).
- [ ] Tapping `[▶ Play YouTube]` expands the 16:9 embedded `youtube_player_flutter ^11.0.0` player (`showFullscreenButton: false`, `autoPlayWhenVisible: false`) inline above the lyrics and switches the toggle button to `[📹 Hide video]` alongside a `[■ Stop]` button.
- [ ] Starting video playback keeps the video visible — it never auto-hides; hiding only occurs when the user manually taps `[📹 Hide video]`.
- [ ] Manually tapping `[📹 Hide video]` collapses the visual 16:9 container while keeping the player mounted so audio continues playing while reading/scrolling lyrics, and displays a gold-accented `[● Playing • Show video]` pill + `[■ Stop]` button.
- [ ] Tapping `[■ Stop]` stops playback, disposes/tears down the active player instance, and returns the control to its collapsed idle `[▶ Play YouTube]` state. (derived)
- [ ] For hymns with no mapped `videoId` (missing, omitted dead links, or unnumbered hymns where `hymnNumber == null`), the YouTube toggle and panel are completely hidden.
- [ ] Bottom `CueBar` (`Scaffold.bottomNavigationBar`) remains untouched and functional; `LyricsCanvas` does not watch any YouTube player Riverpod providers. (derived)

#### Navigation, Bilingual & Error Handling
- [ ] Switching language (**EN ↔ TL**) on the same hymn keeps active YouTube playback uninterrupted (player state keyed by `hymnId`, not language). (derived)
- [ ] Navigating to **Previous / Next hymn** or popping/leaving `ReaderScreen` stops and disposes the player and resets the next hymn to the collapsed/lazy state (never auto-loading the next hymn's video). (derived)
- [ ] When playback fails (device offline, network timeout, or YouTube error `100` / `101` / `150` / `153`), a compact inline error card displays with:
  - **Retry** (bypasses cache TTL to force a conditional `GET` of `hymn-youtube.json`, then reloads the player), and
  - **Report broken link** (opens the existing `ReportIssueSheet` pre-filled with the current hymn context). (derived)
- [ ] No `url_launcher` package is added to `pubspec.yaml`. (derived)

#### Verification & Quality Gates
- [ ] Unit/widget tests cover: JSON catalog parsing, `SharedPreferences` + `ETag` `304`/`200` caching & Retry force-refresh, lazy rendering (hidden when no video ID), manual Show/Hide/Stop state transitions, EN↔TL preservation, Prev/Next reset, and error-state Retry/Report actions. (derived)
- [ ] `flutter analyze --no-fatal-infos`, `flutter test`, and `flutter build web` all pass cleanly. (derived)
- [ ] Live web verification confirms inline expand/hide/stop/error flows in a browser, and physical Android APK verification (via PR `presby-hymns-apk` artifact) confirms audio continues cleanly when manually hidden on Android. (derived)

---

### Scope & Out-of-Scope

- **In scope:**
  - Static remote YouTube mapping JSON at `site/hymn-youtube.json` (deployed via existing GitHub Pages workflow) + optional `.env.example` entry for `YOUTUBE_LINKS_URL`.
  - Isolated YouTube player module (`lib/features/reader/youtube/`) using `youtube_player_flutter ^11.0.0` (Android + Web) integrated into `ReaderScreen` right below `SongControlsToolbar`.
  - `SharedPreferences` + `ETag`/SWR repository & Riverpod provider for fetching and caching `hymn-youtube.json`.
  - Inline error state wired to existing `ReportIssueSheet`.
  - Unit, widget, and Web live verification tests.
- **Out of scope:**
  - Offline audio/video downloading or caching of YouTube media streams.
  - Modifying `assets/db/hymns.db`, Drift tables, `AppDatabase.schemaVersion`, or `tool/build_content.dart`.
  - Modifying `CueBar` or implementing the Phase 2 MIDI/SoundFont Instrumental Player.
  - Adding `url_launcher` or an external "Open in YouTube" launcher.
  - Lock-screen / background audio playback when the app is minimized or screen is off.
  - Fullscreen video mode (`showFullscreenButton: false`, no `YoutubePlayerScaffold`).
  - Creating a `v*` release tag or publishing to Google Play Store.

---

### Ambiguities & Risks

1. **12 unverified/missing hymns pending before PR merge:** 5 hymns had placeholder links in the original sheet (`#123, #136, #146, #151, #164`) and 7 failed YouTube oEmbed (`#10, #19` returned `401` embed-disabled; `#62, #66, #152, #166, #170` returned `404` deleted/private). The user confirmed these will be filled/verified before PR merge; any still missing at merge time will simply be omitted from `site/hymn-youtube.json` (hiding the pill cleanly).
2. **Android `PlatformView` surface retention when hidden:** Keeping audio playing while visually collapsing a native Android WebView (`PlatformView`) can cause surface detachment on certain Android OEMs if `Offstage` or `0×0` sizing is used naively. Implementation must keep the `PlatformView` mounted in a non-zero clipped slot (or verified v11 layout) and **must be verified on a physical Android device** via the PR APK artifact.
3. **New dependency approval (`youtube_player_flutter ^11.0.0`):** Adding `youtube_player_flutter` to `pubspec.yaml` requires explicit user approval before running `flutter pub get` (per global Software Installation & Package Guard). Also verify `pubspec.yaml` SDK constraint (`sdk: ^3.13.5` vs `^3.14.0` if required by pub solver) and Android `minSdk >= 24`.
4. **YouTube ToS / Google Play distribution caveat:** Keeping YouTube audio playing while the video is hidden violates YouTube API ToS §III.E.4 (minimum visible `200×200 px` viewport). Acceptable for current GitHub Releases sideloaded APK + Web distribution, but would need to be revised (pause on hide or visible mini-player) if the app is ever submitted to Google Play Store.
5. **`ReportCategory` for broken links:** Existing `ReportIssueSheet` defaults hymn reports to `ReportCategory.typo` (`lib/features/report/models/report_models.dart`). Decide during implementation whether "Report broken link" pre-selects `ReportCategory.bug` (or adds a dedicated category — note that adding a new wire value would also require updating `report-api/` validation). Default: reuse existing `ReportCategory.bug` with pre-filled context so `report-api/` needs zero changes.

---

### Codebase-Aware Notes

- **Files expected to be modified:**
  - `pubspec.yaml` — add `youtube_player_flutter: ^11.0.0` (after explicit user approval); reuse existing `http: ^1.6.0`, `shared_preferences: ^2.5.6`, and `flutter_riverpod: ^3.4.3`.
  - `lib/features/reader/reader_screen.dart` — mount the isolated YouTube panel inline below `SongControlsToolbar`, keyed by `_currentHymnId` (so EN↔TL preserves playback while Prev/Next resets it); leave `CueBar` (`bottomNavigationBar`) and `LyricsCanvas` untouched.
  - `.env.example` — document optional `YOUTUBE_LINKS_URL` override alongside `REPORT_ENDPOINT`.
  - `.github/workflows/release.yml` / `.github/workflows/deploy-pages.yml` — verify default URL works out of the box without requiring a new GitHub Actions secret (since `site/hymn-youtube.json` is public and staged via `cp -r site/. _site/` in `.github/workflows/deploy-pages.yml`).
- **Net-new files expected:**
  - `site/hymn-youtube.json` — static remote mapping of `"<hymnNumber>" -> "<videoId>"` (161 validated active entries initially, plus any of the 12 replacements supplied before merge).
  - `lib/features/reader/youtube/` — self-contained "Disposable Island" module (repository + ETag/SWR `SharedPreferences` cache, Riverpod provider, and collapsible player widget + inline error card).
  - Unit & widget tests under `test/features/reader/youtube/`.
- **Existing code to reuse (do not reinvent):**
  - `lib/features/report/widgets/report_issue_sheet.dart` and `lib/features/report/models/report_models.dart` — reuse `ReportIssueSheet` for the "Report broken link" action.
  - `lib/core/theme/app_colors.dart` — Nordic Chapel palette (`primary`, `accent`, `accentSoft`, `accentText`, `surface`, `border`, `textMuted`).
  - `lib/core/utils/wakelock_helper.dart` — `ReaderScreen` already holds `safeSetWakelock(true)` while open, keeping the screen awake during playback.
  - `android/app/src/main/AndroidManifest.xml` — `android.permission.INTERNET` is already declared.
  - `web/index.html` — already clean with no restrictive CSP blocking YouTube iframes.
  - `android/app/build.gradle.kts` — already sets `minSdk = flutter.minSdkVersion` (24 on Flutter 3.50.1).
