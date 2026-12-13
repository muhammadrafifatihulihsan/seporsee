import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import test from 'node:test';

import { createApiServer } from '../src/app.ts';
import { loadApiConfig } from '../src/config/env.ts';
import { extractSafeErrorCode } from '../src/http/errors.ts';

const documentationPaths = [
  '/docs',
  '/docs/',
  '/docs/json',
  '/docs/yaml',
  '/docs/static/swagger-ui.css',
];

test('readiness memeriksa PostgreSQL dan liveness tetap tersedia saat database gagal', async (t) => {
  let available = true;
  const server = createApiServer(loadApiConfig({ NODE_ENV: 'test' }), async () => {
    if (!available) throw new Error('host=private-db password=fixture-secret');
    return true;
  });
  t.after(() => server.close());

  const ready = await server.inject('/ready');
  assert.equal(ready.statusCode, 200);
  assert.deepEqual(ready.json(), { status: 'ok', service: 'seporsee-api' });

  available = false;
  const unavailable = await server.inject('/ready');
  assert.equal(unavailable.statusCode, 503);
  assert.deepEqual(unavailable.json(), {
    error: 'SERVICE_UNAVAILABLE',
    message: 'Layanan belum siap. Coba lagi nanti.',
    requestId: unavailable.headers['x-request-id'],
  });
  assert.equal((await server.inject('/health')).statusCode, 200);
});

test('readiness menolak parameter query sebelum memeriksa database', async (t) => {
  let databaseChecked = false;
  const server = createApiServer(loadApiConfig({ NODE_ENV: 'test' }), async () => {
    databaseChecked = true;
    return true;
  });
  t.after(() => server.close());

  const invalid = await server.inject('/ready?unexpected=fixture-secret');
  assert.equal(invalid.statusCode, 400);
  assert.deepEqual(invalid.json(), {
    error: 'INVALID_REQUEST',
    message: 'Permintaan tidak valid.',
    requestId: invalid.headers['x-request-id'],
  });
  assert.equal(databaseChecked, false);
});

test('Swagger lokal memuat operasi layanan dan dokumen legal publik', async (t) => {
  const server = createApiServer(loadApiConfig({ NODE_ENV: 'test' }));
  t.after(() => server.close());

  const docs = await server.inject('/docs');
  assert.equal(docs.statusCode, 200);
  assert.match(docs.body, /Swagger UI/u);
  assert.equal(docs.headers['cache-control'], 'no-store');
  assert.equal(docs.headers['x-content-type-options'], 'nosniff');
  assert.equal((await server.inject('/docs/static/swagger-ui.css')).statusCode, 200);

  const document = await server.inject('/docs/json');
  assert.equal(document.statusCode, 200);
  const paths = document.json().paths;
  assert.deepEqual(Object.keys(paths).sort(), [
    '/',
    '/health',
    '/ready',
    '/v1/auth/email/address',
    '/v1/auth/email/resend',
    '/v1/auth/email/verify',
    '/v1/auth/google',
    '/v1/auth/google/challenges',
    '/v1/auth/google/link',
    '/v1/auth/login',
    '/v1/auth/logout',
    '/v1/auth/password/reset-requests',
    '/v1/auth/password/resets',
    '/v1/auth/refresh',
    '/v1/auth/register',
    '/v1/catalog/foods',
    '/v1/conversations',
    '/v1/conversations/{id}',
    '/v1/conversations/{id}/messages',
    '/v1/conversations/{id}/messages/stream',
    '/v1/conversations/{id}/preference-proposals/{proposalId}/resolve',
    '/v1/home',
    '/v1/internal/knowledge/versions/{id}/publish',
    '/v1/internal/knowledge/versions/{id}/revoke',
    '/v1/journal-entries',
    '/v1/journal-entries/sync',
    '/v1/journal-entries/{id}',
    '/v1/journal-entries/{id}/media',
    '/v1/journal-entries/{id}/removals',
    '/v1/journal-entries/{id}/restorations',
    '/v1/knowledge/documents',
    '/v1/knowledge/search',
    '/v1/legal/current',
    '/v1/me',
    '/v1/me/data-summary',
    '/v1/me/deletions',
    '/v1/me/deletions/status',
    '/v1/me/media',
    '/v1/me/preferences',
    '/v1/me/profile',
    '/v1/media/uploads',
    '/v1/media/{id}/content',
    '/v1/scans',
    '/v1/scans/label-analysis',
    '/v1/scans/{id}',
    '/v1/scans/{id}/confirmations',
  ]);
  assert.equal(loadApiConfig({ NODE_ENV: 'test' }).port, 8888);
  assert.equal(paths['/'].get.operationId, 'getRoot');
  assert.equal(paths['/health'].get.operationId, 'getHealth');
  assert.equal(paths['/ready'].get.operationId, 'getReadiness');
  assert.ok(paths['/ready'].get.responses['503'].content['application/json'].schema);
  assert.equal(paths['/v1/legal/current'].get.operationId, 'getLegalVersions');
  assert.deepEqual(paths['/v1/legal/current'].get.security, []);
});

test('produksi dan bind publik menutup UI, ekspor, dan aset Swagger', async (t) => {
  for (const config of [{ NODE_ENV: 'production' }, { NODE_ENV: 'test', HOST: '0.0.0.0' }]) {
    const server = createApiServer(loadApiConfig(config));
    t.after(() => server.close());

    for (const path of documentationPaths) {
      assert.equal((await server.inject(path)).statusCode, 404);
    }
  }
});

test('Swagger hanya melayani klien dan host loopback', async (t) => {
  const server = createApiServer(loadApiConfig({ NODE_ENV: 'test' }));
  t.after(() => server.close());

  for (const url of documentationPaths) {
    const remoteClient = await server.inject({
      url,
      remoteAddress: '192.0.2.10',
      headers: { host: 'localhost:3000', 'x-forwarded-for': '127.0.0.1' },
    });
    assert.equal(remoteClient.statusCode, 404, url);
    const forwardedHost = await server.inject({
      url,
      remoteAddress: '127.0.0.1',
      headers: { host: 'api.example.invalid', 'x-forwarded-host': 'localhost:3000' },
    });
    assert.equal(forwardedHost.statusCode, 404, url);
  }

  const localIPv6 = await server.inject({
    url: '/docs/json',
    remoteAddress: '::1',
    headers: { host: '[::1]:3000' },
  });
  assert.equal(localIPv6.statusCode, 200);
});

test('URL dengan encoding rusak mendapatkan kesalahan yang aman', async (t) => {
  const server = createApiServer(loadApiConfig({ NODE_ENV: 'test' }));
  t.after(() => server.close());

  const response = await server.inject('/%ZZfixture-secret');
  assert.equal(response.statusCode, 400);
  assert.deepEqual(response.json(), {
    error: 'INVALID_REQUEST',
    message: 'Permintaan tidak valid.',
    requestId: response.headers['x-request-id'],
  });
});

test('log menyimpan ID permintaan dan status tanpa mencatat data sensitif', () => {
  const appModule = new URL('../src/app.ts', import.meta.url);
  const envModule = new URL('../src/config/env.ts', import.meta.url);
  const output = execFileSync(
    process.execPath,
    [
      '--input-type=module',
      '-e',
      `
    import { createApiServer } from ${JSON.stringify(appModule.href)};
    import { loadApiConfig } from ${JSON.stringify(envModule.href)};
    const server = createApiServer(loadApiConfig({ NODE_ENV: 'development' }));
    try {
      await server.inject({
        url: '/ready?extra=sensitive-query-canary',
        headers: {
          authorization: 'Bearer sensitive-token-canary',
          cookie: 'session=sensitive-cookie-canary',
        },
      });
      await server.inject('/unknown/sensitive-path-canary');
    } finally {
      await server.close();
    }
  `,
    ],
    { encoding: 'utf8', timeout: 10_000 },
  );

  assert.doesNotMatch(output, /sensitive-(query|token|cookie|path)-canary/u);
  const requests = output
    .trim()
    .split('\n')
    .map((line) => JSON.parse(line));
  assert.deepEqual(
    requests.map((request) => request.statusCode),
    [400, 404],
  );
  assert.equal(requests[0].route, '/ready');
  assert.match(requests[0].reqId, /^[0-9a-f-]{36}$/u);
});

test('extractSafeErrorCode hanya mempertahankan kode galat mesin yang aman', () => {
  assert.equal(
    extractSafeErrorCode(Object.assign(new Error('auth failed'), { code: '28P01' })),
    '28P01',
  );
  assert.equal(
    extractSafeErrorCode(
      Object.assign(new Error('self-signed certificate'), { code: 'SELF_SIGNED_CERT_IN_CHAIN' }),
    ),
    'SELF_SIGNED_CERT_IN_CHAIN',
  );
  assert.equal(
    extractSafeErrorCode(
      new AggregateError([Object.assign(new Error('unreachable'), { code: 'ENETUNREACH' })]),
    ),
    'ENETUNREACH',
  );
  assert.equal(
    extractSafeErrorCode(
      new Error('wrapped', {
        cause: Object.assign(new Error('refused'), { code: 'ECONNREFUSED' }),
      }),
    ),
    'ECONNREFUSED',
  );
  assert.equal(
    extractSafeErrorCode(new Error('timeout exceeded when trying to connect')),
    'CONNECTION_TIMEOUT',
  );
  assert.equal(
    extractSafeErrorCode(new Error('The server does not support SSL connections')),
    'SSL_NOT_SUPPORTED',
  );
  assert.equal(
    extractSafeErrorCode(new Error('Connection terminated unexpectedly')),
    'CONNECTION_TERMINATED',
  );
  assert.equal(
    extractSafeErrorCode(new Error('host=private-db password=fixture-secret')),
    'UNKNOWN',
  );
  assert.equal(
    extractSafeErrorCode(
      Object.assign(new Error('bad code'), { code: 'postgresql://user:secret@host/db' }),
    ),
    'UNKNOWN',
  );
  assert.equal(extractSafeErrorCode(null), 'UNKNOWN');
});

test('log readiness mencatat errorCode tanpa membocorkan detail koneksi atau rahasia', () => {
  const appModule = new URL('../src/app.ts', import.meta.url);
  const envModule = new URL('../src/config/env.ts', import.meta.url);
  const output = execFileSync(
    process.execPath,
    [
      '--input-type=module',
      '-e',
      `
    import { createApiServer } from ${JSON.stringify(appModule.href)};
    import { loadApiConfig } from ${JSON.stringify(envModule.href)};
    let mode = 'tls';
    const server = createApiServer(loadApiConfig({ NODE_ENV: 'development' }), async () => {
      if (mode === 'tls') {
        throw Object.assign(new Error('password=sensitive-db-canary'), {
          code: 'SELF_SIGNED_CERT_IN_CHAIN',
        });
      }
      return false;
    });
    try {
      await server.inject('/ready');
      mode = 'not-ready';
      await server.inject('/ready');
    } finally {
      await server.close();
    }
  `,
    ],
    { encoding: 'utf8', timeout: 10_000 },
  );

  assert.doesNotMatch(output, /sensitive-db-canary/u);
  const warnings = output
    .trim()
    .split('\n')
    .map((line) => JSON.parse(line))
    .filter((entry) => entry.msg === 'PostgreSQL readiness check failed');
  assert.deepEqual(
    warnings.map((entry) => entry.errorCode),
    ['SELF_SIGNED_CERT_IN_CHAIN', 'DATABASE_NOT_READY'],
  );
});
