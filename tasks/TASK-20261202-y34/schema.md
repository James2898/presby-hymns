# Technical Schema — Anonymous In-App Error Reporting & Private Email Relay System

## Endpoint Contract Table

| UI Action | Method | Path | Status | Gap Strategy |
|-----------|--------|------|--------|--------------|
| Submit anonymous issue/feedback report | `POST` | `/api/report` *(full URL via `--dart-define=REPORT_ENDPOINT`)* | `MISSING` (**IN-SCOPE NEW** — `report-api/api/report.ts` in this PR) | **Unconfigured-build fallback (`REPORT_ENDPOINT` empty):** All 4 entry points still open `ReportIssueSheet` with auto-filled context; **Submit** is disabled, inline hint reads `"Direct submission is not configured in this build. You can copy the report details below."`, and **Copy Report** stays fully enabled. **Runtime failure (`offline`/`4xx`/`5xx`):** Keep entered text + category intact, show non-technical error banner, enable **Retry** + **Copy Report**. |
| Flutter Web CORS preflight | `OPTIONS` | `/api/report` | `MISSING` (**IN-SCOPE NEW** — `report-api/api/report.ts` in this PR) | Browser-only preflight; returns `204` with `Access-Control-Allow-Origin` (`ALLOWED_ORIGINS` or `*`), `Access-Control-Allow-Methods: POST, OPTIONS`, `Access-Control-Allow-Headers: Content-Type, X-Report-Key`. |
| Unsupported HTTP methods (`GET`, `PUT`, `PATCH`, `DELETE`, `HEAD`) | `GET` / `PUT` / `PATCH` / `DELETE` / `HEAD` | `/api/report` | `MISSING` (**IN-SCOPE NEW** — `report-api/api/report.ts` in this PR) | Rejects with `405 Method Not Allowed`, `Allow: POST, OPTIONS`, CORS headers, and `{ "ok": false, "error": "method_not_allowed", "message": "..." }`. |
| Relay validated report to maintainer email *(Server -> Resend)* | `POST` | `https://api.resend.com/emails` | External REST API (called by `report-api/api/report.ts` via native `fetch`) | Missing `RESEND_API_KEY` or `REPORT_TO_EMAIL` -> `500`; upstream non-`2xx` / `10s` timeout / network error -> `502` generic error (zero secrets or upstream bodies exposed to client). |

## Summary
- Total endpoints: 4 (3 method routes on net-new `/api/report` + 1 upstream Resend REST API call)
- EXISTS: 0 (net-new feature relay; `https://api.resend.com/emails` is an external SaaS API)
- MISSING: 3 internal routes — all **IN-SCOPE NEW** (explicitly approved for implementation in this same PR in `report-api/api/report.ts`)
- All-MISSING escalation: No — backend work in `report-api/api/report.ts` is explicitly in-scope for this PR (AC-17–18), and client builds with empty `REPORT_ENDPOINT` use the approved disabled-Submit + Copy Report fallback (AC-15).
