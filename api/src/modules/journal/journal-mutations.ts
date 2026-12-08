import { randomUUID } from 'node:crypto';
import type { Pool } from 'pg';

import { inTransaction } from '../../postgres/transaction.ts';
import {
  type EntryRow,
  entryFields,
  entryResponse,
  getJournalEntry,
  type MealType,
} from './journal-queries.ts';

export interface JournalEdit {
  readonly expectedVersion: number;
  readonly scanRevision?: number;
  readonly mealType?: MealType;
  readonly consumedAt?: string;
}

async function journalMutationResult(
  pool: Pool,
  accountId: string,
  entryId: string,
  row: EntryRow | undefined,
) {
  if (row) return { status: 200, entry: entryResponse(row) } as const;
  const current = await getJournalEntry(pool, accountId, entryId);
  return current ? ({ status: 409 } as const) : ({ status: 404 } as const);
}

export async function editJournalEntry(
  pool: Pool,
  accountId: string,
  entryId: string,
  input: JournalEdit,
) {
  const consumedAt = input.consumedAt === undefined ? null : new Date(input.consumedAt);
  if (consumedAt && !Number.isFinite(consumedAt.getTime())) return { status: 400 } as const;
  const { rows } = await pool.query<EntryRow>(
    `WITH changed AS (
       UPDATE seporsee.journal_entries AS entry SET
         entry_version = entry.entry_version + 1,
         change_seq = nextval('seporsee.journal_change_seq'), updated_at = clock_timestamp(),
         meal_type = COALESCE($4::text, entry.meal_type),
         consumed_at = CASE WHEN $5::timestamptz IS NULL THEN entry.consumed_at
           ELSE LEAST($5, statement_timestamp()) END,
         scan_revision = COALESCE($6::integer, entry.scan_revision)
       WHERE entry.account_id = $1 AND entry.id = $2 AND entry.entry_version = $3 AND entry.removed_at IS NULL
         AND ($6::integer IS NULL OR EXISTS (SELECT 1 FROM seporsee.scan_revisions AS candidate
           WHERE candidate.scan_id = entry.scan_id AND candidate.revision = $6 AND candidate.result IS NOT NULL))
       RETURNING entry.*
     )
     SELECT ${entryFields} FROM changed AS entry
     JOIN seporsee.scan_revisions AS revision ON revision.scan_id = entry.scan_id AND revision.revision = entry.scan_revision`,
    [
      accountId,
      entryId,
      input.expectedVersion,
      input.mealType ?? null,
      consumedAt,
      input.scanRevision ?? null,
    ],
  );
  return journalMutationResult(pool, accountId, entryId, rows[0]);
}

export async function changeJournalRemoval(
  pool: Pool,
  accountId: string,
  entryId: string,
  expectedVersion: number,
  remove: boolean,
) {
  const { rows } = await pool.query<EntryRow>(
    `WITH changed AS (
       UPDATE seporsee.journal_entries AS entry
       SET entry_version = entry.entry_version + 1, removed_at = CASE WHEN $4 THEN clock_timestamp() END,
         change_seq = nextval('seporsee.journal_change_seq'), updated_at = clock_timestamp()
       WHERE entry.account_id = $1 AND entry.id = $2 AND entry.entry_version = $3
         AND (($4 AND entry.removed_at IS NULL) OR (NOT $4
           AND entry.removed_at > clock_timestamp() - INTERVAL '5 minutes'))
       RETURNING entry.*
     )
     SELECT ${entryFields} FROM changed AS entry
     JOIN seporsee.scan_revisions AS revision ON revision.scan_id = entry.scan_id AND revision.revision = entry.scan_revision`,
    [accountId, entryId, expectedVersion, remove],
  );
  return journalMutationResult(pool, accountId, entryId, rows[0]);
}

export async function deleteJournalEntryPermanently(
  pool: Pool,
  accountId: string,
  entryId: string,
  expectedVersion: number,
) {
  return inTransaction(pool, async (client) => {
    // Foto server ikut ditandai terhapus sebelum entri hilang, agar penghapusan fisiknya tidak yatim.
    const media = await client.query<{ id: string }>(
      `UPDATE seporsee.media_objects AS media SET state = 'deleted'
       FROM seporsee.journal_entries AS entry
       WHERE media.journal_entry_id = entry.id AND entry.account_id = $1 AND entry.id = $2
         AND entry.entry_version = $3 AND media.deleted_at IS NULL RETURNING media.id`,
      [accountId, entryId, expectedVersion],
    );
    const removed = await client.query<{ save_id: string }>(
      `DELETE FROM seporsee.journal_entries
       WHERE account_id = $1 AND id = $2 AND entry_version = $3 RETURNING save_id`,
      [accountId, entryId, expectedVersion],
    );
    const saveId = removed.rows[0]?.save_id;
    if (!saveId) {
      const exists = await client.query(
        'SELECT 1 FROM seporsee.journal_entries WHERE account_id = $1 AND id = $2',
        [accountId, entryId],
      );
      return exists.rowCount === 1 ? ({ status: 409 } as const) : ({ status: 404 } as const);
    }
    const tombstone = await client.query<{ changeSeq: string; deletedAt: Date }>(
      `INSERT INTO seporsee.journal_tombstones (id, account_id, entry_id, save_id)
       VALUES ($1, $2, $3, $4) RETURNING change_seq::text AS "changeSeq", deleted_at AS "deletedAt"`,
      [randomUUID(), accountId, entryId, saveId],
    );
    const row = tombstone.rows[0];
    if (!row) throw new Error('Tombstone insert returned no row');
    return {
      status: 200,
      mediaIds: media.rows.map(({ id }) => id),
      deleted: {
        entryId,
        saveId,
        changeSeq: row.changeSeq,
        deletedAt: row.deletedAt.toISOString(),
      },
    } as const;
  });
}

/** Membaca perubahan entri dan penanda hapus setelah kursor `after`. */
export async function syncJournalChanges(
  pool: Pool,
  accountId: string,
  after: string,
  limit: number,
) {
  const [entries, tombstones] = await Promise.all([
    pool.query<EntryRow>(
      `SELECT ${entryFields} FROM seporsee.journal_entries AS entry
       JOIN seporsee.scan_revisions AS revision ON revision.scan_id = entry.scan_id AND revision.revision = entry.scan_revision
       WHERE entry.account_id = $1 AND entry.change_seq > $2::bigint
       ORDER BY entry.change_seq LIMIT $3`,
      [accountId, after, limit + 1],
    ),
    pool.query<{ entryId: string; saveId: string; changeSeq: string; deletedAt: Date }>(
      `SELECT entry_id AS "entryId", save_id AS "saveId", change_seq::text AS "changeSeq",
         deleted_at AS "deletedAt"
       FROM seporsee.journal_tombstones
       WHERE account_id = $1 AND change_seq > $2::bigint ORDER BY change_seq LIMIT $3`,
      [accountId, after, limit + 1],
    ),
  ]);
  const merged = [
    ...entries.rows.map((row) => ({ seq: BigInt(row.changeSeq), entry: row })),
    ...tombstones.rows.map((row) => ({ seq: BigInt(row.changeSeq), tombstone: row })),
  ].sort((left, right) => (left.seq < right.seq ? -1 : left.seq > right.seq ? 1 : 0));
  const page = merged.slice(0, limit);
  const pageEntries = page.flatMap((item) => ('entry' in item ? [entryResponse(item.entry)] : []));
  return {
    cursor: page.at(-1)?.seq.toString() ?? after,
    hasMore: merged.length > limit,
    entries: pageEntries,
    deletedEntries: page.flatMap((item) =>
      'tombstone' in item
        ? [
            {
              entryId: item.tombstone.entryId,
              saveId: item.tombstone.saveId,
              deletedAt: item.tombstone.deletedAt.toISOString(),
            },
          ]
        : [],
    ),
    deletedMediaEntryIds: pageEntries
      .filter((item) => item.mediaState === 'deleted')
      .map((item) => item.entryId),
  };
}
