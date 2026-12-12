import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import test from 'node:test';

import { loadDatabaseConnection } from '../src/config/database.ts';
import { loadApiConfig } from '../src/config/env.ts';
import { createDatabasePool } from '../src/postgres/pool.ts';

const fixtureUrl = 'postgresql://fixture:placeholder@db.example.invalid:5432/seporsee';

test('koneksi staging dan produksi mengharuskan verifikasi TLS', () => {
  for (const NODE_ENV of ['staging', 'production']) {
    for (const query of ['', '?sslmode=disable', '?sslmode=require']) {
      assert.throws(
        () =>
          loadDatabaseConnection('DATABASE_URL', {
            NODE_ENV,
            DATABASE_URL: fixtureUrl + query,
          }),
        /sslmode=verify-full/u,
      );
    }
  }

  assert.deepEqual(
    loadDatabaseConnection('MIGRATION_DATABASE_URL', {
      NODE_ENV: 'production',
      MIGRATION_DATABASE_URL: `${fixtureUrl}?sslmode=verify-full`,
    }),
    {
      host: 'db.example.invalid',
      port: 5432,
      user: 'fixture',
      password: 'placeholder',
      database: 'seporsee',
      ssl: { rejectUnauthorized: true },
    },
  );
});

test('parameter URL tidak bisa mengambil alih pengaturan koneksi', () => {
  for (const query of ['?ssl=false', '?sslmode=verify-full&sslmode=disable', '?host=other']) {
    assert.throws(
      () =>
        loadDatabaseConnection('DATABASE_URL', {
          DATABASE_URL: fixtureUrl + query,
        }),
      /DATABASE_URL/u,
    );
  }
});

test('PostgreSQL nonlokal memakai TLS walaupun API berjalan dalam mode pengembangan', () => {
  for (const mode of ['', '?sslmode=disable']) {
    assert.throws(
      () =>
        loadDatabaseConnection('DATABASE_URL', {
          NODE_ENV: 'development',
          DATABASE_URL: fixtureUrl + mode,
        }),
      /sslmode=verify-full/u,
    );
  }

  assert.deepEqual(
    loadDatabaseConnection('DATABASE_URL', {
      DATABASE_URL: 'postgresql://uji:rahasia%40lokal@[::1]:5433/seporsee%20dev',
    }),
    {
      host: '::1',
      port: 5433,
      user: 'uji',
      password: 'rahasia@lokal',
      database: 'seporsee dev',
      ssl: false,
    },
  );
});

test('konfigurasi menolak URL rusak tanpa menampilkan nilai rahasia', () => {
  for (const password of ['canary%FF', 'canary%00', 'canary%ZZ']) {
    assert.throws(
      () =>
        loadDatabaseConnection('DATABASE_URL', {
          DATABASE_URL: `postgresql://fixture:${password}@127.0.0.1/seporsee`,
        }),
      { message: 'DATABASE_URL contains invalid PostgreSQL URL components' },
    );
  }
});

test('konfigurasi gagal saat mode, port, atau zona waktu tidak valid', () => {
  assert.throws(() => loadApiConfig({ NODE_ENV: 'prod' }), /NODE_ENV/u);
  assert.throws(() => loadApiConfig({ PORT: '0xBAD' }), /PORT/u);
  assert.throws(() => loadApiConfig({ APP_TIMEZONE: 'Asia/Unknown' }), /APP_TIMEZONE/u);
  assert.equal(loadApiConfig({ PORT: '0', APP_TIMEZONE: 'UTC' }).timeZone, 'UTC');
});

test('kunci registrasi hanya mengaktifkan pengiriman pada mode lokal dan bind loopback', () => {
  const REGISTRATION_OTP_KEY = randomBytes(32).toString('hex');
  for (const env of [
    { NODE_ENV: 'production' },
    { NODE_ENV: 'staging' },
    { NODE_ENV: 'development', HOST: '0.0.0.0' },
  ]) {
    assert.equal(loadApiConfig({ ...env, REGISTRATION_OTP_KEY }).registrationOtpKey, undefined);
  }
  assert.ok(loadApiConfig({ NODE_ENV: 'development', REGISTRATION_OTP_KEY }).registrationOtpKey);
});

test('konfigurasi proxy, CORS, dan token operator divalidasi secara ketat', () => {
  assert.equal(loadApiConfig({ TRUST_PROXY: 'loopback' }).trustProxy, 'loopback');
  assert.equal(loadApiConfig({ TRUST_PROXY: '1' }).trustProxy, 1);
  assert.throws(() => loadApiConfig({ TRUST_PROXY: 'true' }), /TRUST_PROXY/u);
  assert.deepEqual(
    loadApiConfig({ CORS_ALLOWED_ORIGINS: 'https://seporsee.id, https://app.seporsee.id' })
      .corsAllowedOrigins,
    ['https://seporsee.id', 'https://app.seporsee.id'],
  );
  assert.throws(() => loadApiConfig({ CORS_ALLOWED_ORIGINS: 'ftp://bad.invalid' }), /CORS/u);
  assert.throws(() => loadApiConfig({ DOCS_TOKEN: 'terlalu-pendek' }), /DOCS_TOKEN/u);
  const validToken = 'a'.repeat(32);
  const prodWithDocs = loadApiConfig({ NODE_ENV: 'production', DOCS_TOKEN: validToken });
  assert.equal(prodWithDocs.docsEnabled, true);
  assert.equal(prodWithDocs.docsToken, validToken);
});

test('pool database memasang penangan galat koneksi idle agar ECONNRESET tidak mematikan server', async () => {
  const connection = loadDatabaseConnection('DATABASE_URL', {
    NODE_ENV: 'production',
    DATABASE_URL: `${fixtureUrl}?sslmode=verify-full`,
  });
  assert.ok(connection);
  const pool = createDatabasePool(connection);
  try {
    assert.ok(pool.listenerCount('error') >= 1);
    assert.doesNotThrow(() => {
      pool.emit('error', Object.assign(new Error('read ECONNRESET'), { code: 'ECONNRESET' }));
    });
  } finally {
    await pool.end();
  }
});
