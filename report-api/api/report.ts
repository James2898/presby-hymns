import { createHash, timingSafeEqual } from 'node:crypto';

const MAX_BODY_BYTES = 16_384;
const MIN_DESCRIPTION_LENGTH = 5;
const MAX_DESCRIPTION_LENGTH = 2_000;
const MAX_SUBJECT_LENGTH = 160;
const RESEND_API_URL = 'https://api.resend.com/emails';
const RESEND_TIMEOUT_MS = 10_000;
const DEFAULT_FROM_EMAIL = 'Presby Hymns Reports <onboarding@resend.dev>';

const RATE_LIMIT_WINDOW_MS = 60_000;
const RATE_LIMIT_MAX_REQUESTS = 5;
const RATE_LIMIT_MAX_TRACKED_IPS = 2_000;

const SOURCE_LABELS: Record<string, string> = Object.assign(
  Object.create(null) as Record<string, string>,
  {
    hymn: 'Hymn',
    reading: 'Tugunang Pagbasa',
    catechism: 'Shorter Catechism',
    confession: 'Westminster Confession',
    general: 'General',
  },
);

const CATEGORY_LABELS: Record<string, string> = Object.assign(
  Object.create(null) as Record<string, string>,
  {
    typo: 'Typo / Text Mistake',
    chords: 'Chord / Music Mistake',
    translation: 'Translation Issue',
    bug: 'App Bug',
    suggestion: 'Suggestion / Feedback',
    other: 'Other',
  },
);

const ALLOWED_PLATFORMS = new Set([
  'android',
  'web',
  'ios',
  'macos',
  'windows',
  'linux',
  'unknown',
]);

const ALLOWED_LANGUAGES = new Set(['EN', 'TL']);

type ReportSource = 'hymn' | 'reading' | 'catechism' | 'confession' | 'general';
type ReportCategory =
  | 'typo'
  | 'chords'
  | 'translation'
  | 'bug'
  | 'suggestion'
  | 'other';

interface ValidatedContext {
  label: string;
  itemNumber: number | null;
  isUnnumbered: boolean | null;
  title: string | null;
  language: 'EN' | 'TL' | null;
  soundingKey: string | null;
  originalKey: string | null;
  capo: number | null;
  scriptureReference: string | null;
}

interface ValidatedReport {
  source: ReportSource;
  category: ReportCategory;
  description: string;
  website: string;
  context: ValidatedContext;
  appVersion: string;
  platform: string;
}

interface CorsResult {
  allowed: boolean;
  headers: Record<string, string>;
}

const rateLimitStore = new Map<string, number[]>();

export function resetRateLimiterForTests(): void {
  rateLimitStore.clear();
}

export function escapeHtml(input: string): string {
  return input
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');
}

export function sanitizeSubject(input: string): string {
  const cleaned = input
    .replace(/[\r\n\u0000-\u001f\u007f]+/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
  if (cleaned.length <= MAX_SUBJECT_LENGTH) {
    return cleaned;
  }
  return `${cleaned.slice(0, MAX_SUBJECT_LENGTH - 1)}…`;
}

function normalizeOrigin(origin: string): string {
  return origin.trim().replace(/\/+$/, '');
}

function buildCors(
  request: Request,
  env: Record<string, string | undefined>,
  includePreflightHeaders = false,
): CorsResult {
  const rawAllowed = (env.ALLOWED_ORIGINS ?? '').trim();
  const baseHeaders: Record<string, string> = {
    'Access-Control-Allow-Methods': 'POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type, X-Report-Key',
    'Cache-Control': 'no-store',
  };

  if (includePreflightHeaders) {
    baseHeaders['Access-Control-Max-Age'] = '86400';
  }

  if (!rawAllowed || rawAllowed === '*') {
    baseHeaders['Access-Control-Allow-Origin'] = '*';
    return { allowed: true, headers: baseHeaders };
  }

  const allowlist = rawAllowed
    .split(',')
    .map(normalizeOrigin)
    .filter((entry) => entry.length > 0);

  if (allowlist.length === 0 || allowlist.includes('*')) {
    baseHeaders['Access-Control-Allow-Origin'] = '*';
    return { allowed: true, headers: baseHeaders };
  }

  baseHeaders['Vary'] = 'Origin';
  const requestOrigin = request.headers.get('origin');
  if (!requestOrigin) {
    // Native mobile requests do not include a browser Origin header.
    return { allowed: true, headers: baseHeaders };
  }

  const normalizedRequestOrigin = normalizeOrigin(requestOrigin);
  if (allowlist.includes(normalizedRequestOrigin)) {
    baseHeaders['Access-Control-Allow-Origin'] = requestOrigin.trim();
    return { allowed: true, headers: baseHeaders };
  }

  return { allowed: false, headers: baseHeaders };
}

function jsonResponse(
  status: number,
  body: Record<string, unknown>,
  headers: Record<string, string>,
): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      ...headers,
    },
  });
}

function methodNotAllowedResponse(
  request: Request,
  isHead = false,
): Response {
  const cors = buildCors(request, process.env);
  const headers: Record<string, string> = {
    ...cors.headers,
    Allow: 'POST, OPTIONS',
    'Content-Type': 'application/json; charset=utf-8',
  };

  if (isHead) {
    return new Response(null, { status: 405, headers });
  }

  return new Response(
    JSON.stringify({
      ok: false,
      error: 'method_not_allowed',
      message: 'Method not allowed. Use POST.',
    }),
    { status: 405, headers },
  );
}

function verifyClientKey(expectedKey: string, providedKey: string): boolean {
  const expectedDigest = createHash('sha256').update(expectedKey).digest();
  const providedDigest = createHash('sha256').update(providedKey).digest();
  return timingSafeEqual(expectedDigest, providedDigest);
}

function isPlainObject(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

function validateOptionalBoundedString(
  value: unknown,
  maxLength: number,
  fieldName: string,
): { ok: true; value: string | null } | { ok: false; message: string } {
  if (value === undefined || value === null) {
    return { ok: true, value: null };
  }
  if (typeof value !== 'string') {
    return { ok: false, message: `Field "${fieldName}" must be a string.` };
  }
  const trimmed = value.trim();
  if (trimmed.length === 0) {
    return { ok: true, value: null };
  }
  if (trimmed.length > maxLength) {
    return {
      ok: false,
      message: `Field "${fieldName}" exceeds ${maxLength} characters.`,
    };
  }
  return { ok: true, value: trimmed };
}

function validateOptionalInteger(
  value: unknown,
  min: number,
  max: number,
  fieldName: string,
): { ok: true; value: number | null } | { ok: false; message: string } {
  if (value === undefined || value === null) {
    return { ok: true, value: null };
  }
  if (
    typeof value !== 'number' ||
    !Number.isInteger(value) ||
    value < min ||
    value > max
  ) {
    return {
      ok: false,
      message: `Field "${fieldName}" must be an integer between ${min} and ${max}.`,
    };
  }
  return { ok: true, value };
}

function validatePayload(
  raw: unknown,
): { ok: true; report: ValidatedReport } | { ok: false; message: string } {
  if (!isPlainObject(raw)) {
    return { ok: false, message: 'Request body must be a JSON object.' };
  }

  const { source, category, description, website, context, appVersion, platform } =
    raw;

  if (typeof source !== 'string' || !Object.hasOwn(SOURCE_LABELS, source)) {
    return { ok: false, message: 'Invalid report source.' };
  }

  if (
    typeof category !== 'string' ||
    !Object.hasOwn(CATEGORY_LABELS, category)
  ) {
    return { ok: false, message: 'Invalid report category.' };
  }

  if (typeof description !== 'string') {
    return { ok: false, message: 'Report description is required.' };
  }
  const trimmedDescription = description.trim();
  if (
    trimmedDescription.length < MIN_DESCRIPTION_LENGTH ||
    trimmedDescription.length > MAX_DESCRIPTION_LENGTH
  ) {
    return {
      ok: false,
      message: `Report description must be between ${MIN_DESCRIPTION_LENGTH} and ${MAX_DESCRIPTION_LENGTH} characters.`,
    };
  }

  if (website !== undefined && website !== null && typeof website !== 'string') {
    return { ok: false, message: 'Invalid honeypot field.' };
  }
  const normalizedWebsite = typeof website === 'string' ? website.trim() : '';

  let validatedContext: ValidatedContext;
  if (context === undefined || context === null) {
    if (source !== 'general') {
      return { ok: false, message: 'Report context is required for this source.' };
    }
    validatedContext = {
      label: 'General / App-wide',
      itemNumber: null,
      isUnnumbered: null,
      title: 'General / App-wide',
      language: null,
      soundingKey: null,
      originalKey: null,
      capo: null,
      scriptureReference: null,
    };
  } else {
    if (!isPlainObject(context)) {
      return { ok: false, message: 'Report context must be a JSON object.' };
    }

    if (typeof context.label !== 'string') {
      return { ok: false, message: 'Context label is required.' };
    }
    const label = context.label.trim();
    if (label.length < 1 || label.length > 300) {
      return {
        ok: false,
        message: 'Context label must be between 1 and 300 characters.',
      };
    }

    const itemNumberResult = validateOptionalInteger(
      context.itemNumber,
      1,
      99_999,
      'context.itemNumber',
    );
    if (!itemNumberResult.ok) return itemNumberResult;

    let isUnnumbered: boolean | null = null;
    if (context.isUnnumbered !== undefined && context.isUnnumbered !== null) {
      if (typeof context.isUnnumbered !== 'boolean') {
        return {
          ok: false,
          message: 'Field "context.isUnnumbered" must be a boolean.',
        };
      }
      isUnnumbered = context.isUnnumbered;
    }

    const titleResult = validateOptionalBoundedString(
      context.title,
      200,
      'context.title',
    );
    if (!titleResult.ok) return titleResult;

    let language: 'EN' | 'TL' | null = null;
    if (context.language !== undefined && context.language !== null) {
      if (typeof context.language !== 'string') {
        return {
          ok: false,
          message: 'Field "context.language" must be a string.',
        };
      }
      const normalizedLang = context.language.trim().toUpperCase();
      if (normalizedLang.length > 0) {
        if (!ALLOWED_LANGUAGES.has(normalizedLang)) {
          return {
            ok: false,
            message: 'Field "context.language" must be EN or TL.',
          };
        }
        language = normalizedLang as 'EN' | 'TL';
      }
    }

    const soundingKeyResult = validateOptionalBoundedString(
      context.soundingKey,
      16,
      'context.soundingKey',
    );
    if (!soundingKeyResult.ok) return soundingKeyResult;

    const originalKeyResult = validateOptionalBoundedString(
      context.originalKey,
      16,
      'context.originalKey',
    );
    if (!originalKeyResult.ok) return originalKeyResult;

    const capoResult = validateOptionalInteger(
      context.capo,
      0,
      11,
      'context.capo',
    );
    if (!capoResult.ok) return capoResult;

    const scriptureResult = validateOptionalBoundedString(
      context.scriptureReference,
      200,
      'context.scriptureReference',
    );
    if (!scriptureResult.ok) return scriptureResult;

    validatedContext = {
      label,
      itemNumber: itemNumberResult.value,
      isUnnumbered,
      title: titleResult.value,
      language,
      soundingKey: soundingKeyResult.value,
      originalKey: originalKeyResult.value,
      capo: capoResult.value,
      scriptureReference: scriptureResult.value,
    };
  }

  const appVersionResult = validateOptionalBoundedString(
    appVersion,
    64,
    'appVersion',
  );
  if (!appVersionResult.ok) return appVersionResult;
  const normalizedAppVersion = appVersionResult.value ?? 'unknown';

  let normalizedPlatform = 'unknown';
  if (platform !== undefined && platform !== null) {
    if (typeof platform !== 'string') {
      return { ok: false, message: 'Field "platform" must be a string.' };
    }
    const lower = platform.trim().toLowerCase();
    if (lower.length > 0) {
      if (!ALLOWED_PLATFORMS.has(lower)) {
        return { ok: false, message: 'Unrecognized platform value.' };
      }
      normalizedPlatform = lower;
    }
  }

  return {
    ok: true,
    report: {
      source: source as ReportSource,
      category: category as ReportCategory,
      description: trimmedDescription,
      website: normalizedWebsite,
      context: validatedContext,
      appVersion: normalizedAppVersion,
      platform: normalizedPlatform,
    },
  };
}

function getClientIp(request: Request): string {
  const forwarded = request.headers.get('x-forwarded-for');
  if (forwarded) {
    const first = forwarded.split(',')[0]?.trim();
    if (first) return first;
  }
  const realIp = request.headers.get('x-real-ip')?.trim();
  if (realIp) return realIp;
  return 'unknown';
}

function isRateLimited(ip: string, nowMs: number): boolean {
  const cutoff = nowMs - RATE_LIMIT_WINDOW_MS;
  const existing = rateLimitStore.get(ip) ?? [];
  const recent = existing.filter((ts) => ts > cutoff);

  if (recent.length >= RATE_LIMIT_MAX_REQUESTS) {
    rateLimitStore.set(ip, recent);
    return true;
  }

  recent.push(nowMs);
  rateLimitStore.set(ip, recent);

  // Prevent unbounded memory growth on warm instances.
  if (rateLimitStore.size > RATE_LIMIT_MAX_TRACKED_IPS) {
    for (const [key, timestamps] of rateLimitStore.entries()) {
      const pruned = timestamps.filter((ts) => ts > cutoff);
      if (pruned.length === 0) {
        rateLimitStore.delete(key);
      } else {
        rateLimitStore.set(key, pruned);
      }
    }
    while (rateLimitStore.size > RATE_LIMIT_MAX_TRACKED_IPS) {
      const oldestKey = rateLimitStore.keys().next().value;
      if (oldestKey === undefined) break;
      rateLimitStore.delete(oldestKey);
    }
  }

  return false;
}

export function buildEmailContent(report: ValidatedReport): {
  subject: string;
  html: string;
  text: string;
} {
  const sourceLabel = SOURCE_LABELS[report.source];
  const categoryLabel = CATEGORY_LABELS[report.category];
  const subject = sanitizeSubject(
    `[Presby Hymns][${sourceLabel}][${categoryLabel}] ${report.context.label}`,
  );

  const metaRows: Array<[string, string]> = [
    ['Source', sourceLabel],
    ['Category', categoryLabel],
    ['Context', report.context.label],
  ];

  if (report.context.language) {
    metaRows.push(['Language', report.context.language]);
  }
  if (report.context.soundingKey || report.context.originalKey) {
    const keyParts = [
      report.context.soundingKey ?? '?',
      report.context.originalKey
        ? `(Original ${report.context.originalKey})`
        : '',
      report.context.capo !== null ? `Capo ${report.context.capo}` : '',
    ].filter((part) => part.length > 0);
    metaRows.push(['Musical Key', keyParts.join(' · ')]);
  }
  if (report.context.scriptureReference) {
    metaRows.push(['Scripture', report.context.scriptureReference]);
  }
  metaRows.push(['Platform', report.platform]);
  metaRows.push(['App Version', report.appVersion]);

  const tableRowsHtml = metaRows
    .map(
      ([label, value]) =>
        `<tr><th style="text-align:left;padding:6px 12px 6px 0;color:#646E78;vertical-align:top;white-space:nowrap;">${escapeHtml(label)}</th><td style="padding:6px 0;color:#1E2429;">${escapeHtml(value)}</td></tr>`,
    )
    .join('');

  const html = [
    '<div style="font-family:Inter,Arial,sans-serif;max-width:640px;color:#1E2429;">',
    '<h2 style="margin:0 0 12px;color:#2C3E50;">Presby Hymns Anonymous Report</h2>',
    `<table style="border-collapse:collapse;width:100%;margin-bottom:16px;">${tableRowsHtml}</table>`,
    '<h3 style="margin:16px 0 8px;color:#2C3E50;font-size:15px;">Details</h3>',
    `<pre style="white-space:pre-wrap;word-break:break-word;background:#F5F6F4;border:1px solid #E0E2DC;border-radius:8px;padding:12px;font-family:Inter,Arial,sans-serif;font-size:14px;line-height:1.5;margin:0;">${escapeHtml(report.description)}</pre>`,
    '<p style="margin-top:16px;font-size:12px;color:#646E78;">Sent anonymously and one-way from the Presby Hymns app.</p>',
    '</div>',
  ].join('');

  const text = [
    'Presby Hymns Anonymous Report',
    ...metaRows.map(([label, value]) => `${label}: ${value}`),
    '---',
    report.description,
  ].join('\n');

  return { subject, html, text };
}

async function readBodyWithLimit(
  request: Request,
  maxBytes: number,
): Promise<
  | { ok: true; bytes: Uint8Array }
  | { ok: false; tooLarge: boolean }
> {
  if (!request.body) {
    try {
      const buf = await request.arrayBuffer();
      if (buf.byteLength > maxBytes) {
        return { ok: false, tooLarge: true };
      }
      return { ok: true, bytes: new Uint8Array(buf) };
    } catch {
      return { ok: false, tooLarge: false };
    }
  }

  const reader = request.body.getReader();
  const chunks: Uint8Array[] = [];
  let totalBytes = 0;

  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      if (value) {
        totalBytes += value.byteLength;
        if (totalBytes > maxBytes) {
          await reader.cancel().catch(() => {});
          return { ok: false, tooLarge: true };
        }
        chunks.push(value);
      }
    }
  } catch {
    await reader.cancel().catch(() => {});
    return { ok: false, tooLarge: false };
  }

  const combined = new Uint8Array(totalBytes);
  let offset = 0;
  for (const chunk of chunks) {
    combined.set(chunk, offset);
    offset += chunk.byteLength;
  }
  return { ok: true, bytes: combined };
}

export async function OPTIONS(request: Request): Promise<Response> {
  const cors = buildCors(request, process.env, true);
  return new Response(null, {
    status: 204,
    headers: cors.headers,
  });
}

export async function POST(request: Request): Promise<Response> {
  const env = process.env;
  const cors = buildCors(request, env);

  // 1. CORS Origin check
  if (!cors.allowed) {
    return jsonResponse(
      403,
      {
        ok: false,
        error: 'forbidden',
        message: 'Origin is not allowed.',
      },
      cors.headers,
    );
  }

  // 2. Optional client key authentication
  const configuredClientKey = (env.REPORT_CLIENT_KEY ?? '').trim();
  if (configuredClientKey.length > 0) {
    const providedKey = (request.headers.get('x-report-key') ?? '').trim();
    if (
      providedKey.length === 0 ||
      !verifyClientKey(configuredClientKey, providedKey)
    ) {
      return jsonResponse(
        401,
        {
          ok: false,
          error: 'unauthorized',
          message: 'Report submission is unauthorized.',
        },
        cors.headers,
      );
    }
  }

  // 3. Body size guard (16 KB)
  const contentLengthHeader = request.headers.get('content-length');
  if (contentLengthHeader) {
    const parsedLength = Number(contentLengthHeader);
    if (Number.isFinite(parsedLength) && parsedLength > MAX_BODY_BYTES) {
      return jsonResponse(
        413,
        {
          ok: false,
          error: 'payload_too_large',
          message: 'Report payload exceeds the 16 KB limit.',
        },
        cors.headers,
      );
    }
  }

  const bodyRead = await readBodyWithLimit(request, MAX_BODY_BYTES);
  if (!bodyRead.ok) {
    if (bodyRead.tooLarge) {
      return jsonResponse(
        413,
        {
          ok: false,
          error: 'payload_too_large',
          message: 'Report payload exceeds the 16 KB limit.',
        },
        cors.headers,
      );
    }
    return jsonResponse(
      400,
      {
        ok: false,
        error: 'invalid_request',
        message: 'Unable to read request body.',
      },
      cors.headers,
    );
  }

  // 4. JSON parse & schema validation
  const rawText = new TextDecoder().decode(bodyRead.bytes).trim();
  if (rawText.length === 0) {
    return jsonResponse(
      400,
      {
        ok: false,
        error: 'invalid_request',
        message: 'Request body cannot be empty.',
      },
      cors.headers,
    );
  }

  let parsedJson: unknown;
  try {
    parsedJson = JSON.parse(rawText);
  } catch {
    return jsonResponse(
      400,
      {
        ok: false,
        error: 'invalid_request',
        message: 'Request body must be valid JSON.',
      },
      cors.headers,
    );
  }

  const validation = validatePayload(parsedJson);
  if (!validation.ok) {
    return jsonResponse(
      400,
      {
        ok: false,
        error: 'invalid_request',
        message: validation.message,
      },
      cors.headers,
    );
  }

  // 5. Honeypot check (silent drop without burning rate limit or calling Resend)
  if (validation.report.website.length > 0) {
    return jsonResponse(200, { ok: true }, cors.headers);
  }

  // 6. Per-instance burst rate limit
  const clientIp = getClientIp(request);
  if (isRateLimited(clientIp, Date.now())) {
    return jsonResponse(
      429,
      {
        ok: false,
        error: 'rate_limited',
        message: 'Too many reports sent recently. Please try again shortly.',
      },
      {
        ...cors.headers,
        'Retry-After': '60',
      },
    );
  }

  // 7. Server config guard (never leak env var names)
  const resendApiKey = (env.RESEND_API_KEY ?? '').trim();
  const recipients = (env.REPORT_TO_EMAIL ?? '')
    .split(',')
    .map((entry) => entry.trim())
    .filter((entry) => entry.length > 0);
  const fromEmail =
    (env.REPORT_FROM_EMAIL ?? '').trim() || DEFAULT_FROM_EMAIL;

  if (resendApiKey.length === 0 || recipients.length === 0) {
    return jsonResponse(
      500,
      {
        ok: false,
        error: 'server_misconfigured',
        message: 'Reporting service is temporarily unavailable.',
      },
      cors.headers,
    );
  }

  // 8. Dispatch email via Resend REST API
  try {
    const { subject, html, text } = buildEmailContent(validation.report);
    const upstreamResponse = await fetch(RESEND_API_URL, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${resendApiKey}`,
        'Content-Type': 'application/json',
        'User-Agent': 'presby-hymns-report-api/1.0',
      },
      body: JSON.stringify({
        from: fromEmail,
        to: recipients,
        subject,
        html,
        text,
      }),
      signal: AbortSignal.timeout(RESEND_TIMEOUT_MS),
    });

    if (!upstreamResponse.ok) {
      await upstreamResponse.body?.cancel().catch(() => {});
      return jsonResponse(
        502,
        {
          ok: false,
          error: 'upstream_delivery_failed',
          message:
            'Could not deliver report right now. Please try again or copy the report.',
        },
        cors.headers,
      );
    }

    return jsonResponse(200, { ok: true }, cors.headers);
  } catch {
    return jsonResponse(
      502,
      {
        ok: false,
        error: 'upstream_delivery_failed',
        message:
          'Could not deliver report right now. Please try again or copy the report.',
      },
      cors.headers,
    );
  }
}

export async function GET(request: Request): Promise<Response> {
  return methodNotAllowedResponse(request);
}

export async function PUT(request: Request): Promise<Response> {
  return methodNotAllowedResponse(request);
}

export async function PATCH(request: Request): Promise<Response> {
  return methodNotAllowedResponse(request);
}

export async function DELETE(request: Request): Promise<Response> {
  return methodNotAllowedResponse(request);
}

export async function HEAD(request: Request): Promise<Response> {
  return methodNotAllowedResponse(request, true);
}
