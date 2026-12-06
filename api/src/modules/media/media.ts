import { randomUUID } from 'node:crypto';
import type { Pool } from 'pg';

import type { ObjectStorage } from '../../plugins/s3-storage.ts';
import { inTransaction } from '../../postgres/transaction.ts';
import type { SanitizedImage } from './image-validator.ts';

/** Draf foto pemindaian cukup disimpan sebentar selama alur analisis berjalan. */
const DRAFT_TTL_HOURS = 2;
const CLEANUP_BATCH = 100;
const CLEANUP_LEASE_SECONDS = 30;

export type MediaPurpose = 'scan_draft' | 'journal_photo';

export interface MediaView {
  readonly mediaId: string;
  readonly purpose: string;
  readonly contentType: string;
  readonly byteSize: number;
  readonly width: number;
  readonly height: number;
  readonly state: string;
  readonly expiresAt: string;
}

interface MediaRow {
  mediaId: string;
  purpose: string;
  contentType: string;
  byteSize: number;
  width: number;
  height: number;
  state: string;
  expiresAt: Date;
  sha256?: Buffer;
}

const mediaFields = `media.id AS "mediaId", media.purpose, media.content_type AS "contentType",
  media.byte_size AS "byteSize", media.width, media.height, media.state,
  media.expires_at AS "expiresAt"`;

function view(row: MediaRow): MediaView {
  return {
    mediaId: row.mediaId,
    purpose: row.purpose,
    contentType: row.contentType,
    byteSize: row.byteSize,
    width: row.width,
    height: row.height,
    state: row.state,
    expiresAt: row.expiresAt.toISOString(),
  };
}

export interface UploadInput {
  readonly purpose: MediaPurpose;
  readonly scanId?: string | undefined;
  readonly entryId?: string | undefined;
  readonly image: SanitizedImage;
}

type UploadResult = { status: 200 | 201; media: MediaView } | { status: 400 | 404 | 409 | 410 };

async function activeEntryMedia(pool: Pool, accountId: string, entryId: string) {
  const { rows } = await pool.query<MediaRow>(
    `SELECT ${mediaFields}, media.sha256 FROM seporsee.media_objects AS media
     WHERE media.account_id = $1 AND media.journal_entry_id = $2
       AND media.state = 'active' AND media.deleted_at IS NULL`,
    [accountId, entryId],
  );
  return rows[0];
}

async function discardObject(storage: ObjectStorage, key: string) {
  try {
    await storage.delete(key);
  } catch {
    // Objek yatim yang gagal dihapus tidak punya baris database, jadi tidak ada yang bisa mengaksesnya.
  }
}

export async function uploadMedia(
  pool: Pool,
  storage: ObjectStorage,
  accountId: string,
  input: UploadInput,
): Promise<UploadResult> {
  const { image } = input;
  const mediaId = randomUUID();

  if (input.purpose === 'scan_draft') {
    if (input.entryId) return { status: 400 };
    if (input.scanId) {
      const owned = await pool.query(
        'SELECT 1 FROM seporsee.scans WHERE id = $1 AND account_id = $2',
        [input.scanId, accountId],
      );
      if (owned.rowCount !== 1) return { status: 404 };
    }
    const key = `drafts/${accountId}/${input.scanId ?? 'unattached'}/${mediaId}/analysis.${image.extension}`;
    await storage.put(key, image.buffer, image.contentType);
    try {
      const { rows } = await pool.query<MediaRow>(
        `INSERT INTO seporsee.media_objects AS media
           (id, account_id, purpose, scan_id, object_key, content_type, byte_size, width, height,
            sha256, state, expires_at)
         VALUES ($1, $2, 'scan_draft', $3, $4, $5, $6, $7, $8, $9, 'active',
           clock_timestamp() + make_interval(hours => $10))
         RETURNING ${mediaFields}`,
        [
          mediaId,
          accountId,
          input.scanId ?? null,
          key,
          image.contentType,
          image.buffer.length,
          image.width,
          image.height,
          image.sha256,
          DRAFT_TTL_HOURS,
        ],
      );
      const row = rows[0];
      if (!row) throw new Error('Media insert returned no row');
      return { status: 201, media: view(row) };
    } catch (error) {
      await discardObject(storage, key);
      throw error;
    }
  }

  if (!input.entryId || input.scanId) return { status: 400 };
  const entryId = input.entryId;
  const entry = await pool.query<{ open: boolean; deleted: boolean }>(
    `SELECT photo_expires_at > clock_timestamp() AS open, media_deleted_at IS NOT NULL AS deleted
     FROM seporsee.journal_entries WHERE account_id = $1 AND id = $2`,
    [accountId, entryId],
  );
  const state = entry.rows[0];
  if (!state) return { status: 404 };
  // Tenggat asli dicek sebelum menerima byte, jadi sinkronisasi offline yang terlambat tidak mengunggah.
  if (!state.open || state.deleted) return { status: 410 };

  const existing = await activeEntryMedia(pool, accountId, entryId);
  if (existing) {
    return existing.sha256?.equals(image.sha256)
      ? { status: 200, media: view(existing) }
      : { status: 409 };
  }

  const key = `journal/${accountId}/${entryId}/${mediaId}/image.${image.extension}`;
  await storage.put(key, image.buffer, image.contentType);
  try {
    const stored = await inTransaction(pool, async (client) => {
      const { rows } = await client.query<MediaRow>(
        `INSERT INTO seporsee.media_objects AS media
           (id, account_id, purpose, journal_entry_id, object_key, content_type, byte_size, width,
            height, sha256, state, expires_at)
         SELECT $1, $2, 'journal_photo', entry.id, $4, $5, $6, $7, $8, $9, 'active',
           entry.photo_expires_at
         FROM seporsee.journal_entries AS entry
         WHERE entry.account_id = $2 AND entry.id = $3 AND entry.media_id IS NULL
           AND entry.media_deleted_at IS NULL AND entry.photo_expires_at > clock_timestamp()
         RETURNING ${mediaFields}`,
        [
          mediaId,
          accountId,
          entryId,
          key,
          image.contentType,
          image.buffer.length,
          image.width,
          image.height,
          image.sha256,
        ],
      );
      const row = rows[0];
      if (!row) return undefined;
      await client.query(
        `UPDATE seporsee.journal_entries SET media_id = $2,
           change_seq = nextval('seporsee.journal_change_seq'), updated_at = clock_timestamp()
         WHERE id = $1`,
        [entryId, mediaId],
      );
      return row;
    });
    if (stored) return { status: 201, media: view(stored) };
  } catch (error) {
    await discardObject(storage, key);
    throw error;
  }

  // Tenggat lewat atau unggahan paralel menang: buang objek ini dan laporkan keadaan sebenarnya.
  await discardObject(storage, key);
  const winner = await activeEntryMedia(pool, accountId, entryId);
  if (winner) {
    return winner.sha256?.equals(image.sha256)
      ? { status: 200, media: view(winner) }
      : { status: 409 };
  }
  return { status: 410 };
}

export async function readMediaContent(
  pool: Pool,
  storage: ObjectStorage,
  accountId: string,
  mediaId: string,
) {
  const { rows } = await pool.query<{
    object_key: string;
    content_type: string;
    live: boolean;
  }>(
    `SELECT object_key, content_type,
       (state = 'active' AND deleted_at IS NULL AND expires_at > clock_timestamp()) AS live
     FROM seporsee.media_objects WHERE id = $1 AND account_id = $2`,
    [mediaId, accountId],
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
      // Baris tetap tidak bertanda deleted_at sehingga pekerjaan pembersihan mencobanya lagi.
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

/** Menyelesaikan penghapusan objek untuk akun yang sudah dihapus dan menunggu pembersihan media. */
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

/**
 * Satu kelompok pembersihan: foto yang melewati tenggat atau sudah ditandai dihapus,
 * lalu objek akun yang dihapus. `now` dapat disuntik untuk menguji batas sepuluh hari.
 */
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
