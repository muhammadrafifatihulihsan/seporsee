import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import test from 'node:test';

import { createApiServer } from '../src/app.ts';
import { loadApiConfig } from '../src/config/env.ts';
import { isCompromisedPassword } from '../src/modules/auth/password-policy.ts';

const validRegistration = {
  nickname: 'Akun Uji',
  email: 'fixture@example.invalid',
  password: 'Kata sandi sintetis 2026',
  termsVersion: 'fixture-terms-current',
  privacyVersion: 'fixture-privacy-current',
};

test('daftar sandi bocor mencocokkan seluruh sandi dan mempertahankan spasi', () => {
  const candidate = '123456789012345';
  assert.equal(isCompromisedPassword(candidate), true);
  assert.equal(isCompromisedPassword(`sintetis ${candidate} 🦋`), false);
  assert.equal(isCompromisedPassword(` ${candidate} `), false);
});

test('registrasi menolak kata sandi pendek dan persetujuan yang hilang', async (t) => {
  const server = createApiServer(loadApiConfig({ NODE_ENV: 'test' }));
  t.after(() => server.close());
  for (const payload of [
    { ...validRegistration, password: 'terlalu pendek' },
    { ...validRegistration, password: 123456789012345 },
    { ...validRegistration, password: 'a'.repeat(129) },
    { ...validRegistration, password: `${'a'.repeat(14)}\ud800` },
    { ...validRegistration, password: '🦋'.repeat(14) },
    { ...validRegistration, privacyVersion: undefined },
  ]) {
    const response = await server.inject({ method: 'POST', url: '/v1/auth/register', payload });
    assert.equal(response.statusCode, 400);
    assert.equal(response.json().error, 'INVALID_REQUEST');
  }
});

test('registrasi mengembalikan 503 kalau konfigurasi lokal tidak ada', async (t) => {
  const server = createApiServer(loadApiConfig({ NODE_ENV: 'test' }));
  t.after(() => server.close());
  for (const password of [validRegistration.password, `${'🦋'.repeat(14)} `, '🦋'.repeat(128)]) {
    const response = await server.inject({
      method: 'POST',
      url: '/v1/auth/register',
      payload: { ...validRegistration, password },
    });
    assert.equal(response.statusCode, 503);
    assert.equal(response.json().error, 'SERVICE_UNAVAILABLE');
  }
});

test('verifikasi menolak format OTP yang salah dan konfigurasi lokal yang kosong', async (t) => {
  const server = createApiServer(loadApiConfig({ NODE_ENV: 'test' }));
  t.after(() => server.close());
  const challengeId = randomUUID();
  for (const [code, status] of [
    ['12345', 400],
    [123456, 400],
    ['012345', 503],
  ] as const) {
    const response = await server.inject({
      method: 'POST',
      url: '/v1/auth/email/verify',
      payload: { challengeId, code },
    });
    assert.equal(response.statusCode, status);
  }
});

test('penggantian OTP memerlukan ID operasi dan alamat baru yang valid', async (t) => {
  const server = createApiServer(loadApiConfig({ NODE_ENV: 'test' }));
  t.after(() => server.close());
  const payload = { challengeId: randomUUID(), operationId: randomUUID() };
  for (const request of [
    { method: 'POST', url: '/v1/auth/email/resend', payload: { challengeId: payload.challengeId } },
    { method: 'PATCH', url: '/v1/auth/email/address', payload: { ...payload, email: 'invalid' } },
  ] as const) {
    assert.equal((await server.inject(request)).statusCode, 400);
  }
  const unavailable = await server.inject({
    method: 'POST',
    url: '/v1/auth/email/resend',
    payload,
  });
  assert.equal(unavailable.statusCode, 503);
});
