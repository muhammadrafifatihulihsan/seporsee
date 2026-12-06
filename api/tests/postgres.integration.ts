import assert from 'node:assert/strict';
import { randomBytes, randomUUID } from 'node:crypto';
import test from 'node:test';

import pg from 'pg';

import { createApiServer } from '../src/app.ts';
import { loadApiConfig } from '../src/config/env.ts';
import { cleanupRegistrationBatch } from '../src/modules/auth/registration-cleanup.ts';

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
    assert.ok(counts && counts.pending >= 1 && counts.replacements >= 1 && counts.rateLimits >= 1);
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
});
