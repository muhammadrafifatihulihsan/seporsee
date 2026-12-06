import assert from 'node:assert/strict';
import test from 'node:test';

import { loadDatabaseConnection } from '../src/config/database.ts';

const fixtureUrl = 'postgresql://fixture:placeholder@db.example.invalid:5432/seporsee';

test('koneksi staging dan produksi mengharuskan verifikasi TLS', () => {
  for (const NODE_ENV of ['staging', 'production']) {
    for (const query of ['', '?sslmode=disable', '?sslmode=require']) {
      assert.throws(() => loadDatabaseConnection('DATABASE_URL', {
        NODE_ENV,
        DATABASE_URL: fixtureUrl + query,
      }), /sslmode=verify-full/u);
    }
  }

  assert.deepEqual(loadDatabaseConnection('MIGRATION_DATABASE_URL', {
    NODE_ENV: 'production',
    MIGRATION_DATABASE_URL: fixtureUrl + '?sslmode=verify-full',
  }), {
    connectionString: fixtureUrl,
    ssl: { rejectUnauthorized: true },
  });
});

test('parameter URL tidak bisa mengambil alih pengaturan koneksi', () => {
  for (const query of ['?ssl=false', '?sslmode=verify-full&sslmode=disable', '?host=other']) {
    assert.throws(() => loadDatabaseConnection('DATABASE_URL', {
      DATABASE_URL: fixtureUrl + query,
    }), /DATABASE_URL/u);
  }
});
