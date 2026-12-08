import { randomUUID } from 'node:crypto';
import type { Pool } from 'pg';

import type { ObjectStorage } from '../../plugins/s3-storage.ts';
import { inTransaction } from '../../postgres/transaction.ts';
import type { SanitizedImage } from './image-validator.ts';

/** Draf foto pemindaian cukup disimpan sebentar selama alur analisis berjalan. */
const DRAFT_TTL_HOURS = 2;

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
    // Objek yatim tanpa baris database tidak bisa diakses siapa pun.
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

  await discardObject(storage, key);
  const winner = await activeEntryMedia(pool, accountId, entryId);
  if (winner) {
    return winner.sha256?.equals(image.sha256)
      ? { status: 200, media: view(winner) }
      : { status: 409 };
  }
  return { status: 410 };
}
