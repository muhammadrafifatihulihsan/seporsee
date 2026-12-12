import type { Pool } from 'pg';

import type { ObjectStorage } from '../../plugins/s3-storage.ts';
import { inTransaction } from '../../postgres/transaction.ts';

const CLEANUP_BATCH = 100;
const CLEANUP_LEASE_SECONDS = 30;

export async function readMediaContent(
  pool: Pool,
  storage: ObjectStorage,
  accountId: string,
  mediaId: string,
  purpose?: 'scan_draft',
) {
  const { rows } = await pool.query<{ object_key: string; content_type: string; live: boolean }>(
    `SELECT object_key, content_type,
       (state = 'active' AND deleted_at IS NULL AND expires_at > clock_timestamp()) AS live
     FROM seporsee.media_objects WHERE id = $1 AND account_id = $2
       AND ($3::text IS NULL OR purpose::text = $3)`,
    [mediaId, accountId, purpose ?? null],
  );
  const row = rows[0];
  if (!row) return { status: 404 } as const;
  if (!row.live) return { status: 410 } as const;
  const object = await storage.get(row.object_key);
  if (!object) return { status: 410 } as const;
  return { status: 200, body: object.body, contentType: row.content_type } as const;
}

/** Menghapus objek fisik untuk baris yang sudah ditandai dihapus. Kegagalan diulang oleh pembersihan. */
export async function purgeMediaObjects(
  pool: Pool,
  storage: ObjectStorage,
  mediaIds: readonly string[],
) {
  let deleted = 0;
  for (const id of mediaIds) {
    try {
      const { rows } = await pool.query<{ object_key: string }>(
        'SELECT object_key FROM seporsee.media_objects WHERE id = $1 AND deleted_at IS NULL',
        [id],
      );
      const key = rows[0]?.object_key;
      if (!key) continue;
      await storage.delete(key);
      await pool.query(
        `UPDATE seporsee.media_objects SET deleted_at = clock_timestamp(), cleanup_claimed_until = NULL
         WHERE id = $1`,
        [id],
      );
      deleted += 1;
    } catch {
      // Baris tetap belum bertanda deleted_at sehingga pekerjaan pembersihan mencobanya lagi.
    }
  }
  return deleted;
}

/** Mencabut foto server entri milik akun. Data gizi entri tetap tersimpan. */
export async function deleteJournalMedia(
  pool: Pool,
  storage: ObjectStorage | undefined,
  accountId: string,
  entryId: string,
) {
  const mediaIds = await inTransaction(pool, async (client) => {
    const changed = await client.query(
      `UPDATE seporsee.journal_entries SET media_deleted_at = clock_timestamp(),
         change_seq = nextval('seporsee.journal_change_seq'), updated_at = clock_timestamp()
       WHERE account_id = $1 AND id = $2 AND media_deleted_at IS NULL`,
      [accountId, entryId],
    );
    if (changed.rowCount !== 1) {
      const exists = await client.query(
        'SELECT 1 FROM seporsee.journal_entries WHERE account_id = $1 AND id = $2',
        [accountId, entryId],
      );
      return exists.rowCount === 1 ? [] : undefined;
    }
    const marked = await client.query<{ id: string }>(
      `UPDATE seporsee.media_objects SET state = 'deleted'
       WHERE account_id = $1 AND journal_entry_id = $2 AND deleted_at IS NULL RETURNING id`,
      [accountId, entryId],
    );
    return marked.rows.map(({ id }) => id);
  });
  if (!mediaIds) return { status: 404 } as const;
  if (storage) await purgeMediaObjects(pool, storage, mediaIds);
  return { status: 200 } as const;
}

export async function completePendingAccountDeletions(
  pool: Pool,
  storage: ObjectStorage,
  now: Date = new Date(),
) {
  const { rows } = await pool.query<{ id: string; pending_media_keys: string[] }>(
    `WITH due AS (
       SELECT id FROM seporsee.account_deletions
       WHERE status = 'pending' AND (cleanup_claimed_until IS NULL OR cleanup_claimed_until <= $1)
       ORDER BY requested_at, id LIMIT 20 FOR UPDATE SKIP LOCKED
     )
     UPDATE seporsee.account_deletions AS deletion
     SET cleanup_claimed_until = $1::timestamptz + make_interval(secs => $2)
     FROM due WHERE deletion.id = due.id RETURNING deletion.id, deletion.pending_media_keys`,
    [now, CLEANUP_LEASE_SECONDS],
  );
  let completed = 0;
  for (const { id, pending_media_keys: keys } of rows) {
    try {
      for (const key of keys) await storage.delete(key);
      await pool.query(
        `UPDATE seporsee.account_deletions
         SET status = 'completed', pending_media_keys = '{}', completed_at = $2,
           cleanup_claimed_until = NULL
         WHERE id = $1`,
        [id, now],
      );
      completed += 1;
    } catch {
      // Sewa 30 detik berakhir sendiri lalu penghapusan dicoba ulang.
    }
  }
  return { claimed: rows.length, completed };
}

/** Satu kelompok pembersihan foto kedaluwarsa/terhapus dan kunci objek akun yang dihapus. */
export async function cleanupMediaBatch(
  pool: Pool,
  storage: ObjectStorage,
  now: Date = new Date(),
) {
  const { rows } = await pool.query<{ id: string; object_key: string }>(
    `WITH due AS (
       SELECT id FROM seporsee.media_objects
       WHERE deleted_at IS NULL AND (expires_at <= $1 OR state = 'deleted')
         AND (cleanup_claimed_until IS NULL OR cleanup_claimed_until <= $1)
       ORDER BY expires_at, id LIMIT $2 FOR UPDATE SKIP LOCKED
     )
     UPDATE seporsee.media_objects AS media
     SET cleanup_claimed_until = $1::timestamptz + make_interval(secs => $3)
     FROM due WHERE media.id = due.id RETURNING media.id, media.object_key`,
    [now, CLEANUP_BATCH, CLEANUP_LEASE_SECONDS],
  );
  let deleted = 0;
  for (const { id, object_key: key } of rows) {
    try {
      await storage.delete(key);
      await pool.query(
        `UPDATE seporsee.media_objects
         SET deleted_at = $2, cleanup_claimed_until = NULL,
           state = CASE WHEN state = 'active' THEN 'expired' ELSE state END
         WHERE id = $1`,
        [id, now],
      );
      deleted += 1;
    } catch {
      // Sewa berakhir sendiri sehingga kelompok berikutnya mengulang objek ini.
    }
  }
  const accounts = await completePendingAccountDeletions(pool, storage, now);
  return {
    mediaClaimed: rows.length,
    mediaDeleted: deleted,
    deletionsClaimed: accounts.claimed,
    deletionsCompleted: accounts.completed,
  };
}
