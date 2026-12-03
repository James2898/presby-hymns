# Context Bundle — Deployed Web Version (GitHub Pages)

## Relevant Files

| File | Purpose |
|------|---------|
| `pbi-docs/PBI-20261203-deploy-web-version.md` | Product Backlog Item with settled product & architecture decisions |
| `AGENTS.md` | Project workflow, DB hygiene (`dart run tool/build_content.dart`), verification, and Nordic Chapel UI rules |
| `.github/workflows/deploy-pages.yml` | Existing Pages workflow (`actions/configure-pages@v5`, `actions/upload-pages-artifact@v3`, `actions/deploy-pages@v4` at lines `11-40`) to extend with Flutter checks, web release build, and combined staging |
| `.github/workflows/release.yml` | Reference Flutter CI workflow (`actions/checkout@v4`, `subosito/flutter-action@v2`, `flutter pub get`, `dart run tool/build_content.dart`, `flutter test`, `env:`-bound `REPORT_ENDPOINT`/`REPORT_CLIENT_KEY` at lines `21-53`) |
| `web/index.html` | Web entrypoint (`<base href="$FLUTTER_BASE_HREF">` at line `17`, commented `viewport-fit=cover` at line `33`, `flutter_bootstrap.js` at lines `36-45, 56`) |
| `web/manifest.json` | PWA manifest (`start_url`, Nordic Chapel `#F5F6F4` / `#2C3E50` branding, icons) |
| `site/index.html` | Static landing page (`v0.1.0` at lines `2, 11, 29, 607, 617, 923, 933`; `fetchLatestRelease()` at lines `928-943`; Tailwind classes `bg-primary`, `bg-surface-container`) |
| `lib/features/catechism/presentation/catechism_detail_screen.dart` | Existing guarded `WakelockPlus` reference implementation (lines `30, 35, 40-47`) |
| `lib/features/reader/reader_screen.dart` | Unguarded `WakelockPlus` call sites (lines `39, 45`) to harden |
| `lib/features/readings/presentation/reading_detail_screen.dart` | Unguarded `WakelockPlus` call sites (lines `29, 34`) to harden |
| `lib/features/reader/widgets/cue_bar.dart` | Tonic pitch cue widget with existing `"Pitch cue unavailable on this device"` snackbar fallback for unsupported `.ogg` browsers |
| `lib/features/report/services/report_service.dart` | Error reporting config (`REPORT_ENDPOINT`, optional `REPORT_CLIENT_KEY`, `isConfigured`, `kUnconfiguredReportHint`, `platform: 'web'` on `kIsWeb` at lines `10-21, 46-57, 64`) |
| `lib/data/database/connection/connection_web.dart` | Drift Web SQLite/WASM connection (`sqlite3.wasm` + `assets/db/hymns.db`, `enableMigrations: false`) |
| `pubspec.yaml` | Confirms local font bundling (`Space Grotesk`, `Source Serif 4`, `Inter` in `assets/fonts/`, lines `75-111`) and `wakelock_plus: 1.8.2` |

---

## Reuse Candidates

- **`catechism_detail_screen.dart:30,35,40-47` (`WakelockPlus` safe wrapper pattern):** Already guards `WakelockPlus` with `try { future.catchError((_) {}); } catch (_) {}`. Only 3 screens in `lib/` call `WakelockPlus` (`catechism_detail_screen.dart`, `reader_screen.dart`, `reading_detail_screen.dart`). Extract a tiny shared helper (e.g. `lib/core/utils/wakelock_helper.dart` `safeSetWakelock(bool enable)`) or reuse the pattern across all 3 screens, and test both synchronous and asynchronous failures via `wakelock_plus: 1.8.2`'s `@visibleForTesting wakelockPlusPlatformInstance`.
- **`ReportService` (`lib/features/report/services/report_service.dart:10-21,46-57,64`):** Already implements `--dart-define` reading for `REPORT_ENDPOINT` and optional `REPORT_CLIENT_KEY`, `isConfigured`, `kUnconfiguredReportHint` fallback (Submit disabled, Copy Report enabled), and `platform` returning `'web'` on `kIsWeb`.
- **`site/index.html` Tailwind tokens & release script (`lines 928-943`):** Reuse existing Tailwind classes (`bg-primary`, `bg-surface-container`, etc.) for the `"Open Web App"` CTA (`./app/`) and iOS `"Add to Home Screen"` hint; keep `fetchLatestRelease()` intact.
- **`.github/workflows/release.yml:21-53` CI setup:** Reuse `actions/checkout@v4`, `subosito/flutter-action@v2` (`channel: 'stable'`, `cache: true`), `flutter pub get`, `dart run tool/build_content.dart`, `flutter test`, and `env:`-bound `REPORT_ENDPOINT`/`REPORT_CLIENT_KEY` pattern.

---

## Patterns to Follow

- **Web Bootstrap & First-Frame Loader (`web/index.html:17,33,36-45,56`):** Keep `<base href="$FLUTTER_BASE_HREF">` and `flutter_bootstrap.js`. Uncomment line `33` (`viewport-fit=cover`). Flutter 3.50.1 emits `flutter-first-frame` on `window` (`platform_dispatcher.dart:817`); add a lightweight Nordic Chapel (`#F5F6F4` background, `#2C3E50` accent) HTML/CSS loader removed/hidden on `flutter-first-frame` (respecting `prefers-reduced-motion`).
- **Single-Origin Release Build:** All app fonts (`Space Grotesk`, `Source Serif 4`, `Inter`) are bundled locally in `assets/fonts/` (`pubspec.yaml:75-111`). Build with `flutter build web --release --base-href /presby-hymns/app/ --no-web-resources-cdn` (without `--wasm`, avoiding COOP/COEP issues on GitHub Pages) so CanvasKit and fonts are served single-origin with zero `gstatic.com` requests for `/app/`.
- **ReportService Behavior:** `isConfigured` is true whenever `REPORT_ENDPOINT` is a valid `http`/`https` URL (`REPORT_CLIENT_KEY` is optional). When `REPORT_ENDPOINT` is empty, Submit is disabled and Copy Report remains enabled with `kUnconfiguredReportHint`. `platform` returns `'web'` on `kIsWeb`.
- **Pages Staging Layout (`.github/workflows/deploy-pages.yml:11-40`):** Use `actions/configure-pages@v5`, `actions/upload-pages-artifact@v3`, and `actions/deploy-pages@v4`. Stage a combined artifact directory with `site/` at root, `build/web/` at `app/`, and an empty `.nojekyll` at root.
- **Branch & Worktree State:** Active branch is `deploy_web_version` in a dedicated worktree.

---

## Anti-Patterns Flagged

- **Do NOT interpolate `${{ secrets.* }}` inside `run:` strings (`BUG-014`):** Always bind `REPORT_ENDPOINT` and `REPORT_CLIENT_KEY` in the workflow step's `env:` block and pass `"$REPORT_ENDPOINT"` / `"$REPORT_CLIENT_KEY"` to `--dart-define`.
- **Do NOT pass `--wasm` to `flutter build web`:** Causes COOP/COEP header issues on GitHub Pages.
- **Do NOT leave unguarded `WakelockPlus.enable()` / `disable()` calls:** `reader_screen.dart:39,45` and `reading_detail_screen.dart:29,34` are currently unguarded and can throw synchronously or reject asynchronously on iOS Safari / HTTP web contexts.
- **Do NOT corrupt minified lines in `site/index.html`:** Static `v0.1.0` appears at 7 lines (`2`, `11`, `29`, `607`, `617`, `923`, `933`); lines `2` and `923` are minified single lines — edit carefully and keep `fetchLatestRelease()` (`928-943`) intact.
- **Do NOT commit accidental `assets/db/hymns.db` churn (`BUG-015`):** Restore `assets/db/hymns.db` to `HEAD` after running `dart run tool/build_content.dart` locally since `content/` and DB schema are unchanged.

---

## MEMORY.md Notes

- **`BUG-010` / `BUG-015`:** Run `dart run tool/build_content.dart` before `flutter test` locally, then restore `assets/db/hymns.db` to `HEAD` before committing when `content/` and DB schema are unchanged to avoid non-deterministic binary DB churn.
- **`BUG-014`:** Bind `REPORT_ENDPOINT` and `REPORT_CLIENT_KEY` secrets in the GitHub Actions step `env:` block rather than interpolating `${{ secrets.* }}` directly inside `run:` strings.
- **`GUARD-003`:** Default feature/fix PR target is `develop`; production GitHub Pages deploys from `main` after `develop` -> `main` promotion.
- **`GUARD-009`:** Preserve Nordic Chapel branding (`#F5F6F4` / `#2C3E50`, `assets/images/app_logo.png`) across `web/manifest.json`, `web/favicon.png`, and `web/icons/*`.
- **`GUARD-010`:** Serve compiled `build/web` / staged output via `python3 -m http.server` (restarting the server after any `flutter build web` rebuild) rather than `flutter run -d web-server` (DWDS).
- **`GUARD-011`:** `report-api/` requires `ALLOWED_ORIGINS=https://james2898.github.io` and a fresh Vercel production redeploy as a manual operational release step outside code changes.
