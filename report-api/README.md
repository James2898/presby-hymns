# Presby Hymns — Anonymous Report Email Relay (`report-api`)

Standalone Vercel Serverless Function (Node.js default Fluid Compute runtime, zero runtime npm dependencies) that receives validated, anonymous issue/feedback reports from the Presby Hymns Flutter app (Android & Web) and relays them to the maintainer's private email via the Resend REST API.

## Security & Privacy Model

- **Zero secrets in Git:** API keys, maintainer email addresses, client relay keys, and deployed endpoint URLs are never committed.
- **100% anonymous & one-way:** The endpoint accepts no user email, name, account ID, or device identifier, and never forwards client IP addresses into the delivered email.
- **Zero runtime npm dependencies:** Uses Node's built-in `node:crypto` and native `fetch`.

## Deploying to Vercel

1. Create a new Vercel project connected to this repository.
2. Set **Root Directory** to `report-api`.
3. Configure **Environment Variables** in Vercel Project Settings (see `.env.example`):
   - `RESEND_API_KEY` *(required)* — Resend API key.
   - `REPORT_TO_EMAIL` *(required)* — Maintainer private email address (comma-separated allowed).
   - `REPORT_FROM_EMAIL` *(optional)* — Defaults to `Presby Hymns Reports <onboarding@resend.dev>`.
   - `REPORT_CLIENT_KEY` *(optional)* — When set, requests must supply a matching `X-Report-Key` header.
   - `ALLOWED_ORIGINS` *(optional)* — Comma-separated browser origins for Flutter Web (defaults to `*`).
4. Deploy. Your endpoint URL will be:
   `https://<your-vercel-project>.vercel.app/api/report`

## Connecting the Flutter App & CI

- **GitHub Actions Secrets** (used by `.github/workflows/release.yml`):
  - `REPORT_ENDPOINT`: `https://<your-vercel-project>.vercel.app/api/report`
  - `REPORT_CLIENT_KEY`: *(optional; must match Vercel `REPORT_CLIENT_KEY` if enabled)*
- **Local Flutter builds:**
  ```bash
  flutter run \
    --dart-define=REPORT_ENDPOINT=https://<your-vercel-project>.vercel.app/api/report \
    --dart-define=REPORT_CLIENT_KEY=<optional-key>
  ```
  When `REPORT_ENDPOINT` is omitted, the app still opens the report sheet with **Submit** disabled and **Copy Report** enabled.

## Running Automated Tests Locally

Requires Node.js >= 22.6 (zero `npm install` needed):

```bash
cd report-api
npm test
```
