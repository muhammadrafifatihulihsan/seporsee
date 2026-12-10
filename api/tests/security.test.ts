import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import test from 'node:test';

import { createApiServer } from '../src/app.ts';
import { loadApiConfig } from '../src/config/env.ts';

test('header keamanan HTTP selalu terpasang pada rute API dan tidak menimpa CSP Swagger UI', async (t) => {
  const server = createApiServer(loadApiConfig({ NODE_ENV: 'test' }), async () => true);
  t.after(() => server.close());

  const apiRes = await server.inject('/health');
  assert.equal(apiRes.statusCode, 200);
  assert.equal(apiRes.headers['x-content-type-options'], 'nosniff');
  assert.equal(apiRes.headers['x-frame-options'], 'DENY');
  assert.equal(apiRes.headers['referrer-policy'], 'no-referrer');
  assert.equal(apiRes.headers['permissions-policy'], 'camera=(), microphone=(), geolocation=()');
  assert.equal(
    apiRes.headers['content-security-policy'],
    "default-src 'none'; frame-ancestors 'none'",
  );

  const docsRes = await server.inject('/docs');
  assert.equal(docsRes.statusCode, 200);
  assert.equal(docsRes.headers['x-frame-options'], 'DENY');
  assert.notEqual(
    docsRes.headers['content-security-policy'],
    "default-src 'none'; frame-ancestors 'none'",
  );

  const docsLikeRes = await server.inject('/docs-nonexistent');
  assert.equal(docsLikeRes.statusCode, 404);
  assert.equal(
    docsLikeRes.headers['content-security-policy'],
    "default-src 'none'; frame-ancestors 'none'",
  );
});

test('DOCS_TOKEN membuka Swagger di produksi hanya bila token operator cocok', async (t) => {
  const docsToken = randomBytes(24).toString('hex');
  const server = createApiServer(
    loadApiConfig({ NODE_ENV: 'production', DOCS_TOKEN: docsToken }),
    async () => true,
  );
  t.after(() => server.close());

  assert.equal((await server.inject('/docs/json')).statusCode, 404);
  assert.equal(
    (await server.inject({ url: '/docs/json', headers: { 'x-docs-token': 'token-salah' } }))
      .statusCode,
    404,
  );
  const allowed = await server.inject({
    url: '/docs/json',
    headers: { 'x-docs-token': docsToken },
  });
  assert.equal(allowed.statusCode, 200);
  assert.equal(allowed.headers['cache-control'], 'no-store');
  assert.ok(allowed.json().components.securitySchemes.operatorToken);
  assert.ok(allowed.json().components.securitySchemes.docsToken);
});

test('CORS hanya mengizinkan origin dalam daftar CORS_ALLOWED_ORIGINS', async (t) => {
  const server = createApiServer(
    loadApiConfig({
      NODE_ENV: 'test',
      CORS_ALLOWED_ORIGINS: 'https://app.seporsee.id,http://localhost:8080',
    }),
    async () => true,
  );
  t.after(() => server.close());

  const preflightOk = await server.inject({
    method: 'OPTIONS',
    url: '/health',
    headers: { origin: 'https://app.seporsee.id' },
  });
  assert.equal(preflightOk.statusCode, 204);
  assert.equal(preflightOk.headers['access-control-allow-origin'], 'https://app.seporsee.id');

  const disallowed = await server.inject({
    method: 'GET',
    url: '/health',
    headers: { origin: 'https://evil.example' },
  });
  assert.equal(disallowed.statusCode, 200);
  assert.equal(disallowed.headers['access-control-allow-origin'], undefined);
});

test('TRUST_PROXY hanya mempercayai x-forwarded-for saat diaktifkan secara eksplisit', async (t) => {
  const direct = createApiServer(
    loadApiConfig({ NODE_ENV: 'test', TRUST_PROXY: 'false' }),
    async () => true,
  );
  t.after(() => direct.close());
  direct.get('/_ip', { schema: { hide: true } }, async (req) => ({ ip: req.ip }));

  const proxied = createApiServer(
    loadApiConfig({ NODE_ENV: 'test', TRUST_PROXY: '1' }),
    async () => true,
  );
  t.after(() => proxied.close());
  proxied.get('/_ip', { schema: { hide: true } }, async (req) => ({ ip: req.ip }));

  const directRes = await direct.inject({
    url: '/_ip',
    remoteAddress: '127.0.0.1',
    headers: { 'x-forwarded-for': '203.0.113.42' },
  });
  assert.equal(directRes.json().ip, '127.0.0.1');

  const proxiedRes = await proxied.inject({
    url: '/_ip',
    remoteAddress: '127.0.0.1',
    headers: { 'x-forwarded-for': '203.0.113.42' },
  });
  assert.equal(proxiedRes.json().ip, '203.0.113.42');
});

test('konfigurasi menolak URL keluar tidak aman (anti-SSRF), SMTP host rusak, dan secret terlalu pendek', () => {
  for (const badUrl of [
    'http://api.deepseek.com',
    'file:///etc/passwd',
    'https://user:pass@api.deepseek.com',
    'https://api.deepseek.com?leak=1',
    'not-a-url',
  ]) {
    assert.throws(() =>
      loadApiConfig({
        NODE_ENV: 'test',
        DEEPSEEK_API_KEY: 'sk-test-key',
        DEEPSEEK_BASE_URL: badUrl,
      }),
    );
    assert.throws(() =>
      loadApiConfig({
        NODE_ENV: 'test',
        EMAIL_TRANSPORT: 'resend',
        RESEND_API_KEY: 're_test_key',
        EMAIL_FROM: 'noreply@seporsee.id',
        RESEND_ENDPOINT: badUrl,
      }),
    );
  }

  // Loopback http diizinkan khusus untuk mock lokal.
  const localMock = loadApiConfig({
    NODE_ENV: 'test',
    DEEPSEEK_API_KEY: 'sk-test-key',
    DEEPSEEK_BASE_URL: 'http://127.0.0.1:4010/v1/',
  });
  assert.equal(localMock.deepSeek?.baseUrl, 'http://127.0.0.1:4010/v1');

  assert.throws(() => loadApiConfig({ NODE_ENV: 'test', SMTP_HOST: 'bad host\r\n' }));
  assert.throws(() => loadApiConfig({ NODE_ENV: 'test', DOCS_TOKEN: 'terlalu-pendek' }));
  assert.throws(() => loadApiConfig({ NODE_ENV: 'test', OPERATOR_API_KEY: 'terlalu-pendek' }));
});
