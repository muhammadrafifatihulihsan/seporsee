import pg from 'pg';

import type { DatabaseConnection } from '../config/database.ts';

export function createDatabasePool(connection: DatabaseConnection): pg.Pool {
  const loopback = ['localhost', '127.0.0.1', '::1'].includes(connection.host);
  const pool = new pg.Pool({
    ...connection,
    connectionTimeoutMillis: loopback ? 1_000 : 5_000,
    statement_timeout: loopback ? 1_000 : 5_000,
    query_timeout: loopback ? 1_500 : 6_000,
    idleTimeoutMillis: loopback ? 10_000 : 30_000,
    keepAlive: !loopback,
    keepAliveInitialDelayMillis: 10_000,
  });
  // Cegah proses API berhenti saat koneksi idle diputus pooler remote (mis. ECONNRESET Supabase).
  pool.on('error', (error) => {
    console.warn(
      'PostgreSQL idle client error:',
      error instanceof Error ? error.message : 'unknown',
    );
  });
  return pool;
}

/** Database siap ketika akun aplikasi bisa mengakses skema hasil migrasi. */
export async function isDatabaseReady(pool: pg.Pool | undefined): Promise<boolean> {
  if (!pool) return false;
  const { rows } = await pool.query<{ ready: boolean | null }>(
    "SELECT pg_catalog.has_schema_privilege(pg_catalog.to_regnamespace('seporsee'), 'USAGE') AS ready",
  );
  return rows[0]?.ready === true;
}
