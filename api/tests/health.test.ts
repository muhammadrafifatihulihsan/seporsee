import assert from 'node:assert/strict';
import type { AddressInfo } from 'node:net';
import test from 'node:test';

import { createApiServer } from '../src/app.ts';
import { loadApiConfig } from '../src/config/env.ts';

test('GET /health mengembalikan status siap dengan zona waktu Asia/Jakarta', async () => {
  const config = loadApiConfig({ PORT: '0', HOST: '127.0.0.1' });
  const server = createApiServer(config);

  await new Promise<void>((resolve) => server.listen(0, '127.0.0.1', resolve));

  try {
    const address = server.address() as AddressInfo;
    const response = await fetch(`http://127.0.0.1:${address.port}/health`);

    assert.equal(response.status, 200);
    const body = (await response.json()) as {
      status: string;
      service: string;
      timeZone: string;
      message: string;
    };
    assert.equal(body.status, 'ok');
    assert.equal(body.service, 'seporsee-api');
    assert.equal(body.timeZone, 'Asia/Jakarta');
  } finally {
    await new Promise<void>((resolve, reject) =>
      server.close((err) => (err ? reject(err) : resolve())),
    );
  }
});

test('Rute tidak dikenal mengembalikan 404 JSON', async () => {
  const config = loadApiConfig({ PORT: '0', HOST: '127.0.0.1' });
  const server = createApiServer(config);

  await new Promise<void>((resolve) => server.listen(0, '127.0.0.1', resolve));

  try {
    const address = server.address() as AddressInfo;
    const response = await fetch(`http://127.0.0.1:${address.port}/belum-ada`);

    assert.equal(response.status, 404);
    const body = (await response.json()) as { error: string };
    assert.equal(body.error, 'NOT_FOUND');
  } finally {
    await new Promise<void>((resolve, reject) =>
      server.close((err) => (err ? reject(err) : resolve())),
    );
  }
});
