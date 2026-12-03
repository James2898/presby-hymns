# Research & Open Questions — Anonymous In-App Error Reporting & Private Email Relay System

## Open Questions
- None. All Blocking and Pending Reconciliation items resolved below.

### Resolved Blocking Questions (User Decisions)
- **Add `http` package to `pubspec.yaml`** → Approved (`http: ^1.6.0`, already transitively `1.6.0` in `pubspec.lock`, run `flutter pub get`).
- **Disposition of `url_launcher`** → Remove `url_launcher` from `pubspec.yaml` (confirmed imported only in `lib/features/reader/widgets/reader_header.dart:5`).
- **Update `docs/01-project-overview.md` and `docs/02-technical-architecture.md`** → Update in this PR to document the anonymous Vercel + Resend relay instead of `mailto:`.
- **Client relay protection (`--dart-define` secrets)** → Support both `REPORT_ENDPOINT` and optional `REPORT_CLIENT_KEY` (`X-Report-Key` header, enforced on Vercel when `REPORT_CLIENT_KEY` env var is set; `--dart-define=REPORT_ENDPOINT` and `--dart-define=REPORT_CLIENT_KEY` in `.github/workflows/release.yml`).
- **Unconfigured-build UI fallback (`REPORT_ENDPOINT` empty)** → Open `ReportIssueSheet` with **Submit** disabled + inline explanatory hint + **Copy Report** enabled.

### Reconciled Codebase Facts (from `tasks/pending/context.md`)
- **`url_launcher` & `AndroidManifest.xml`:** Imported only in `lib/features/reader/widgets/reader_header.dart:5`; `android/app/src/main/AndroidManifest.xml` has no `mailto:` `<queries>` entry (only `PROCESS_TEXT`, which stays intact).
- **`ReaderHeader` (`lib/features/reader/widgets/reader_header.dart`):** Existing `PopupMenuButton<String>` (`Icons.more_vert` -> `Icons.flag_outlined` `'Report a problem'`); exposes `currentLang`, `isUnnumbered`, nullable `hymnNumber`, `hymnTitle`, `soundingKey`, `originalKey`, `capo`.
- **`ReadingDetailScreen` (`lib/features/readings/presentation/reading_detail_screen.dart`):** Tagalog-only (`AppColors.canvasTl`, title `'Tugunang Pagbasa'`, no bilingual pill); `<`/`>` chevrons in `AppBar.actions` inside `data:` branch; exposes `reading.number`, `reading.title`, `reading.scriptureReference`.
- **`CatechismDetailScreen` (`lib/features/catechism/presentation/catechism_detail_screen.dart`):** Bilingual `English | Tagalog` pill in `AppBar.title`, `<`/`>` chevrons in `AppBar.actions`; exposes `question.number`, `question.questionEn`/`question.questionTl`, `language` (`'EN'`/`'TL'`).
- **`HomeScreen` (`lib/features/home/presentation/home_screen.dart`):** No `AppBar`, `SafeArea` + `SingleChildScrollView`, strictly 3 `CatalogCard`s (asserted by `test/features/screens_test.dart`); place general entry below the 3rd `CatalogCard` as a subtle button/row, never a 4th `CatalogCard`.
- **App version & compile-time config:** `package_info_plus: ^10.2.2` is already installed (wrap `PackageInfo.fromPlatform()` in `try/catch` for headless tests); `String.fromEnvironment` is the established `--dart-define` pattern.
- **Workflows:** Only `.github/workflows/release.yml` builds Flutter (Android APK); `.github/workflows/deploy-pages.yml` is path-filtered to `site/**`.
- **Design tokens & sheet style:** `AppColors`, `Space Grotesk`/`Inter`, `showModalBottomSheet` (`BorderRadius.vertical(top: Radius.circular(16))`, `isScrollControlled: true`, `useSafeArea: true`, `MediaQuery.viewInsetsOf(context).bottom`), `ChoiceChip` (`selectedColor: AppColors.primary`), floating `SnackBar` after sheet dismissal.
- **Vercel relay runtime:** `report-api/api/report.ts` using Vercel Node.js default runtime (Fluid Compute) with Web Standard named exports `export async function POST(request: Request)` and `export async function OPTIONS(request: Request)`.

## Safety, Privacy & Architectural Constraints Checked (`MEMORY.md` & `AGENTS.md`)
- **Global Software Installation Guard:** Explicit user approval received for `http: ^1.6.0` (`flutter pub get`); keep `report-api/` at zero runtime npm dependencies.
- **Global Git / PR Rules (`GUARD-001`, `GUARD-003`, `GUARD-004`, `GUARD-005`, `GUARD-006`):** Work stays on feature branch (`error_reporting_email_system`), PR targets `develop` assigned to `@me`, never push or tag `v*` without user confirmation and physical Android device verification.
- **`GUARD-009` (UI Consistency Conventions):** Preserve `HomeScreen` `AppBar`-free layout and 3-`CatalogCard` invariant; preserve detail screen header patterns.
- **`GUARD-010` (Live Verification):** Serve `build/web` statically on a dedicated port for `@live-verifier`.
- **`BUG-001` / `BUG-002` / `BUG-003`:** Follow Riverpod 3.x conventions, consume canonical providers, and override `appDatabaseProvider` with `AppDatabase(NativeDatabase.memory())` in tests.
- **`BUG-009`:** Keep Android release HTTP code R8/ProGuard-safe.
