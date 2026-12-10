/**
 * CLI operator untuk mengekstrak PDF pengetahuan gizi ke status `in_review`, menerbitkan (`--publish`),
 * atau mencabut (`--revoke`) versi dokumen RAG pada PostgreSQL.
 */
import { readFileSync } from 'node:fs';
import { parseArgs } from 'node:util';

import { loadDatabaseConnection } from '../config/database.ts';
import {
  intakePdfDocument,
  publishKnowledgeVersion,
  revokeKnowledgeVersion,
} from '../modules/knowledge/knowledge.ts';
import { createDatabasePool } from '../postgres/pool.ts';

try {
  const { values } = parseArgs({
    options: {
      file: { type: 'string' },
      slug: { type: 'string' },
      title: { type: 'string' },
      publisher: { type: 'string' },
      version: { type: 'string' },
      reference: { type: 'string' },
      publish: { type: 'string' },
      revoke: { type: 'string' },
      notes: { type: 'string' },
      'allow-partial-pages': { type: 'boolean', default: false },
    },
  });
  const connection = loadDatabaseConnection('DATABASE_URL', process.env);
  if (!connection) throw new Error('Set DATABASE_URL to run knowledge intake');
  const pool = createDatabasePool(connection);
  try {
    if (values.publish) {
      const outcome = await publishKnowledgeVersion(
        pool,
        values.publish,
        values.notes ?? 'Disetujui operator',
        { allowPartialPages: Boolean(values['allow-partial-pages']) },
      );
      console.info('Knowledge publish outcome', outcome);
      if (!outcome.ok) process.exitCode = 1;
    } else if (values.revoke) {
      const revoked = await revokeKnowledgeVersion(
        pool,
        values.revoke,
        values.notes ?? 'Dicabut operator',
      );
      console.info('Knowledge revoke outcome', { revoked });
      if (!revoked) process.exitCode = 1;
    } else {
      if (!values.file || !values.slug || !values.title || !values.publisher || !values.version) {
        throw new Error('Required flags: --file --slug --title --publisher --version');
      }
      const pdfBuffer = readFileSync(values.file);
      const result = await intakePdfDocument(pool, {
        slug: values.slug,
        title: values.title,
        publisher: values.publisher,
        versionLabel: values.version,
        referenceUrl: values.reference,
        pdfBuffer,
      });
      console.info('Knowledge PDF staged in review', result);
    }
  } finally {
    await pool.end();
  }
} catch {
  console.error('Knowledge intake failed. Check arguments, PDF integrity, database, and grants.');
  process.exitCode = 1;
}
