# PBI-20261203 — Deployed Web Version (GitHub Pages)

- **Saved:** 2026-12-03
- **Source:** User request + design-grill decisions in session (no ticket ID; date fallback)

---

## PBI (verbatim)

> what i want is to have a deployed web version of this, so that people that dont want to install can access this, as also ther's no ios release for now

### Session clarifications & decisions (2026-12-03)

| # | Decision | User Answer / Selection | Spec section |
|---|---|---|---|
| 1 | Hosting & URL layout | Keep `site/index.html` at GitHub Pages root (`/`) and deploy the Flutter Web app to GitHub Pages at `/app/` (`--base-href /presby-hymns/app/`), linked from the landing page | Scope / Integration |
| 2 | Deployment trigger & branch | Production deploys automatically on every push to `main` (unfiltered, plus `workflow_dispatch`), matching `release.yml` and `AGENTS.md` (`develop` → `main` promotion); no separate staging URL for v1 | Integration / Acceptance |
| 3 | In-app error reporting on Web | Enable live anonymous report submission in CI using `REPORT_ENDPOINT` and `REPORT_CLIENT_KEY` GitHub Secrets; maintainer restricts `ALLOWED_ORIGINS` in Vercel `report-api` to `https://james2898.github.io` | Integration / NFR (Security) |
| 4 | Offline / PWA scope | Ship PWA-installable ("Add to Home Screen" with existing Nordic Chapel manifest & iOS meta tags) using Flutter's default web build output; full custom offline-first service worker verification deferred to follow-up | NFR / Scope |
| 5 | URL routing & deep links | Keep existing imperative `Navigator.push` navigation for v1; defer `go_router` / shareable deep-link URLs to a follow-up | Scope / UX |
| 6 | Mobile web & iOS Safari boot polish | Uncomment `viewport-fit=cover` and add a lightweight Nordic Chapel (`#F5F6F4` / `#2C3E50`) HTML/CSS loading indicator in `web/index.html` that hides on Flutter's first frame | AC / UX |
| 7 | Self-hosted CanvasKit | Pass `--no-web-resources-cdn` so GitHub Pages serves the entire web bundle from a single origin with zero third-party runtime fetches (`gstatic.com`) | NFR (Privacy / Reliability) |
| 8 | iOS Safari wake lock & tonic pitch cue | Guard unguarded `WakelockPlus` calls as silent best-effort no-ops when unsupported; accept the existing graceful `"Pitch cue unavailable on this device"` fallback for `.ogg` audio on iOS Safari in v1 (Safari-compatible audio format deferred to follow-up) | Edge / Error |
| 9 | Desktop wide-screen layout | Ship current responsive screens as-is for v1 (mobile-first); defer dedicated desktop max-width polish | Scope |
| 10 | `site/index.html` updates | Add an "Open Web App" CTA linking to `./app/`, add a brief iOS "Add to Home Screen" hint, and update the static `v0.1.0` fallback text to `v0.3.0`; leave remaining landing-page copy and footer `mailto:` for a separate site-refresh PR | Scope |

---

## Analysis

### Acceptance Criteria

**CI & GitHub Pages Deployment (`.github/workflows/deploy-pages.yml`)**
- [ ] `.github/workflows/deploy-pages.yml` triggers on every push to `main` (no `paths:` filter that could skip Flutter or `content/` changes) and on `workflow_dispatch`.
- [ ] The workflow sets up Flutter (`stable`, cached), runs `flutter pub get`, compiles/validates content via `dart run tool/build_content.dart`, and runs `flutter test` before building the web bundle. (derived)
- [ ] The workflow builds Flutter Web with `--release`, `--base-href /presby-hymns/app/`, `--no-web-resources-cdn`, and forwards `--dart-define=REPORT_ENDPOINT="$REPORT_ENDPOINT"` and `--dart-define=REPORT_CLIENT_KEY="$REPORT_CLIENT_KEY"` from GitHub Repository Secrets without failing when secrets are unset.
- [ ] The workflow assembles a single Pages artifact containing `site/` at the root (`/`), `build/web/` at `/app/`, and an empty `.nojekyll` file at the artifact root, then deploys it via `actions/upload-pages-artifact` and `actions/deploy-pages`. (derived)

**Web App Boot, iOS Safari & Runtime Resilience (`web/`, `lib/`)**
- [ ] `web/index.html` enables `<meta name="viewport" content="width=device-width, initial-scale=1.0, viewport-fit=cover">` so iOS standalone PWA respects notch and home-indicator safe areas.
- [ ] `web/index.html` displays a lightweight Nordic Chapel (`#F5F6F4` background, `#2C3E50` accent) HTML/CSS loading indicator while Flutter + `sqlite3.wasm` + `hymns.db` initialize, and removes/hides it automatically once Flutter renders its first frame (`flutter-first-frame`). (derived)
- [ ] `lib/features/reader/reader_screen.dart` and `lib/features/readings/presentation/reading_detail_screen.dart` guard `WakelockPlus.enable()` / `WakelockPlus.disable()` against synchronous exceptions and rejected futures (matching `catechism_detail_screen.dart`) so unsupported browsers / iOS Safari never surface unhandled errors. (derived)
- [ ] Loading the assembled static site locally at `/presby-hymns/` and `/presby-hymns/app/` successfully boots the Flutter Web app, loads `sqlite3.wasm` and `assets/db/hymns.db`, and allows browsing Hymns, Tugunang Pagbasa, Westminster Shorter Catechism, and opening the Report Issue sheet without console errors. (derived)

**Landing Page Integration (`site/index.html`)**
- [ ] `site/index.html` includes a prominent **"Open Web App"** CTA linking to `./app/` alongside the existing **"Download APK for Android"** CTA (both in the hero and header/download section as appropriate).
- [ ] `site/index.html` includes a brief, clear iOS / no-install hint explaining how iPhone/iPad users can open the Web App in Safari and use **Share → Add to Home Screen**.
- [ ] Static fallback version text in `site/index.html` is updated from `v0.1.0` to `v0.3.0` (preserving the existing dynamic GitHub Release fetch script).

**Standard Project Verification**
- [ ] `flutter analyze --no-fatal-infos`, `flutter test`, and `flutter build web --release --base-href /presby-hymns/app/ --no-web-resources-cdn` all pass cleanly. (derived)

---

### Scope & Out-of-Scope

- **In scope:**
  - Updating `.github/workflows/deploy-pages.yml` to build, test, assemble (`site/` + `app/` + `.nojekyll`), and deploy the Flutter Web app alongside the landing page on GitHub Pages.
  - Passing `REPORT_ENDPOINT` and `REPORT_CLIENT_KEY` secrets into the Flutter Web build.
  - Adding the Nordic Chapel HTML loading indicator and enabling `viewport-fit=cover` in `web/index.html`.
  - Guarding unguarded `WakelockPlus` calls in `reader_screen.dart` and `reading_detail_screen.dart` for web/iOS Safari resilience.
  - Adding the "Open Web App" CTA (`./app/`), iOS "Add to Home Screen" hint, and `v0.3.0` fallback version update in `site/index.html`.
  - Local verification of the combined subpath bundle (`/presby-hymns/` and `/presby-hymns/app/`).

- **Out of scope:**
  - Converting or bundling Safari-compatible audio (`.mp3`/`.m4a`/`.wav`) for tonic pitch cues in `cue_bar.dart` (iOS Safari `.ogg` limitation accepted with existing graceful snackbar fallback for v1).
  - Adding `go_router` or shareable deep-link URLs (keeps existing `Navigator.push` navigation).
  - Custom offline-first service worker rewrite or guaranteed offline caching verification beyond Flutter's default build + `web/manifest.json`.
  - Dedicated desktop/wide-screen max-width layout refactor.
  - Separate staging/preview web deployment for `develop` or PR branches.
  - Full marketing copy refresh of `site/index.html` (e.g., adding Responsive Readings / Catechism marketing sections, QR code redesign, or replacing the footer `mailto:maintainer@presbyhymns.local` link).
  - Modifying `report-api/` code (CORS already supports `ALLOWED_ORIGINS` and origin-less native Android requests).

---

### Ambiguities & Risks

1. **iOS Safari `.ogg` tonic pitch-cue limitation (accepted risk for v1):** `lib/features/reader/widgets/cue_bar.dart` line 51 loads `audio/cue/${keyRoot}4.ogg`. iOS Safari does not decode Ogg Vorbis in HTML5 `<audio>`, so iPhone/iPad musicians tapping the pitch cue will see the snackbar `"Pitch cue unavailable on this device"`. No crash occurs because `cue_bar.dart` catches playback errors, and Safari-compatible audio is deferred to a follow-up PBI.
2. **Manual Vercel `ALLOWED_ORIGINS` update required after deploy:** Because `--dart-define=REPORT_CLIENT_KEY` is bundled into client-side JS in a public web app, the maintainer must set `ALLOWED_ORIGINS=https://james2898.github.io` in the Vercel `report-api` project settings to restrict browser report submissions to the hosted origin. Verified in `report-api/api/report.ts` lines 148–151 that native Android APK requests (which omit `Origin`) continue to work.
3. **Subpath relative asset resolution (`/presby-hymns/app/`):** `lib/data/database/connection/connection_web.dart` line 8 loads `Uri.parse('sqlite3.wasm')` relatively, and `package_info_plus` fetches `version.json` relatively. Both rely on `<base href="/presby-hymns/app/">` and a trailing slash on `/app/`. Links in `site/index.html` must use `./app/` (with trailing slash), and local verification must test the exact `/presby-hymns/app/` mount path rather than root `/`.
4. **First-load payload size on mobile data:** With `--no-web-resources-cdn`, the self-hosted web bundle includes CanvasKit (~1.5 MB), `sqlite3.wasm` (742 KB), `assets/db/hymns.db` (996 KB), and Flutter JS/fonts. The loading splash in `web/index.html` mitigates perceived blank-screen wait time, and GitHub Pages serves static assets with gzip/brotli compression.
5. **No live preview until merged to `main`:** Because `deploy-pages.yml` deploys on push to `main` (and `workflow_dispatch`), the live GitHub Pages URL will only update after the PR to `develop` is promoted to `main`. Pre-merge verification relies on local static serving of the assembled `site/` + `app/` output.

---

### Codebase-Aware Notes

**Verified existing files to modify:**
- `.github/workflows/deploy-pages.yml` — Currently lines 1–40 only upload `./site` when `site/**` changes on `main`. Expand to install Flutter, run `dart run tool/build_content.dart` + `flutter test`, run `flutter build web --release --base-href /presby-hymns/app/ --no-web-resources-cdn` with `REPORT_ENDPOINT` / `REPORT_CLIENT_KEY` secrets, stage `site/` + `build/web/` (under `app/`) + `.nojekyll` into a combined directory, and deploy to GitHub Pages.
- `web/index.html` — Line 17 already has `<base href="$FLUTTER_BASE_HREF">`; line 33 has `viewport-fit=cover` commented out; lines 35–45 already have iOS PWA meta tags and Nordic Chapel favicon/manifest links. Uncomment `viewport-fit=cover` and add the lightweight HTML/CSS splash loader that hides on `flutter-first-frame`.
- `site/index.html` — Lines 2–39 contain the header and hero CTA ("Download APK for Android" + `v0.1.0`), lines 607–636 contain the download section (`v0.1.0`), and line 933 contains the dynamic release-tag JS script. Add the "Open Web App" CTA (`./app/`), iOS "Add to Home Screen" hint, and update `v0.1.0` fallback text to `v0.3.0`.
- `lib/features/reader/reader_screen.dart` — Lines 39 and 45 call `WakelockPlus.enable()` / `WakelockPlus.disable()` without error guards. Wrap using the safe helper pattern from `catechism_detail_screen.dart`.
- `lib/features/readings/presentation/reading_detail_screen.dart` — Lines 29 and 34 call `WakelockPlus.enable()` / `WakelockPlus.disable()` without error guards. Wrap using the same safe pattern.

**Existing patterns & files to reuse / verify (no changes needed):**
- `lib/features/catechism/presentation/catechism_detail_screen.dart` — Lines 40–47 (`_setWakelock`) already implement the exact `try { future.catchError((_) {}); } catch (_) {}` pattern to mirror in `reader_screen.dart` and `reading_detail_screen.dart`.
- `lib/data/database/connection/connection_web.dart` — Lines 6–30 already load `sqlite3.wasm` and `assets/db/hymns.db` into `InMemoryFileSystem` (`enableMigrations: false`).
- `lib/features/reader/widgets/cue_bar.dart` — Lines 48–68 already wrap `AudioPlayer.play` in `try/catch` with a snackbar fallback.
- `lib/features/report/services/report_service.dart` — Lines 10–18 and 64 already support `REPORT_ENDPOINT`, `REPORT_CLIENT_KEY`, and `kIsWeb` (`platform: 'web'`).
- `report-api/api/report.ts` — Lines 115–160 already implement `ALLOWED_ORIGINS` CORS while allowing native Android requests with no `Origin` header.
- `web/manifest.json` — Already configured with Nordic Chapel colors (`#F5F6F4` / `#2C3E50`), `"start_url": "."`, `"display": "standalone"`, and branded icons.
- `.github/workflows/release.yml` — Reference for Flutter setup (`subosito/flutter-action@v2`), `dart run tool/build_content.dart`, `flutter test`, and `REPORT_ENDPOINT` / `REPORT_CLIENT_KEY` secret passthrough.

**Net-new locations:**
- None required (unless extracting a tiny shared `safeSetWakelock` helper or adding a focused widget test for wakelock resilience in `test/`).
