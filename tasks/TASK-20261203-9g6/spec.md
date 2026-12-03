# Spec — Deployed Web Version (GitHub Pages)

## Feature Summary
Deploy a public, mobile-friendly Flutter Web version of Presby Hymns to GitHub Pages at `/presby-hymns/app/` alongside the existing static landing page at `/presby-hymns/`, enabling iOS users and anyone who prefers not to install the Android APK to browse hymns, Tugunang Pagbasa (Responsive Readings), Westminster Shorter Catechism, and submit anonymous issue reports directly from a browser or an iOS/mobile Home Screen PWA shortcut.

## Acceptance Criteria
1. **AC-1 (CI Workflow Triggers & Quality Gates):** `.github/workflows/deploy-pages.yml` triggers on every `push` to `main` (without `paths:` filters that could skip `lib/`, `web/`, `site/`, or `content/` changes) and on `workflow_dispatch`, sets up Flutter (`stable`, cached via `subosito/flutter-action@v2`), runs `flutter pub get`, `dart run tool/build_content.dart`, `flutter analyze --no-fatal-infos`, and `flutter test`, and aborts deployment if any check fails.
2. **AC-2 (Secure Secret Injection & Web Release Build):** `.github/workflows/deploy-pages.yml` binds `REPORT_ENDPOINT` and `REPORT_CLIENT_KEY` GitHub Repository Secrets in the build step's `env:` block (never interpolating `${{ secrets.* }}` directly inside `run:` strings) and builds Flutter Web via `flutter build web --release --base-href /presby-hymns/app/ --no-web-resources-cdn --dart-define=REPORT_ENDPOINT="$REPORT_ENDPOINT" --dart-define=REPORT_CLIENT_KEY="$REPORT_CLIENT_KEY"`, succeeding even if those secrets are unset/empty.
3. **AC-3 (Combined GitHub Pages Artifact & Deployment):** `.github/workflows/deploy-pages.yml` configures GitHub Pages `permissions` and `concurrency`, stages a clean artifact directory containing `site/` at artifact root (`/`), `build/web/` at `/app/`, and an empty `.nojekyll` file at artifact root, and deploys it via `actions/upload-pages-artifact` and `actions/deploy-pages`.
4. **AC-4 (Self-Hosted Single-Origin Web Bundle):** Building with `--base-href /presby-hymns/app/ --no-web-resources-cdn` emits `build/web/index.html` with `<base href="/presby-hymns/app/">` and bundles CanvasKit and web renderer assets inside `build/web/` so loading `/presby-hymns/app/` makes zero third-party runtime requests to `gstatic.com` or external CDNs (font/asset bundling confirmed during context reconciliation).
5. **AC-5 (Mobile Web Viewport & Safe Areas):** `web/index.html` uncomments/enables `<meta name="viewport" content="width=device-width, initial-scale=1.0, viewport-fit=cover">` so iOS Safari and standalone Home Screen PWA mode respect device notch and home-indicator safe areas.
6. **AC-6 (Nordic Chapel Boot Loading Indicator):** `web/index.html` displays a lightweight HTML/CSS loading indicator styled with Nordic Chapel palette colors (`#F5F6F4` background, `#2C3E50` accent) while Flutter, `sqlite3.wasm`, and `assets/db/hymns.db` initialize, and automatically removes or hides the indicator (leaving zero pointer-blocking overlay) when Flutter emits `flutter-first-frame`.
7. **AC-7 (PWA Metadata & Branded Assets):** `web/manifest.json`, `web/favicon.png`, and `web/icons/Icon-*.png` preserve Nordic Chapel branding (`#F5F6F4` / `#2C3E50`, icons from `assets/images/app_logo.png`) and relative `"start_url"` configuration so iOS Safari **Share → Add to Home Screen** and browser PWA installs launch cleanly at `/presby-hymns/app/`.
8. **AC-8 (Web & iOS Safari Wakelock Resilience):** `lib/features/reader/reader_screen.dart` and `lib/features/readings/presentation/reading_detail_screen.dart` (plus any other `WakelockPlus` callers found in `context.md`) guard `WakelockPlus.enable()` and `WakelockPlus.disable()` against both synchronous exceptions and rejected async futures (matching `lib/features/catechism/presentation/catechism_detail_screen.dart`), behaving as silent best-effort no-ops on unsupported browsers/contexts.
9. **AC-9 (Tonic Pitch Cue Audio Fallback):** On browsers that cannot decode `.ogg` audio files (including iOS Safari), tapping the tonic pitch cue button in `cue_bar.dart` catches the playback failure cleanly and displays the existing `"Pitch cue unavailable on this device"` snackbar with zero uncaught errors or UI freeze.
10. **AC-10 (End-to-End Subpath Web Runtime Verification):** Serving the assembled static Pages output (`site/` at `/presby-hymns/`, `build/web/` at `/presby-hymns/app/`) via `python3 -m http.server` loads `/presby-hymns/app/` cleanly with zero browser console errors or failed fetches (`sqlite3.wasm`, `assets/db/hymns.db`, `version.json`), and supports browsing/viewing Hymns, Tugunang Pagbasa, Westminster Shorter Catechism, and opening the Report Issue sheet.
11. **AC-11 (In-App Error Reporting Build-Time Wiring & Fallback):** When compiled with non-empty `REPORT_ENDPOINT` and `REPORT_CLIENT_KEY`, the Report Issue sheet enables live submission (`platform: 'web'`); when either define is unset/empty, the Report Issue sheet safely disables submission with `<must match existing ReportService/sheet convention — see context.md "Patterns to Follow">` without crashing.
12. **AC-12 (Landing Page "Open Web App" CTA):** `site/index.html` adds a prominent **"Open Web App"** CTA linking to `./app/` alongside **"Download APK for Android"** (in the hero and download sections matching the existing landing-page design), and clicking it from `/presby-hymns/` navigates to `/presby-hymns/app/`.
13. **AC-13 (Landing Page iOS / No-Install Hint):** `site/index.html` includes a concise hint explaining that iPhone/iPad and no-install users can open the Web App in Safari and use **Share → Add to Home Screen**.
14. **AC-14 (Landing Page Version Fallback & Release Script):** `site/index.html` updates static fallback version text from `v0.1.0` to `v0.3.0` while keeping the existing dynamic GitHub Release fetch script intact.
15. **AC-15 (Local Check & DB Hygiene):** Running `dart run tool/build_content.dart` (restoring `assets/db/hymns.db` to `HEAD` afterward if `content/` and DB schema did not change), `flutter analyze --no-fatal-infos`, `flutter test`, and `flutter build web --release --base-href /presby-hymns/app/ --no-web-resources-cdn` all pass cleanly.

## Out of Scope
- Converting or bundling Safari-compatible audio (`.mp3`, `.m4a`, or `.wav`) for tonic pitch cues in `cue_bar.dart` (existing `"Pitch cue unavailable on this device"` snackbar fallback accepted for v1).
- Migrating `Navigator.push` to `go_router` or adding shareable deep-link URLs.
- Writing a custom offline-first service worker or guaranteeing full offline caching verification beyond Flutter's default build output and `web/manifest.json`.
- Refactoring screens for dedicated desktop/wide-screen max-width layouts (mobile-first responsive layout shipped as-is).
- Adding a separate staging or PR preview web deployment for `develop` or feature branches.
- Full marketing copy refresh of `site/index.html` (adding Readings/Catechism sections, QR redesign, or replacing footer `mailto:` link).
- Modifying `report-api/` backend code (manual Vercel `ALLOWED_ORIGINS=https://james2898.github.io` configuration + production redeploy is an operational release step outside code changes).

## Fallback Behaviors
- **Missing `REPORT_ENDPOINT` / `REPORT_CLIENT_KEY` secrets (CI fork or local build without `.env.local`):** `flutter build web` must succeed with empty defines; the Report Issue sheet must degrade safely (`<must match existing ReportService/sheet fallback — see context.md "Patterns to Follow">`) rather than enabling broken requests or throwing uncaught errors.
- **Unsupported `WakelockPlus` (iOS Safari, HTTP LAN preview, or browser without Screen Wake Lock API):** Entering or leaving hymn and reading detail screens silently swallows synchronous and asynchronous `WakelockPlus` failures with zero visible error or UI breakage.
- **Unsupported `.ogg` audio codec (iOS Safari):** Tapping the tonic pitch cue displays `"Pitch cue unavailable on this device"` snackbar via existing `try/catch` handling.
- **GitHub API rate limit / offline release fetch on `site/index.html`:** The landing page displays the updated static fallback version `v0.3.0` and keeps both **"Open Web App"** (`./app/`) and APK download links usable.

## Edge Cases
- **Subpath Trailing Slash & Relative Asset Fetches:** `sqlite3.wasm`, `assets/db/hymns.db`, and `version.json` resolve relative to `<base href="/presby-hymns/app/">`. All landing page links must use `./app/` (with trailing slash), and local HTTP testing must mount the combined folder under `/presby-hymns/` rather than serving `build/web/` at root `/`.
- **Browser Reload / History Under Imperative Navigation:** Reloading the browser while on a pushed screen resets to the Home screen at `/presby-hymns/app/` cleanly without 404 errors.
- **Boot Loader Lifecycle & Reduced Motion:** The HTML/CSS loading indicator must dismiss on `flutter-first-frame` even on fast cached reloads (not trapping clicks), and respect `prefers-reduced-motion` for any spinner animation.
- **Non-Deterministic DB Rebuild Churn (`BUG-015`):** Running `dart run tool/build_content.dart` locally before `flutter test` can dirty `assets/db/hymns.db`; if `content/` and DB schema are untouched, restore `assets/db/hymns.db` to `HEAD` before committing.
- **Cross-Origin Report API Verification:** Production `ALLOWED_ORIGINS=https://james2898.github.io` (with fresh Vercel redeploy per `GUARD-011`) restricts browser submissions to GitHub Pages origin, so live end-to-end submission from `localhost` should either use `--dart-define-from-file=.env.local` against a permitted local/dev configuration or verify request formatting/UI state locally while post-merge production verifies live GitHub Pages origin submission.

## Verification Plan
1. **Automated Static & Unit/Widget Checks:**
   - `dart run tool/build_content.dart` (then check `git status` and restore `assets/db/hymns.db` to `HEAD` if untouched).
   - `flutter analyze --no-fatal-infos` — zero warnings/errors.
   - `flutter test` — all existing tests plus new/updated widget/unit tests covering `WakelockPlus` error resilience in `reader_screen.dart` and `reading_detail_screen.dart` pass.
2. **Release Web Subpath Build Check:**
   - Run `flutter build web --release --base-href /presby-hymns/app/ --no-web-resources-cdn` (and test with `--dart-define-from-file=.env.local` if available).
   - Inspect `build/web/index.html` to confirm `<base href="/presby-hymns/app/">`, `viewport-fit=cover`, Nordic Chapel loader markup/listener, and confirm CanvasKit assets are bundled inside `build/web/`.
3. **Combined Local Static Staging & Playwright / Live Verification:**
   - Stage `<temp-staging>/presby-hymns/` containing `site/` at root, `build/web/` at `app/`, and empty `.nojekyll` at root.
   - Serve `<temp-staging>` via `python3 -m http.server 8080 --directory <temp-staging> --bind 0.0.0.0` (or `:8081` for `@live-verifier`), restarting the server after any rebuild (`GUARD-010`).
   - Verify `/presby-hymns/`: **"Open Web App"** CTA (`./app/`), iOS **Share → Add to Home Screen** hint, `v0.3.0` fallback version, and clicking **"Open Web App"** navigates to `/presby-hymns/app/`.
   - Verify `/presby-hymns/app/`: loading indicator appears initially and disappears upon first frame; zero console errors; zero third-party `gstatic.com` requests; `sqlite3.wasm` and `assets/db/hymns.db` load cleanly; browse Hymns, Readings, Catechism, and open Report Issue sheet across mobile (`390x844`) and desktop (`1280x800`) viewports.
4. **Post-Merge Production Smoke Check (After `develop` -> `main` PR Merge):**
   - Confirm `.github/workflows/deploy-pages.yml` passes on `main`.
   - Confirm maintainer sets `ALLOWED_ORIGINS=https://james2898.github.io` and `REPORT_ENDPOINT` / `REPORT_CLIENT_KEY` secrets and triggers fresh Vercel production redeploy (`GUARD-011`).
   - Verify `https://james2898.github.io/presby-hymns/` and `https://james2898.github.io/presby-hymns/app/` on desktop and iOS Safari (including Share → Add to Home Screen launch and pitch-cue graceful snackbar).

## Resolved Ambiguities
- Hosting layout (`/presby-hymns/` landing page + `/presby-hymns/app/` Flutter Web) → Resolved from `pbi-docs/PBI-20261203-deploy-web-version.md` Decision #1.
- Deployment trigger (`push` to `main` unfiltered + `workflow_dispatch`, no staging URL) → Resolved from PBI Decision #2 and `AGENTS.md` / `GUARD-003` (`develop` → `main` promotion).
- In-app error reporting secrets & Vercel origin restriction → Resolved from PBI Decision #3, `BUG-014` (env binding in CI), and `GUARD-011` (public Vercel deployment + redeploy after env changes).
- PWA / offline scope (default Flutter output + existing manifest/meta tags; custom SW deferred) → Resolved from PBI Decision #4 and `GUARD-009` (Nordic Chapel branding).
- Navigation & desktop layout (keep `Navigator.push` and mobile-first responsive UI) → Resolved from PBI Decisions #5 and #9.
- Boot polish & single-origin CanvasKit (`viewport-fit=cover`, Nordic Chapel loader on `flutter-first-frame`, `--no-web-resources-cdn`) → Resolved from PBI Decisions #6 and #7.
- iOS Safari `WakelockPlus` and `.ogg` pitch cue behavior (silent best-effort wakelock no-op; existing snackbar fallback) → Resolved from PBI Decision #8.
- Landing page `site/index.html` scope (`./app/` CTA, iOS Safari hint, `v0.1.0` → `v0.3.0`) → Resolved from PBI Decision #10.
- Local verification server (`python3 -m http.server` serving compiled output rather than DWDS `flutter run -d web-server`) → Resolved from `AGENTS.md` and `GUARD-010`.
- Content DB build hygiene during local test runs → Resolved from `BUG-010` and `BUG-015` (run `dart run tool/build_content.dart` before `flutter test`, restore `assets/db/hymns.db` to `HEAD` when content/schema unchanged).
