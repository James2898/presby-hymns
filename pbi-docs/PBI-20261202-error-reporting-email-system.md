# PBI-20261202 — Anonymous In-App Error Reporting & Private Email Relay System

- **Saved:** 2026-12-02
- **Source:** User request + brainstorming & architecture decisions in session (no ticket ID; date fallback)

---

## PBI (verbatim)

> i want to have a report system like for mistakes or anythignregarding this, it will send to my personal email or email that i can read cause i dont want to share my personal email

### Session clarifications & decisions (2026-12-02)

| # | Decision | User Answer / Selection | Spec section |
|---|---|---|---|
| 1 | Entry points | All content detail screens (Hymns, Tugunang Pagbasa, Westminster Shorter Catechism — auto-fills item context) + Home screen general "Report an Issue / Feedback" entry (for app bugs or general suggestions) | Scope / AC |
| 2 | Hosting / relay platform | Vercel Serverless Function (`will use vercel,`) | Backend / Integration |
| 3 | Email delivery transport | Resend API (free 3,000/mo, no custom domain needed, pure `fetch` with zero runtime npm deps) | Backend / Integration |
| 4 | Repo placement | Monorepo `report-api/` folder inside this public repo with zero secrets/emails/URLs in Git (Vercel Root Directory = `report-api`, secrets in Vercel Env Vars & GitHub Actions Secrets) | Architecture / Security |
| 5 | Optional user reply-email field | `1. omit` — omit the optional email field; keep reports 100% anonymous and one-way | Scope / AC / Privacy |

---

## Analysis

### Acceptance Criteria

**Privacy & Security**
- [ ] The maintainer's personal email address never appears anywhere in the repository, compiled Flutter web bundle, Android APK, or user-visible UI.
- [ ] No Resend API key or server-side secret is committed to Git or bundled into the Flutter client.
- [ ] Reports are strictly one-way and anonymous: the in-app report form has no email/contact input field and collects no analytics, tracking IDs, or personal user data.
- [ ] The Vercel API handler validates payload schema/lengths, drops honeypot-filled requests silently (`200 OK` without sending email), enforces optional `X-Report-Key` matching when `REPORT_CLIENT_KEY` is configured, applies burst IP rate limiting, and HTML-escapes all user-supplied content before rendering the email body. (derived)

**Vercel + Resend Relay Backend (`report-api/`)**
- [ ] `report-api/api/report.ts` exports Web Standard named `POST` and `OPTIONS` handlers on Vercel's default Node.js runtime (no `runtime = 'edge'`, no default export, zero runtime npm dependencies). (derived)
- [ ] `POST /api/report` accepts a structured JSON payload (`targetType`, `category`, `message`, `website` honeypot, `context`, `appVersion`, `platform`) and forwards a formatted plain-text + HTML email via `fetch('https://api.resend.com/emails')` to `process.env.REPORT_TO_EMAIL` using `process.env.RESEND_API_KEY`.
- [ ] `OPTIONS /api/report` and `POST /api/report` return appropriate CORS headers respecting `ALLOWED_ORIGINS` for Flutter Web while allowing native Android requests (which omit `Origin`). (derived)
- [ ] `report-api/.env.example` and `report-api/README.md` document all required/optional environment variables (`RESEND_API_KEY`, `REPORT_TO_EMAIL`, `REPORT_FROM_EMAIL`, `REPORT_CLIENT_KEY`, `ALLOWED_ORIGINS`) and Vercel Root Directory deployment steps. (derived)

**In-App Report Sheet (`lib/features/report/`)**
- [ ] A single reusable `ReportIssueSheet` modal bottom sheet matches the Nordic Chapel palette (`AppColors.primary`, `AppColors.canvasEn`, `Space Grotesk` / `Inter`) and displays:
  - A read-only context summary showing the exact screen/item metadata.
  - Category selection chips (`Typo / Wrong Text`, `Wrong Chords / Key`, `App Bug`, `Suggestion`) with a sensible default per entry point.
  - A required description field with client-side validation (minimum 5 trimmed characters, maximum 2,000 characters).
  - Submit button with in-flight loading state that prevents duplicate submissions.
- [ ] Submitting a valid report sends an HTTPS `POST` to `REPORT_ENDPOINT` (configured via `--dart-define=REPORT_ENDPOINT=...`, plus optional `REPORT_CLIENT_KEY`), automatically attaching app version (`package_info_plus`) and platform.
- [ ] On HTTP `200` success, the sheet closes and displays a floating confirmation `SnackBar`. (derived)
- [ ] Offline / network failure / rate-limited / unconfigured-endpoint handling: the user's typed description is preserved (not wiped), a clear inline status message is displayed, and both **Retry** and **Copy Report** (clipboard fallback with formatted plain-text report, without exposing any private email) are available. (derived)

**Entry Points & Auto-Captured Context**
- [ ] **Hymn Reader** (`ReaderHeader`): Tapping `⋮` → `Report a problem` opens `ReportIssueSheet` (replacing the legacy `mailto:` flow) pre-filled with hymn number (or `"Unnumbered"`), language (`EN`/`TL`), title, sounding key, original key, and capo.
- [ ] **Tugunang Pagbasa Detail** (`ReadingDetailScreen`): `AppBar.actions` includes a matching `⋮` → `Report a problem` overflow menu after the `<` / `>` chevrons that opens `ReportIssueSheet` pre-filled with reading number, title, and scripture reference.
- [ ] **Westminster Shorter Catechism Detail** (`CatechismDetailScreen`): `AppBar.actions` includes a matching `⋮` → `Report a problem` overflow menu after the `<` / `>` chevrons that opens `ReportIssueSheet` pre-filled with question number and active language (`EN`/`TL`).
- [ ] **Home Screen** (`HomeScreen`): Includes an understated general `"Report a Mistake or Bug"` entry below the catalog cards (preserving the no-`AppBar` layout and uniform `CatalogCard` design) that opens `ReportIssueSheet` with `General App Feedback` context.

**Platform, Build & Verification**
- [ ] `android/app/src/main/AndroidManifest.xml` declares `<uses-permission android:name="android.permission.INTERNET" />` so HTTPS submissions work in Android release APKs. (derived)
- [ ] `.github/workflows/release.yml` forwards `--dart-define=REPORT_ENDPOINT=${{ secrets.REPORT_ENDPOINT }}` and `--dart-define=REPORT_CLIENT_KEY=${{ secrets.REPORT_CLIENT_KEY }}` to `flutter build apk --release` without failing when secrets are empty. (derived)
- [ ] Unit tests cover `ReportService` (success, network/offline error, `429` rate limit, `5xx`/server error, unconfigured endpoint, plain-text formatter) and `ReportContext` serialization. (derived)
- [ ] Widget tests cover `ReportIssueSheet` validation, submission states, clipboard fallback, absence of any email input field, and entry-point wiring across Home, Hymn Reader, Reading Detail, and Catechism Detail. (derived)
- [ ] `flutter analyze --no-fatal-infos`, `flutter test`, and `flutter build web` all pass cleanly. (derived)

---

### Scope & Out-of-Scope

- **In scope:**
  - Reusable Flutter reporting module (`lib/features/report/`) with typed models, `ReportService`, and `ReportIssueSheet`.
  - Wiring report entry points into Hymn Reader, Tugunang Pagbasa Detail, Westminster Shorter Catechism Detail, and Home Screen.
  - Replacing the legacy `mailto:maintainer@presbyhymns.local` behavior in `ReaderHeader`.
  - Standalone Vercel Function relay (`report-api/`) forwarding validated reports to the maintainer's email via Resend.
  - Android `INTERNET` permission in `AndroidManifest.xml` and `--dart-define` secret passthrough in `.github/workflows/release.yml`.
  - Unit and widget test coverage for the reporting flow.

- **Out of scope:**
  - Optional user contact / reply-email input field (explicitly omitted by user decision).
  - Updating the GitHub Pages landing site (`site/index.html` line 923 still has the placeholder `mailto:` link — not selected in scope).
  - Persisting reports in Supabase, GitHub Issues, or building an admin/triage dashboard.
  - Offline background retry queue (local persistence of unsent reports across app restarts); simple in-sheet Retry + Copy Report fallback is used instead.
  - Screenshot or file attachment uploads.
  - Automatic crash/error telemetry (e.g., Sentry) — reporting is strictly user-initiated.

---

### Ambiguities & Risks

1. **External deployment & secret setup required before live emails work:** The PR provides `report-api/` and the `--dart-define` build wiring, but the maintainer must still (a) create a free Resend account, (b) import the repo in Vercel with Root Directory `report-api` and set `RESEND_API_KEY` + `REPORT_TO_EMAIL`, and (c) add `REPORT_ENDPOINT` (and optional `REPORT_CLIENT_KEY`) to GitHub Repository Secrets before CI release APKs send real reports.
2. **Resend `onboarding@resend.dev` recipient restriction:** Without verifying a custom sending domain in Resend, `onboarding@resend.dev` can only deliver to the exact email address registered to the Resend account. If the maintainer ever wants to route reports to a different or shared inbox later, a custom domain must be verified in Resend and `REPORT_FROM_EMAIL` updated.
3. **New Flutter package (`http`) requires explicit user approval:** `pubspec.yaml` does not currently include `http`. Cross-platform HTTPS `POST` (Android + Flutter Web) requires adding `http` (since `dart:io` `HttpClient` is unavailable on Web). Per workspace package guard rules, explicit user approval must be obtained before modifying `pubspec.yaml` / running `flutter pub get`.
4. **Unused `url_launcher` & existing architecture docs:** Currently `url_launcher` is only imported in `lib/features/reader/widgets/reader_header.dart`. Removing `mailto:` leaves `url_launcher` unused in `lib/` (decide whether to keep it in `pubspec.yaml` for future external links or remove it), and `docs/01-project-overview.md` / `docs/02-technical-architecture.md` currently specify `mailto:` as the sole network feature — clarify whether to update those docs in the same PR.
5. **Serverless in-memory rate limit caveat:** In-memory per-IP rate limiting inside a Vercel Function resets on cold starts and is per warm instance. This is sufficient for casual spam on a church hymnal, and can be reinforced later with a zero-code Vercel Firewall rate-limit rule if needed.
6. **Flutter Web CORS configuration:** If `ALLOWED_ORIGINS` is set restrictively on Vercel without including local preview origins (or the live web URL), browser preflight requests from Flutter Web will fail. Local testing should document setting `ALLOWED_ORIGINS` appropriately or testing against `vercel dev`.

---

### Codebase-Aware Notes

**Verified existing files to modify:**
- `lib/features/reader/widgets/reader_header.dart` — Lines 40–90 contain the existing `_handleReport` (`mailto:maintainer@presbyhymns.local` + `Clipboard` fallback) and lines 155–174 contain the `PopupMenuButton` with `Report a problem`. Replace `_handleReport` to invoke `showReportIssueSheet` with `ReportContext.hymn(...)`.
- `lib/features/reader/reader_screen.dart` — Lines 116–129 construct `ReaderHeader` with `currentLang`, `hymnNumber`, `hymnTitle`, `soundingKey`, `originalKey`, `capo`; already passes all hymn context needed (no new props required unless hymn ID is also desired).
- `lib/features/readings/presentation/reading_detail_screen.dart` — Lines 154–201 define the `AppBar` with `<` / `>` chevrons in `actions` and no overflow menu; add a `PopupMenuButton` matching `ReaderHeader` using `reading.number`, `reading.title`, and `reading.scriptureReference`.
- `lib/features/catechism/presentation/catechism_detail_screen.dart` — Lines 173–240 define the `AppBar` with `English | Tagalog` pill and `<` / `>` chevrons in `actions` and no overflow menu; add a matching `PopupMenuButton` using `question.number` and `language`.
- `lib/features/home/presentation/home_screen.dart` — Lines 43–113 render the AppBar-free `SafeArea` + `SingleChildScrollView` with `HeroBanner`, `SearchBarWidget`, and 3 uniform `CatalogCard`s; place the general report action unobtrusively below the 3rd `CatalogCard` so `AGENTS.md` Home conventions remain intact.
- `android/app/src/main/AndroidManifest.xml` — Lines 1–45 currently have **no** `android.permission.INTERNET` declaration; add `<uses-permission android:name="android.permission.INTERNET" />` under `<manifest>`.
- `.github/workflows/release.yml` — Line 46 runs `flutter build apk --release`; extend with `--dart-define=REPORT_ENDPOINT=${{ secrets.REPORT_ENDPOINT }}` and `--dart-define=REPORT_CLIENT_KEY=${{ secrets.REPORT_CLIENT_KEY }}`.
- `pubspec.yaml` — Already includes `package_info_plus: ^10.2.2` (reuse for `appVersion`), `flutter_riverpod: ^3.4.3`, and `url_launcher: ^6.3.3`; needs `http` added after explicit user approval.

**Existing patterns & assets to reuse:**
- `lib/core/theme/app_colors.dart` — Reuse `AppColors.primary`, `AppColors.primaryTint`, `AppColors.canvasEn`, `AppColors.surface`, `AppColors.surfaceSubtle`, `AppColors.border`, `AppColors.borderStrong`, `AppColors.textPrimary`, and `AppColors.textMuted` so `ReportIssueSheet` matches the rest of the app.
- `.github/workflows/deploy-pages.yml` — Only triggers on `site/**`, so adding `report-api/` at repo root will not trigger or break GitHub Pages deployments.

**Net-new locations (do not exist yet):**
- `lib/features/report/` — New feature module (`models/report_models.dart`, `data/report_service.dart`, `presentation/report_issue_sheet.dart`).
- `report-api/` — New Vercel Function folder (`api/report.ts`, `vercel.json`, `.env.example`, `README.md`).
- `test/features/report_test.dart` (or `test/features/report/`) — Unit and widget tests for the new reporting module and screen entry points.
