import { createHash, randomUUID, timingSafeEqual } from 'node:crypto';
import type { Pool } from 'pg';

import type { Nutrients } from '../scans/label-nutrition.ts';

export const mealTypes = ['breakfast', 'lunch', 'dinner', 'snack'] as const;
type MealType = (typeof mealTypes)[number];

export interface JournalSave {
  readonly saveId: string;
  readonly scanId: string;
  readonly scanRevision: number;
  readonly mealType: MealType;
  readonly consumedAt: string;
  readonly savedAt: string;
}

interface EntryRow {
  readonly entryId: string;
  readonly saveId: string;
  readonly scanId: string;
  readonly scanRevision: number;
  readonly mealType: MealType;
  readonly consumedAt: Date;
  readonly savedAt: Date;
  readonly photoExpiresAt: Date;
  readonly productName: string;
  readonly consumedServings: string;
  readonly consumed: Nutrients;
}

const entryFields = `entry.id AS "entryId", entry.save_id AS "saveId", entry.scan_id AS "scanId",
  entry.scan_revision AS "scanRevision", entry.meal_type AS "mealType", entry.consumed_at AS "consumedAt",
  entry.saved_at AS "savedAt", entry.photo_expires_at AS "photoExpiresAt",
  revision.label->>'productName' AS "productName", revision.label->>'consumedServings' AS "consumedServings",
  revision.result->'consumed' AS consumed`;

function entryResponse(row: EntryRow) {
  return {
    ...row,
    consumedAt: row.consumedAt.toISOString(),
    savedAt: row.savedAt.toISOString(),
    photoExpiresAt: row.photoExpiresAt.toISOString(),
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
  if (!existing) return { status: 404 } as const;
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
     WHERE entry.account_id = $1 AND (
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
