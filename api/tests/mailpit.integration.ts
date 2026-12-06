import assert from 'node:assert/strict';
import { createHash, createHmac, randomBytes, randomUUID } from 'node:crypto';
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

  const confirm = (value: string) =>
    app.inject({
      method: 'POST',
      url: '/v1/auth/email/verify',
      payload: { challengeId, code: value },
    });
  const wrongCode = String((Number(code) + 1) % 1_000_000).padStart(6, '0');
  assert.equal((await confirm(wrongCode)).statusCode, 400);
  const confirmations = await Promise.all([confirm(code), confirm(code)]);
  assert.deepEqual(confirmations.map((response) => response.statusCode).sort(), [200, 400]);
  const activation = confirmations.find((response) => response.statusCode === 200);
  assert.ok(activation);
  const { accountId, accessToken, refreshToken } = activation.json();
  assert.equal(activation.headers['cache-control'], 'no-store');
  assert.match(accessToken, /^[A-Za-z0-9_-]{43}$/u);
  assert.match(refreshToken, /^[A-Za-z0-9_-]{43}$/u);

  const account = await runtime.query(
    'SELECT email, password_hash FROM seporsee.accounts WHERE id = $1',
    [accountId],
  );
  assert.equal(account.rows[0]?.email, registration.email);
  assert.ok(await verify(account.rows[0]?.password_hash, registration.password));
  const consent = await runtime.query(
    'SELECT kind, version FROM seporsee.account_legal_consents WHERE account_id = $1 ORDER BY kind',
    [accountId],
  );
  assert.deepEqual(consent.rows, [
    { kind: 'privacy', version: registration.privacyVersion },
    { kind: 'terms', version: registration.termsVersion },
  ]);
  const session = await runtime.query(
    'SELECT access_digest, refresh_digest FROM seporsee.auth_sessions WHERE account_id = $1',
    [accountId],
  );
  assert.equal(session.rowCount, 1);
  assert.ok(
    createHash('sha256').update(accessToken).digest().equals(session.rows[0].access_digest),
  );
  assert.ok(
    createHash('sha256').update(refreshToken).digest().equals(session.rows[0].refresh_digest),
  );
  assert.equal((await confirm(code)).statusCode, 400);

  const repeat = await submit(registration);
  assert.equal(repeat.statusCode, 202);
  const repeatId = repeat.json().challengeId;
  assert.notEqual(repeatId, challengeId);
  const repeatPending = await runtime.query(
    'SELECT 1 FROM seporsee.pending_email_registrations WHERE id = $1',
    [repeatId],
  );
  assert.equal(repeatPending.rowCount, 0);
  const updatedInbox = await fetch('http://127.0.0.1:8025/api/v1/messages', {
    signal: AbortSignal.timeout(3_000),
  });
  const { messages: updatedMessages } = await updatedInbox.json();
  assert.equal(
    updatedMessages.filter((entry: { To: { Address: string }[] }) =>
      entry.To.some(({ Address }) => Address === registration.email),
    ).length,
    1,
  );

  for (let attempt = 0; attempt < 2; attempt++) {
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

test('kode yang kedaluwarsa, belum terkirim, atau sudah lima kali salah ditolak', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL, 'Set TEST_DATABASE_URL to the isolated registration DB');
  const key = randomBytes(32);
  const config = loadApiConfig({
    NODE_ENV: 'test',
    DATABASE_URL: process.env.TEST_DATABASE_URL,
    REGISTRATION_OTP_KEY: key.toString('hex'),
  });
  const app = createApiServer(config);
  t.after(() => app.close());
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());

  const codes = new Map<string, string>();
  const register = createEmailRegistration(
    pool,
    key,
    config.timeZone,
    async ({ challengeId, code }) => {
      codes.set(challengeId, code);
    },
  );
  const createPending = async () => {
    const result = await register(
      {
        nickname: 'Pengguna Uji',
        email: `fixture-${randomUUID()}@example.invalid`,
        password: 'Sandi uji panjang untuk registrasi',
        termsVersion: 'fixture-terms-current',
        privacyVersion: 'fixture-privacy-current',
      },
      '127.0.0.1',
    );
    assert.equal(result.status, 202);
    assert.ok('challengeId' in result);
    const code = codes.get(result.challengeId);
    assert.ok(code);
    return { challengeId: result.challengeId, code };
  };
  const confirm = (payload: { challengeId: string; code: string }) =>
    app.inject({ method: 'POST', url: '/v1/auth/email/verify', payload });

  const expired = await createPending();
  await pool.query(
    `
    UPDATE seporsee.pending_email_registrations
    SET requested_at = CURRENT_TIMESTAMP - INTERVAL '20 minutes',
        expires_at = CURRENT_TIMESTAMP - INTERVAL '10 minutes'
    WHERE id = $1
  `,
    [expired.challengeId],
  );
  assert.equal((await confirm(expired)).statusCode, 400);

  const unsent = await createPending();
  await pool.query('UPDATE seporsee.pending_email_registrations SET sent_at = NULL WHERE id = $1', [
    unsent.challengeId,
  ]);
  assert.equal((await confirm(unsent)).statusCode, 400);

  const locked = await createPending();
  const wrongCode = String((Number(locked.code) + 1) % 1_000_000).padStart(6, '0');
  for (let attempt = 0; attempt < 5; attempt++) {
    assert.equal((await confirm({ ...locked, code: wrongCode })).statusCode, 400);
  }
  assert.equal((await confirm(locked)).statusCode, 400);
  const state = await pool.query(
    'SELECT attempts FROM seporsee.pending_email_registrations WHERE id = $1',
    [locked.challengeId],
  );
  assert.deepEqual(state.rows, [{ attempts: 5 }]);
});
