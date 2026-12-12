import assert from 'node:assert/strict';
import { createHash, randomBytes, randomUUID } from 'node:crypto';
import { existsSync, readFileSync } from 'node:fs';
import test from 'node:test';

import pg from 'pg';

import { createApiServer } from '../src/app.ts';
import { loadApiConfig } from '../src/config/env.ts';
import {
  createConversation,
  getConversation,
  readAssistantTurns,
} from '../src/modules/assistant/conversations.ts';
import { hashPassword } from '../src/modules/auth/password-policy.ts';
import { cleanupRegistrationBatch } from '../src/modules/auth/registration-cleanup.ts';
import { issueSession } from '../src/modules/auth/sessions.ts';
import {
  intakePdfDocument,
  publishKnowledgeVersion,
  revokeKnowledgeVersion,
  rollbackKnowledgeVersion,
  searchPublishedKnowledge,
} from '../src/modules/knowledge/knowledge.ts';
import { cleanupMediaBatch } from '../src/modules/media/media.ts';
import type { ObjectStorage } from '../src/plugins/s3-storage.ts';
import {
  DEMO_ACCOUNT_EMAIL,
  DEMO_ACCOUNT_PASSWORD,
  DEMO_ACCOUNTS,
  seedDemoAccount,
} from '../src/postgres/seed-demo.ts';
import { buildSyntheticPdf } from './pdf-extractor.test.ts';

async function accountFixture(pool: pg.Pool, nickname: string, passwordHash = '$argon2id$fixture') {
  const accountId = randomUUID();
  await pool.query(
    `INSERT INTO seporsee.accounts (id, email, nickname, password_hash, email_verified_at)
     VALUES ($1, $2, $3, $4, CURRENT_TIMESTAMP)`,
    [accountId, `${accountId}@example.invalid`, nickname, passwordHash],
  );
  return accountId;
}

test('riwayat asisten mempertahankan pembuka serta urutan giliran lama dengan timestamp sama', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const config = loadApiConfig({ NODE_ENV: 'test', DATABASE_URL: process.env.TEST_DATABASE_URL });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const owner = await accountFixture(pool, 'Konteks chat');
  const created = await createConversation(pool, owner, { mode: 'consultation' });
  assert.equal(created.status, 201);
  const id = created.conversation.conversationId;
  await pool.query(
    `INSERT INTO seporsee.assistant_messages (id, conversation_id, role, mode, content, created_at)
     SELECT gen_random_uuid(), $1, role, 'consultation', role || ':' || i,
            CURRENT_TIMESTAMP + make_interval(secs => i)
     FROM generate_series(1, 11) AS i CROSS JOIN (VALUES ('user'), ('assistant')) AS turns(role)`,
    [id],
  );
  const history = await readAssistantTurns(pool, id);
  assert.equal(history.length, 18);
  assert.deepEqual(
    history.slice(0, 4).map(({ content }) => content),
    ['user:1', 'assistant:1', 'user:4', 'assistant:4'],
  );
  assert.deepEqual(
    history.slice(-2).map(({ content }) => content),
    ['user:11', 'assistant:11'],
  );
  const detail = await getConversation(pool, owner, id);
  assert.deepEqual(
    detail?.messages.slice(0, 2).map(({ content }) => content),
    ['user:1', 'assistant:1'],
  );
});

test('login sandi menerbitkan sesi dan membatasi alamat dengan respons kredensial netral', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const config = loadApiConfig({
    NODE_ENV: 'test',
    DATABASE_URL: process.env.TEST_DATABASE_URL,
    AUTH_RATE_LIMIT_KEY: randomBytes(32).toString('hex'),
  });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const app = createApiServer(config);
  t.after(() => app.close());
  const password = ' Frasa sandi sintetis café 🦋 ';
  const accountId = await accountFixture(pool, 'Pengguna Login', await hashPassword(password));
  const email = `${accountId}@example.invalid`;
  const login = (address: string, candidate: string) =>
    app.inject({
      method: 'POST',
      url: '/v1/auth/login',
      payload: { email: address, password: candidate },
    });
  const successful = await login(email.toUpperCase(), password);
  assert.equal(successful.statusCode, 200);
  assert.equal(successful.headers['cache-control'], 'no-store');
  const session = successful.json();
  const profile = await app.inject({
    url: '/v1/me',
    headers: { authorization: `Bearer ${session.accessToken}` },
  });
  assert.equal(profile.statusCode, 200);
  assert.equal(profile.json().accountId, accountId);

  const missing = await login(`${randomUUID()}@example.invalid`, password);
  const incorrect = await login(email, password.trim());
  assert.equal(missing.statusCode, 401);
  assert.equal(incorrect.statusCode, 401);
  assert.equal(missing.json().error, 'INVALID_CREDENTIALS');
  assert.equal(incorrect.json().error, missing.json().error);
  assert.equal(incorrect.json().message, missing.json().message);

  for (let attempt = 0; attempt < 4; attempt++) {
    assert.equal((await login(email.toUpperCase(), password.trim())).statusCode, 401);
  }
  assert.equal((await login(email, password)).statusCode, 429);
  for (let attempt = 8; attempt < 30; attempt++) {
    assert.equal((await login(`${randomUUID()}@example.invalid`, password)).statusCode, 401);
  }
  assert.equal((await login(`${randomUUID()}@example.invalid`, password)).statusCode, 429);
});

test('HTTP membaca akun sendiri, merotasi token dan mencabut hanya sesi terkait', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const config = loadApiConfig({ NODE_ENV: 'test', DATABASE_URL: process.env.TEST_DATABASE_URL });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const app = createApiServer(config);
  t.after(() => app.close());
  const base = await app.listen({ host: '127.0.0.1', port: 0 });
  const accountId = await accountFixture(pool, 'Pengguna Pertama');
  const otherAccount = await accountFixture(pool, 'Pengguna Kedua');
  const first = await issueSession(pool, accountId);
  const otherDevice = await issueSession(pool, accountId);
  const other = await issueSession(pool, otherAccount);
  const current = (token: string, query = '') =>
    fetch(`${base}/v1/me${query}`, {
      headers: { authorization: `Bearer ${token}` },
      signal: AbortSignal.timeout(5_000),
    });
  const rotate = (refreshToken: string) =>
    fetch(`${base}/v1/auth/refresh`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ refreshToken }),
      signal: AbortSignal.timeout(5_000),
    });
  assert.equal((await current(first.accessToken, `?accountId=${otherAccount}`)).status, 400);
  const profile = await current(first.accessToken);
  assert.equal(profile.status, 200);
  assert.equal(profile.headers.get('cache-control'), 'no-store');
  const profileBody = await profile.json();
  assert.deepEqual(Object.keys(profileBody).sort(), [
    'accountId',
    'allergies',
    'email',
    'emailVerifiedAt',
    'explanationStyle',
    'focuses',
    'googleLinked',
    'hasPassword',
    'nickname',
    'onboardingStep',
    'showHomeSummary',
  ]);
  assert.equal(profileBody.accountId, accountId);
  assert.equal(profileBody.hasPassword, true);
  assert.equal(profileBody.googleLinked, false);
  assert.equal((await current(first.refreshToken)).status, 401);

  const refreshed = await rotate(first.refreshToken);
  assert.equal(refreshed.status, 200);
  const rotated = await refreshed.json();
  assert.notEqual(rotated.accessToken, first.accessToken);
  assert.notEqual(rotated.refreshToken, first.refreshToken);
  assert.equal(rotated.refreshExpiresAt, first.refreshExpiresAt);
  assert.equal((await current(first.accessToken)).status, 401);
  assert.equal((await current(rotated.accessToken)).status, 200);
  assert.equal((await rotate(first.refreshToken)).status, 401);
  assert.equal((await current(rotated.accessToken)).status, 401);
  assert.equal((await rotate(rotated.refreshToken)).status, 401);

  const logout = await fetch(`${base}/v1/auth/logout`, {
    method: 'POST',
    headers: { authorization: `Bearer ${otherDevice.accessToken}` },
    signal: AbortSignal.timeout(5_000),
  });
  assert.equal(logout.status, 204);
  assert.equal((await current(otherDevice.accessToken)).status, 401);
  assert.equal((await rotate(otherDevice.refreshToken)).status, 401);
  assert.equal((await current(other.accessToken)).status, 200);
});

test('dua rotasi paralel mencabut sesi terkait dan token kedaluwarsa ditolak', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const config = loadApiConfig({ NODE_ENV: 'test', DATABASE_URL: process.env.TEST_DATABASE_URL });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const app = createApiServer(config);
  t.after(() => app.close());
  const accountId = await accountFixture(pool, 'Pengguna Paralel');
  const initial = await issueSession(pool, accountId);
  const rotate = (refreshToken: string) =>
    app.inject({
      method: 'POST',
      url: '/v1/auth/refresh',
      payload: { refreshToken },
    });
  const current = (token: string) =>
    app.inject({ url: '/v1/me', headers: { authorization: `Bearer ${token}` } });
  const attempts = await Promise.all([rotate(initial.refreshToken), rotate(initial.refreshToken)]);
  assert.deepEqual(attempts.map(({ statusCode }) => statusCode).sort(), [200, 401]);
  const success = attempts.find(({ statusCode }) => statusCode === 200);
  assert.ok(success);
  assert.equal((await current(success.json().accessToken)).statusCode, 401);
  assert.equal((await rotate(success.json().refreshToken)).statusCode, 401);

  const expired = await issueSession(pool, accountId);
  await pool.query(
    `UPDATE seporsee.auth_sessions SET access_expires_at = CURRENT_TIMESTAMP - INTERVAL '2 minutes'
     WHERE access_digest = $1`,
    [createHash('sha256').update(expired.accessToken).digest()],
  );
  assert.equal((await current(expired.accessToken)).statusCode, 401);
  assert.equal((await rotate(expired.refreshToken)).statusCode, 200);
  const expiredRefresh = randomBytes(32).toString('base64url');
  await pool.query(
    `INSERT INTO seporsee.auth_sessions
       (id, account_id, access_digest, refresh_digest, access_expires_at, refresh_expires_at)
     VALUES ($1, $2, $3, $4, CURRENT_TIMESTAMP - INTERVAL '2 minutes', CURRENT_TIMESTAMP - INTERVAL '1 minute')`,
    [
      randomUUID(),
      accountId,
      randomBytes(32),
      createHash('sha256').update(expiredRefresh).digest(),
    ],
  );
  assert.equal((await rotate(expiredRefresh)).statusCode, 401);
});

test('pemilik menyimpan pilihan onboarding dan preferensi tanpa menimpa akun lain', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const config = loadApiConfig({ NODE_ENV: 'test', DATABASE_URL: process.env.TEST_DATABASE_URL });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const app = createApiServer(config);
  t.after(() => app.close());
  const account = await issueSession(pool, await accountFixture(pool, 'Akun Profil'));
  const other = await issueSession(pool, await accountFixture(pool, 'Akun Lain'));
  const headers = { authorization: `Bearer ${account.accessToken}` };
  const read = () => app.inject({ url: '/v1/me', headers });
  const patch = (path: 'preferences' | 'profile', payload: object) =>
    app.inject({ method: 'PATCH', url: `/v1/me/${path}`, headers, payload });

  const initial = (await read()).json();
  assert.deepEqual(initial.allergies, { status: 'unanswered' });
  assert.equal(initial.showHomeSummary, false);
  assert.equal(initial.onboardingStep, 1);
  const updated = await patch('profile', { nickname: '  Nama Baru  ' });
  assert.equal(updated.statusCode, 200);
  assert.equal(updated.json().nickname, 'Nama Baru');
  assert.equal(
    (await patch('profile', { nickname: 'Nama lain', accountId: other.accountId })).statusCode,
    400,
  );
  assert.equal(
    (await patch('profile', { nickname: 'Nama lain', email: 'other@example.invalid' })).statusCode,
    400,
  );

  const parallel = await Promise.all([
    patch('preferences', { focuses: ['daily-nutrition', 'local-foods'], onboardingStep: 2 }),
    patch('preferences', { showHomeSummary: true, explanationStyle: 'detailed' }),
  ]);
  assert.deepEqual(
    parallel.map((response) => response.statusCode),
    [200, 200],
  );
  assert.equal(
    (await patch('preferences', { allergies: { status: 'none', custom: ['Wijen'] } })).statusCode,
    400,
  );
  assert.equal(
    (
      await patch('preferences', {
        allergies: { status: 'reported', known: [], custom: ['Wijen', ' wijen '] },
      })
    ).statusCode,
    400,
  );
  const allergies = await patch('preferences', {
    allergies: { status: 'reported', known: ['soy'], custom: [' Wijen '] },
  });
  assert.equal(allergies.statusCode, 200);
  assert.deepEqual(allergies.json().allergies, {
    status: 'reported',
    known: ['soy'],
    custom: ['Wijen'],
  });

  assert.equal(
    (await patch('preferences', { allergies: { status: 'none' }, onboardingStep: 4 })).statusCode,
    200,
  );
  assert.equal(
    (await patch('preferences', { showHomeSummary: false, onboardingStep: 1 })).statusCode,
    200,
  );
  const persisted = (await read()).json();
  assert.deepEqual(persisted.allergies, { status: 'none' });
  assert.deepEqual(persisted.focuses, ['daily-nutrition', 'local-foods']);
  assert.equal(persisted.explanationStyle, 'detailed');
  assert.equal(persisted.showHomeSummary, false);
  assert.equal(persisted.onboardingStep, 4);
  const othersProfile = await app.inject({
    url: '/v1/me',
    headers: { authorization: `Bearer ${other.accessToken}` },
  });
  assert.equal(othersProfile.json().nickname, 'Akun Lain');
  assert.deepEqual(othersProfile.json().allergies, { status: 'unanswered' });

  assert.equal(
    (await app.inject({ method: 'POST', url: '/v1/auth/logout', headers })).statusCode,
    204,
  );
  assert.equal((await patch('preferences', { showHomeSummary: true })).statusCode, 401);
});

test('pemindaian label memakai revisi, batas pemilik, dan kalkulasi asli saat koreksi bersamaan', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const config = loadApiConfig({ NODE_ENV: 'test', DATABASE_URL: process.env.TEST_DATABASE_URL });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const app = createApiServer(config);
  t.after(() => app.close());
  const owner = await issueSession(pool, await accountFixture(pool, 'Pemilik Label'));
  const other = await issueSession(pool, await accountFixture(pool, 'Akun Lain'));
  const ownerHeaders = { authorization: `Bearer ${owner.accessToken}` };
  const otherHeaders = { authorization: `Bearer ${other.accessToken}` };
  const label = {
    productName: 'Biskuit Uji',
    basis: 'serving',
    servingSize: { amount: '30', unit: 'g' },
    packageServings: '4',
    consumedServings: '1',
    nutrients: { energyKcal: '140', sodiumMg: '110', sugarG: '0' },
  };
  const create = (payload: object) =>
    app.inject({
      method: 'POST',
      url: '/v1/scans',
      headers: ownerHeaders,
      payload: { kind: 'label', label: payload },
    });
  assert.equal((await create({ ...label, nutrients: { energyKcal: '140,0' } })).statusCode, 400);
  assert.equal((await create({ ...label, basis: '100ml' })).statusCode, 400);
  const draft = await create(label);
  assert.equal(draft.statusCode, 201);
  const first = draft.json();
  assert.equal(first.status, 'draft');
  assert.equal(first.revision, 1);
  assert.equal(first.result, null);
  const route = `/v1/scans/${first.scanId}`;
  assert.equal((await app.inject({ url: route, headers: otherHeaders })).statusCode, 404);
  const confirm = (expectedRevision: number, headers = ownerHeaders, updated = label) =>
    app.inject({
      method: 'POST',
      url: `${route}/confirmations`,
      headers,
      payload: { expectedRevision, label: updated },
    });
  assert.equal((await confirm(1, otherHeaders)).statusCode, 404);
  const competing = await Promise.all([confirm(1), confirm(1)]);
  assert.deepEqual(competing.map((response) => response.statusCode).sort(), [201, 409]);
  const read = await app.inject({ url: route, headers: ownerHeaders });
  assert.equal(read.statusCode, 200);
  const current = read.json();
  assert.equal(current.revision, 2);
  assert.deepEqual(current.result.perPackage, { energyKcal: '560', sugarG: '0', sodiumMg: '440' });
  assert.equal(current.result.consumed.energyKcal, '140');
  const next = await confirm(2, ownerHeaders, { ...label, consumedServings: '0.5' });
  assert.equal(next.statusCode, 201);
  assert.equal(next.json().result.consumed.energyKcal, '70');
});

test('label yang dikonfirmasi baru masuk Beranda setelah disimpan sekali ke jurnal pemilik', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const config = loadApiConfig({ NODE_ENV: 'test', DATABASE_URL: process.env.TEST_DATABASE_URL });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const app = createApiServer(config);
  t.after(() => app.close());
  const owner = await issueSession(pool, await accountFixture(pool, 'Pemilik Jurnal'));
  const other = await issueSession(pool, await accountFixture(pool, 'Pemilik Lain'));
  const ownerHeaders = { authorization: `Bearer ${owner.accessToken}` };
  const otherHeaders = { authorization: `Bearer ${other.accessToken}` };
  const label = {
    productName: 'Biskuit Jurnal',
    category: 'snack',
    description: 'Satu sajian saat istirahat.',
    basis: 'serving',
    servingSize: { amount: '30', unit: 'g' },
    packageServings: '4',
    consumedServings: '1',
    nutrients: { energyKcal: '140', sugarG: '0' },
  };
  const draft = await app.inject({
    method: 'POST',
    url: '/v1/scans',
    headers: ownerHeaders,
    payload: { kind: 'label', label },
  });
  assert.equal(draft.statusCode, 201);
  const scanId = draft.json().scanId;
  const confirm = (expectedRevision: number, energyKcal: string) =>
    app.inject({
      method: 'POST',
      url: `/v1/scans/${scanId}/confirmations`,
      headers: ownerHeaders,
      payload: { expectedRevision, label: { ...label, nutrients: { energyKcal, sugarG: '0' } } },
    });
  const home = () => app.inject({ url: '/v1/home', headers: ownerHeaders });
  const hidden = (await home()).json();
  assert.equal(hidden.summary, null);
  assert.equal(hidden.guidanceTotals, null);
  assert.deepEqual(hidden.latestEntries, []);
  const midnight = new Date(`${hidden.date}T00:00:00+07:00`);
  const yesterday = new Date(midnight.getTime() - 1).toISOString();
  const original = {
    scanId,
    scanRevision: 2,
    saveId: randomUUID(),
    mealType: 'snack',
    consumedAt: yesterday,
    savedAt: yesterday,
  };
  const save = (payload: object, headers = ownerHeaders) =>
    app.inject({
      method: 'POST',
      url: '/v1/journal-entries',
      headers,
      payload,
    });
  assert.equal((await save({ ...original, scanRevision: 1 })).statusCode, 404);
  assert.equal((await confirm(1, '140')).statusCode, 201);
  assert.deepEqual((await home()).json().latestEntries, []);
  assert.equal((await save(original, otherHeaders)).statusCode, 404);
  const retries = await Promise.all([save(original), save(original)]);
  assert.deepEqual(retries.map(({ statusCode }) => statusCode).sort(), [200, 201]);
  assert.deepEqual(retries[0].json(), retries[1].json());
  const entry = retries[0].json();
  assert.equal(Date.parse(entry.photoExpiresAt) - Date.parse(entry.savedAt), 10 * 24 * 60 * 60_000);
  assert.equal((await save({ ...original, mealType: 'lunch' })).statusCode, 409);
  assert.equal(
    (await app.inject({ url: `/v1/journal-entries/${entry.entryId}`, headers: otherHeaders }))
      .statusCode,
    404,
  );
  assert.equal((await confirm(2, '0')).statusCode, 201);
  assert.equal(
    (
      await app.inject({ url: `/v1/journal-entries/${entry.entryId}`, headers: ownerHeaders })
    ).json().consumed.energyKcal,
    '140',
  );
  const todayIntent = {
    ...original,
    scanRevision: 3,
    saveId: randomUUID(),
    consumedAt: midnight.toISOString(),
    savedAt: midnight.toISOString(),
  };
  const today = await save(todayIntent);
  assert.equal(today.statusCode, 201);
  assert.equal(today.json().productCategory, 'snack');
  assert.equal(today.json().productDescription, 'Satu sajian saat istirahat.');
  const pageOne = await app.inject({ url: '/v1/journal-entries?limit=1', headers: ownerHeaders });
  assert.equal(pageOne.json().entries[0].entryId, today.json().entryId);
  const pageTwo = await app.inject({
    url: `/v1/journal-entries?limit=1&before=${pageOne.json().nextCursor}`,
    headers: ownerHeaders,
  });
  assert.equal(pageTwo.json().entries[0].entryId, entry.entryId);
  assert.equal(pageTwo.json().nextCursor, null);

  const settings = await app.inject({
    method: 'PATCH',
    url: '/v1/me/preferences',
    headers: ownerHeaders,
    payload: { showHomeSummary: true },
  });
  assert.equal(settings.statusCode, 200);
  const view = await home();
  assert.equal(view.statusCode, 200);
  assert.equal(view.json().summary.energyKcal, '0');
  assert.equal(view.json().summary.entryCount, 1);
  assert.equal(view.json().summary.energyEntryCount, 1);
  assert.equal(view.json().summary.proteinEntryCount, 0);
  assert.deepEqual(view.json().guidanceTotals, { energyKcal: '0' });
  assert.equal(view.json().summary.proteinG, null);
  assert.equal(view.json().trend.length, 7);
  assert.equal(view.json().trend[5].energyKcal, '140');
  assert.equal(view.json().trend[5].entryCount, 1);
  assert.equal(view.json().trend[4].energyKcal, null);
  assert.equal(view.json().latestEntries.length, 2);

  const edit = app.inject({
    method: 'PATCH',
    url: `/v1/journal-entries/${entry.entryId}`,
    headers: ownerHeaders,
    payload: { expectedVersion: 1, scanRevision: 3, mealType: 'dinner' },
  });
  const changed = await edit;
  assert.equal(changed.statusCode, 200);
  assert.equal(changed.json().entryVersion, 2);
  assert.equal(changed.json().photoExpiresAt, entry.photoExpiresAt);
  assert.equal((await home()).json().trend[5].energyKcal, '0');
  const staleEdit = await app.inject({
    method: 'PATCH',
    url: `/v1/journal-entries/${entry.entryId}`,
    headers: ownerHeaders,
    payload: { expectedVersion: 1, mealType: 'breakfast' },
  });
  assert.equal(staleEdit.statusCode, 409);

  const todayId = today.json().entryId;
  const changeRemoval = (
    action: 'removals' | 'restorations',
    expectedVersion: number,
    headers = ownerHeaders,
  ) =>
    app.inject({
      method: 'POST',
      url: `/v1/journal-entries/${todayId}/${action}`,
      headers,
      payload: { expectedVersion },
    });
  assert.equal((await changeRemoval('removals', 1, otherHeaders)).statusCode, 404);
  const removed = await changeRemoval('removals', 1);
  assert.equal(removed.statusCode, 200);
  assert.equal(
    Date.parse(removed.json().restoreUntil) - Date.parse(removed.json().removedAt),
    5 * 60_000,
  );
  assert.equal((await home()).json().summary.energyKcal, null);
  assert.equal((await save(todayIntent)).json().removedAt, removed.json().removedAt);
  assert.equal((await home()).json().latestEntries.length, 1);
  const restored = await Promise.all([
    changeRemoval('restorations', 2),
    changeRemoval('restorations', 2),
  ]);
  assert.deepEqual(restored.map(({ statusCode }) => statusCode).sort(), [200, 409]);
  assert.equal((await home()).json().summary.entryCount, 1);
  assert.equal((await changeRemoval('removals', 3)).statusCode, 200);
  await pool.query(
    "UPDATE seporsee.journal_entries SET removed_at = CURRENT_TIMESTAMP - INTERVAL '6 minutes' WHERE id = $1",
    [todayId],
  );
  assert.equal((await changeRemoval('restorations', 4)).statusCode, 409);
  assert.equal((await home()).json().summary.entryCount, 0);
});

test('runtime mengakses skema aplikasi yang telah dimigrasi dengan hak minimum', async (t) => {
  assert.ok(
    process.env.TEST_DATABASE_URL,
    'Set TEST_DATABASE_URL to an isolated migrated database',
  );
  const config = loadApiConfig({ NODE_ENV: 'test', DATABASE_URL: process.env.TEST_DATABASE_URL });
  const server = createApiServer(config);
  t.after(() => server.close());
  assert.equal((await server.inject('/ready')).statusCode, 200);

  const runtime = new pg.Client(config.database);
  await runtime.connect();
  t.after(() => runtime.end());
  const { rows } = await runtime.query(`
    SELECT
      pg_catalog.has_schema_privilege('seporsee', 'CREATE') AS can_create,
      pg_catalog.has_schema_privilege('seporsee_migrations', 'USAGE') AS can_access_history,
      rolsuper AS is_superuser
    FROM pg_catalog.pg_roles
    WHERE rolname = current_user
  `);
  assert.deepEqual(rows, [
    {
      can_create: false,
      can_access_history: false,
      is_superuser: false,
    },
  ]);
});

test('tamu melihat dua dokumen aktif dan runtime hanya boleh membacanya', async (t) => {
  assert.ok(
    process.env.TEST_DATABASE_URL,
    'Set TEST_DATABASE_URL to the isolated legal fixture DB',
  );
  const config = loadApiConfig({ NODE_ENV: 'test', DATABASE_URL: process.env.TEST_DATABASE_URL });
  const server = createApiServer(config);
  t.after(() => server.close());

  const response = await server.inject('/v1/legal/current');
  assert.equal(response.statusCode, 200);
  assert.equal(response.headers['cache-control'], 'no-store');
  assert.deepEqual(response.json(), {
    terms: {
      version: 'fixture-terms-current',
      effectiveDate: '2001-01-01',
      title: 'Syarat dan Ketentuan Uji',
      body: 'Isi syarat dan ketentuan sintetis.',
    },
    privacy: {
      version: 'fixture-privacy-current',
      effectiveDate: '2000-02-01',
      title: 'Kebijakan Privasi Uji',
      body: 'Isi kebijakan privasi sintetis.',
    },
  });

  const runtime = new pg.Client(config.database);
  await runtime.connect();
  t.after(() => runtime.end());
  const { rows } = await runtime.query(`
    SELECT
      pg_catalog.has_table_privilege('seporsee.legal_documents', 'SELECT') AS can_read,
      pg_catalog.has_table_privilege('seporsee.legal_documents', 'INSERT') AS can_insert,
      pg_catalog.has_table_privilege('seporsee.legal_documents', 'UPDATE') AS can_update,
      pg_catalog.has_table_privilege('seporsee.legal_documents', 'DELETE') AS can_delete
  `);
  assert.deepEqual(rows, [
    { can_read: true, can_insert: false, can_update: false, can_delete: false },
  ]);
});

test('pembersihan melewati baris terkunci dan menjaga kode serta jendela yang masih berlaku', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const config = loadApiConfig({ NODE_ENV: 'test', DATABASE_URL: process.env.TEST_DATABASE_URL });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const [expired, locked, renewable, valid] = [
    randomUUID(),
    randomUUID(),
    randomUUID(),
    randomUUID(),
  ];
  const pendingIds = [expired, locked, renewable, valid];
  await pool.query(
    `INSERT INTO seporsee.pending_email_registrations
       (id, email, nickname, password_hash, terms_version, privacy_version, otp_digest,
        consent_accepted_at, requested_at, expires_at)
     SELECT id, id::text || '@example.invalid', 'Pengguna Uji', '$argon2id$fixture',
       'fixture-terms-current', 'fixture-privacy-current', $5,
       CURRENT_TIMESTAMP - consent_age, CURRENT_TIMESTAMP - request_age,
       CURRENT_TIMESTAMP - request_age + INTERVAL '10 minutes'
     FROM (VALUES
        ($1::uuid, INTERVAL '80 minutes', INTERVAL '80 minutes'),
        ($2::uuid, INTERVAL '80 minutes', INTERVAL '80 minutes'),
        ($3::uuid, INTERVAL '15 minutes', INTERVAL '15 minutes'),
        ($4::uuid, INTERVAL '65 minutes', INTERVAL '7 minutes')
     ) AS fixture(id, consent_age, request_age)`,
    [...pendingIds, randomBytes(32)],
  );
  const expiredReceipt = randomUUID();
  const freshReceipt = randomUUID();
  await pool.query(
    `INSERT INTO seporsee.email_registration_replacements
       (operation_id, predecessor_id, replacement_id, request_digest, destination, reserved_at)
     VALUES ($1, $3, $4, $5, $1::uuid::text || '@example.invalid',
               CURRENT_TIMESTAMP - INTERVAL '70 minutes'),
            ($2, $7, $6, $5, $2::uuid::text || '@example.invalid', CURRENT_TIMESTAMP)`,
    [expiredReceipt, freshReceipt, expired, randomUUID(), randomBytes(32), randomUUID(), renewable],
  );
  const oldOrigin = randomBytes(32);
  const currentOrigin = randomBytes(32);
  const expiredLogin = randomBytes(32);
  const expiredSession = randomUUID();
  const usedDigest = randomBytes(32);
  const expiredReset = randomUUID();
  const expiringAccount = await accountFixture(pool, 'Akun Bukti Pembersihan');
  await pool.query(
    `INSERT INTO seporsee.auth_sessions
       (id, account_id, access_digest, refresh_digest, access_expires_at, refresh_expires_at)
     VALUES ($1, $2, $3, $4, CURRENT_TIMESTAMP - INTERVAL '2 minutes', CURRENT_TIMESTAMP - INTERVAL '1 minute')`,
    [expiredSession, expiringAccount, randomBytes(32), randomBytes(32)],
  );
  await pool.query(
    'INSERT INTO seporsee.consumed_refresh_tokens (digest, session_id) VALUES ($1, $2)',
    [usedDigest, expiredSession],
  );
  await pool.query(
    `INSERT INTO seporsee.password_resets (id, account_id, token_digest, requested_at, expires_at)
     VALUES ($1, $2, $3, CURRENT_TIMESTAMP - INTERVAL '12 minutes', CURRENT_TIMESTAMP - INTERVAL '2 minutes')`,
    [expiredReset, expiringAccount, randomBytes(32)],
  );
  await pool.query(
    `INSERT INTO seporsee.password_login_limits (attempt_digest, window_started_at, attempts)
     VALUES ($1, CURRENT_TIMESTAMP - INTERVAL '16 minutes', 6)`,
    [expiredLogin],
  );
  await pool.query(
    `INSERT INTO seporsee.registration_rate_limits (origin_digest, window_started_at, attempts)
     VALUES ($1, date_trunc('hour', CURRENT_TIMESTAMP) - INTERVAL '1 hour', 6),
            ($2, date_trunc('hour', CURRENT_TIMESTAMP), 1)`,
    [oldOrigin, currentOrigin],
  );

  const locker = await pool.connect();
  try {
    await locker.query('BEGIN');
    await locker.query(
      'SELECT id FROM seporsee.pending_email_registrations WHERE id = $1 FOR UPDATE',
      [locked],
    );
    const counts = await cleanupRegistrationBatch(pool);
    assert.ok(
      counts &&
        counts.pending >= 1 &&
        counts.replacements >= 1 &&
        counts.rateLimits >= 1 &&
        counts.loginLimits >= 1,
    );
    const pending = await pool.query(
      'SELECT id FROM seporsee.pending_email_registrations WHERE id = ANY($1)',
      [pendingIds],
    );
    assert.deepEqual(pending.rows.map(({ id }) => id).sort(), [locked, renewable, valid].sort());
  } finally {
    await locker.query('ROLLBACK');
    locker.release();
  }
  await Promise.all([cleanupRegistrationBatch(pool), cleanupRegistrationBatch(pool)]);
  const remaining = await pool.query(
    'SELECT id FROM seporsee.pending_email_registrations WHERE id = $1',
    [locked],
  );
  assert.equal(remaining.rowCount, 0);
  const receipts = await pool.query(
    'SELECT operation_id FROM seporsee.email_registration_replacements WHERE operation_id = ANY($1)',
    [[expiredReceipt, freshReceipt]],
  );
  assert.deepEqual(receipts.rows, [{ operation_id: freshReceipt }]);
  const origins = await pool.query(
    'SELECT origin_digest FROM seporsee.registration_rate_limits WHERE origin_digest = ANY($1)',
    [[oldOrigin, currentOrigin]],
  );
  assert.deepEqual(origins.rows, [{ origin_digest: currentOrigin }]);
  const expiredState = await pool.query(
    `SELECT
       EXISTS (SELECT 1 FROM seporsee.auth_sessions WHERE id = $1) AS session,
       EXISTS (SELECT 1 FROM seporsee.consumed_refresh_tokens WHERE digest = $2) AS digest,
       EXISTS (SELECT 1 FROM seporsee.password_resets WHERE id = $3) AS reset`,
    [expiredSession, usedDigest, expiredReset],
  );
  assert.deepEqual(expiredState.rows, [{ session: false, digest: false, reset: false }]);
});

test('hapus permanen memakai tombstone, sinkronisasi kursor, dan penghapusan akun bersertifikat struk', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const config = loadApiConfig({ NODE_ENV: 'test', DATABASE_URL: process.env.TEST_DATABASE_URL });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const app = createApiServer(config);
  t.after(() => app.close());
  const password = 'Frasa uji hapus akun sintetis 2026';
  const ownerId = await accountFixture(pool, 'Pemilik Hapus', await hashPassword(password));
  const owner = await issueSession(pool, ownerId);
  const other = await issueSession(pool, await accountFixture(pool, 'Akun Lain Hapus'));
  const ownerHeaders = { authorization: `Bearer ${owner.accessToken}` };
  const otherHeaders = { authorization: `Bearer ${other.accessToken}` };

  const label = {
    productName: 'Biskuit Hapus',
    basis: 'serving',
    servingSize: { amount: '30', unit: 'g' },
    packageServings: '4',
    consumedServings: '1',
    nutrients: { energyKcal: '140' },
  };
  const draft = await app.inject({
    method: 'POST',
    url: '/v1/scans',
    headers: ownerHeaders,
    payload: { kind: 'label', label },
  });
  const scanId = draft.json().scanId;
  assert.equal(
    (
      await app.inject({
        method: 'POST',
        url: `/v1/scans/${scanId}/confirmations`,
        headers: ownerHeaders,
        payload: { expectedRevision: 1, label },
      })
    ).statusCode,
    201,
  );
  const now = new Date().toISOString();
  const saveId = randomUUID();
  const save = () =>
    app.inject({
      method: 'POST',
      url: '/v1/journal-entries',
      headers: ownerHeaders,
      payload: {
        scanId,
        scanRevision: 2,
        saveId,
        mealType: 'snack',
        consumedAt: now,
        savedAt: now,
      },
    });
  const saved = await save();
  assert.equal(saved.statusCode, 201);
  const entry = saved.json();

  const sync = (after: string, headers = ownerHeaders) =>
    app.inject({ url: `/v1/journal-entries/sync?after=${after}&limit=10`, headers });
  const first = (await sync('0')).json();
  assert.deepEqual(
    first.entries.map((item: { entryId: string }) => item.entryId),
    [entry.entryId],
  );
  assert.deepEqual(first.deletedEntries, []);
  assert.equal((await sync('0', otherHeaders)).json().entries.length, 0);

  const edited = await app.inject({
    method: 'PATCH',
    url: `/v1/journal-entries/${entry.entryId}`,
    headers: ownerHeaders,
    payload: { expectedVersion: 1, mealType: 'lunch' },
  });
  assert.equal(edited.statusCode, 200);
  const afterEdit = (await sync(first.cursor)).json();
  assert.equal(afterEdit.entries.length, 1);
  assert.equal(afterEdit.entries[0].entryVersion, 2);
  assert.equal(BigInt(afterEdit.cursor) > BigInt(first.cursor), true);

  const remove = (expectedVersion: number, headers = ownerHeaders) =>
    app.inject({
      method: 'DELETE',
      url: `/v1/journal-entries/${entry.entryId}?expectedVersion=${expectedVersion}`,
      headers,
    });
  assert.equal((await remove(2, otherHeaders)).statusCode, 404);
  assert.equal((await remove(1)).statusCode, 409);
  const deleted = await remove(2);
  assert.equal(deleted.statusCode, 200);
  assert.equal(deleted.json().saveId, saveId);
  assert.equal((await remove(2)).statusCode, 404);
  assert.equal(
    (await app.inject({ url: `/v1/journal-entries/${entry.entryId}`, headers: ownerHeaders }))
      .statusCode,
    404,
  );
  const afterDelete = (await sync(afterEdit.cursor)).json();
  assert.deepEqual(afterDelete.entries, []);
  assert.equal(afterDelete.deletedEntries[0].entryId, entry.entryId);
  assert.equal((await save()).statusCode, 409);

  const summary = await app.inject({ url: '/v1/me/data-summary', headers: ownerHeaders });
  assert.equal(summary.statusCode, 200);
  assert.equal(summary.json().journalEntryCount, 0);

  const deletion = (payload: object, headers = ownerHeaders) =>
    app.inject({ method: 'POST', url: '/v1/me/deletions', headers, payload });
  assert.equal((await deletion({ confirmation: 'hapus' })).statusCode, 400);
  assert.equal((await deletion({ confirmation: 'HAPUS AKUN' })).statusCode, 400);
  const wrong = await deletion({ confirmation: 'HAPUS AKUN', password: 'sandi yang salah' });
  assert.equal(wrong.statusCode, 401);
  assert.equal(wrong.json().error, 'INVALID_CREDENTIALS');
  const accepted = await deletion({ confirmation: 'HAPUS AKUN', password });
  assert.equal(accepted.statusCode, 202);
  assert.equal(accepted.headers['cache-control'], 'no-store');
  const { receiptToken } = accepted.json();
  assert.equal(
    (await app.inject({ url: '/v1/me', headers: ownerHeaders })).statusCode,
    401,
    'sesi lama ditolak setelah penghapusan',
  );
  const accountRow = await pool.query('SELECT 1 FROM seporsee.accounts WHERE id = $1', [ownerId]);
  assert.equal(accountRow.rowCount, 0);
  const status = await app.inject({
    url: '/v1/me/deletions/status',
    headers: { 'x-deletion-receipt': receiptToken },
  });
  assert.equal(status.statusCode, 200);
  assert.equal(status.json().status, 'completed');
  assert.equal(
    (
      await app.inject({
        url: '/v1/me/deletions/status',
        headers: { 'x-deletion-receipt': randomBytes(32).toString('base64url') },
      })
    ).statusCode,
    404,
  );
  assert.equal(
    (await app.inject({ url: `/v1/me/deletions/status?receipt=${receiptToken}` })).statusCode,
    400,
  );
  assert.equal((await app.inject({ url: '/v1/me', headers: otherHeaders })).statusCode, 200);
});

function sampleJpeg(tag: string) {
  const exifPayload = Buffer.from(`Exif\0\0GPS_${tag}`);
  const app1Head = Buffer.alloc(4);
  app1Head[0] = 0xff;
  app1Head[1] = 0xe1;
  app1Head.writeUInt16BE(exifPayload.length + 2, 2);
  return Buffer.concat([
    Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x04, 0x00, 0x00]),
    app1Head,
    exifPayload,
    Buffer.from([
      0xff,
      0xc0,
      0x00,
      0x0b,
      0x08,
      0x00,
      0x20,
      0x00,
      0x20,
      0x01,
      0x01,
      0x11,
      0x00,
      0xff,
      0xda,
      0x00,
      0x08,
      0x01,
      0x01,
      0x00,
      0x00,
      0x3f,
      0x00,
      tag.charCodeAt(0) & 0xff,
      0xff,
      0xd9,
    ]),
  ]);
}

function createMemoryStorage() {
  const objects = new Map<string, { body: Buffer; contentType: string }>();
  const storage: ObjectStorage = {
    async put(key, body, contentType) {
      objects.set(key, { body: Buffer.from(body), contentType });
    },
    async get(key) {
      return objects.get(key);
    },
    async delete(key) {
      objects.delete(key);
    },
  };
  return { objects, storage };
}

test('analisis label mengirim foto draf milik akun ke vision walau hanya berisi komposisi', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const config = loadApiConfig({ NODE_ENV: 'test', DATABASE_URL: process.env.TEST_DATABASE_URL });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const { storage } = createMemoryStorage();
  let calls = 0;
  const app = createApiServer(config, undefined, {
    storage,
    labelVisionProvider: async ({ imageBase64, imageContentType }) => {
      calls += 1;
      assert.equal(imageContentType, 'image/jpeg');
      assert.ok(
        Buffer.from(imageBase64, 'base64')
          .subarray(0, 2)
          .equals(Buffer.from([0xff, 0xd8])),
      );
      return {
        productName: null,
        category: null,
        basis: null,
        servingAmount: null,
        servingUnit: null,
        packageServings: null,
        nutrients: {},
        ingredients: 'Tepung terigu, gula',
      };
    },
  });
  t.after(() => app.close());
  const ownerId = await accountFixture(pool, 'Uji Foto Label');
  const owner = await issueSession(pool, ownerId);
  const other = await issueSession(pool, await accountFixture(pool, 'Akun Lain Label'));
  const ownerHeaders = { authorization: `Bearer ${owner.accessToken}` };
  const otherHeaders = { authorization: `Bearer ${other.accessToken}` };
  const uploaded = await app.inject({
    method: 'POST',
    url: '/v1/media/uploads?purpose=scan_draft',
    headers: { ...ownerHeaders, 'content-type': 'image/jpeg' },
    payload: sampleJpeg('LABEL'),
  });
  assert.equal(uploaded.statusCode, 201);
  const { mediaId } = uploaded.json();
  const analyze = (headers: Record<string, string>) =>
    app.inject({
      method: 'POST',
      url: '/v1/scans/label-analysis',
      headers,
      payload: { mediaId },
    });
  assert.equal((await analyze({})).statusCode, 401);
  assert.equal((await analyze(otherHeaders)).statusCode, 404);
  assert.equal(calls, 0);
  const result = await analyze(ownerHeaders);
  assert.equal(result.statusCode, 200);
  assert.equal(result.headers['cache-control'], 'no-store');
  assert.equal(result.json().ingredients, 'Tepung terigu, gula');
  assert.deepEqual(result.json().nutrients, {});
  assert.equal(result.json().basis, null);
  assert.equal(calls, 1);
  await pool.query(
    "UPDATE seporsee.media_objects SET state = 'deleted', deleted_at = clock_timestamp() WHERE id = $1",
    [mediaId],
  );
  assert.equal((await analyze(ownerHeaders)).statusCode, 404);
  assert.equal(calls, 1);
});

test('foto jurnal privat dibersihkan dari EXIF, dibatasi 10 hari, dan dibersihkan saat kedaluwarsa atau akun dihapus', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const config = loadApiConfig({ NODE_ENV: 'test', DATABASE_URL: process.env.TEST_DATABASE_URL });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const { objects, storage } = createMemoryStorage();
  const app = createApiServer(config, undefined, { storage });
  t.after(() => app.close());

  const password = 'Frasa uji media privat sintetis 2026';
  const ownerId = await accountFixture(pool, 'Pemilik Media', await hashPassword(password));
  const owner = await issueSession(pool, ownerId);
  const other = await issueSession(pool, await accountFixture(pool, 'Akun Lain Media'));
  const ownerHeaders = { authorization: `Bearer ${owner.accessToken}` };
  const otherHeaders = { authorization: `Bearer ${other.accessToken}` };

  const label = {
    productName: 'Biskuit Media',
    basis: 'serving',
    servingSize: { amount: '30', unit: 'g' },
    consumedServings: '1',
    nutrients: { energyKcal: '140' },
  };
  const draft = await app.inject({
    method: 'POST',
    url: '/v1/scans',
    headers: ownerHeaders,
    payload: { kind: 'label', label },
  });
  const scanId = draft.json().scanId;
  await app.inject({
    method: 'POST',
    url: `/v1/scans/${scanId}/confirmations`,
    headers: ownerHeaders,
    payload: { expectedRevision: 1, label },
  });

  const now = new Date();
  const saveEntry = (savedAt: Date) =>
    app.inject({
      method: 'POST',
      url: '/v1/journal-entries',
      headers: ownerHeaders,
      payload: {
        scanId,
        scanRevision: 2,
        saveId: randomUUID(),
        mealType: 'lunch',
        consumedAt: savedAt.toISOString(),
        savedAt: savedAt.toISOString(),
      },
    });
  const fresh = (await saveEntry(now)).json();
  const stale = (await saveEntry(new Date(now.getTime() - 11 * 24 * 60 * 60_000))).json();
  assert.equal(fresh.mediaState, 'none');

  const photoA = sampleJpeg('ALPHA');
  const photoB = sampleJpeg('BETA');
  const upload = (entryId: string, body: Buffer, headers = ownerHeaders) =>
    app.inject({
      method: 'POST',
      url: `/v1/media/uploads?purpose=journal_photo&entryId=${entryId}`,
      headers: { ...headers, 'content-type': 'image/jpeg' },
      payload: body,
    });

  // Sinkronisasi offline melewati tenggat 10 hari tidak boleh mengunggah foto ke server.
  assert.equal((await upload(stale.entryId, photoA)).statusCode, 410);
  assert.equal(objects.size, 0);

  const first = await upload(fresh.entryId, photoA);
  assert.equal(first.statusCode, 201);
  const mediaId = first.json().mediaId;
  assert.equal(first.json().expiresAt, fresh.photoExpiresAt);
  assert.equal(objects.size, 1);
  assert.equal((await upload(fresh.entryId, photoA)).statusCode, 200);
  assert.equal((await upload(fresh.entryId, photoB)).statusCode, 409);

  const fetched = await app.inject({ url: `/v1/media/${mediaId}/content`, headers: ownerHeaders });
  assert.equal(fetched.statusCode, 200);
  assert.equal(fetched.headers['cache-control'], 'private, no-store');
  assert.equal(fetched.rawPayload.includes(Buffer.from('GPS_ALPHA')), false);
  assert.equal(
    (await app.inject({ url: `/v1/media/${mediaId}/content`, headers: otherHeaders })).statusCode,
    404,
  );

  const dataSummary = (
    await app.inject({ url: '/v1/me/data-summary', headers: ownerHeaders })
  ).json();
  assert.equal(dataSummary.activeMediaCount, 1);
  assert.equal(dataSummary.earliestMediaExpiresAt, fresh.photoExpiresAt);

  // Hapus foto lebih awal mempertahankan data gizi dan menandai sinkronisasi perangkat lain.
  const delMedia = await app.inject({
    method: 'DELETE',
    url: `/v1/journal-entries/${fresh.entryId}/media`,
    headers: ownerHeaders,
  });
  assert.equal(delMedia.statusCode, 200);
  assert.equal(delMedia.json().mediaState, 'deleted');
  assert.equal(delMedia.json().consumed.energyKcal, '140');
  assert.equal(objects.size, 0);
  assert.equal(
    (await app.inject({ url: `/v1/media/${mediaId}/content`, headers: ownerHeaders })).statusCode,
    410,
  );
  assert.equal((await upload(fresh.entryId, photoA)).statusCode, 410);
  const synced = (
    await app.inject({ url: '/v1/journal-entries/sync?after=0', headers: ownerHeaders })
  ).json();
  assert.ok(synced.deletedMediaEntryIds.includes(fresh.entryId));

  // Uji batas 10 hari dengan jam tersuntik pada pembersihan batch dan penghapusan akun tertunda.
  const second = (await saveEntry(now)).json();
  const uploadedSecond = await upload(second.entryId, photoB);
  assert.equal(uploadedSecond.statusCode, 201);
  const third = (await saveEntry(now)).json();
  const uploadedThird = await upload(third.entryId, photoA);
  assert.equal(uploadedThird.statusCode, 201);
  assert.equal(objects.size, 2);

  // Sebelum tenggat 10 hari, foto kedua belum dibersihkan.
  const beforeExpiry = await cleanupMediaBatch(
    pool,
    storage,
    new Date(Date.parse(second.photoExpiresAt) - 60_000),
  );
  assert.equal(beforeExpiry.mediaDeleted, 0);
  assert.equal(objects.size, 2);

  // Hapus akun saat foto aktif masih tersimpan -> status pending lalu diselesaikan oleh pembersihan.
  const deletion = await app.inject({
    method: 'POST',
    url: '/v1/me/deletions',
    headers: ownerHeaders,
    payload: { confirmation: 'HAPUS AKUN', password },
  });
  assert.equal(deletion.statusCode, 202);
  assert.equal(deletion.json().status, 'pending');
  const receipt = deletion.json().receiptToken;
  const cleaned = await cleanupMediaBatch(
    pool,
    storage,
    new Date(Date.parse(second.photoExpiresAt) + 60_000),
  );
  assert.ok(cleaned.deletionsCompleted >= 1);
  assert.equal(objects.size, 0);
  const finalStatus = await app.inject({
    url: '/v1/me/deletions/status',
    headers: { 'x-deletion-receipt': receipt },
  });
  assert.equal(finalStatus.statusCode, 200);
  assert.equal(finalStatus.json().status, 'completed');
});

test('identitas Google memakai nonce sekali pakai, menolak tabrakan email otomatis, dan mendukung penautan terautentikasi', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const config = loadApiConfig({
    NODE_ENV: 'test',
    DATABASE_URL: process.env.TEST_DATABASE_URL,
    AUTH_RATE_LIMIT_KEY: randomBytes(32).toString('hex'),
  });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());

  const tokens = new Map<
    string,
    { subject: string; email: string; emailVerified: boolean; name?: string; nonce?: string }
  >();
  const app = createApiServer(config, undefined, {
    googleVerifier: async (idToken) => {
      const entry = tokens.get(idToken);
      if (!entry) return undefined;
      return {
        subject: entry.subject,
        email: entry.email,
        emailVerified: entry.emailVerified,
        name: entry.name,
        nonce: entry.nonce,
      };
    },
  });
  t.after(() => app.close());

  const issueChallenge = async () => {
    const res = await app.inject({ method: 'POST', url: '/v1/auth/google/challenges' });
    assert.equal(res.statusCode, 201);
    return res.json() as { challengeId: string; nonce: string };
  };

  // Daftar akun baru via Google memerlukan versi legal aktif, tanpa OTP email.
  const c1 = await issueChallenge();
  const googleEmail = `google-${randomUUID()}@example.invalid`;
  const googleSub = `sub-${randomUUID()}`;
  const t1 = `google-token-signup-${randomUUID()}`;
  tokens.set(t1, {
    subject: googleSub,
    email: googleEmail,
    emailVerified: true,
    name: 'Pengguna Google',
    nonce: c1.nonce,
  });

  // Tanpa versi legal ditolak (dan challenge terpakai agar tidak bisa replay).
  assert.equal(
    (
      await app.inject({
        method: 'POST',
        url: '/v1/auth/google',
        payload: { challengeId: c1.challengeId, idToken: t1 },
      })
    ).statusCode,
    400,
  );

  const c2 = await issueChallenge();
  const t2 = `google-token-signup-ok-${randomUUID()}`;
  tokens.set(t2, {
    subject: googleSub,
    email: googleEmail,
    emailVerified: true,
    name: 'Pengguna Google',
    nonce: c2.nonce,
  });
  const signup = await app.inject({
    method: 'POST',
    url: '/v1/auth/google',
    payload: {
      challengeId: c2.challengeId,
      idToken: t2,
      termsVersion: 'fixture-terms-current',
      privacyVersion: 'fixture-privacy-current',
    },
  });
  assert.equal(signup.statusCode, 201);
  assert.ok(signup.json().accessToken);

  // Replay nonce yang sama ditolak 401.
  assert.equal(
    (
      await app.inject({
        method: 'POST',
        url: '/v1/auth/google',
        payload: { challengeId: c2.challengeId, idToken: t2 },
      })
    ).statusCode,
    401,
  );

  // Akun khusus Google tanpa kata sandi ditolak secara netral pada login kata sandi.
  const pwAttempt = await app.inject({
    method: 'POST',
    url: '/v1/auth/login',
    payload: { email: googleEmail, password: 'Kata sandi acak tidak berlaku 123' },
  });
  assert.equal(pwAttempt.statusCode, 401);
  assert.equal(pwAttempt.json().error, 'INVALID_CREDENTIALS');

  // Masuk ulang via Google berhasil (200) tanpa mengirim ulang versi legal.
  const c3 = await issueChallenge();
  const t3 = `google-token-return-${randomUUID()}`;
  tokens.set(t3, {
    subject: googleSub,
    email: googleEmail,
    emailVerified: true,
    nonce: c3.nonce,
  });
  const returning = await app.inject({
    method: 'POST',
    url: '/v1/auth/google',
    payload: { challengeId: c3.challengeId, idToken: t3 },
  });
  assert.equal(returning.statusCode, 200);
  assert.equal(returning.json().accountId, signup.json().accountId);

  // Tabrakan email dengan akun sandi yang sudah ada menolak tautan otomatis (409 ACCOUNT_LINK_REQUIRED).
  const existingId = await accountFixture(pool, 'Pemilik Email Lama');
  const existingEmail = `${existingId}@example.invalid`;
  const existingSub = `sub-collision-${randomUUID()}`;
  const c4 = await issueChallenge();
  const t4 = `google-token-collision-${randomUUID()}`;
  tokens.set(t4, {
    subject: existingSub,
    email: existingEmail,
    emailVerified: true,
    nonce: c4.nonce,
  });
  const collision = await app.inject({
    method: 'POST',
    url: '/v1/auth/google',
    payload: {
      challengeId: c4.challengeId,
      idToken: t4,
      termsVersion: 'fixture-terms-current',
      privacyVersion: 'fixture-privacy-current',
    },
  });
  assert.equal(collision.statusCode, 409);
  assert.equal(collision.json().error, 'ACCOUNT_LINK_REQUIRED');

  // Setelah pemilik masuk ke akun lama, penautan terautentikasi berhasil.
  const existingSession = await issueSession(pool, existingId);
  const c5 = await issueChallenge();
  const t5 = `google-token-link-${randomUUID()}`;
  tokens.set(t5, {
    subject: existingSub,
    email: existingEmail,
    emailVerified: true,
    nonce: c5.nonce,
  });
  const linked = await app.inject({
    method: 'POST',
    url: '/v1/auth/google/link',
    headers: { authorization: `Bearer ${existingSession.accessToken}` },
    payload: { challengeId: c5.challengeId, idToken: t5 },
  });
  assert.equal(linked.statusCode, 200);
  assert.equal(linked.json().linked, true);

  const c6 = await issueChallenge();
  const t6 = `google-token-after-link-${randomUUID()}`;
  tokens.set(t6, {
    subject: existingSub,
    email: existingEmail,
    emailVerified: true,
    nonce: c6.nonce,
  });
  const afterLink = await app.inject({
    method: 'POST',
    url: '/v1/auth/google',
    payload: { challengeId: c6.challengeId, idToken: t6 },
  });
  assert.equal(afterLink.statusCode, 200);
  assert.equal(afterLink.json().accountId, existingId);
});

test('katalog terkurasi menyaring sumber tidak terbit dan pemindaian hidangan menghitung ulang tanpa memanggil vision lagi', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const config = loadApiConfig({ NODE_ENV: 'test', DATABASE_URL: process.env.TEST_DATABASE_URL });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());

  let visionCalls = 0;
  const app = createApiServer(config, undefined, {
    visionProvider: async (db) => {
      visionCalls += 1;
      const items = await db.query<{ id: string; name: string; preparation: string }>(
        `SELECT item.id, item.name, item.preparation
         FROM seporsee.food_catalog_items AS item
         JOIN seporsee.catalog_sources AS source ON source.id = item.source_id
         WHERE source.status = 'published' AND item.food_code IN ('NASI-PUTIH', 'AYAM-GORENG', 'TUMIS-KANGKUNG')`,
      );
      return items.rows.map((row) => ({
        catalogItemId: row.id,
        name: row.name,
        preparation: row.preparation as 'steamed' | 'fried' | 'sauteed',
        estimatedGrams: row.name === 'Nasi Putih' ? 120 : row.name === 'Ayam Goreng' ? 90 : 60,
        confidence: 'medium' as const,
        origin: 'local-catalog-matcher' as const,
      }));
    },
  });
  t.after(() => app.close());

  const owner = await issueSession(pool, await accountFixture(pool, 'Pemilik Hidangan'));
  const headers = { authorization: `Bearer ${owner.accessToken}` };

  // Katalog hanya menampilkan sumber published; draf & dicabut tidak boleh muncul.
  const draftSearch = await app.inject({ url: '/v1/catalog/foods?q=draf', headers });
  assert.equal(draftSearch.statusCode, 200);
  assert.equal(draftSearch.json().items.length, 0);
  const revokedSearch = await app.inject({ url: '/v1/catalog/foods?q=dicabut', headers });
  assert.equal(revokedSearch.json().items.length, 0);
  const tempeSearch = await app.inject({ url: '/v1/catalog/foods?q=tempe', headers });
  assert.equal(tempeSearch.statusCode, 200);
  assert.ok(tempeSearch.json().items.length >= 2);

  // Buat pemindaian hidangan (Screen 13) -> memanggil vision sekali dan mengembalikan kandidat.
  const created = await app.inject({
    method: 'POST',
    url: '/v1/scans',
    headers,
    payload: {
      kind: 'meal',
      meal: {
        portionSize: 'medium',
        cookingMethod: 'fried',
        description: 'Nasi setengah porsi, ayam goreng, tumis kangkung',
      },
    },
  });
  assert.equal(created.statusCode, 201);
  assert.equal(visionCalls, 1);
  const draft = created.json();
  assert.equal(draft.kind, 'meal');
  assert.equal(draft.status, 'needs_confirmation');
  assert.equal(draft.candidates.length, 3);

  // Konfirmasi hidangan (Screen 14) -> kalkulasi deterministik tanpa memanggil vision lagi.
  const confirmed = await app.inject({
    method: 'POST',
    url: `/v1/scans/${draft.scanId}/confirmations`,
    headers,
    payload: {
      expectedRevision: 1,
      kind: 'meal',
      meal: {
        title: 'Nasi Ayam Goreng & Tumis',
        portionSize: 'medium',
        cookingMethod: 'fried',
        components: draft.meal.components,
      },
    },
  });
  assert.equal(confirmed.statusCode, 201);
  assert.equal(visionCalls, 1, 'konfirmasi tidak boleh memanggil vision lagi');
  const rev2 = confirmed.json();
  assert.equal(rev2.status, 'confirmed');
  assert.ok(Number(rev2.result.consumed.energyKcal) > 350);
  assert.ok(rev2.result.energyRangeKcal);
  assert.equal(rev2.result.sources[0].code, 'TKPI_2020_SAMPLE');

  // Edit porsi saja -> revisi 3 dihitung ulang tanpa vision.
  const resized = await app.inject({
    method: 'POST',
    url: `/v1/scans/${draft.scanId}/confirmations`,
    headers,
    payload: {
      expectedRevision: 2,
      kind: 'meal',
      meal: {
        title: 'Nasi Ayam Goreng & Tumis',
        portionSize: 'large',
        cookingMethod: 'fried',
        components: draft.meal.components,
      },
    },
  });
  assert.equal(resized.statusCode, 201);
  assert.equal(visionCalls, 1);
  assert.ok(
    Number(resized.json().result.consumed.energyKcal) > Number(rev2.result.consumed.energyKcal),
  );

  // Simpan hasil hidangan ke jurnal dan pastikan muncul di Beranda & Riwayat.
  await app.inject({
    method: 'PATCH',
    url: '/v1/me/preferences',
    headers,
    payload: { showHomeSummary: true },
  });
  const now = new Date().toISOString();
  const saved = await app.inject({
    method: 'POST',
    url: '/v1/journal-entries',
    headers,
    payload: {
      saveId: randomUUID(),
      scanId: draft.scanId,
      scanRevision: 2,
      mealType: 'lunch',
      consumedAt: now,
      savedAt: now,
    },
  });
  assert.equal(saved.statusCode, 201);
  assert.equal(saved.json().scanKind, 'meal');
  assert.equal(saved.json().productName, 'Nasi Ayam Goreng & Tumis');
  const home = (await app.inject({ url: '/v1/home', headers })).json();
  assert.equal(home.summary.entryCount, 1);
  assert.equal(home.summary.energyKcal, rev2.result.consumed.energyKcal);
});

test('intake PDF pengetahuan menyaring dokumen belum direview, menerbitkan sitasi halaman, dan mendukung pencabutan serta rollback', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const config = loadApiConfig({ NODE_ENV: 'test', DATABASE_URL: process.env.TEST_DATABASE_URL });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());

  const slug = `uji-rag-${randomUUID().slice(0, 8)}`;
  const uniqueTokenV1 = `kaliumunik${randomUUID().slice(0, 6)}`;
  const uniqueTokenV2 = `zinkunik${randomUUID().slice(0, 6)}`;

  // PDF dengan halaman kosong tidak boleh terbit tanpa persetujuan parsial eksplisit.
  const partialPdf = buildSyntheticPdf([
    `Panduan gizi sintetis membahas asupan ${uniqueTokenV1} harian untuk orang dewasa sehat.`,
    '',
  ]);
  const v1 = await intakePdfDocument(pool, {
    slug,
    title: 'Panduan Gizi Uji Sintetis',
    publisher: 'Tim Pengujian',
    versionLabel: 'v1',
    pdfBuffer: partialPdf,
  });
  assert.equal(v1.status, 'in_review');
  assert.equal(v1.readablePageCount, 1);
  assert.equal((await searchPublishedKnowledge(pool, uniqueTokenV1)).length, 0);
  assert.deepEqual(await publishKnowledgeVersion(pool, v1.versionId, 'Tolak parsial'), {
    ok: false,
    reason: 'PARTIAL_PAGES',
  });
  const publishedV1 = await publishKnowledgeVersion(pool, v1.versionId, 'Halaman 1 terverifikasi', {
    allowPartialPages: true,
  });
  assert.equal(publishedV1.ok, true);
  const hitsV1 = await searchPublishedKnowledge(pool, uniqueTokenV1);
  assert.equal(hitsV1.length, 1);
  assert.equal(hitsV1[0]?.pageNumber, 1);
  assert.equal(hitsV1[0]?.citationKey, `${slug}:v1:p1:c0`);

  // Terbitkan v2 -> otomatis menggantikan v1, lalu rollback kembali ke v1, lalu cabut total.
  const v2Pdf = buildSyntheticPdf([
    `Edisi kedua membahas asupan ${uniqueTokenV2} dan keseimbangan protein nabati harian.`,
  ]);
  const v2 = await intakePdfDocument(pool, {
    slug,
    title: 'Panduan Gizi Uji Sintetis',
    publisher: 'Tim Pengujian',
    versionLabel: 'v2',
    pdfBuffer: v2Pdf,
  });
  assert.equal((await publishKnowledgeVersion(pool, v2.versionId, 'Terbit v2')).ok, true);
  assert.equal((await searchPublishedKnowledge(pool, uniqueTokenV1)).length, 0);
  assert.equal((await searchPublishedKnowledge(pool, uniqueTokenV2)).length, 1);

  assert.equal(
    await rollbackKnowledgeVersion(pool, v1.documentId, v1.versionId, 'Kembalikan ke v1'),
    true,
  );
  assert.equal((await searchPublishedKnowledge(pool, uniqueTokenV1)).length, 1);
  assert.equal((await searchPublishedKnowledge(pool, uniqueTokenV2)).length, 0);

  assert.equal(await revokeKnowledgeVersion(pool, v1.versionId, 'Cabut untuk uji'), true);
  assert.equal((await searchPublishedKnowledge(pool, uniqueTokenV1)).length, 0);

  // Jika fixture lokal Peraturan BGN Nomor 5 Tahun 2026 tersedia, uji siklus penuh RAG padanya.
  const bgnPath = new URL(
    '../.local/knowledge/incoming/peraturan-bgn-no-5-2026-mbg.pdf',
    import.meta.url,
  );
  if (existsSync(bgnPath)) {
    const bgnSlug = `bgn-mbg-${randomUUID().slice(0, 8)}`;
    const bgn = await intakePdfDocument(pool, {
      slug: bgnSlug,
      title: 'Peraturan BGN Nomor 5 Tahun 2026 tentang Standar Gizi MBG',
      publisher: 'Badan Gizi Nasional RI',
      versionLabel: '2026.1',
      referenceUrl: 'https://peraturan.bpk.go.id/Details/350933/peraturan-bgn-no-5-tahun-2026',
      pdfBuffer: readFileSync(bgnPath),
    });
    assert.equal(bgn.pageCount, 8);
    assert.equal(bgn.readablePageCount, 8);
    assert.equal(
      (await searchPublishedKnowledge(pool, 'Angka Kecukupan Gizi MBG')).filter(
        (h) => h.documentSlug === bgnSlug,
      ).length,
      0,
    );

    const pub = await publishKnowledgeVersion(pool, bgn.versionId, 'Uji RAG lokal BGN');
    assert.equal(pub.ok, true);
    const akgHits = (await searchPublishedKnowledge(pool, 'Angka Kecukupan Gizi MBG', 10)).filter(
      (hit) => hit.documentSlug === bgnSlug,
    );
    assert.ok(akgHits.length >= 1);
    assert.ok(akgHits.some((hit) => hit.pageNumber === 3));
    const fortifikasiHits = (
      await searchPublishedKnowledge(pool, 'bahan pangan terfortifikasi', 10)
    ).filter((hit) => hit.documentSlug === bgnSlug);
    assert.ok(fortifikasiHits.length >= 1);
    assert.ok(fortifikasiHits.some((hit) => hit.pageNumber === 5));

    // Cabut kembali agar tidak memengaruhi pengujian lain.
    assert.equal(await revokeKnowledgeVersion(pool, bgn.versionId, 'Selesai uji RAG'), true);
    assert.equal(
      (await searchPublishedKnowledge(pool, 'Angka Kecukupan Gizi MBG', 10)).filter(
        (hit) => hit.documentSlug === bgnSlug,
      ).length,
      0,
    );
  }
});

test('asisten gizi menghasilkan tabel perbandingan per 100 g, sitasi RAG BGN, konteks entri kedaluwarsa, dan konfirmasi preferensi', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const config = loadApiConfig({ NODE_ENV: 'test', DATABASE_URL: process.env.TEST_DATABASE_URL });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const app = createApiServer(config);
  t.after(() => app.close());

  const owner = await issueSession(pool, await accountFixture(pool, 'Pemilik Asisten'));
  const other = await issueSession(pool, await accountFixture(pool, 'Akun Lain Asisten'));
  const ownerHeaders = { authorization: `Bearer ${owner.accessToken}` };
  const otherHeaders = { authorization: `Bearer ${other.accessToken}` };

  // Setel alergi kedelai agar perbandingan tempe memunculkan peringatan alergi profil.
  await app.inject({
    method: 'PATCH',
    url: '/v1/me/preferences',
    headers: ownerHeaders,
    payload: { allergies: { status: 'reported', known: ['soy'], custom: [] } },
  });

  // 1. Mode perbandingan (Screen 11): Tempe Goreng vs Tempe Rebus per 100 g.
  const convRes = await app.inject({
    method: 'POST',
    url: '/v1/conversations',
    headers: ownerHeaders,
    payload: { mode: 'comparison', title: 'Bandingkan Tempe' },
  });
  assert.equal(convRes.statusCode, 201);
  const convId = convRes.json().conversationId;
  assert.equal(
    (await app.inject({ url: `/v1/conversations/${convId}`, headers: otherHeaders })).statusCode,
    404,
  );

  const compare = await app.inject({
    method: 'POST',
    url: `/v1/conversations/${convId}/messages`,
    headers: ownerHeaders,
    payload: {
      mode: 'comparison',
      message: 'Bandingkan protein tempe goreng dan tempe rebus per 100 gram.',
    },
  });
  assert.equal(compare.statusCode, 201);
  const compStructured = compare.json().assistantMessage.structured;
  assert.ok(compStructured.comparisonTable);
  assert.equal(compStructured.comparisonTable.basisLabel, 'Zat gizi / 100 g');
  assert.match(compStructured.allergyNotice ?? '', /kedelai/iu);
  assert.ok(compStructured.citations.some((c: { kind: string }) => c.kind === 'catalog'));

  // 2. Tanya AI dari entri jurnal yang foto servernya sudah kedaluwarsa (>10 hari).
  const label = {
    productName: 'Biskuit Lama',
    basis: 'serving',
    servingSize: { amount: '30', unit: 'g' },
    consumedServings: '1',
    nutrients: { energyKcal: '140', sugarG: '6' },
  };
  const scan = (
    await app.inject({
      method: 'POST',
      url: '/v1/scans',
      headers: ownerHeaders,
      payload: { kind: 'label', label },
    })
  ).json();
  await app.inject({
    method: 'POST',
    url: `/v1/scans/${scan.scanId}/confirmations`,
    headers: ownerHeaders,
    payload: { expectedRevision: 1, label },
  });
  const oldDate = new Date(Date.now() - 12 * 24 * 60 * 60_000).toISOString();
  const entry = (
    await app.inject({
      method: 'POST',
      url: '/v1/journal-entries',
      headers: ownerHeaders,
      payload: {
        saveId: randomUUID(),
        scanId: scan.scanId,
        scanRevision: 2,
        mealType: 'snack',
        consumedAt: oldDate,
        savedAt: oldDate,
      },
    })
  ).json();

  // Akun lain tidak boleh menautkan entri jurnal milik pemilik ke percakapan.
  assert.equal(
    (
      await app.inject({
        method: 'POST',
        url: '/v1/conversations',
        headers: otherHeaders,
        payload: { mode: 'consultation', journalEntryId: entry.entryId },
      })
    ).statusCode,
    404,
  );

  const followUpConv = (
    await app.inject({
      method: 'POST',
      url: '/v1/conversations',
      headers: ownerHeaders,
      payload: { mode: 'consultation', journalEntryId: entry.entryId },
    })
  ).json();
  const followUpMsg = await app.inject({
    method: 'POST',
    url: `/v1/conversations/${followUpConv.conversationId}/messages`,
    headers: ownerHeaders,
    payload: {
      mode: 'consultation',
      message: 'Hari ini ingin yang manis, jelaskan kandungan camilan tadi.',
    },
  });
  assert.equal(followUpMsg.statusCode, 201);
  const followStructured = followUpMsg.json().assistantMessage.structured;
  assert.match(followStructured.summary, /Biskuit Lama/u);
  assert.match(followStructured.summary, /kedaluwarsa/iu);
  assert.ok(followStructured.preferenceProposal);
  assert.equal(followStructured.preferenceProposal.status, 'pending');

  // Konfirmasi saran preferensi sekali, lalu percobaan ulang mengembalikan 409.
  const proposalId = followStructured.preferenceProposal.proposalId;
  const resolved = await app.inject({
    method: 'POST',
    url: `/v1/conversations/${followUpConv.conversationId}/preference-proposals/${proposalId}/resolve`,
    headers: ownerHeaders,
    payload: { action: 'confirm' },
  });
  assert.equal(resolved.statusCode, 200);
  assert.equal(resolved.json().status, 'confirmed');
  assert.equal(
    (
      await app.inject({
        method: 'POST',
        url: `/v1/conversations/${followUpConv.conversationId}/preference-proposals/${proposalId}/resolve`,
        headers: ownerHeaders,
        payload: { action: 'dismiss' },
      })
    ).statusCode,
    409,
  );

  // 3. Sitasi RAG dari PDF terbit (memakai Peraturan BGN lokal bila ada, atau PDF sintetis).
  const bgnPath = new URL(
    '../.local/knowledge/incoming/peraturan-bgn-no-5-2026-mbg.pdf',
    import.meta.url,
  );
  const ragSlug = `asisten-rag-${randomUUID().slice(0, 8)}`;
  const ragToken = existsSync(bgnPath)
    ? 'Angka Kecukupan Gizi MBG'
    : `fortifikasirag${randomUUID().slice(0, 6)}`;
  const staged = await intakePdfDocument(pool, {
    slug: ragSlug,
    title: existsSync(bgnPath)
      ? 'Peraturan BGN Nomor 5 Tahun 2026 tentang Standar Gizi MBG'
      : 'Dokumen RAG Uji Asisten',
    publisher: existsSync(bgnPath) ? 'Badan Gizi Nasional RI' : 'Tim Pengujian',
    versionLabel: '2026.1',
    pdfBuffer: existsSync(bgnPath)
      ? readFileSync(bgnPath)
      : buildSyntheticPdf([`Dokumen resmi tentang ${ragToken} sebagai acuan standar gizi.`]),
  });
  try {
    await publishKnowledgeVersion(pool, staged.versionId, 'Terbit untuk uji asisten');

    const ragMsg = await app.inject({
      method: 'POST',
      url: `/v1/conversations/${convId}/messages`,
      headers: ownerHeaders,
      payload: { mode: 'consultation', message: `Jelaskan aturan ${ragToken}` },
    });
    assert.equal(ragMsg.statusCode, 201);
    const ragCitations = ragMsg.json().assistantMessage.structured.citations as Array<{
      kind: string;
      pageNumber: number | null;
      citationKey: string;
    }>;
    assert.ok(
      ragCitations.some(
        (c) =>
          c.kind === 'knowledge' &&
          c.citationKey.startsWith(`${ragSlug}:`) &&
          c.pageNumber !== null,
      ),
    );
  } finally {
    await revokeKnowledgeVersion(pool, staged.versionId, 'Bersihkan setelah uji asisten');
  }

  // Ringkasan data akun mencerminkan jumlah percakapan yang dibuat.
  const summary = (await app.inject({ url: '/v1/me/data-summary', headers: ownerHeaders })).json();
  assert.equal(summary.conversationCount, 2);
});

test('contoh pecel ayam masuk retrieval hanya setelah versi contoh ditinjau', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const pool = new pg.Pool({ connectionString: process.env.TEST_DATABASE_URL });
  t.after(() => pool.end());
  const slug = 'contoh-porsi-hidangan-lokal';
  const versionId = '31000000-0000-4000-8000-000000000020';
  const hits = async () =>
    (await searchPublishedKnowledge(pool, 'pecel ayam', 10)).filter(
      (item) => item.documentSlug === slug,
    );
  assert.deepEqual(await hits(), []);
  const published = await publishKnowledgeVersion(pool, versionId, 'Isolated recipe verification');
  assert.equal(published.ok, true);
  try {
    const passages = await hits();
    assert.ok(
      passages.some((passage) => passage.pageNumber === 1 && /494,5 kkal/u.test(passage.excerpt)),
    );
  } finally {
    assert.equal(
      await revokeKnowledgeVersion(pool, versionId, 'End isolated recipe verification'),
      true,
    );
  }
});

test('rute HTTP RAG mengembalikan dokumen terbit, pencarian sitasi halaman, dan membatasi terbit/cabut hanya untuk operator', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const operatorKey = randomBytes(24).toString('hex');
  const config = loadApiConfig({
    NODE_ENV: 'test',
    DATABASE_URL: process.env.TEST_DATABASE_URL,
    OPERATOR_API_KEY: operatorKey,
  });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const app = createApiServer(config);
  t.after(() => app.close());

  const user = await issueSession(pool, await accountFixture(pool, 'Pengguna RAG HTTP'));
  const auth = { authorization: `Bearer ${user.accessToken}` };

  const slug = `http-rag-${randomUUID().slice(0, 8)}`;
  const uniqueTerm = `serathttp${randomUUID().slice(0, 6)}`;
  const staged = await intakePdfDocument(pool, {
    slug,
    title: 'Dokumen Uji Rute HTTP RAG',
    publisher: 'Tim Pengujian',
    versionLabel: '1.0',
    pdfBuffer: buildSyntheticPdf([`Panduan resmi tentang ${uniqueTerm} untuk pencernaan sehat.`]),
  });

  // Sebelum terbit tidak boleh muncul; token operator salah ditolak 401.
  assert.equal(
    (await app.inject({ url: `/v1/knowledge/search?q=${uniqueTerm}`, headers: auth })).json()
      .passages.length,
    0,
  );
  assert.equal(
    (
      await app.inject({
        method: 'POST',
        url: `/v1/internal/knowledge/versions/${staged.versionId}/publish`,
        headers: { 'x-operator-token': 'salah' },
        payload: { reviewNotes: 'Tidak sah' },
      })
    ).statusCode,
    401,
  );

  // Operator menerbitkan versi -> langsung muncul di daftar dokumen & pencarian RAG HTTP.
  const pub = await app.inject({
    method: 'POST',
    url: `/v1/internal/knowledge/versions/${staged.versionId}/publish`,
    headers: { 'x-operator-token': operatorKey },
    payload: { reviewNotes: 'Lulus peninjauan uji HTTP' },
  });
  assert.equal(pub.statusCode, 200);

  const docs = (await app.inject({ url: '/v1/knowledge/documents', headers: auth })).json();
  assert.ok(docs.documents.some((d: { slug: string }) => d.slug === slug));
  const search = (
    await app.inject({ url: `/v1/knowledge/search?q=${uniqueTerm}`, headers: auth })
  ).json();
  assert.equal(search.passages.length, 1);
  assert.equal(search.passages[0].pageNumber, 1);

  // Cabut via endpoint operator -> langsung hilang dari pencarian.
  const rev = await app.inject({
    method: 'POST',
    url: `/v1/internal/knowledge/versions/${staged.versionId}/revoke`,
    headers: { 'x-operator-token': operatorKey },
    payload: { reason: 'Selesai uji HTTP' },
  });
  assert.equal(rev.statusCode, 200);
  assert.equal(
    (await app.inject({ url: `/v1/knowledge/search?q=${uniqueTerm}`, headers: auth })).json()
      .passages.length,
    0,
  );
});

test('revisi historis scan, daftar/hapus massal media profil, hapus percakapan, throttle Google challenge, dan ketahanan injeksi pencarian', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const config = loadApiConfig({
    NODE_ENV: 'test',
    DATABASE_URL: process.env.TEST_DATABASE_URL,
    AUTH_RATE_LIMIT_KEY: randomBytes(32).toString('hex'),
  });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const { objects, storage } = createMemoryStorage();
  const app = createApiServer(config, undefined, {
    storage,
    googleVerifier: async () => undefined,
  });
  t.after(() => app.close());

  const owner = await issueSession(pool, await accountFixture(pool, 'Pemilik Audit Akhir'));
  const other = await issueSession(pool, await accountFixture(pool, 'Akun Lain Audit Akhir'));
  const ownerHeaders = { authorization: `Bearer ${owner.accessToken}` };
  const otherHeaders = { authorization: `Bearer ${other.accessToken}` };

  // 1. Baca revisi historis scan (?revision=2) setelah scan naik ke revisi 3.
  const baseLabel = {
    productName: 'Susu Oat Historis',
    basis: 'serving',
    servingSize: { amount: '200', unit: 'ml' },
    consumedServings: '1',
    nutrients: { energyKcal: '120', sugarG: '8' },
  };
  const draft = (
    await app.inject({
      method: 'POST',
      url: '/v1/scans',
      headers: ownerHeaders,
      payload: { kind: 'label', label: baseLabel },
    })
  ).json();
  await app.inject({
    method: 'POST',
    url: `/v1/scans/${draft.scanId}/confirmations`,
    headers: ownerHeaders,
    payload: { expectedRevision: 1, label: baseLabel },
  });
  await app.inject({
    method: 'POST',
    url: `/v1/scans/${draft.scanId}/confirmations`,
    headers: ownerHeaders,
    payload: { expectedRevision: 2, label: { ...baseLabel, consumedServings: '2' } },
  });
  const latestScan = (
    await app.inject({ url: `/v1/scans/${draft.scanId}`, headers: ownerHeaders })
  ).json();
  assert.equal(latestScan.revision, 3);
  assert.equal(latestScan.result.consumed.energyKcal, '240');

  const histScan = await app.inject({
    url: `/v1/scans/${draft.scanId}?revision=2`,
    headers: ownerHeaders,
  });
  assert.equal(histScan.statusCode, 200);
  assert.equal(histScan.json().revision, 2);
  assert.equal(histScan.json().result.consumed.energyKcal, '120');
  assert.equal(
    (await app.inject({ url: `/v1/scans/${draft.scanId}?revision=99`, headers: ownerHeaders }))
      .statusCode,
    404,
  );
  assert.equal(
    (await app.inject({ url: `/v1/scans/${draft.scanId}?revision=0`, headers: ownerHeaders }))
      .statusCode,
    400,
  );
  assert.equal(
    (await app.inject({ url: `/v1/scans/${draft.scanId}?revision=2`, headers: otherHeaders }))
      .statusCode,
    404,
  );

  // 2. Kelola daftar & hapus massal foto privat di profil (Screen 17) tanpa menghapus data gizi.
  const now = new Date().toISOString();
  const entry = (
    await app.inject({
      method: 'POST',
      url: '/v1/journal-entries',
      headers: ownerHeaders,
      payload: {
        saveId: randomUUID(),
        scanId: draft.scanId,
        scanRevision: 2,
        mealType: 'breakfast',
        consumedAt: now,
        savedAt: now,
      },
    })
  ).json();
  const uploaded = await app.inject({
    method: 'POST',
    url: `/v1/media/uploads?purpose=journal_photo&entryId=${entry.entryId}`,
    headers: { ...ownerHeaders, 'content-type': 'image/jpeg' },
    payload: sampleJpeg('PROFILE_BULK'),
  });
  assert.equal(uploaded.statusCode, 201);
  assert.equal(objects.size, 1);

  const mediaList = await app.inject({ url: '/v1/me/media', headers: ownerHeaders });
  assert.equal(mediaList.statusCode, 200);
  assert.equal(mediaList.json().items.length, 1);
  assert.equal(mediaList.json().items[0].journalEntryId, entry.entryId);

  const bulkDel = await app.inject({
    method: 'DELETE',
    url: '/v1/me/media',
    headers: ownerHeaders,
  });
  assert.equal(bulkDel.statusCode, 200);
  assert.equal(bulkDel.json().deletedCount, 1);
  assert.equal(bulkDel.json().affectedEntries, 1);
  assert.equal(objects.size, 0);
  const keptEntry = (
    await app.inject({ url: `/v1/journal-entries/${entry.entryId}`, headers: ownerHeaders })
  ).json();
  assert.equal(keptEntry.mediaState, 'deleted');
  assert.equal(keptEntry.consumed.energyKcal, '120');

  // 3. Hapus percakapan Asisten Gizi oleh pemilik; akun lain ditolak 404.
  const conv = (
    await app.inject({
      method: 'POST',
      url: '/v1/conversations',
      headers: ownerHeaders,
      payload: { mode: 'consultation', title: 'Percakapan Hapus Uji' },
    })
  ).json();
  assert.equal(
    (
      await app.inject({
        method: 'DELETE',
        url: `/v1/conversations/${conv.conversationId}`,
        headers: otherHeaders,
      })
    ).statusCode,
    404,
  );
  assert.equal(
    (
      await app.inject({
        method: 'DELETE',
        url: `/v1/conversations/${conv.conversationId}`,
        headers: ownerHeaders,
      })
    ).statusCode,
    204,
  );
  assert.equal(
    (
      await app.inject({
        url: `/v1/conversations/${conv.conversationId}`,
        headers: ownerHeaders,
      })
    ).statusCode,
    404,
  );

  // 4. Payload injeksi SQL / operator tsquery / XSS / path traversal aman ditangani (tidak 500).
  const fuzzPayloads = [
    "' OR 1=1 --",
    'foo & !bar:*() <-> baz',
    '<script>alert(1)</script>',
    '../../../etc/passwd',
  ];
  for (const payload of fuzzPayloads) {
    const q = encodeURIComponent(payload);
    assert.equal(
      (await app.inject({ url: `/v1/knowledge/search?q=${q}`, headers: ownerHeaders })).statusCode,
      200,
    );
    assert.equal(
      (await app.inject({ url: `/v1/catalog/foods?q=${q}`, headers: ownerHeaders })).statusCode,
      200,
    );
  }

  // 5. Pembatasan laju (rate limit) Google challenge menolak permintaan ke-31 dari asal sama (429).
  const testOrigin = `198.51.100.${Math.floor(Math.random() * 200) + 10}`;
  for (let i = 0; i < 30; i += 1) {
    const res = await app.inject({
      method: 'POST',
      url: '/v1/auth/google/challenges',
      remoteAddress: testOrigin,
    });
    assert.equal(res.statusCode, 201);
  }
  const throttled = await app.inject({
    method: 'POST',
    url: '/v1/auth/google/challenges',
    remoteAddress: testOrigin,
  });
  assert.equal(throttled.statusCode, 429);
});

test('streaming SSE asisten gizi mengirim event status, delta, done dan akun seed demo bisa login langsung', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const config = loadApiConfig({
    NODE_ENV: 'test',
    DATABASE_URL: process.env.TEST_DATABASE_URL,
    AUTH_RATE_LIMIT_KEY: randomBytes(32).toString('hex'),
  });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const app = createApiServer(config);
  t.after(() => app.close());

  // 1. Akun seed demo dilewati di production, tetapi aktif & bisa login di non-production.
  const seedClient = new pg.Client(config.database);
  await seedClient.connect();
  try {
    assert.equal(await seedDemoAccount(seedClient, 'production'), false);
    assert.equal(await seedDemoAccount(seedClient, 'development'), true);
    assert.equal(await seedDemoAccount(seedClient, 'development'), true);
  } finally {
    await seedClient.end();
  }

  assert.equal(DEMO_ACCOUNTS.length, 5);
  for (const spec of DEMO_ACCOUNTS) {
    const res = await app.inject({
      method: 'POST',
      url: '/v1/auth/login',
      payload: { email: spec.email, password: DEMO_ACCOUNT_PASSWORD },
    });
    assert.equal(res.statusCode, 200, `login akun seed ${spec.email}`);
  }

  const login = await app.inject({
    method: 'POST',
    url: '/v1/auth/login',
    payload: { email: DEMO_ACCOUNT_EMAIL, password: DEMO_ACCOUNT_PASSWORD },
  });
  assert.equal(login.statusCode, 200);
  const demoHeaders = { authorization: `Bearer ${login.json().accessToken}` };

  const me = (await app.inject({ url: '/v1/me', headers: demoHeaders })).json();
  assert.equal(me.nickname, 'Rafi Demo');
  assert.equal(me.onboardingStep, 4);
  const home = (await app.inject({ url: '/v1/home', headers: demoHeaders })).json();
  assert.ok(home.summary.entryCount >= 1);

  // 2. Streaming SSE real-time untuk percakapan milik pemilik (dan tolak akun lain 404).
  const other = await issueSession(pool, await accountFixture(pool, 'Akun Lain Stream'));
  const conv = (
    await app.inject({
      method: 'POST',
      url: '/v1/conversations',
      headers: demoHeaders,
      payload: { mode: 'comparison', title: 'Uji Stream SSE' },
    })
  ).json();

  assert.equal(
    (
      await app.inject({
        method: 'POST',
        url: `/v1/conversations/${conv.conversationId}/messages/stream`,
        headers: { authorization: `Bearer ${other.accessToken}` },
        payload: { mode: 'comparison', message: 'Bandingkan tempe goreng dan tempe rebus' },
      })
    ).statusCode,
    404,
  );

  const streamed = await app.inject({
    method: 'POST',
    url: `/v1/conversations/${conv.conversationId}/messages/stream`,
    headers: demoHeaders,
    payload: {
      mode: 'comparison',
      message: 'Bandingkan protein tempe goreng dan tempe rebus per 100 gram.',
    },
  });
  assert.equal(streamed.statusCode, 200);
  assert.match(String(streamed.headers['content-type']), /^text\/event-stream/u);
  assert.equal(streamed.headers['x-accel-buffering'], 'no');

  const events = streamed.body
    .trim()
    .split('\n\n')
    .map((block) => {
      const eventLine = block.split('\n').find((l) => l.startsWith('event: ')) ?? '';
      const dataLine = block.split('\n').find((l) => l.startsWith('data: ')) ?? '';
      return {
        event: eventLine.slice('event: '.length),
        data: JSON.parse(dataLine.slice('data: '.length)),
      };
    });
  assert.ok(events.some((e) => e.event === 'status'));
  const deltas = events.filter((e) => e.event === 'delta');
  assert.ok(deltas.length >= 1);
  const doneEvent = events.find((e) => e.event === 'done');
  assert.ok(doneEvent);
  const combinedDelta = deltas.map((d) => String(d.data.text)).join('');
  assert.equal(combinedDelta, doneEvent.data.assistantMessage.content);
  assert.ok(doneEvent.data.assistantMessage.structured.comparisonTable);
});

test('SSE perbandingan hanya mengirim dua foto draf sejenis milik pemanggil ke penyedia', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL);
  const config = loadApiConfig({ NODE_ENV: 'test', DATABASE_URL: process.env.TEST_DATABASE_URL });
  const pool = new pg.Pool(config.database);
  t.after(() => pool.end());
  const { storage } = createMemoryStorage();
  let providerCalls = 0;
  const app = createApiServer(config, undefined, {
    storage,
    async assistantProvider(input) {
      providerCalls += 1;
      assert.equal(input.photoComparison?.kind, 'product');
      assert.equal(input.photoComparison?.imageUrls.length, 2);
      assert.ok(
        input.photoComparison.imageUrls.every((url) => url.startsWith('data:image/jpeg;base64,')),
      );
      return {
        output: { summary: 'Dua produk bisa dibandingkan dari komposisinya.', citedKeys: [] },
        meta: {
          provider: 'deepseek-chat',
          model: 'fixture',
          latencyMs: 1,
          promptTokens: null,
          completionTokens: null,
          cacheHitTokens: null,
        },
      };
    },
  });
  t.after(() => app.close());
  const owner = await issueSession(pool, await accountFixture(pool, 'Pemilik perbandingan foto'));
  const foreign = await issueSession(pool, await accountFixture(pool, 'Pemilik foto lain'));
  const headers = { authorization: `Bearer ${owner.accessToken}` };
  const upload = async (accessToken: string, tag: string): Promise<string> => {
    const result = await app.inject({
      method: 'POST',
      url: '/v1/media/uploads?purpose=scan_draft',
      headers: { authorization: `Bearer ${accessToken}`, 'content-type': 'image/jpeg' },
      payload: sampleJpeg(tag),
    });
    assert.equal(result.statusCode, 201);
    return result.json().mediaId;
  };
  const [first, second, foreignId] = await Promise.all([
    upload(owner.accessToken, 'A'),
    upload(owner.accessToken, 'B'),
    upload(foreign.accessToken, 'C'),
  ]);
  const created = await app.inject({
    method: 'POST',
    url: '/v1/conversations',
    headers,
    payload: { mode: 'comparison' },
  });
  assert.equal(created.statusCode, 201);
  const { conversationId } = created.json();
  const compare = (mediaId: string, kind = 'product') =>
    app.inject({
      method: 'POST',
      url: `/v1/conversations/${conversationId}/messages/stream`,
      headers,
      payload: {
        mode: 'comparison',
        message: 'Bandingkan dua foto ini.',
        photos: [
          { mediaId: first, kind: 'product' },
          { mediaId, kind },
        ],
      },
    });

  assert.match((await compare(second, 'meal')).body, /event: error/u);
  assert.match((await compare(foreignId)).body, /event: error/u);
  assert.match((await compare(first)).body, /event: error/u);
  assert.equal(providerCalls, 0);
  assert.match((await compare(second)).body, /event: done/u);
  assert.equal(providerCalls, 1);
});
