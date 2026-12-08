import { randomUUID } from 'node:crypto';
import type { Pool } from 'pg';

import { inTransaction } from '../../postgres/transaction.ts';
import { calculateLabel, type LabelInput } from './label-nutrition.ts';

type Calculation = NonNullable<ReturnType<typeof calculateLabel>>;
interface ScanRevision {
  scanId: string;
  revision: number;
  label: LabelInput;
  result: Calculation | null;
}

function scanResponse(row: ScanRevision) {
  return { ...row, kind: 'label', status: row.result ? 'confirmed' : 'draft' };
}

/** Membuat draf pemindaian label kemasan baru (revisi 1) milik akun aktif setelah validasi basis & angka. */
export async function createLabelScan(pool: Pool, accountId: string, label: LabelInput) {
  if (!calculateLabel(label)) return { status: 400 } as const;
  const scanId = randomUUID();
  const normalized = { ...label, productName: label.productName.trim() };
  return inTransaction(pool, async (client) => {
    await client.query(
      "INSERT INTO seporsee.scans (id, account_id, kind) VALUES ($1, $2, 'label')",
      [scanId, accountId],
    );
    await client.query(
      'INSERT INTO seporsee.scan_revisions (scan_id, revision, label) VALUES ($1, 1, $2)',
      [scanId, normalized],
    );
    return {
      status: 201,
      scan: scanResponse({ scanId, revision: 1, label: normalized, result: null }),
    } as const;
  });
}

/** Membaca revisi aktif atau revisi historis tertentu (`revision`) dari pemindaian label milik akun. */
export async function getLabelScan(
  pool: Pick<Pool, 'query'>,
  accountId: string,
  scanId: string,
  revision?: number,
) {
  const { rows } = await pool.query<ScanRevision>(
    `SELECT scan.id AS "scanId", revision.revision, revision.label, revision.result
     FROM seporsee.scans AS scan JOIN seporsee.scan_revisions AS revision
       ON scan.id = revision.scan_id
       AND revision.revision = COALESCE($3::integer, scan.current_revision)
     WHERE scan.account_id = $1 AND scan.id = $2 AND scan.kind = 'label'`,
    [accountId, scanId, revision ?? null],
  );
  const row = rows[0];
  return row ? scanResponse(row) : undefined;
}

/** Mengonfirmasi label dengan optimistic locking (`expectedRevision`) lalu menyimpan revisi baru yang tidak dapat diubah. */
export async function confirmLabelScan(
  pool: Pool,
  accountId: string,
  scanId: string,
  expectedRevision: number,
  label: LabelInput,
) {
  const result = calculateLabel(label);
  if (!result) return { status: 400 } as const;
  const normalized = { ...label, productName: label.productName.trim() };
  return inTransaction(pool, async (client) => {
    const update = await client.query<{ current_revision: number }>(
      `UPDATE seporsee.scans SET current_revision = current_revision + 1
       WHERE account_id = $1 AND id = $2 AND current_revision = $3 AND kind = 'label'
       RETURNING current_revision`,
      [accountId, scanId, expectedRevision],
    );
    const revision = update.rows[0]?.current_revision;
    if (revision === undefined) {
      const current = await getLabelScan(client, accountId, scanId);
      return current ? ({ status: 409 } as const) : ({ status: 404 } as const);
    }
    await client.query(
      'INSERT INTO seporsee.scan_revisions (scan_id, revision, label, result) VALUES ($1, $2, $3, $4)',
      [scanId, revision, normalized, result],
    );
    return {
      status: 201,
      scan: scanResponse({ scanId, revision, label: normalized, result }),
    } as const;
  });
}
