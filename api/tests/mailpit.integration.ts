import assert from 'node:assert/strict';
import { createHmac, randomBytes, randomUUID } from 'node:crypto';
import test from 'node:test';

import { verify } from '@node-rs/argon2';
import pg from 'pg';

import { createApiServer } from '../src/app.ts';
import { loadApiConfig } from '../src/config/env.ts';
import { createLocalOtpMailer } from '../src/modules/auth/local-otp-mail.ts';
import { createEmailRegistration } from '../src/modules/auth/registration.ts';

test('Mailpit menerima kode OTP lokal hanya di alamat pendaftaran sintetis', async () => {
  const challengeId = randomUUID();
  const recipient = `Fixture-${challengeId}@example.invalid`;
  const code = '012345';
  await createLocalOtpMailer()({ recipient, challengeId, code });

  const inbox = await fetch('http://127.0.0.1:8025/api/v1/messages', {
    signal: AbortSignal.timeout(3_000),
  });
  assert.equal(inbox.status, 200);
  const { messages } = await inbox.json();
  const message = messages.find(
    (entry: { To: { Address: string }[] }) =>
      entry.To.length === 1 && entry.To[0]?.Address === recipient,
  );
  assert.ok(message, 'Pesan harus diterima di alamat persis yang dikirim');
  const detail = await fetch(
    `http://127.0.0.1:8025/api/v1/message/${encodeURIComponent(message.ID)}`,
    {
      signal: AbortSignal.timeout(3_000),
    },
  );
  assert.equal(detail.status, 200);
  const contents = await detail.json();
  assert.equal(contents.Subject, 'Kode verifikasi seporsee');
  assert.ok(contents.Text.includes(code), 'Badan email harus memuat kode enam digit');
  assert.ok(!contents.Subject.includes(code), 'Subjek email harus bebas dari kode');
});

test('registrasi menyimpan persetujuan dan digest, serta menahan permintaan berulang', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL, 'Set TEST_DATABASE_URL to the isolated registration DB');
  const key = randomBytes(32);
  const config = loadApiConfig({
    NODE_ENV: 'test',
    DATABASE_URL: process.env.TEST_DATABASE_URL,
    REGISTRATION_OTP_KEY: key.toString('hex'),
  });
  const app = createApiServer(config);
  t.after(() => app.close());
  const registration = {
    nickname: 'Pengguna Uji',
    email: `Fixture-${randomUUID()}@example.invalid`,
    password: 'Kata sandi sintetis yang panjang',
    termsVersion: 'fixture-terms-current',
    privacyVersion: 'fixture-privacy-current',
  };
  const submit = (payload: typeof registration) =>
    app.inject({ method: 'POST', url: '/v1/auth/register', payload });
  const wrongVersion = await submit({ ...registration, termsVersion: 'fixture-terms-old' });
  assert.equal(wrongVersion.statusCode, 409);
  const responses = await Promise.all([submit(registration), submit(registration)]);
  assert.deepEqual(responses.map((response) => response.statusCode).sort(), [202, 429]);
  const success = responses.find((response) => response.statusCode === 202);
  assert.ok(success);
  const { challengeId, expiresAt } = success.json();
  assert.deepEqual(Object.keys(success.json()).sort(), ['challengeId', 'expiresAt']);
  assert.ok(Date.parse(expiresAt) > Date.now());

  const summary = await fetch('http://127.0.0.1:8025/api/v1/messages', {
    signal: AbortSignal.timeout(3_000),
  });
  assert.equal(summary.status, 200);
  const { messages } = await summary.json();
  const matching = messages.filter(
    (entry: { To: { Address: string }[] }) =>
      entry.To.length === 1 && entry.To[0]?.Address === registration.email,
  );
  assert.equal(matching.length, 1);
  const detail = await fetch(
    `http://127.0.0.1:8025/api/v1/message/${encodeURIComponent(matching[0].ID)}`,
    { signal: AbortSignal.timeout(3_000) },
  );
  assert.equal(detail.status, 200);
  const body = await detail.json();
  const code = String(body.Text).match(/\b([0-9]{6})\b/u)?.[1];
  assert.ok(code);

  const runtime = new pg.Client(config.database);
  await runtime.connect();
  t.after(() => runtime.end());
  const { rows } = await runtime.query(
    `SELECT email, password_hash, terms_version, privacy_version, otp_digest,
            sent_at IS NOT NULL AS sent
     FROM seporsee.pending_email_registrations WHERE id = $1`,
    [challengeId],
  );
  const pending = rows[0];
  assert.ok(pending);
  assert.equal(pending.email, registration.email);
  assert.ok(await verify(pending.password_hash, registration.password));
  assert.equal(pending.terms_version, registration.termsVersion);
  assert.equal(pending.privacy_version, registration.privacyVersion);
  assert.equal(pending.sent, true);
  const digest = createHmac('sha256', key)
    .update(JSON.stringify(['registration-otp', challengeId, registration.email, code]))
    .digest();
  assert.ok(digest.equals(pending.otp_digest));

  for (let attempt = 0; attempt < 3; attempt++) {
    assert.equal(
      (await submit({ ...registration, termsVersion: 'fixture-terms-old' })).statusCode,
      409,
    );
  }
  assert.equal((await submit(registration)).statusCode, 429);
});

test('registrasi tidak menandai kode sebagai terkirim ketika SMTP gagal', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL, 'Set TEST_DATABASE_URL to the isolated registration DB');
  const config = loadApiConfig({ NODE_ENV: 'test', DATABASE_URL: process.env.TEST_DATABASE_URL });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const register = createEmailRegistration(pool, randomBytes(32), config.timeZone, async () => {
    throw new Error('Synthetic SMTP failure');
  });
  const email = `failed-${randomUUID()}@example.invalid`;
  await assert.rejects(
    register(
      {
        nickname: 'Pengguna Uji',
        email,
        password: 'Kata sandi sintetis yang panjang',
        termsVersion: 'fixture-terms-current',
        privacyVersion: 'fixture-privacy-current',
      },
      '127.0.0.1',
    ),
    /Synthetic SMTP failure/u,
  );
  const { rows } = await pool.query(
    'SELECT sent_at FROM seporsee.pending_email_registrations WHERE email = $1',
    [email],
  );
  assert.deepEqual(rows, [{ sent_at: null }]);
});
