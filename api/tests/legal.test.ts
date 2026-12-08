import assert from 'node:assert/strict';
import test from 'node:test';

import { createApiServer } from '../src/app.ts';
import { loadApiConfig } from '../src/config/env.ts';

test('dokumen legal belum tersedia jika sumber dokumen tidak terhubung', async (t) => {
  const server = createApiServer(loadApiConfig({ NODE_ENV: 'test' }));
  t.after(() => server.close());

  const response = await server.inject('/v1/legal/current');
  assert.equal(response.statusCode, 503);
  assert.equal(response.headers['cache-control'], 'no-store');
  assert.deepEqual(response.json(), {
    error: 'SERVICE_UNAVAILABLE',
    message: 'Layanan belum siap. Coba lagi nanti.',
    requestId: response.headers['x-request-id'],
  });
});

test('klien tidak bisa memilih versi lewat query pada endpoint dokumen aktif', async (t) => {
  const server = createApiServer(loadApiConfig({ NODE_ENV: 'test' }));
  t.after(() => server.close());

  const response = await server.inject('/v1/legal/current?version=future');
  assert.equal(response.statusCode, 400);
  assert.equal(response.json().error, 'INVALID_REQUEST');
});
