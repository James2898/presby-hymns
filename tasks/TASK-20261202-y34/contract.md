# Integration Contract — Anonymous In-App Error Reporting & Private Email Relay System

- **Task Status:** `pending` (pre-`@task-logger`)
- **Endpoint Status:** `MISSING` in current HEAD — **IN-SCOPE NEW** (explicitly approved for implementation in this same PR inside `report-api/api/report.ts`, per `tasks/pending/spec.md` AC-17–18).
- **`docs/api-discovery.md`:** Not present in repo. Existing app has zero backend HTTP endpoints; legacy `mailto:` flow in `lib/features/reader/widgets/reader_header.dart:40-90` will be replaced.

---

## 1. Architecture & Configuration Topology

```
Flutter Client (Android + Web)              Vercel Node.js Fluid Compute              Resend REST API
lib/features/report/ReportService   --->    report-api/api/report.ts        --->    POST https://api.resend.com/emails
  --dart-define=REPORT_ENDPOINT               RESEND_API_KEY (required)
  --dart-define=REPORT_CLIENT_KEY (opt)       REPORT_TO_EMAIL (required)
                                              REPORT_FROM_EMAIL (optional)
                                              REPORT_CLIENT_KEY (optional)
                                              ALLOWED_ORIGINS (optional)
```

### Client Compile-Time Configuration (`--dart-define`)
| Constant | Source | Default | Behavior |
|----------|--------|---------|----------|
| `REPORT_ENDPOINT` | `const String.fromEnvironment('REPORT_ENDPOINT', defaultValue: '')` | `""` | Trimmed URL validated with `Uri.tryParse` (`http`/`https` scheme + non-empty `host`). When empty or invalid: `ReportIssueSheet` still opens from all 4 entry points with context pre-filled, **Submit** is disabled, inline hint explains submission is not configured, and **Copy Report** remains enabled. |
| `REPORT_CLIENT_KEY` | `const String.fromEnvironment('REPORT_CLIENT_KEY', defaultValue: '')` | `""` | When trimmed value is non-empty, `ReportService` attaches `X-Report-Key: <value>` header to `POST` requests. When empty, header is omitted completely. |

### Server Environment Variables (Vercel Project Settings — Root Directory: `report-api`)
| Variable | Required | Default | Purpose |
|----------|----------|---------|---------|
| `RESEND_API_KEY` | Yes | — | Bearer token for `POST https://api.resend.com/emails`. Missing/empty -> `500` generic error. |
| `REPORT_TO_EMAIL` | Yes | — | Destination maintainer email address(es) (comma-separated allowed; trimmed non-empty list passed as `to: string[]`). Missing/empty -> `500` generic error. |
| `REPORT_FROM_EMAIL` | No | `Presby Hymns Reports <onboarding@resend.dev>` | Verified sender identity passed as `from`. |
| `REPORT_CLIENT_KEY` | No | `""` (disabled) | When non-empty, `POST` requires matching `X-Report-Key` header using constant-time SHA-256 `timingSafeEqual` check (`401` otherwise). When unset/empty, key validation is skipped. |
| `ALLOWED_ORIGINS` | No | `*` | Comma-separated exact browser `Origin` allowlist (trailing `/` stripped). When unset/empty/`*`, returns `Access-Control-Allow-Origin: *`. When restricted, requests with a mismatched `Origin` header receive `403` without sending email; native Android requests without `Origin` are allowed. |

---

## 2. Endpoint Contract Summary Table

| UI Action | Method | Path | Status | Gap Strategy |
|-----------|--------|------|--------|--------------|
| Submit anonymous report | `POST` | `/api/report` | `IN-SCOPE NEW` (`report-api/api/report.ts`) | Unconfigured build (`REPORT_ENDPOINT` empty): **Submit** disabled + inline hint + **Copy Report** enabled. Runtime failure: preserve text/category + **Retry** + **Copy Report**. |
| Flutter Web CORS preflight | `OPTIONS` | `/api/report` | `IN-SCOPE NEW` (`report-api/api/report.ts`) | Returns `204` with CORS headers before `X-Report-Key` enforcement. |
| Unsupported HTTP methods | `GET`, `PUT`, `PATCH`, `DELETE`, `HEAD` | `/api/report` | `IN-SCOPE NEW` (`report-api/api/report.ts`) | Returns `405` JSON error + `Allow: POST, OPTIONS` + CORS headers. |
| Relay formatted email | `POST` | `https://api.resend.com/emails` | External API | Missing server config -> `500`; upstream `non-2xx` / `10s` timeout -> `502` generic error. |

---

## 3. Client <-> Backend Contract (`POST` & `OPTIONS /api/report`)

### 3.1 HTTP Methods & Headers
- **Allowed methods:** `POST`, `OPTIONS`. All other methods (`GET`, `PUT`, `PATCH`, `DELETE`, `HEAD`) return `405` with `Allow: POST, OPTIONS`.
- **Client `POST` Request Headers:**
  - `Content-Type: application/json` (Note: Dart `http` sends `application/json; charset=utf-8`)
  - `Accept: application/json`
  - `X-Report-Key: <value>` *(included ONLY when `REPORT_CLIENT_KEY` is non-empty)*
- **Server CORS & Response Headers (included on `OPTIONS`, `200`, `405`, and all `4xx`/`5xx` error responses):**
  - `Access-Control-Allow-Origin`: `*` (default) OR matched `Origin` + `Vary: Origin` (when `ALLOWED_ORIGINS` is configured)
  - `Access-Control-Allow-Methods: POST, OPTIONS`
  - `Access-Control-Allow-Headers: Content-Type, X-Report-Key`
  - `Access-Control-Max-Age: 86400` *(on `OPTIONS`)*
  - `Cache-Control: no-store`
  - `Content-Type: application/json; charset=utf-8` *(all responses except `204` `OPTIONS`)*

### 3.2 Request JSON Schema (`POST /api/report`)
Maximum raw request body size: **16,384 bytes (`16 KB`)** (checked via `Content-Length` if present AND actual UTF-8 byte length; `> 16384` -> `413`).

```json
{
  "source": "hymn",
  "category": "typo",
  "description": "Verse 2 line 3 says 'light' instead of 'night'.",
  "website": "",
  "context": {
    "label": "Hymn #12 (EN) – Amazing Grace",
    "itemNumber": 12,
    "isUnnumbered": false,
    "title": "Amazing Grace",
    "language": "EN",
    "soundingKey": "G",
    "originalKey": "G",
    "capo": 0,
    "scriptureReference": null
  },
  "appVersion": "0.3.0+3",
  "platform": "android"
}
```

#### Top-Level Fields
| Field | Type | Required | Constraints / Enum Values | Invalid Input Behavior |
|-------|------|----------|---------------------------|------------------------|
| `source` | `string` | **Yes** | `'hymn' \| 'reading' \| 'catechism' \| 'general'` | `400 invalid_request` |
| `category` | `string` | **Yes** | `'typo' \| 'chords' \| 'translation' \| 'bug' \| 'suggestion' \| 'other'` | `400 invalid_request` |
| `description` | `string` | **Yes** | Trimmed length `5..2000` characters (`5 <= description.trim().length <= 2000`) | `400 invalid_request` |
| `website` | `string \| null` | No | Honeypot field. Client sends `""`. Must be string/null/undefined. If `website.trim().length > 0`, **silently drop** and return `200 { "ok": true }` without calling Resend. | Non-string -> `400 invalid_request` |
| `context` | `object \| null` | Conditional | Plain JSON object (`!Array.isArray`). Required for `hymn`, `reading`, `catechism`; optional for `general` (defaults to `{ label: "General / App-wide" }` if omitted/null). | Non-plain-object -> `400 invalid_request` |
| `appVersion` | `string \| null` | No | Trimmed max `64` chars. Defaults to `'unknown'` if omitted/empty. | Non-string or `> 64` chars -> `400 invalid_request` |
| `platform` | `string \| null` | No | `'android' \| 'web' \| 'ios' \| 'macos' \| 'windows' \| 'linux' \| 'unknown'` (case-insensitive normalized). Defaults to `'unknown'` if omitted/null/empty. | Non-string or unrecognized value -> `400 invalid_request` |

#### `context` Object Fields (bounded allowlist; unknown extra keys ignored)
| Field | Type | Required | Constraints | Used By Sources |
|-------|------|----------|-------------|-----------------|
| `label` | `string` | Yes (when `context` provided) | Trimmed length `1..300` chars | All (`hymn`, `reading`, `catechism`, `general`) |
| `itemNumber` | `integer \| null` | No | Integer `1..99999` (`Number.isInteger`) | `hymn` (null if unnumbered), `reading`, `catechism` |
| `isUnnumbered` | `boolean \| null` | No | Boolean | `hymn` |
| `title` | `string \| null` | No | Trimmed max `200` chars | All |
| `language` | `string \| null` | No | `'EN' \| 'TL'` | `hymn`, `reading` (`'TL'`), `catechism` |
| `soundingKey` | `string \| null` | No | Trimmed max `16` chars | `hymn` |
| `originalKey` | `string \| null` | No | Trimmed max `16` chars | `hymn` |
| `capo` | `integer \| null` | No | Integer `0..11` | `hymn` |
| `scriptureReference` | `string \| null` | No | Trimmed max `200` chars | `reading` |

#### Category Enum <-> UI Label <-> Default Mapping
| Wire `category` | Dart `ReportCategory` | UI `ChoiceChip` Label | Server Email Label |
|-----------------|-----------------------|-----------------------|--------------------|
| `typo` | `ReportCategory.typo` | `Typo / Text Mistake` | `Typo / Text Mistake` |
| `chords` | `ReportCategory.chords` | `Chord / Music Mistake` | `Chord / Music Mistake` |
| `translation` | `ReportCategory.translation` | `Translation Issue` | `Translation Issue` |
| `bug` | `ReportCategory.bug` | `App Bug` | `App Bug` |
| `suggestion` | `ReportCategory.suggestion` | `Suggestion / Feedback` | `Suggestion / Feedback` |
| `other` | `ReportCategory.other` | `Other` | `Other` |

- Default selected category on sheet open: `typo` (`Typo / Text Mistake`) for `hymn`, `reading`, `catechism`; `bug` (`App Bug`) for `general`.

### 3.3 Exact Entry-Point Context Payloads (Verified Against Existing Codebase)
1. **Hymn Reader (`ReaderHeader`, `lib/features/reader/widgets/reader_header.dart:7-35`):**
   - `source`: `'hymn'`
   - `label`: when `isUnnumbered || hymnNumber == null`: `'Hymn (Unnumbered, ${currentLang.toUpperCase()}) – $hymnTitle'`; else `'Hymn #$hymnNumber (${currentLang.toUpperCase()}) – $hymnTitle'` (never `"#null"`!)
   - `itemNumber`: `hymnNumber` (`int?`, `null` when unnumbered)
   - `isUnnumbered`: `isUnnumbered`
   - `title`: `hymnTitle`
   - `language`: `currentLang.toUpperCase()` (`'EN'` or `'TL'`)
   - `soundingKey`: `soundingKey`
   - `originalKey`: `originalKey`
   - `capo`: `capo`
2. **Tugunang Pagbasa Detail (`ReadingDetailScreen`, `lib/features/readings/presentation/reading_detail_screen.dart:142` + `app_database.dart:36-48`):**
   - `source`: `'reading'`
   - `label`: `'Tugunang Pagbasa #${reading.number} – ${reading.title}'`
   - `itemNumber`: `reading.number` (`int`)
   - `title`: `reading.title` (`String`)
   - `language`: `'TL'`
   - `scriptureReference`: `reading.scriptureReference` (`String`)
3. **Westminster Shorter Catechism Detail (`CatechismDetailScreen`, `lib/features/catechism/presentation/catechism_detail_screen.dart:60,108` + `app_database.dart:63-75`):**
   - **Codebase schema note:** Drift `CatechismQuestion` exposes `question.question` (`String`, already queried for active `language`), NOT `questionEn`/`questionTl`.
   - `source`: `'catechism'`
   - `label`: `'Shorter Catechism Q.${question.number} ($language) – ${question.question}'` *(truncated cleanly in UI/label if needed, <= 300 chars)*
   - `itemNumber`: `question.number` (`int`)
   - `title`: `question.question` (`String`, truncated to `<= 200` chars)
   - `language`: `language` (`'EN'` or `'TL'`)
4. **Home Screen (`HomeScreen`, `lib/features/home/presentation/home_screen.dart:43-112`):**
   - `source`: `'general'`
   - `label`: `'General / App-wide'`
   - `title`: `'General / App-wide'`

### 3.4 Server Processing Order & Response Mapping
On `POST /api/report`:
1. **CORS Origin Check (`ALLOWED_ORIGINS`):** If `Origin` header is present and `ALLOWED_ORIGINS` is configured (non-`*`) and origin is not in the allowlist -> `403 forbidden` (do not dispatch email).
2. **Auth Check (`REPORT_CLIENT_KEY`):** If `REPORT_CLIENT_KEY` env var is non-empty, compare `X-Report-Key` header using constant-time SHA-256 digest `timingSafeEqual`; missing/mismatch -> `401 unauthorized`.
3. **Body Size Guard (`16 KB`):** Check `Content-Length` > `16384` OR UTF-8 byte length of raw body > `16384` -> `413 payload_too_large`.
4. **JSON Parse & Schema Validation:** Empty/invalid JSON, non-plain-object body, or field validation failure -> `400 invalid_request`.
5. **Honeypot Check (`website`):** If `website` is non-empty after trim -> immediately return `200 { "ok": true }` (no rate limit burn / no Resend call).
6. **Burst Rate Limiting:** Extract client IP from `x-forwarded-for` (first entry) or `x-real-ip` (`'unknown'` fallback), enforce per-instance sliding/fixed window (max `5` requests per `60_000` ms per IP) -> `429 rate_limited` with `Retry-After: 60`.
7. **Server Config Guard:** Verify `RESEND_API_KEY` and `REPORT_TO_EMAIL` are present and non-empty -> `500 server_misconfigured` (no env var names in response).
8. **Upstream Dispatch:** Call `POST https://api.resend.com/emails` with `10s` timeout -> `200 { "ok": true }` on Resend `2xx`, else `502 upstream_delivery_failed`.

### 3.5 Flutter Client Outcome Mapping (`ReportService` -> `ReportResult` -> `ReportIssueSheet`)
`ReportService.submitReport` enforces a `15-second` timeout, uses `http.Client` (no `dart:io` imports), and maps every outcome to `ReportResult`:

| Condition | `ReportResult` State | `ReportIssueSheet` Behavior |
|-----------|----------------------|-----------------------------|
| `REPORT_ENDPOINT` empty or invalid URI | `ReportFailure(ReportFailureKind.unconfigured)` | **Submit** disabled on sheet open; inline hint `"Direct submission is not configured in this build. You can copy the report details below."`; **Copy Report** enabled. |
| HTTP `200` / `201` / `202` (`ok != false`) | `ReportSuccess()` | Dismiss modal (`Navigator.pop(context, true)`), show floating `SnackBar` on caller Scaffold; next open clears description. |
| HTTP `400` or `413` | `ReportFailure(ReportFailureKind.validation, statusCode)` | Keep category + description; inline validation error banner; **Retry** + **Copy Report** enabled. |
| HTTP `401` or `403` | `ReportFailure(ReportFailureKind.unauthorized, statusCode)` | Keep category + description; inline non-technical fallback banner suggesting **Copy Report**; **Retry** + **Copy Report** enabled. |
| HTTP `429` | `ReportFailure(ReportFailureKind.rateLimited, statusCode: 429)` | Keep category + description; inline rate-limit banner (`"Too many reports sent recently..."`); **Retry** + **Copy Report** enabled. |
| HTTP `405` or `5xx` (`500`, `502`, `503`, `504`, etc.) | `ReportFailure(ReportFailureKind.serverError, statusCode)` | Keep category + description; inline temporary-unavailable banner; **Retry** + **Copy Report** enabled. |
| `TimeoutException` (`15s`) | `ReportFailure(ReportFailureKind.timeout)` | Keep category + description; inline timeout banner; **Retry** + **Copy Report** enabled. |
| Network / `http.ClientException` / offline | `ReportFailure(ReportFailureKind.network)` | Keep category + description; inline offline/network banner; **Retry** + **Copy Report** enabled. |

---

## 4. Server -> Resend REST API Contract (`POST https://api.resend.com/emails`)

- **Method & URL:** `POST https://api.resend.com/emails`
- **Timeout:** `10,000 ms` (`AbortSignal.timeout(10_000)`)
- **Request Headers:**
  - `Authorization: Bearer ${RESEND_API_KEY}`
  - `Content-Type: application/json`
  - `User-Agent: presby-hymns-report-api/1.0` *(required by Resend API; missing `User-Agent` triggers `403`)*
- **Request Body JSON:**
  ```json
  {
    "from": "Presby Hymns Reports <onboarding@resend.dev>",
    "to": ["<REPORT_TO_EMAIL>"],
    "subject": "[Presby Hymns][Hymn][Typo / Text Mistake] Hymn #12 (EN) - Amazing Grace",
    "html": "<h2>Presby Hymns Anonymous Report</h2>...",
    "text": "Presby Hymns Anonymous Report\n..."
  }
  ```
- **Formatting & Sanitization Rules:**
  - **Subject line:** `[Presby Hymns][${SourceLabel}][${CategoryLabel}] ${ContextLabel}`. Strip all `\r`, `\n`, and ASCII control chars (`[\u0000-\u001f\u007f]`), collapse whitespace, and cap at `160` characters to prevent email header injection.
  - **HTML body:** Escape `&`, `<`, `>`, `"`, `'` on **every** user- and client-supplied string (`source`, `category`, `description`, `context.*`, `appVersion`, `platform`). Convert escaped newlines in `description` to `<br />` (or render inside `<pre style="white-space:pre-wrap">`).
  - **Plain-text body:** Structured key-value header (`Source`, `Category`, `Context`, optional `Key`/`Capo`/`Scripture`, `Platform`, `App Version`) followed by `---` and `description` (zero PII, zero reporter IP, zero `reply_to`).
- **Response Handling:**
  - `200 OK` / `201 Created` (`res.ok`): return `200 { "ok": true }` to Flutter client.
  - Any `4xx`/`5xx`, timeout, or `fetch` exception: return `502 { "ok": false, "error": "upstream_delivery_failed", "message": "Could not deliver report right now. Please try again or copy the report." }` without leaking upstream body or secrets.

---

## 5. Clipboard Fallback Contract (`Copy Report`)

Triggered manually via **Copy Report** button inside `ReportIssueSheet` (always enabled, even when offline or `REPORT_ENDPOINT` is empty):
- Writes plain-text summary via `Clipboard.setData` (never contains maintainer email, endpoint URL, or client key):
  ```text
  Presby Hymns — Issue / Feedback Report
  Context: <context.label>
  [Musical Key: <soundingKey> (Original <originalKey>, Capo <capo>)  -- when source == hymn]
  [Scripture: <scriptureReference>                                   -- when source == reading]
  Category: <category.label>
  Platform: <platform>
  App Version: <appVersion>
  ---
  <trimmed description>
  ```
- Displays immediate inline confirmation inside `ReportIssueSheet`: `"Report copied to clipboard"`.
