import { createHash, randomBytes, randomUUID } from 'node:crypto';
import { verify } from '@node-rs/argon2';
import type { Pool } from 'pg';

import { inTransaction } from '../../postgres/transaction.ts';
import { hashSessionToken } from '../auth/sessions.ts';

/** Struk penghapusan hanya berlaku 24 jam agar status tidak tersimpan tanpa batas. */
const RECEIPT_TTL_HOURS = 24;

export interface AccountDataSummary {
  readonly journalEntryCount: number;
  readonly activeMediaCount: number;
  readonly expiredMediaCount: number;
  readonly earliestMediaExpiresAt: string | null;
  readonly conversationCount: number;
}

export async function getAccountDataSummary(
  pool: Pool,
  accountId: string,
): Promise<AccountDataSummary> {
  const [journal, media, conversations] = await Promise.all([
    pool.query<{ journalEntryCount: number }>(
      `SELECT count(*)::integer AS "journalEntryCount" FROM seporsee.journal_entries
       WHERE account_id = $1 AND removed_at IS NULL`,
      [accountId],
    ),
    pool.query<{
      activeMediaCount: number;
      expiredMediaCount: number;
      earliestMediaExpiresAt: Date | null;
    }>(
      `SELECT
         count(*) FILTER (WHERE state = 'active' AND deleted_at IS NULL AND expires_at > clock_timestamp())::integer AS "activeMediaCount",
         count(*) FILTER (WHERE state = 'expired' OR (state = 'active' AND expires_at <= clock_timestamp()))::integer AS "expiredMediaCount",
         min(expires_at) FILTER (WHERE state = 'active' AND deleted_at IS NULL AND expires_at > clock_timestamp()) AS "earliestMediaExpiresAt"
       FROM seporsee.media_objects WHERE account_id = $1`,
      [accountId],
    ),
    pool.query<{ conversationCount: number }>(
      `SELECT count(*)::integer AS "conversationCount"
       FROM seporsee.assistant_conversations WHERE account_id = $1`,
      [accountId],
    ),
  ]);
  const mediaRow = media.rows[0];
  return {
    journalEntryCount: journal.rows[0]?.journalEntryCount ?? 0,
    activeMediaCount: mediaRow?.activeMediaCount ?? 0,
    expiredMediaCount: mediaRow?.expiredMediaCount ?? 0,
    earliestMediaExpiresAt: mediaRow?.earliestMediaExpiresAt?.toISOString() ?? null,
    conversationCount: conversations.rows[0]?.conversationCount ?? 0,
  };
}

interface DeletionReceipt {
  readonly receiptToken: string;
  readonly status: 'pending' | 'completed';
  readonly requestedAt: string;
  readonly completedAt: string | null;
  readonly expiresAt: string;
}

export async function requestAccountDeletion(
  pool: Pool,
  accountId: string,
  password: string | undefined,
) {
  const account = await pool.query<{ password_hash: string | null }>(
    'SELECT password_hash FROM seporsee.accounts WHERE id = $1',
    [accountId],
  );
  const hash = account.rows[0]?.password_hash;
  if (account.rowCount !== 1) return { status: 404 } as const;
  if (hash) {
    if (password === undefined) return { status: 400 } as const;
    if (!(await verify(hash, password))) return { status: 401 } as const;
  }

  const receiptToken = randomBytes(32).toString('base64url');
  return inTransaction(pool, async (client): Promise<{ status: 202; receipt: DeletionReceipt }> => {
    await client.query('SELECT id FROM seporsee.accounts WHERE id = $1 FOR UPDATE', [accountId]);
    // Sesi dicabut lebih dahulu; kunci objek yang belum dibersihkan dikumpulkan sebelum akun dihapus.
    await client.query(
      'UPDATE seporsee.auth_sessions SET revoked_at = clock_timestamp() WHERE account_id = $1 AND revoked_at IS NULL',
      [accountId],
    );
    const mediaRows = await client.query<{ object_key: string }>(
      'SELECT object_key FROM seporsee.media_objects WHERE account_id = $1 AND deleted_at IS NULL',
      [accountId],
    );
    const pendingKeys = mediaRows.rows.map(({ object_key }) => object_key);
    const status = pendingKeys.length > 0 ? 'pending' : 'completed';
    const deleted = await client.query('DELETE FROM seporsee.accounts WHERE id = $1', [accountId]);
    if (deleted.rowCount !== 1) throw new Error('Account vanished during deletion');
    const { rows } = await client.query<{
      requestedAt: Date;
      completedAt: Date | null;
      expiresAt: Date;
    }>(
      `INSERT INTO seporsee.account_deletions
         (id, account_id_hash, receipt_digest, status, pending_media_keys, requested_at,
          completed_at, expires_at)
       VALUES ($1, $2, $3, $4, $5, clock_timestamp(),
         CASE WHEN $4 = 'completed' THEN clock_timestamp() ELSE NULL END,
         clock_timestamp() + make_interval(hours => $6))
       RETURNING requested_at AS "requestedAt", completed_at AS "completedAt", expires_at AS "expiresAt"`,
      [
        randomUUID(),
        createHash('sha256').update(accountId).digest(),
        hashSessionToken(receiptToken),
        status,
        pendingKeys,
        RECEIPT_TTL_HOURS,
      ],
    );
    const row = rows[0];
    if (!row) throw new Error('Deletion receipt insert returned no row');
    return {
      status: 202,
      receipt: {
        receiptToken,
        status,
        requestedAt: row.requestedAt.toISOString(),
        completedAt: row.completedAt?.toISOString() ?? null,
        expiresAt: row.expiresAt.toISOString(),
      },
    };
  });
}

export async function getAccountDeletionStatus(pool: Pool, receiptToken: string) {
  const { rows } = await pool.query<{
    status: 'pending' | 'completed';
    requestedAt: Date;
    completedAt: Date | null;
    expiresAt: Date;
  }>(
    `SELECT status, requested_at AS "requestedAt", completed_at AS "completedAt",
       expires_at AS "expiresAt"
     FROM seporsee.account_deletions
     WHERE receipt_digest = $1 AND expires_at > clock_timestamp()`,
    [hashSessionToken(receiptToken)],
  );
  const row = rows[0];
  if (!row) return undefined;
  return {
    status: row.status,
    requestedAt: row.requestedAt.toISOString(),
    completedAt: row.completedAt?.toISOString() ?? null,
    expiresAt: row.expiresAt.toISOString(),
  };
}
