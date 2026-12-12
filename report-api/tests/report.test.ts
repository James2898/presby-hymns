import assert from 'node:assert/strict';
import { afterEach, beforeEach, describe, it } from 'node:test';

import {
  DELETE,
  GET,
  HEAD,
  OPTIONS,
  PATCH,
  POST,
  PUT,
  escapeHtml,
  resetRateLimiterForTests,
  sanitizeSubject,
} from '../api/report.ts';

const ORIGINAL_ENV = { ...process.env };
const ORIGINAL_FETCH = globalThis.fetch;

function validHymnPayload(overrides: Record<string, unknown> = {}) {
  return {
    source: 'hymn',
    category: 'typo',
    description: "Verse 2 line 3 says 'light' instead of 'night'.",
    website: '',
    context: {
      label: 'Hymn #12 (EN) – Amazing Grace',
      itemNumber: 12,
      isUnnumbered: false,
      title: 'Amazing Grace',
      language: 'EN',
      soundingKey: 'G',
      originalKey: 'G',
      capo: 0,
      scriptureReference: null,
    },
    appVersion: '0.3.0+3',
    platform: 'android',
    ...overrides,
  };
}

function makePostRequest(
  body: string | Record<string, unknown>,
  headers: Record<string, string> = {},
): Request {
  const serialized = typeof body === 'string' ? body : JSON.stringify(body);
  return new Request('https://relay.example.test/api/report', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'x-forwarded-for': '203.0.113.10',
      ...headers,
    },
    body: serialized,
  });
}

describe('report-api /api/report handler', () => {
  beforeEach(() => {
    process.env = {
      ...ORIGINAL_ENV,
      RESEND_API_KEY: 're_test_secret_key',
      REPORT_TO_EMAIL: 'private-maintainer@example.test',
      REPORT_FROM_EMAIL: 'Presby Hymns Reports <onboarding@resend.dev>',
    };
    delete process.env.REPORT_CLIENT_KEY;
    delete process.env.ALLOWED_ORIGINS;
    resetRateLimiterForTests();
  });

  afterEach(() => {
    process.env = { ...ORIGINAL_ENV };
    globalThis.fetch = ORIGINAL_FETCH;
    resetRateLimiterForTests();
  });

  it('handles OPTIONS preflight with default wildcard CORS headers', async () => {
    const req = new Request('https://relay.example.test/api/report', {
      method: 'OPTIONS',
      headers: { Origin: 'https://web.example.test' },
    });
    const res = await OPTIONS(req);

    assert.equal(res.status, 204);
    assert.equal(res.headers.get('access-control-allow-origin'), '*');
    assert.equal(
      res.headers.get('access-control-allow-methods'),
      'POST, OPTIONS',
    );
    assert.equal(
      res.headers.get('access-control-allow-headers'),
      'Content-Type, X-Report-Key',
    );
    assert.equal(res.headers.get('access-control-max-age'), '86400');
  });

  it('handles restricted ALLOWED_ORIGINS on OPTIONS and POST', async () => {
    process.env.ALLOWED_ORIGINS =
      'https://allowed.example.test/, https://other.example.test';

    let resendCalled = false;
    globalThis.fetch = (async () => {
      resendCalled = true;
      return new Response(JSON.stringify({ id: 'email_1' }), { status: 200 });
    }) as typeof fetch;

    const allowedPreflight = await OPTIONS(
      new Request('https://relay.example.test/api/report', {
        method: 'OPTIONS',
        headers: { Origin: 'https://allowed.example.test' },
      }),
    );
    assert.equal(allowedPreflight.status, 204);
    assert.equal(
      allowedPreflight.headers.get('access-control-allow-origin'),
      'https://allowed.example.test',
    );
    assert.equal(allowedPreflight.headers.get('vary'), 'Origin');

    const disallowedPreflight = await OPTIONS(
      new Request('https://relay.example.test/api/report', {
        method: 'OPTIONS',
        headers: { Origin: 'https://evil.example.test' },
      }),
    );
    assert.equal(disallowedPreflight.status, 204);
    assert.equal(
      disallowedPreflight.headers.get('access-control-allow-origin'),
      null,
    );

    const disallowedPost = await POST(
      makePostRequest(validHymnPayload(), {
        Origin: 'https://evil.example.test',
      }),
    );
    assert.equal(disallowedPost.status, 403);
    assert.equal(resendCalled, false);

    // Native Android request (no Origin header) is allowed even when ALLOWED_ORIGINS is restricted
    const nativePost = await POST(makePostRequest(validHymnPayload()));
    assert.equal(nativePost.status, 200);
    assert.equal(resendCalled, true);
  });

  it('rejects unsupported HTTP methods with 405 and Allow header', async () => {
    const handlers = [
      ['GET', GET],
      ['PUT', PUT],
      ['PATCH', PATCH],
      ['DELETE', DELETE],
      ['HEAD', HEAD],
    ] as const;

    for (const [method, handler] of handlers) {
      const req = new Request('https://relay.example.test/api/report', {
        method,
      });
      const res = await handler(req);
      assert.equal(res.status, 405, `${method} should return 405`);
      assert.equal(res.headers.get('allow'), 'POST, OPTIONS');
      assert.equal(res.headers.get('access-control-allow-origin'), '*');
      if (method === 'HEAD') {
        assert.equal(await res.text(), '');
      } else {
        const body = (await res.json()) as { ok: boolean; error: string };
        assert.equal(body.ok, false);
        assert.equal(body.error, 'method_not_allowed');
      }
    }
  });

  it('enforces REPORT_CLIENT_KEY only when configured', async () => {
    let fetchCalls = 0;
    globalThis.fetch = (async () => {
      fetchCalls += 1;
      return new Response(JSON.stringify({ id: 'email_123' }), { status: 200 });
    }) as typeof fetch;

    // Unset -> allows request without X-Report-Key
    const openRes = await POST(makePostRequest(validHymnPayload()));
    assert.equal(openRes.status, 200);
    assert.equal(fetchCalls, 1);

    // Set -> rejects missing or wrong X-Report-Key with 401
    process.env.REPORT_CLIENT_KEY = 'super-secret-client-token';
    const missingKeyRes = await POST(makePostRequest(validHymnPayload()));
    assert.equal(missingKeyRes.status, 401);
    const missingBody = await missingKeyRes.text();
    assert.ok(!missingBody.includes('super-secret-client-token'));

    const wrongKeyRes = await POST(
      makePostRequest(validHymnPayload(), { 'X-Report-Key': 'wrong-token' }),
    );
    assert.equal(wrongKeyRes.status, 401);
    assert.equal(fetchCalls, 1);

    const validKeyRes = await POST(
      makePostRequest(validHymnPayload(), {
        'X-Report-Key': 'super-secret-client-token',
      }),
    );
    assert.equal(validKeyRes.status, 200);
    assert.equal(fetchCalls, 2);
  });

  it('rejects oversized payloads (> 16 KB) with 413 including chunked streams without Content-Length', async () => {
    const oversizedBody = JSON.stringify({
      ...validHymnPayload(),
      description: 'a'.repeat(17_000),
    });

    const res = await POST(makePostRequest(oversizedBody));
    assert.equal(res.status, 413);
    const json = (await res.json()) as { ok: boolean; error: string };
    assert.equal(json.ok, false);
    assert.equal(json.error, 'payload_too_large');

    // Streamed request without Content-Length stops reading past 16 KB
    let pulledChunks = 0;
    const stream = new ReadableStream<Uint8Array>({
      pull(controller) {
        pulledChunks += 1;
        controller.enqueue(new Uint8Array(8_192).fill(97));
        if (pulledChunks >= 10) {
          controller.close();
        }
      },
    });
    const streamedReq = new Request('https://relay.example.test/api/report', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-forwarded-for': '203.0.113.10',
      },
      body: stream,
      duplex: 'half',
    } as RequestInit);

    const streamedRes = await POST(streamedReq);
    assert.equal(streamedRes.status, 413);
    assert.ok(pulledChunks <= 4, `expected early cutoff, got ${pulledChunks} chunks`);
  });

  it('rejects Object.prototype keys in source and category with 400 invalid_request', async () => {
    const res = await POST(
      makePostRequest({
        source: 'toString',
        category: 'constructor',
        description: 'valid description text',
      }),
    );
    assert.equal(res.status, 400);
    const json = (await res.json()) as { ok: boolean; error: string };
    assert.equal(json.ok, false);
    assert.equal(json.error, 'invalid_request');
  });

  it('validates JSON structure and payload constraints (400)', async () => {
    const invalidBodies: Array<string | Record<string, unknown>> = [
      '',
      '{not-json',
      '[]',
      validHymnPayload({ source: 'unknown_source' }),
      validHymnPayload({ category: 'unknown_category' }),
      validHymnPayload({ description: '   1234   ' }),
      validHymnPayload({ description: 'x'.repeat(2001) }),
      validHymnPayload({ context: null }),
      validHymnPayload({ platform: 'smartfridge' }),
      validHymnPayload({
        context: { label: 'Hymn #1', capo: 15 },
      }),
      validHymnPayload({
        context: { label: 'Hymn #1', language: 'FR' },
      }),
    ];

    for (const badBody of invalidBodies) {
      const res = await POST(makePostRequest(badBody));
      assert.equal(res.status, 400);
      const json = (await res.json()) as { ok: boolean; error: string };
      assert.equal(json.ok, false);
      assert.equal(json.error, 'invalid_request');
    }
  });

  it('silently drops honeypot submissions without calling Resend', async () => {
    let resendCalled = false;
    globalThis.fetch = (async () => {
      resendCalled = true;
      return new Response(JSON.stringify({ id: 'should_not_send' }), {
        status: 200,
      });
    }) as typeof fetch;

    const res = await POST(
      makePostRequest(validHymnPayload({ website: 'https://spam.invalid' })),
    );
    assert.equal(res.status, 200);
    const json = (await res.json()) as { ok: boolean };
    assert.equal(json.ok, true);
    assert.equal(resendCalled, false);
  });

  it('strips CRLF from subjects and HTML-escapes client content in email body', async () => {
    let capturedUrl = '';
    let capturedHeaders: Record<string, string> = {};
    let capturedPayload: Record<string, unknown> = {};

    globalThis.fetch = (async (input: string | URL | Request, init?: RequestInit) => {
      capturedUrl = String(input);
      capturedHeaders = (init?.headers ?? {}) as Record<string, string>;
      capturedPayload = JSON.parse(String(init?.body ?? '{}')) as Record<
        string,
        unknown
      >;
      return new Response(JSON.stringify({ id: 'email_ok' }), { status: 200 });
    }) as typeof fetch;

    const res = await POST(
      makePostRequest(
        validHymnPayload({
          description: '<script>alert("xss")</script> & \'quotes\'',
          context: {
            label: "Hymn #1\r\nBcc: attacker@evil.test\n – Holy & <script>",
            itemNumber: 1,
            isUnnumbered: false,
            title: 'Holy & <script>',
            language: 'EN',
            soundingKey: 'Eb',
            originalKey: 'Eb',
            capo: 0,
            scriptureReference: null,
          },
        }),
      ),
    );

    assert.equal(res.status, 200);
    assert.equal(capturedUrl, 'https://api.resend.com/emails');
    assert.equal(capturedHeaders['Authorization'], 'Bearer re_test_secret_key');
    assert.equal(capturedHeaders['User-Agent'], 'presby-hymns-report-api/1.0');
    assert.deepEqual(capturedPayload['to'], ['private-maintainer@example.test']);

    const subject = String(capturedPayload['subject']);
    assert.ok(!subject.includes('\r'));
    assert.ok(!subject.includes('\n'));

    const html = String(capturedPayload['html']);
    assert.ok(!html.includes('<script>'));
    assert.ok(html.includes('&lt;script&gt;alert(&quot;xss&quot;)&lt;/script&gt;'));
    assert.ok(html.includes('&#39;quotes&#39;'));

    // Ensure reporter IP is never included in delivered email
    assert.ok(!html.includes('203.0.113.10'));
    assert.ok(!String(capturedPayload['text']).includes('203.0.113.10'));

    assert.equal(escapeHtml(`<&>"'`), '&lt;&amp;&gt;&quot;&#39;');
    assert.equal(sanitizeSubject('Hello\r\nWorld\t  Test'), 'Hello World Test');
  });

  it('returns generic 500 when required server env vars are missing without leaking var names', async () => {
    delete process.env.RESEND_API_KEY;
    delete process.env.REPORT_TO_EMAIL;

    const res = await POST(makePostRequest(validHymnPayload()));
    assert.equal(res.status, 500);
    const rawText = await res.text();
    assert.ok(!rawText.includes('RESEND_API_KEY'));
    assert.ok(!rawText.includes('REPORT_TO_EMAIL'));
    const json = JSON.parse(rawText) as { ok: boolean; error: string };
    assert.equal(json.ok, false);
    assert.equal(json.error, 'server_misconfigured');
  });

  it('enforces per-instance burst rate limiting (429 with Retry-After)', async () => {
    globalThis.fetch = (async () =>
      new Response(JSON.stringify({ id: 'email_ok' }), { status: 200 })) as typeof fetch;

    for (let i = 0; i < 5; i += 1) {
      const res = await POST(
        makePostRequest(validHymnPayload(), { 'x-forwarded-for': '198.51.100.7' }),
      );
      assert.equal(res.status, 200);
    }

    const throttled = await POST(
      makePostRequest(validHymnPayload(), { 'x-forwarded-for': '198.51.100.7' }),
    );
    assert.equal(throttled.status, 429);
    assert.equal(throttled.headers.get('retry-after'), '60');
    const json = (await throttled.json()) as { ok: boolean; error: string };
    assert.equal(json.ok, false);
    assert.equal(json.error, 'rate_limited');
  });

  it('defaults general source context when omitted and allows multi-recipient REPORT_TO_EMAIL', async () => {
    process.env.REPORT_TO_EMAIL =
      'primary@example.test, secondary@example.test';
    let capturedPayload: Record<string, unknown> = {};
    globalThis.fetch = (async (_input: string | URL | Request, init?: RequestInit) => {
      capturedPayload = JSON.parse(String(init?.body ?? '{}')) as Record<
        string,
        unknown
      >;
      return new Response(JSON.stringify({ id: 'email_general' }), {
        status: 200,
      });
    }) as typeof fetch;

    const res = await POST(
      makePostRequest({
        source: 'general',
        category: 'suggestion',
        description: 'Please add a dark mode toggle in the future.',
        website: '',
      }),
    );

    assert.equal(res.status, 200);
    assert.deepEqual(capturedPayload['to'], [
      'primary@example.test',
      'secondary@example.test',
    ]);
    assert.ok(String(capturedPayload['subject']).includes('General / App-wide'));
  });

  it('accepts confession source and formats Westminster Confession subject/body', async () => {
    let capturedPayload: Record<string, unknown> = {};
    globalThis.fetch = (async (_input: string | URL | Request, init?: RequestInit) => {
      capturedPayload = JSON.parse(String(init?.body ?? '{}')) as Record<
        string,
        unknown
      >;
      return new Response(JSON.stringify({ id: 'email_confession' }), {
        status: 200,
      });
    }) as typeof fetch;

    const res = await POST(
      makePostRequest({
        source: 'confession',
        category: 'typo',
        description: 'Section 2 scripture proof typo in Chapter 1.',
        website: '',
        context: {
          label: 'Westminster Confession Ch.1 (EN) – Of the Holy Scripture',
          itemNumber: 1,
          isUnnumbered: null,
          title: 'Of the Holy Scripture',
          language: 'EN',
          soundingKey: null,
          originalKey: null,
          capo: null,
          scriptureReference: null,
        },
        appVersion: '0.4.0+4',
        platform: 'web',
      }),
    );

    assert.equal(res.status, 200);
    assert.ok(
      String(capturedPayload['subject']).includes('Westminster Confession'),
    );
    assert.ok(
      String(capturedPayload['html']).includes('Westminster Confession'),
    );
    assert.ok(
      String(capturedPayload['text']).includes('Of the Holy Scripture'),
    );
  });

  it('returns generic 502 on Resend failure or network error without leaking upstream details', async () => {
    globalThis.fetch = (async () =>
      new Response(
        JSON.stringify({
          message: 'Upstream secret failure re_test_secret_key private-maintainer@example.test',
        }),
        { status: 500 },
      )) as typeof fetch;

    const failedRes = await POST(makePostRequest(validHymnPayload()));
    assert.equal(failedRes.status, 502);
    const failedBody = await failedRes.text();
    assert.ok(!failedBody.includes('re_test_secret_key'));
    assert.ok(!failedBody.includes('private-maintainer@example.test'));
    assert.ok(!failedBody.includes('Upstream secret failure'));

    globalThis.fetch = (async () => {
      throw new Error('ECONNRESET internal stack');
    }) as typeof fetch;

    const networkErrRes = await POST(makePostRequest(validHymnPayload()));
    assert.equal(networkErrRes.status, 502);
    const networkBody = await networkErrRes.text();
    assert.ok(!networkBody.includes('ECONNRESET'));
  });
});
