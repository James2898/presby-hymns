# Presby Hymns — Agent Guidelines

## Git & PR Workflow
- **Remote push authorization:** Never run `git push` without explicit user permission. Stage and commit locally only until the user tests and approves pushing.
- **Branch & PR target:** Default feature/fix PR target is `develop`. Releases promote `develop` → `main` via PR on GitHub. Never merge feature branches directly into local `main` or `develop` without an explicit manual override from the user.
- **Branch before editing:** Create or switch to a work branch before editing tracked files (do not edit directly on `main` or `develop`).
- **Scope isolation:** Stage only files belonging to the active task. Never run `git checkout <file>`, `git restore`, or `git reset` on files you did not modify in the current session. List any remaining unstaged/untracked files in your commit report.
- **PR assignment:** Always assign PRs to `@me` (`--assignee "@me"`) upon creation.

## Development, Content & Verification
- **Content DB pipeline:** Run `dart run tool/build_content.dart` before `flutter test` whenever `content/` or `raw_content/` changes. When `assets/db/hymns.db` is updated, increment `kAppDbVersion` in `lib/data/database/connection/connection_native.dart` in the same commit; when Drift tables change, keep `tool/build_content.dart` DDL and `PRAGMA user_version` in sync with `AppDatabase.schemaVersion` (required because `connection_web.dart` sets `enableMigrations: false`).
- **Standard checks:**
  - `flutter analyze --no-fatal-infos`
  - `flutter test`
  - `flutter build web`
- **Web preview & automated live verification:** Prefer serving compiled `build/web` statically (`python3 -m http.server 8080 --directory build/web --bind 0.0.0.0`, or `:8081` for `@live-verifier`) for both multi-device LAN preview and Playwright so clients avoid `flutter run -d web-server` (DWDS) single-client stalls and 1,800+ DDC module loads. Always restart `http.server` after re-running `flutter build web` (which recreates the `build/web` directory inode), and reserve `flutter run -d web-server` for single-browser hot-reload sessions.

## Android APK & Release Tag Gate
- Do not assume a local Android SDK is installed (`flutter build apk` / `flutter doctor`); standard Android verification uses the `presby-hymns-apk` artifact built on PRs by `.github/workflows/release.yml`.
- **Version bumps:** When bumping a release version (typically after physical Android APK verification, before merging `develop` → `main` and tagging `v*`), update `pubspec.yaml` (`version: X.Y.Z+N`), consolidate `[Unreleased]` entries in `CHANGELOG.md`, and update static fallback `vX.Y.Z` strings in `site/index.html` (leaving mock version strings in `test/` and `report-api/tests/` untouched).
- **Release tags:** Never create or push a `v*` release tag without separate, explicit user confirmation after the candidate APK is verified on a physical Android device and the PR is merged.

## UI Consistency Conventions
- **List card numbers:** Render plain bold `Space Grotesk` `32px` (`w700`) numbers inside `SizedBox(width: 44, height: 48)` with `FittedBox(fit: BoxFit.scaleDown)` — no background fill, border, or `NO.`/`Q` prefix.
- **Bilingual viewers & sheets:** Reuse the segmented `English | Tagalog` pill (`AppColors.surfaceSubtle` track, `AppColors.primary` active pill) inside `AppBar.title` for bilingual detail viewers and inline in the top header row (opposite the close button, keeping vertical height compact) for user-facing modals/sheets, auto-defaulting to Tagalog when launched from Tagalog contexts.
- **Boundary navigation buttons:** At the first or last item of a sequential viewer, keep the top AppBar `<`/`>` chevron disabled (`onPressed: null`) and omit the invalid bottom `OutlinedButton` (no disabled `"First ..."` / `"Last ..."` placeholders).
- **Home screen & web branding:** `HomeScreen` omits the top `AppBar` (wrap body in `SafeArea`, since `HeroBanner` already displays `PRESBYTERIAN HYMNS`) and renders uniform `CatalogCard`s with no count metadata rows. Keep `web/favicon.png`, `web/icons/*`, and `web/manifest.json` branded from `assets/images/app_logo.png` using Nordic Chapel colors (`#F5F6F4` / `#2C3E50`).
