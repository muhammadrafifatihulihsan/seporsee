import { readFileSync } from 'node:fs';

import pg from 'pg';

import { loadDatabaseConnection } from '../config/database.ts';
import { loadRuntimeMode } from '../config/runtime-mode.ts';
import { DEMO_ACCOUNTS, seedDemoAccount } from './seed-demo.ts';

const FIXTURES = [
  '../../tests/fixtures/legal-documents.sql',
  '../../tests/fixtures/food-catalog.sql',
  '../../tests/fixtures/knowledge-documents.sql',
] as const;

/**
 * Mengisi data awal legal, katalog pangan terkurasi, dokumen RAG sampel, dan akun demo (non-produksi).
 * Aman dijalankan berulang kali (ON CONFLICT DO NOTHING) pada lokal, CI, maupun staging awal.
 */
async function main() {
  const mode = loadRuntimeMode(process.env);
  const connection = loadDatabaseConnection('MIGRATION_DATABASE_URL', process.env);
  if (!connection) {
    throw new Error('Set MIGRATION_DATABASE_URL to seed initial data');
  }
  const client = new pg.Client({ ...connection, connectionTimeoutMillis: 5_000 });
  await client.connect();
  try {
    if (mode === 'production') {
      console.info('Skipped synthetic SQL fixtures and demo accounts because NODE_ENV=production');
      return;
    }
    for (const relative of FIXTURES) {
      await client.query(readFileSync(new URL(relative, import.meta.url), 'utf8'));
    }
    console.info(`Seeded ${FIXTURES.length} baseline SQL fixtures successfully`);
    const demoSeeded = await seedDemoAccount(client, mode);
    if (demoSeeded) {
      const emails = DEMO_ACCOUNTS.map((account) => account.email).join(', ');
      console.info(`Seeded ${DEMO_ACCOUNTS.length} demo accounts ready for login: ${emails}`);
    }
  } finally {
    await client.end();
  }
}

main().catch((error) => {
  const message = error instanceof Error ? error.message : 'Database seed failed';
  console.error(`PostgreSQL seed failed: ${message}`);
  process.exitCode = 1;
});
