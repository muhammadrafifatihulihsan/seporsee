import assert from 'node:assert/strict';
import { createHash, createHmac, randomBytes, randomUUID } from 'node:crypto';
import test from 'node:test';

import { verify } from '@node-rs/argon2';
import pg from 'pg';

import { createApiServer } from '../src/app.ts';
import { loadApiConfig } from '../src/config/env.ts';
import { createEmailReplacement } from '../src/modules/auth/email-replacement.ts';
import { createEmailVerification } from '../src/modules/auth/email-verification.ts';
import { createLocalOtpMailer } from '../src/modules/auth/local-otp-mail.ts';
import { hashPassword } from '../src/modules/auth/password-policy.ts';
import { deliverPasswordResetBatch } from '../src/modules/auth/password-recovery.ts';
import { createEmailRegistration } from '../src/modules/auth/registration.ts';
import { issueSession } from '../src/modules/auth/sessions.ts';

test('pemulihan kata sandi memakai antrean netral, token sekali pakai, dan mencabut sesi lama', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const key = randomBytes(32);
  const config = loadApiConfig({
    NODE_ENV: 'test',
    DATABASE_URL: process.env.TEST_DATABASE_URL,
    REGISTRATION_OTP_KEY: key.toString('hex'),
    AUTH_RATE_LIMIT_KEY: randomBytes(32).toString('hex'),
  });
  const app = createApiServer(config, undefined, { deliverPasswordResetImmediately: false });
  t.after(() => app.close());
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const accountId = randomUUID();
  const email = `reset-${accountId}@example.invalid`;
  const unknown = `reset-${randomUUID()}@example.invalid`;
  const oldPassword = 'Frasa lama sintetis untuk reset';
  const newPassword = 'Frasa baru sintetis untuk reset 🦋';
  await pool.query(
    `INSERT INTO seporsee.accounts (id, email, nickname, password_hash, email_verified_at)
     VALUES ($1, $2, 'Pengguna Pemulihan', $3, CURRENT_TIMESTAMP)`,
    [accountId, email, await hashPassword(oldPassword)],
  );
  const old = await issueSession(pool, accountId);
  const request = (address: string) =>
    app.inject({
      method: 'POST',
      url: '/v1/auth/password/reset-requests',
      payload: { email: address },
    });
  const first = await request(email);
  const neutral = await request(unknown);
  assert.equal(first.statusCode, 202);
  assert.equal(neutral.statusCode, 202);
  assert.deepEqual(neutral.json(), first.json());
  assert.equal((await request(email.toUpperCase())).statusCode, 202);
  const batches = await Promise.all([
    deliverPasswordResetBatch(pool, key),
    deliverPasswordResetBatch(pool, key),
  ]);
  assert.equal(
    batches.reduce((count, batch) => count + batch.delivered, 0),
    1,
  );

  const inbox = await fetch('http://127.0.0.1:8025/api/v1/messages', {
    signal: AbortSignal.timeout(3_000),
  });
  assert.equal(inbox.status, 200);
  const { messages } = await inbox.json();
  const matches = (recipient: string) =>
    messages.filter((entry: { To: { Address: string }[] }) =>
      entry.To.some(({ Address }) => Address === recipient),
    );
  assert.equal(matches(email).length, 1);
  assert.equal(matches(unknown).length, 0);
  const detail = await fetch(
    `http://127.0.0.1:8025/api/v1/message/${encodeURIComponent(matches(email)[0].ID)}`,
    {
      signal: AbortSignal.timeout(3_000),
    },
  );
  assert.equal(detail.status, 200);
  const mail = await detail.json();
  const token = String(mail.Text)
    .match(/^[A-Za-z0-9_-]{43}\s*$/mu)?.[0]
    ?.trim();
  assert.ok(token);
  const confirm = (password: string) =>
    app.inject({
      method: 'POST',
      url: '/v1/auth/password/resets',
      payload: { token, password },
    });
  const rejected = await confirm('123456789012345');
  assert.equal(rejected.statusCode, 400);
  assert.equal(rejected.json().error, 'WEAK_PASSWORD');
  const attempts = await Promise.all([confirm(newPassword), confirm(newPassword)]);
  assert.deepEqual(attempts.map(({ statusCode }) => statusCode).sort(), [204, 400]);
  assert.equal(
    (
      await app.inject({
        url: '/v1/me',
        headers: { authorization: `Bearer ${old.accessToken}` },
      })
    ).statusCode,
    401,
  );
  assert.equal(
    (
      await app.inject({
        method: 'POST',
        url: '/v1/auth/refresh',
        payload: { refreshToken: old.refreshToken },
      })
    ).statusCode,
    401,
  );
  const login = (password: string) =>
    app.inject({
      method: 'POST',
      url: '/v1/auth/login',
      payload: { email, password },
    });
  assert.equal((await login(oldPassword)).statusCode, 401);
  assert.equal((await login(newPassword)).statusCode, 200);
});

test('pemulihan menolak token yang belum terkirim atau kedaluwarsa', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const key = randomBytes(32);
  const config = loadApiConfig({
    NODE_ENV: 'test',
    DATABASE_URL: process.env.TEST_DATABASE_URL,
    REGISTRATION_OTP_KEY: key.toString('hex'),
  });
  const app = createApiServer(config, undefined, { deliverPasswordResetImmediately: false });
  t.after(() => app.close());
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const accountId = randomUUID();
  const email = `reset-failed-${accountId}@example.invalid`;
  await pool.query(
    `INSERT INTO seporsee.accounts (id, email, nickname, password_hash, email_verified_at)
     VALUES ($1, $2, 'Pengguna Uji', '$argon2id$fixture', CURRENT_TIMESTAMP)`,
    [accountId, email],
  );
  assert.equal(
    (
      await app.inject({
        method: 'POST',
        url: '/v1/auth/password/reset-requests',
        payload: { email },
      })
    ).statusCode,
    202,
  );
  let token: string | undefined;
  const failed = await deliverPasswordResetBatch(pool, key, async ({ recipient, code }) => {
    if (recipient === email) token = code;
    throw new Error('Synthetic SMTP failure');
  });
  assert.ok(token, 'The controlled worker must receive the queued reset token.');
  assert.deepEqual(failed, { claimed: 1, delivered: 0 });
  const confirm = () =>
    app.inject({
      method: 'POST',
      url: '/v1/auth/password/resets',
      payload: { token, password: 'Frasa baru sintetis untuk keamanan' },
    });
  assert.equal((await confirm()).statusCode, 400);
  await pool.query(`UPDATE seporsee.password_resets SET lease_until = NULL WHERE account_id = $1`, [
    accountId,
  ]);
  let retriedSameToken = false;
  const retry = await deliverPasswordResetBatch(pool, key, async ({ recipient, code }) => {
    retriedSameToken = recipient === email && code === token;
  });
  assert.deepEqual(retry, { claimed: 1, delivered: 1 });
  assert.ok(retriedSameToken, 'The retry must deliver the same token to the same recipient.');
  await pool.query(
    `UPDATE seporsee.password_resets SET requested_at = CURRENT_TIMESTAMP - INTERVAL '12 minutes',
       expires_at = CURRENT_TIMESTAMP - INTERVAL '2 minutes' WHERE account_id = $1`,
    [accountId],
  );
  assert.equal((await confirm()).statusCode, 400);
});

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
    password: ' Frasa sandi sintetis café 🦋 ',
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

test('kata sandi yang pernah bocor ditolak sebelum menyimpan pendaftaran atau mengirim OTP', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const config = loadApiConfig({
    NODE_ENV: 'test',
    DATABASE_URL: process.env.TEST_DATABASE_URL,
    REGISTRATION_OTP_KEY: randomBytes(32).toString('hex'),
  });
  const app = createApiServer(config);
  t.after(() => app.close());
  const email = `weak-${randomUUID()}@example.invalid`;
  const password = '123456789012345';
  const response = await app.inject({
    method: 'POST',
    url: '/v1/auth/register',
    payload: { ...replacementFixture, email, password },
  });
  assert.equal(response.statusCode, 400);
  assert.equal(response.headers['cache-control'], 'no-store');
  assert.equal(response.json().error, 'WEAK_PASSWORD');
  assert.ok(!response.body.includes(password));

  const client = new pg.Client(config.database);
  await client.connect();
  t.after(() => client.end());
  const pending = await client.query(
    'SELECT id FROM seporsee.pending_email_registrations WHERE email = $1',
    [email],
  );
  assert.equal(pending.rowCount, 0);
  const inbox = await fetch('http://127.0.0.1:8025/api/v1/messages', {
    signal: AbortSignal.timeout(3_000),
  });
  assert.equal(inbox.status, 200);
  const { messages } = await inbox.json();
  assert.ok(
    !messages.some((entry: { To: { Address: string }[] }) =>
      entry.To.some(({ Address }) => Address === email),
    ),
  );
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

const replacementFixture = {
  nickname: 'Pengguna Uji',
  password: 'Sandi sintetis panjang untuk pendaftaran',
  termsVersion: 'fixture-terms-current',
  privacyVersion: 'fixture-privacy-current',
};

async function createReplacementFixture(pool: pg.Pool, key: Buffer) {
  let initialCode: string | undefined;
  const register = createEmailRegistration(pool, key, 'Asia/Jakarta', async ({ code }) => {
    initialCode = code;
  });
  const email = `pending-${randomUUID()}@example.invalid`;
  const result = await register({ ...replacementFixture, email }, '127.0.0.1');
  assert.equal(result.status, 202);
  assert.ok('challengeId' in result && initialCode);
  return { challengeId: result.challengeId, email, code: initialCode };
}

async function backdateCode(pool: pg.Pool, challengeId: string, expired = false) {
  await pool.query(
    `UPDATE seporsee.pending_email_registrations
     SET requested_at = CASE WHEN $2 THEN CURRENT_TIMESTAMP - INTERVAL '11 minutes'
          ELSE CURRENT_TIMESTAMP - INTERVAL '61 seconds' END,
       expires_at = CASE WHEN $2 THEN CURRENT_TIMESTAMP - INTERVAL '1 minute' ELSE expires_at END
     WHERE id = $1`,
    [challengeId, expired],
  );
}

async function readReplacementCode(recipient: string) {
  const response = await fetch('http://127.0.0.1:8025/api/v1/messages', {
    signal: AbortSignal.timeout(3_000),
  });
  assert.equal(response.status, 200);
  const { messages } = await response.json();
  const matching = messages.filter(
    (entry: { To: { Address: string }[] }) =>
      entry.To.length === 1 && entry.To[0]?.Address === recipient,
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
  return code;
}

test('HTTP kirim ulang dan ubah email memakai satu pengiriman dan mempertahankan waktu persetujuan', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const key = randomBytes(32);
  const config = loadApiConfig({
    NODE_ENV: 'test',
    DATABASE_URL: process.env.TEST_DATABASE_URL,
    REGISTRATION_OTP_KEY: key.toString('hex'),
  });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const app = createApiServer(config);
  t.after(() => app.close());
  const base = await app.listen({ host: '127.0.0.1', port: 0 });
  const request = (method: string, route: string, payload: object) =>
    fetch(`${base}/v1/auth/email/${route}`, {
      method,
      body: JSON.stringify(payload),
      headers: { 'content-type': 'application/json' },
      signal: AbortSignal.timeout(5_000),
    });
  const old = await createReplacementFixture(pool, key);
  const original = await pool.query(
    'SELECT consent_accepted_at FROM seporsee.pending_email_registrations WHERE id = $1',
    [old.challengeId],
  );
  const body = { challengeId: old.challengeId, operationId: randomUUID() };
  assert.equal((await request('POST', 'resend', body)).status, 429);
  await backdateCode(pool, old.challengeId, true);
  const competing = { ...body, operationId: randomUUID() };
  const [first, second] = await Promise.all([
    request('POST', 'resend', body),
    request('POST', 'resend', competing),
  ]);
  const [accepted, other, acceptedBody] =
    first.status === 202 ? [first, second, body] : [second, first, competing];
  assert.equal(accepted.status, 202);
  assert.ok([400, 429].includes(other.status));
  assert.equal(accepted.headers.get('cache-control'), 'no-store');
  const resend = await accepted.json();
  assert.equal(resend.email, old.email);
  assert.notEqual(resend.challengeId, old.challengeId);
  assert.equal(Date.parse(resend.expiresAt) - Date.parse(resend.resendAvailableAt), 9 * 60_000);
  const replay = await request('POST', 'resend', acceptedBody);
  assert.equal(replay.status, 202);
  assert.deepEqual(await replay.json(), resend);
  const resendCode = await readReplacementCode(old.email);
  assert.notEqual(resendCode, old.code);
  assert.equal(
    (await request('POST', 'verify', { challengeId: old.challengeId, code: old.code })).status,
    400,
  );

  const newEmail = `Changed-${randomUUID()}@example.invalid`;
  await backdateCode(pool, resend.challengeId);
  const clash = await request('PATCH', 'address', { ...acceptedBody, email: newEmail });
  assert.equal(clash.status, 409);
  const changed = await request('PATCH', 'address', {
    challengeId: resend.challengeId,
    operationId: randomUUID(),
    email: newEmail,
  });
  assert.equal(changed.status, 202);
  const replacement = await changed.json();
  assert.equal(replacement.email, newEmail);
  const code = await readReplacementCode(newEmail);
  assert.notEqual(code, resendCode);
  assert.equal(
    (await request('POST', 'verify', { challengeId: resend.challengeId, code: resendCode })).status,
    400,
  );
  const activation = await request('POST', 'verify', {
    challengeId: String(replacement.challengeId).toUpperCase(),
    code,
  });
  assert.equal(activation.status, 200);
  const { accountId } = await activation.json();
  const consents = await pool.query(
    'SELECT accepted_at FROM seporsee.account_legal_consents WHERE account_id = $1',
    [accountId],
  );
  assert.deepEqual(consents.rows, [
    { accepted_at: original.rows[0]?.consent_accepted_at },
    { accepted_at: original.rows[0]?.consent_accepted_at },
  ]);
  const account = await pool.query('SELECT email FROM seporsee.accounts WHERE id = $1', [
    accountId,
  ]);
  assert.equal(account.rows[0]?.email, newEmail);
});

test('SMTP gagal dan replay yang sedang diproses menjaga kode sebelumnya tetap berlaku', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const config = loadApiConfig({ NODE_ENV: 'test', DATABASE_URL: process.env.TEST_DATABASE_URL });
  const key = randomBytes(32);
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const old = await createReplacementFixture(pool, key);
  await backdateCode(pool, old.challengeId);
  let enter!: () => void;
  const entered = new Promise<void>((resolve) => {
    enter = resolve;
  });
  let release!: () => void;
  const released = new Promise<void>((resolve) => {
    release = resolve;
  });
  let sendCount = 0;
  const replace = createEmailReplacement(pool, key, async () => {
    sendCount += 1;
    enter();
    await released;
    throw new Error('Synthetic SMTP failure');
  });
  const payload = {
    challengeId: old.challengeId,
    operationId: randomUUID(),
    email: `reserved-${randomUUID()}@example.invalid`,
  };
  const first = replace(payload, '127.0.0.1');
  await Promise.race([entered, first]);
  try {
    assert.equal(sendCount, 1);
    assert.deepEqual(await replace(payload, '127.0.0.1'), { status: 503 });
    assert.deepEqual(await replace({ ...payload, operationId: randomUUID() }, '127.0.0.1'), {
      status: 429,
    });
    const register = createEmailRegistration(pool, key, config.timeZone, async () => {
      assert.fail('Pendaftaran paralel tidak boleh mengirim kode ke alamat yang dikunci');
    });
    for (const email of [old.email, payload.email.toUpperCase()]) {
      assert.deepEqual(await register({ ...replacementFixture, email }, '127.0.0.1'), {
        status: 429,
      });
    }
  } finally {
    release();
  }
  assert.deepEqual(await first, { status: 503 });
  assert.deepEqual(await replace(payload, '127.0.0.1'), { status: 503 });
  assert.equal(sendCount, 1);
  const activation = await createEmailVerification(pool, key)(old);
  assert.ok(activation?.accountId);
});
