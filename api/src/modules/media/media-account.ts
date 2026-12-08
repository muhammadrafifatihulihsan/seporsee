import type { Pool } from 'pg';

import type { ObjectStorage } from '../../plugins/s3-storage.ts';
import { inTransaction } from '../../postgres/transaction.ts';
import { purgeMediaObjects } from './media-cleanup.ts';

export interface AccountMediaItem {
  readonly mediaId: string;
  readonly purpose: string;
  readonly journalEntryId: string | null;
  readonly scanId: string | null;
  readonly contentType: string;
  readonly byteSize: number;
  readonly width: number;
  readonly height: number;
  readonly state: string;
  readonly expiresAt: string;
  readonly createdAt: string;
}

interface AccountMediaRow {
  mediaId: string;
  purpose: string;
  journalEntryId: string | null;
  scanId: string | null;
  contentType: string;
  byteSize: number;
  width: number;
  height: number;
  state: string;
  expiresAt: Date;
  createdAt: Date;
}

/** Mengembalikan daftar foto privat yang masih tersimpan untuk akun aktif. */
export async function listAccountMedia(pool: Pool, accountId: string, limit: number) {
  const { rows } = await pool.query<AccountMediaRow>(
    `SELECT id AS "mediaId", purpose, journal_entry_id AS "journalEntryId",
       scan_id AS "scanId", content_type AS "contentType", byte_size AS "byteSize",
       width, height, state, expires_at AS "expiresAt", created_at AS "createdAt"
     FROM seporsee.media_objects
     WHERE account_id = $1 AND state = 'active' AND deleted_at IS NULL
       AND expires_at > clock_timestamp()
     ORDER BY created_at DESC, id DESC LIMIT $2`,
    [accountId, limit],
  );
  return {
    items: rows.map(
      (row): AccountMediaItem => ({
        ...row,
        expiresAt: row.expiresAt.toISOString(),
        createdAt: row.createdAt.toISOString(),
      }),
    ),
  };
}

/** Menghapus semua foto server milik akun secara massal tanpa menghapus data gizi jurnal. */
export async function deleteAllAccountMedia(
  pool: Pool,
  storage: ObjectStorage | undefined,
  accountId: string,
) {
  const { mediaIds, affectedEntries } = await inTransaction(pool, async (client) => {
    const marked = await client.query<{ id: string }>(
      `UPDATE seporsee.media_objects SET state = 'deleted'
       WHERE account_id = $1 AND deleted_at IS NULL AND state <> 'deleted'
       RETURNING id`,
      [accountId],
    );
    const updatedEntries = await client.query(
      `UPDATE seporsee.journal_entries
       SET media_deleted_at = clock_timestamp(),
         change_seq = nextval('seporsee.journal_change_seq'),
         updated_at = clock_timestamp()
       WHERE account_id = $1 AND media_id IS NOT NULL AND media_deleted_at IS NULL`,
      [accountId],
    );
    return {
      mediaIds: marked.rows.map(({ id }) => id),
      affectedEntries: updatedEntries.rowCount ?? 0,
    };
  });
  if (storage && mediaIds.length > 0) await purgeMediaObjects(pool, storage, mediaIds);
  return { deletedCount: mediaIds.length, affectedEntries };
}
