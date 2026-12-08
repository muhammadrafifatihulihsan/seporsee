import { existsSync, readFileSync } from 'node:fs';

import { loadApiConfig } from '../config/env.ts';
import { listPublishedKnowledgeDocuments } from '../modules/knowledge/knowledge.ts';
import { createDatabasePool, isDatabaseReady } from '../postgres/pool.ts';

function readEnvKeys(path: URL): string[] {
  if (!existsSync(path)) return [];
  return readFileSync(path, 'utf8')
    .split(/\r?\n/u)
    .filter((line) => /^[A-Z0-9_]+=/u.test(line))
    .map((line) => line.slice(0, line.indexOf('=')));
}

/** Memeriksa kesiapan konfigurasi dan layanan untuk lokal maupun produksi tanpa mencetak rahasia. */
async function main() {
  const config = loadApiConfig();
  const exampleKeys = readEnvKeys(new URL('../../../.env.example', import.meta.url));
  const envKeys = new Set(readEnvKeys(new URL('../../../.env', import.meta.url)));
  const missingInEnv = exampleKeys.filter((key) => !envKeys.has(key));

  const checks: Array<{ name: string; status: 'OK' | 'WARN' | 'FAIL'; detail: string }> = [
    {
      name: 'Runtime mode',
      status: 'OK',
      detail: `${config.mode} (${config.host}:${config.port})`,
    },
    {
      name: 'Env parity (.env vs .env.example)',
      status: missingInEnv.length === 0 ? 'OK' : 'WARN',
      detail:
        missingInEnv.length === 0
          ? 'Seluruh kunci cocok'
          : `Belum ada di .env: ${missingInEnv.join(', ')}`,
    },
    {
      name: 'Trust proxy & CORS',
      status: 'OK',
      detail: `trustProxy=${String(config.trustProxy)}, corsOrigins=${config.corsAllowedOrigins.length}`,
    },
    {
      name: 'Auth rate-limit & operator tokens',
      status: config.authRateLimitKey
        ? 'OK'
        : config.mode === 'production' || config.mode === 'staging'
          ? 'FAIL'
          : 'WARN',
      detail: `rateLimitKey=${config.authRateLimitKey ? 'set' : 'unset'}, operatorKey=${config.operatorApiKey ? 'set' : 'unset'}, docsToken=${config.docsToken ? 'set' : 'unset'}`,
    },
    {
      name: 'Email transport',
      status: config.registrationOtpKey ? 'OK' : 'WARN',
      detail:
        config.email.transport === 'resend'
          ? `resend (${config.email.from})`
          : `smtp (${config.email.smtpHost}:${config.email.smtpPort})`,
    },
    {
      name: 'Object storage (S3/R2)',
      status: config.s3 ? 'OK' : 'WARN',
      detail: config.s3 ? `${config.s3.endpoint.origin}/${config.s3.mediaBucket}` : 'Belum disetel',
    },
    {
      name: 'Google OIDC & DeepSeek',
      status: config.googleServerClientId && config.deepSeek ? 'OK' : 'WARN',
      detail: `google=${config.googleServerClientId ? 'configured' : 'unset'}, deepseek=${config.deepSeek ? config.deepSeek.chatModel : 'local-grounded'}`,
    },
  ];

  if (!config.database) {
    checks.push({ name: 'PostgreSQL', status: 'FAIL', detail: 'DATABASE_URL belum disetel' });
  } else {
    const pool = createDatabasePool(config.database);
    try {
      const ready = await isDatabaseReady(pool);
      checks.push({
        name: 'PostgreSQL readiness',
        status: ready ? 'OK' : 'FAIL',
        detail: ready
          ? `${config.database.host}:${config.database.port}/${config.database.database}`
          : 'Tidak dapat mengakses skema seporsee',
      });
      if (ready) {
        const docs = await listPublishedKnowledgeDocuments(pool);
        const catalog = await pool.query<{ count: number }>(
          "SELECT count(*)::int AS count FROM seporsee.food_catalog_items i JOIN seporsee.catalog_sources s ON s.id = i.source_id WHERE s.status = 'published'",
        );
        const legal = await pool.query<{ count: number }>(
          'SELECT count(DISTINCT kind)::int AS count FROM seporsee.legal_documents',
        );
        checks.push({
          name: 'Seed & RAG data',
          status:
            (legal.rows[0]?.count ?? 0) >= 2 && (catalog.rows[0]?.count ?? 0) > 0 && docs.length > 0
              ? 'OK'
              : 'WARN',
          detail: `legal=${legal.rows[0]?.count ?? 0}/2, catalogItems=${catalog.rows[0]?.count ?? 0}, publishedRagDocs=${docs.length}`,
        });
      }
    } finally {
      await pool.end();
    }
  }

  for (const item of checks) {
    console.info(`[${item.status}] ${item.name}: ${item.detail}`);
  }
  if (checks.some((item) => item.status === 'FAIL')) process.exitCode = 1;
}

main().catch((error) => {
  console.error('Doctor check failed:', error instanceof Error ? error.message : 'unknown error');
  process.exitCode = 1;
});
