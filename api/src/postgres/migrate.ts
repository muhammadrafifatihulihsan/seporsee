/**
 * CLI migrasi SQL (`pnpm api:migrate`) menggunakan role migrator terpisah (`MIGRATION_DATABASE_URL`).
 * Menjalankan seluruh migrasi tertunda dalam satu transaksi dengan `lock_timeout` 5 detik.
 */
import { fileURLToPath } from 'node:url';

import { runner } from 'node-pg-migrate';

import { loadDatabaseConnection } from '../config/database.ts';

try {
  const connection = loadDatabaseConnection('MIGRATION_DATABASE_URL', process.env);
  if (!connection) {
    throw new Error('Set MIGRATION_DATABASE_URL to run PostgreSQL migrations');
  }
  const applied = await runner({
    databaseUrl: { ...connection, connectionTimeoutMillis: 5_000, lock_timeout: 5_000 },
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
} catch (error) {
  const code = error instanceof Error && 'code' in error ? error.code : undefined;
  const detail = typeof code === 'string' && /^[A-Z0-9_]{1,32}$/u.test(code) ? ` (${code})` : '';
  console.error(
    `PostgreSQL migration failed${detail}. Check MIGRATION_DATABASE_URL and database permissions.`,
  );
  process.exitCode = 1;
}
