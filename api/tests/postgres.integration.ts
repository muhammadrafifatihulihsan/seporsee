import assert from 'node:assert/strict';
import test from 'node:test';

import pg from 'pg';

import { createApiServer } from '../src/app.ts';
import { loadApiConfig } from '../src/config/env.ts';

test('runtime mengakses skema aplikasi yang telah dimigrasi dengan hak minimum', async (t) => {
  assert.ok(process.env.TEST_DATABASE_URL, 'Set TEST_DATABASE_URL to an isolated migrated database');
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
  assert.deepEqual(rows, [{
    can_create: false,
    can_access_history: false,
    is_superuser: false,
  }]);
});
