import assert from 'node:assert/strict';
import { randomBytes, randomUUID } from 'node:crypto';
import test from 'node:test';

import { loadApiConfig } from '../src/config/env.ts';
import { createResendMailer } from '../src/modules/auth/email-transport.ts';

test('adapter Resend mengirim Idempotency-Key dan meredaksi kesalahan penyedia', async () => {
  const calls: Array<{ url: string; headers: Headers; body: string }> = [];
  const fakeFetch = (async (input: string | URL | Request, init?: RequestInit) => {
    calls.push({
      url: String(input),
      headers: new Headers(init?.headers),
      body: String(init?.body ?? ''),
    });
    return new Response(JSON.stringify({ id: 'email-1' }), { status: 200 });
  }) as typeof fetch;

  const mailer = createResendMailer(
    {
      transport: 'resend',
      apiKey: 're_test_secret_key',
      from: 'seporsee <no-reply@mail.rafitesting.cloud>',
      endpoint: 'https://api.resend.com',
    },
    'registration',
    fakeFetch,
  );
  const challengeId = randomUUID();
  await mailer({ recipient: 'pengguna@example.invalid', challengeId, code: '012345' });
  assert.equal(calls.length, 1);
  assert.equal(calls[0]?.url, 'https://api.resend.com/emails');
  assert.equal(calls[0]?.headers.get('idempotency-key'), `seporsee-registration-${challengeId}`);
  assert.equal(calls[0]?.headers.get('authorization'), 'Bearer re_test_secret_key');
  assert.match(calls[0]?.body ?? '', /012345/u);

  const failingFetch = (async () =>
    new Response('re_test_secret_key pengguna@example.invalid', { status: 429 })) as typeof fetch;
  const failingMailer = createResendMailer(
    {
      transport: 'resend',
      apiKey: 're_test_secret_key',
      from: 'seporsee <no-reply@mail.rafitesting.cloud>',
      endpoint: 'https://api.resend.com',
    },
    'registration',
    failingFetch,
  );
  await assert.rejects(
    failingMailer({ recipient: 'pengguna@example.invalid', challengeId, code: '012345' }),
    (error: unknown) => {
      assert.ok(error instanceof Error);
      assert.equal(error.message, 'Resend delivery rejected (429)');
      return true;
    },
  );
});

test('konfigurasi mengaktifkan REGISTRATION_OTP_KEY pada staging/produksi saat EMAIL_TRANSPORT=resend', () => {
  const REGISTRATION_OTP_KEY = randomBytes(32).toString('hex');
  const config = loadApiConfig({
    NODE_ENV: 'staging',
    HOST: '0.0.0.0',
    EMAIL_TRANSPORT: 'resend',
    RESEND_API_KEY: 're_staging_placeholder',
    EMAIL_FROM: 'no-reply@mail.rafitesting.cloud',
    REGISTRATION_OTP_KEY,
  });
  assert.ok(config.registrationOtpKey);
  assert.equal(config.email.transport, 'resend');
  assert.throws(
    () => loadApiConfig({ NODE_ENV: 'staging', EMAIL_TRANSPORT: 'resend' }),
    /RESEND_API_KEY/u,
  );
});
