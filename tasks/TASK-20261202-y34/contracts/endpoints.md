# Endpoint Contracts — Anonymous In-App Error Reporting & Private Email Relay System

---

## 1. Submit Anonymous Report — MISSING (IN-SCOPE NEW: `report-api/api/report.ts`)

- **Method:** `POST`
- **Path:** `/api/report` (client targets `const String.fromEnvironment('REPORT_ENDPOINT')`, e.g., `https://<vercel-project>.vercel.app/api/report`)
- **Runtime:** Vercel Node.js default runtime (Fluid Compute) with Web Standard `export async function POST(request: Request): Promise<Response>` and zero runtime npm dependencies.
- **Request Headers:**
  - `Content-Type: application/json` (required; Dart `http` package sends `application/json; charset=utf-8`)
  - `Accept: application/json` (client sends)
  - `X-Report-Key: <REPORT_CLIENT_KEY>` (optional; sent by client only when `--dart-define=REPORT_CLIENT_KEY` is non-empty; enforced by server via constant-time comparison only when Vercel env `REPORT_CLIENT_KEY` is non-empty)
- **Response Headers (all `POST` responses, success and error):**
  - `Content-Type: application/json; charset=utf-8`
  - `Cache-Control: no-store`
  - `Access-Control-Allow-Origin`: `<matching-origin>` + `Vary: Origin` when `ALLOWED_ORIGINS` is a comma-separated allowlist and request `Origin` matches; `*` when `ALLOWED_ORIGINS` is unset/empty/`*`
  - `Access-Control-Allow-Methods: POST, OPTIONS`
  - `Access-Control-Allow-Headers: Content-Type, X-Report-Key`
  - `Retry-After: 60` (included on `429` responses)
- **Request Payload:**
  ```json
  {
    "source": "hymn | reading | catechism | general",
    "category": "typo | chords | translation | bug | suggestion | other",
    "description": "string (trimmed length 5..2000)",
    "website": "",
    "context": {
      "label": "string (1..300 chars)",
      "itemNumber": "integer | null (1..99999)",
      "isUnnumbered": "boolean | null",
      "title": "string | null (<= 200 chars)",
      "language": "'EN' | 'TL' | null",
      "soundingKey": "string | null (<= 16 chars)",
      "originalKey": "string | null (<= 16 chars)",
      "capo": "integer | null (0..11)",
      "scriptureReference": "string | null (<= 200 chars)"
    },
    "appVersion": "string (<= 64 chars, e.g. '0.3.0+3' or 'unknown')",
    "platform": "android | web | ios | macos | windows | linux | unknown"
  }
  ```
- **Success Response (`200 OK`):**
  ```json
  {
    "ok": true
  }
  ```
  *(Client `ReportService` treats HTTP `200`, `201`, and `202` as success when `ok != false`. Server also returns `200 { "ok": true }` silently without calling Resend when honeypot `website.trim().length > 0`.)*
- **Error Responses:**
  | Status | JSON Body (`error` code) | Meaning | Client `ReportResult` & UI Behavior |
  |--------|--------------------------|---------|-------------------------------------|
  | `400` | `{ "ok": false, "error": "invalid_request", "message": "..." }` | Malformed JSON, non-object JSON, invalid `source`/`category`/`platform`, trimmed `description` outside `5..2000` chars, or invalid/oversized `context`/`appVersion`/`website` types | `ReportFailureKind.validation` — Preserve category & description; show validation banner; enable **Retry** + **Copy Report**. |
  | `401` | `{ "ok": false, "error": "unauthorized", "message": "Report submission is unauthorized." }` | Server `REPORT_CLIENT_KEY` is configured and `X-Report-Key` header is missing or mismatched | `ReportFailureKind.unauthorized` — Preserve category & description; show non-technical auth fallback banner (suggest **Copy Report**); enable **Retry** + **Copy Report**. |
  | `403` | `{ "ok": false, "error": "forbidden", "message": "Origin is not allowed." }` | `ALLOWED_ORIGINS` is restricted (non-`*`) and browser `Origin` header is not in the allowlist | `ReportFailureKind.unauthorized` — Preserve category & description; show non-technical fallback banner; enable **Retry** + **Copy Report**. |
  | `405` | `{ "ok": false, "error": "method_not_allowed", "message": "Method not allowed. Use POST." }` | HTTP method is not `POST` or `OPTIONS` | `ReportFailureKind.serverError` — Preserve category & description; show temporary unavailable banner; enable **Retry** + **Copy Report**. |
  | `413` | `{ "ok": false, "error": "payload_too_large", "message": "Report payload exceeds the 16 KB limit." }` | Raw request body exceeds `16384` bytes (`16 KB`) | `ReportFailureKind.validation` — Preserve category & description; show size/validation banner; enable **Retry** + **Copy Report**. |
  | `429` | `{ "ok": false, "error": "rate_limited", "message": "Too many reports sent recently. Please try again shortly." }` | Per-instance burst IP limit exceeded (max 5 requests per 60s window per IP) | `ReportFailureKind.rateLimited` — Preserve category & description; show rate-limit wait banner; enable **Retry** + **Copy Report**. |
  | `500` | `{ "ok": false, "error": "server_misconfigured", "message": "Reporting service is temporarily unavailable." }` | Required server env `RESEND_API_KEY` or `REPORT_TO_EMAIL` missing/empty (never leaks var names) | `ReportFailureKind.serverError` — Preserve category & description; show temporary unavailable banner; enable **Retry** + **Copy Report**. |
  | `502` | `{ "ok": false, "error": "upstream_delivery_failed", "message": "Could not deliver report right now. Please try again or copy the report." }` | Resend API returned non-`2xx`, timed out (`10s`), or threw a network error (never leaks upstream body/keys) | `ReportFailureKind.serverError` — Preserve category & description; show temporary unavailable banner; enable **Retry** + **Copy Report**. |
- **Client-Only Failure States (no HTTP status):**
  - `REPORT_ENDPOINT` empty/invalid (`isConfigured == false`) -> `ReportFailureKind.unconfigured`: **Submit** disabled on open, inline hint `"Direct submission is not configured in this build. You can copy the report details below."`, **Copy Report** enabled.
  - `15s` HTTP timeout (`TimeoutException`) -> `ReportFailureKind.timeout`: Preserve inputs, show timeout banner, enable **Retry** + **Copy Report**.
  - Offline / DNS / `http.ClientException` -> `ReportFailureKind.network`: Preserve inputs, show offline/network banner, enable **Retry** + **Copy Report**.
- **Gap Strategy:** Implemented in-scope in `report-api/api/report.ts` in this PR; unconfigured local/fork builds disable **Submit** with explanatory hint while keeping **Copy Report** enabled.

---

## 2. CORS Preflight — MISSING (IN-SCOPE NEW: `report-api/api/report.ts`)

- **Method:** `OPTIONS`
- **Path:** `/api/report`
- **Request Payload:** None
- **Success Response (`204 No Content`):**
  - Empty body (`null`)
  - Headers:
    - `Access-Control-Allow-Origin`: matching origin (with `Vary: Origin`) or `*`
    - `Access-Control-Allow-Methods: POST, OPTIONS`
    - `Access-Control-Allow-Headers: Content-Type, X-Report-Key`
    - `Access-Control-Max-Age: 86400`
    - `Cache-Control: no-store`
- **Error Response:** None (`OPTIONS` succeeds before `X-Report-Key` auth so browser preflight passes even when `REPORT_CLIENT_KEY` is enabled; if `ALLOWED_ORIGINS` is restricted and `Origin` does not match, `Access-Control-Allow-Origin` is omitted so browser blocks cross-origin calls).
- **Gap Strategy:** Implemented in-scope in `report-api/api/report.ts` in this PR.

---

## 3. Unsupported Methods Rejection — MISSING (IN-SCOPE NEW: `report-api/api/report.ts`)

- **Method:** `GET`, `PUT`, `PATCH`, `DELETE`, `HEAD`
- **Path:** `/api/report`
- **Request Payload:** Ignored
- **Success Response:** N/A
- **Error Response:**
  | Status | Meaning | UI Behavior |
  |--------|---------|-------------|
  | `405` | Unsupported HTTP method; includes `Allow: POST, OPTIONS` and JSON `{ "ok": false, "error": "method_not_allowed", "message": "Method not allowed. Use POST." }` | Treated as `ReportFailureKind.serverError` if ever hit by a misconfigured client. |
- **Gap Strategy:** Implemented via named Web Standard exports (`GET`, `PUT`, `PATCH`, `DELETE`, `HEAD`) in `report-api/api/report.ts`.

---

## 4. Upstream Email Dispatch — EXTERNAL API (`https://api.resend.com/emails`)

- **Method:** `POST`
- **Path:** `https://api.resend.com/emails` (invoked server-side only from `report-api/api/report.ts` with `AbortSignal.timeout(10_000)`)
- **Request Headers:**
  - `Authorization: Bearer ${RESEND_API_KEY}`
  - `Content-Type: application/json`
  - `User-Agent: presby-hymns-report-api/1.0` *(required by Resend REST API to avoid 403)*
- **Request Payload:**
  ```json
  {
    "from": "<REPORT_FROM_EMAIL || 'Presby Hymns Reports <onboarding@resend.dev>'>",
    "to": ["<REPORT_TO_EMAIL>"],
    "subject": "[Presby Hymns Report][Hymn][Typo / Text Mistake] Hymn #1 (EN) – Holy, Holy, Holy",
    "html": "<escaped HTML report summary>",
    "text": "<plain-text report summary>"
  }
  ```
- **Success Response (`200 OK` / `201 Created`):**
  ```json
  {
    "id": "string"
  }
  ```
- **Error Response:**
  | Status | Meaning | Relay Behavior |
  |--------|---------|----------------|
  | `400` / `401` / `403` / `404` / `429` / `5xx` | Invalid Resend payload, invalid/missing `RESEND_API_KEY`, unverified sender/missing `User-Agent`, Resend rate limit, or Resend outage | Relay maps to HTTP `502` `{ "ok": false, "error": "upstream_delivery_failed", "message": "Could not deliver report right now. Please try again or copy the report." }` without forwarding raw Resend error body or env values. |
- **Gap Strategy:** External SaaS endpoint; zero runtime npm SDK used (Node native `fetch`).
