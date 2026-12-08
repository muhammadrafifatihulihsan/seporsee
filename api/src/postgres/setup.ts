import { existsSync, readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { runner } from 'node-pg-migrate';
import pg from 'pg';

import { loadDatabaseConnection } from '../config/database.ts';

function quoteIdentifier(identifier: string): string {
  if (!/^[a-zA-Z_][a-zA-Z0-9_]{0,62}$/u.test(identifier)) {
    throw new Error('RUNTIME_DB_ROLE must be a valid PostgreSQL role identifier');
  }
  return `"${identifier}"`;
}

/**
 * Menjalankan seluruh migrasi SQL lalu menerapkan `api/src/postgres/grants.sql` ke role runtime.
 * Satu perintah yang sama berlaku untuk lokal, mesin rekan tim, CI, staging, dan produksi.
 */
async function main() {
  const migrationConn = loadDatabaseConnection('MIGRATION_DATABASE_URL', process.env);
  if (!migrationConn) {
    throw new Error('Set MIGRATION_DATABASE_URL to run database setup');
  }
  const runtimeConn = loadDatabaseConnection('DATABASE_URL', process.env);
  const runtimeRole = process.env.RUNTIME_DB_ROLE?.trim() || runtimeConn?.user;

  const applied = await runner({
    databaseUrl: { ...migrationConn, connectionTimeoutMillis: 5_000, lock_timeout: 5_000 },
    dir: fileURLToPath(new URL('../../migrations/', import.meta.url)),
    migrationsSchema: 'seporsee_migrations',
    migrationsTable: 'history',
    createMigrationsSchema: true,
    direction: 'up',
    singleTransaction: true,
    checkOrder: true,
    logger: { info: () => {}, warn: () => {}, error: () => {} },
  });
  console.info(`Applied PostgreSQL migrations: ${applied.length}`);

  if (!runtimeRole) {
    console.info('Skipped runtime grants because DATABASE_URL and RUNTIME_DB_ROLE are unset');
    return;
  }
  const grantsUrl = existsSync(new URL('./grants.sql', import.meta.url))
    ? new URL('./grants.sql', import.meta.url)
    : new URL('../../src/postgres/grants.sql', import.meta.url);
  const grantsSql = readFileSync(grantsUrl, 'utf8').replaceAll(
    '{{RUNTIME_ROLE}}',
    quoteIdentifier(runtimeRole),
  );
  const client = new pg.Client({ ...migrationConn, connectionTimeoutMillis: 5_000 });
  await client.connect();
  try {
    await client.query(grantsSql);
    console.info(`Applied runtime grants to role: ${runtimeRole}`);
  } finally {
    await client.end();
  }
}

main().catch((error) => {
  const message = error instanceof Error ? error.message : 'Database setup failed';
  console.error(`PostgreSQL setup failed: ${message}`);
  process.exitCode = 1;
});
