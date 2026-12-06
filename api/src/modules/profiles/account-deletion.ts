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
  const { rows } = await pool.query<{ journalEntryCount: number }>(
    `SELECT count(*)::integer AS "journalEntryCount" FROM seporsee.journal_entries
     WHERE account_id = $1 AND removed_at IS NULL`,
    [accountId],
  );
  return {
    journalEntryCount: rows[0]?.journalEntryCount ?? 0,
    activeMediaCount: 0,
    expiredMediaCount: 0,
    earliestMediaExpiresAt: null,
    conversationCount: 0,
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
    // Sesi dicabut lebih dahulu; baris akun yang dihapus menghapus seluruh data turunannya.
    await client.query(
      'UPDATE seporsee.auth_sessions SET revoked_at = clock_timestamp() WHERE account_id = $1 AND revoked_at IS NULL',
      [accountId],
    );
    const deleted = await client.query('DELETE FROM seporsee.accounts WHERE id = $1', [accountId]);
    if (deleted.rowCount !== 1) throw new Error('Account vanished during deletion');
    const { rows } = await client.query<{
      requestedAt: Date;
      completedAt: Date | null;
      expiresAt: Date;
    }>(
      `INSERT INTO seporsee.account_deletions
         (id, account_id_hash, receipt_digest, status, requested_at, completed_at, expires_at)
       VALUES ($1, $2, $3, 'completed', clock_timestamp(), clock_timestamp(),
         clock_timestamp() + make_interval(hours => $4))
       RETURNING requested_at AS "requestedAt", completed_at AS "completedAt", expires_at AS "expiresAt"`,
      [
        randomUUID(),
        createHash('sha256').update(accountId).digest(),
        hashSessionToken(receiptToken),
        RECEIPT_TTL_HOURS,
      ],
    );
    const row = rows[0];
    if (!row) throw new Error('Deletion receipt insert returned no row');
    return {
      status: 202,
      receipt: {
        receiptToken,
        status: 'completed',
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
