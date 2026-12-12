import type { Pool } from 'pg';

import type { ObjectStorage } from '../../plugins/s3-storage.ts';

/** Loads only active, unexpired temporary scan photos belonging to the requesting account. */
export async function loadDraftMediaImage(
  pool: Pool,
  accountId: string,
  mediaId: string,
  storage?: ObjectStorage,
) {
  const owned = await pool.query<{ object_key: string; content_type: string }>(
    `SELECT object_key, content_type FROM seporsee.media_objects
     WHERE id = $1 AND account_id = $2 AND purpose = 'scan_draft'
       AND state = 'active' AND deleted_at IS NULL AND expires_at > clock_timestamp()`,
    [mediaId, accountId],
  );
  const row = owned.rows[0];
  if (!row) return undefined;
  const object = storage ? await storage.get(row.object_key) : undefined;
  return {
    imageBase64: object?.body.toString('base64'),
    imageContentType: object ? row.content_type : undefined,
  };
}
