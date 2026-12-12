/**
 * Operasi baca dan simpan idempoten (`saveId` + `request_digest`) untuk entri jurnal makanan.
 * Mengunci tenggat retensi foto 10 hari (`240 jam`) sejak waktu simpan asli, termasuk untuk entri offline.
 */
import { createHash, randomUUID, timingSafeEqual } from 'node:crypto';
import type { Pool } from 'pg';

import type { Nutrients } from '../scans/label-nutrition.ts';

export const mealTypes = ['breakfast', 'lunch', 'dinner', 'snack'] as const;
export type MealType = (typeof mealTypes)[number];

export interface JournalSave {
  readonly saveId: string;
  readonly scanId: string;
  readonly scanRevision: number;
  readonly mealType: MealType;
  readonly consumedAt: string;
  readonly savedAt: string;
}

export interface EntryRow {
  readonly entryId: string;
  readonly changeSeq: string;
  readonly saveId: string;
  readonly scanId: string;
  readonly scanRevision: number;
  readonly entryVersion: number;
  readonly mealType: MealType;
  readonly consumedAt: Date;
  readonly savedAt: Date;
  readonly photoExpiresAt: Date;
  readonly removedAt: Date | null;
  readonly restoreUntil: Date | null;
  readonly mediaId: string | null;
  readonly mediaState: 'none' | 'active' | 'expired' | 'deleted';
  readonly scanKind: 'label' | 'meal';
  readonly productCategory: string | null;
  readonly productDescription: string | null;
  readonly productName: string;
  readonly consumedServings: string;
  readonly sourceAttribution: string;
  readonly consumed: Nutrients;
}

export const entryFields = `entry.id AS "entryId", entry.change_seq::text AS "changeSeq",
  entry.save_id AS "saveId", entry.scan_id AS "scanId",
  entry.scan_revision AS "scanRevision", entry.meal_type AS "mealType", entry.consumed_at AS "consumedAt",
  entry.saved_at AS "savedAt", entry.photo_expires_at AS "photoExpiresAt",
  entry.entry_version AS "entryVersion", entry.removed_at AS "removedAt",
  entry.removed_at + INTERVAL '5 minutes' AS "restoreUntil",
  entry.media_id AS "mediaId",
  CASE WHEN entry.media_deleted_at IS NOT NULL THEN 'deleted'
    WHEN entry.media_id IS NULL THEN 'none'
    WHEN entry.photo_expires_at <= clock_timestamp() THEN 'expired'
    ELSE 'active' END AS "mediaState",
  CASE WHEN revision.label IS NOT NULL THEN 'label' ELSE 'meal' END AS "scanKind",
  revision.label->>'category' AS "productCategory",
  revision.label->>'description' AS "productDescription",
  COALESCE(revision.label->>'productName', revision.meal->>'title', '') AS "productName",
  COALESCE(revision.label->>'consumedServings', revision.meal->>'portionSummary', '') AS "consumedServings",
  COALESCE(revision.result->>'source', '') AS "sourceAttribution",
  revision.result->'consumed' AS consumed`;

export function entryResponse(row: EntryRow) {
  return {
    ...row,
    consumedAt: row.consumedAt.toISOString(),
    savedAt: row.savedAt.toISOString(),
    photoExpiresAt: row.photoExpiresAt.toISOString(),
    removedAt: row.removedAt?.toISOString() ?? null,
    restoreUntil: row.restoreUntil?.toISOString() ?? null,
  };
}

export async function saveJournalEntry(pool: Pool, accountId: string, input: JournalSave) {
  const consumedAt = new Date(input.consumedAt);
  const savedAt = new Date(input.savedAt);
  if (!Number.isFinite(consumedAt.getTime()) || !Number.isFinite(savedAt.getTime()))
    return { status: 400 } as const;
  const fingerprint = createHash('sha256')
    .update(
      JSON.stringify([
        input.scanId.toLowerCase(),
        input.scanRevision,
        input.mealType,
        consumedAt.toISOString(),
        savedAt.toISOString(),
      ]),
    )
    .digest();

  const inserted = await pool.query<EntryRow>(
    `WITH added AS (
       INSERT INTO seporsee.journal_entries
         (id, account_id, save_id, request_digest, scan_id, scan_revision, meal_type,
           consumed_at, saved_at, photo_expires_at)
       SELECT $1, $2, $3, $4, scan.id, revision.revision, $7,
         LEAST($8::timestamptz, statement_timestamp()),
         LEAST($9::timestamptz, statement_timestamp()),
         LEAST($9::timestamptz, statement_timestamp()) + INTERVAL '240 hours'
       FROM seporsee.scans AS scan
       JOIN seporsee.scan_revisions AS revision ON revision.scan_id = scan.id AND revision.revision = $6
       WHERE scan.id = $5 AND scan.account_id = $2 AND revision.result IS NOT NULL
         AND NOT EXISTS (SELECT 1 FROM seporsee.journal_tombstones AS gone
           WHERE gone.account_id = $2 AND gone.save_id = $3)
       ON CONFLICT (account_id, save_id) DO NOTHING RETURNING *
     )
     SELECT ${entryFields} FROM added AS entry
     JOIN seporsee.scan_revisions AS revision ON revision.scan_id = entry.scan_id AND revision.revision = entry.scan_revision`,
    [
      randomUUID(),
      accountId,
      input.saveId,
      fingerprint,
      input.scanId,
      input.scanRevision,
      input.mealType,
      consumedAt,
      savedAt,
    ],
  );
  if (inserted.rows[0]) return { status: 201, entry: entryResponse(inserted.rows[0]) } as const;

  const { rows } = await pool.query<EntryRow & { request_digest: Buffer }>(
    `SELECT ${entryFields}, entry.request_digest FROM seporsee.journal_entries AS entry
     JOIN seporsee.scan_revisions AS revision ON revision.scan_id = entry.scan_id AND revision.revision = entry.scan_revision
     WHERE entry.account_id = $1 AND entry.save_id = $2`,
    [accountId, input.saveId],
  );
  const existing = rows[0];
  if (!existing) {
    // Simpan ulang dari klien lama tidak boleh menghidupkan entri yang sudah dihapus permanen.
    const gone = await pool.query(
      'SELECT 1 FROM seporsee.journal_tombstones WHERE account_id = $1 AND save_id = $2',
      [accountId, input.saveId],
    );
    return gone.rowCount === 1 ? ({ status: 409 } as const) : ({ status: 404 } as const);
  }
  const { request_digest: stored, ...entry } = existing;
  if (!timingSafeEqual(fingerprint, stored)) return { status: 409 } as const;
  return { status: 200, entry: entryResponse(entry) } as const;
}

export async function getJournalEntry(pool: Pool, accountId: string, entryId: string) {
  const { rows } = await pool.query<EntryRow>(
    `SELECT ${entryFields} FROM seporsee.journal_entries AS entry
     JOIN seporsee.scan_revisions AS revision ON revision.scan_id = entry.scan_id AND revision.revision = entry.scan_revision
     WHERE entry.account_id = $1 AND entry.id = $2`,
    [accountId, entryId],
  );
  return rows[0] ? entryResponse(rows[0]) : undefined;
}

export async function listJournalEntries(
  db: Pick<Pool, 'query'>,
  accountId: string,
  limit: number,
  before?: string,
) {
  const { rows } = await db.query<EntryRow>(
    `SELECT ${entryFields} FROM seporsee.journal_entries AS entry
     JOIN seporsee.scan_revisions AS revision ON revision.scan_id = entry.scan_id AND revision.revision = entry.scan_revision
     WHERE entry.account_id = $1 AND entry.removed_at IS NULL AND (
       $2::uuid IS NULL OR (entry.consumed_at, entry.id) < (
         SELECT anchor.consumed_at, anchor.id FROM seporsee.journal_entries AS anchor
         WHERE anchor.account_id = $1 AND anchor.id = $2
       )
     )
     ORDER BY entry.consumed_at DESC, entry.id DESC LIMIT $3`,
    [accountId, before ?? null, limit + 1],
  );
  const entries = rows.slice(0, limit).map(entryResponse);
  return { entries, nextCursor: rows.length > limit ? (entries.at(-1)?.entryId ?? null) : null };
}
