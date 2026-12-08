import assert from 'node:assert/strict';
import test from 'node:test';

import { createApiServer } from '../src/app.ts';
import { loadApiConfig } from '../src/config/env.ts';

test('root dan health mempertahankan respons bootstrap', async (t) => {
  const server = createApiServer(loadApiConfig({ NODE_ENV: 'test' }));
  t.after(() => server.close());

  for (const url of ['/', '/health']) {
    const response = await server.inject({ method: 'GET', url });
    assert.equal(response.statusCode, 200);
    assert.equal(response.headers['cache-control'], 'no-store');
    assert.deepEqual(response.json(), {
      status: 'ok',
      service: 'seporsee-api',
      timeZone: 'Asia/Jakarta',
      message: 'Layanan dasar backend seporsee siap dikembangkan.',
    });
  }
});

test('rute tidak dikenal memberikan kesalahan JSON dengan ID permintaan dari server', async (t) => {
  const server = createApiServer(loadApiConfig({ NODE_ENV: 'test' }));
  t.after(() => server.close());

  const response = await server.inject({
    url: '/belum-ada',
    headers: { 'request-id': 'dari-klien', 'x-request-id': 'dari-klien' },
  });
  const body = response.json();
  assert.equal(response.statusCode, 404);
  assert.equal(body.error, 'NOT_FOUND');
  assert.match(body.requestId, /^[0-9a-f-]{36}$/u);
  assert.equal(body.requestId, response.headers['x-request-id']);
});
