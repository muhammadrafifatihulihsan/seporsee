import pg from 'pg';

import type { DatabaseConnection } from '../config/database.ts';

export function createDatabasePool(connection: DatabaseConnection): pg.Pool {
  return new pg.Pool({
    ...connection,
    connectionTimeoutMillis: 1_000,
    statement_timeout: 1_000,
    query_timeout: 1_500,
  });
}

/** A reachable database is ready once the runtime role can use the migrated schema. */
export async function isDatabaseReady(pool: pg.Pool | undefined): Promise<boolean> {
  if (!pool) return false;
  const { rows } = await pool.query<{ ready: boolean | null }>(
    "SELECT pg_catalog.has_schema_privilege(pg_catalog.to_regnamespace('seporsee'), 'USAGE') AS ready",
  );
  return rows[0]?.ready === true;
}
