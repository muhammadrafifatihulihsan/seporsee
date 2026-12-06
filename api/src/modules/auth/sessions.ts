import { createHash, randomBytes, randomUUID } from 'node:crypto';
import type { Pool } from 'pg';

import { inTransaction } from '../../postgres/transaction.ts';

export const tokenPattern = '^[A-Za-z0-9_-]{43}$';
export const bearerSecurity = [{ bearerAuth: [] }];

interface SessionRow {
  readonly account_id: string;
  readonly access_expires_at: Date;
  readonly refresh_expires_at: Date;
}

export const sessionResponseSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['accountId', 'accessToken', 'refreshToken', 'accessExpiresAt', 'refreshExpiresAt'],
  properties: {
    accountId: { type: 'string', format: 'uuid' },
    accessToken: { type: 'string' },
    refreshToken: { type: 'string' },
    accessExpiresAt: { type: 'string', format: 'date-time' },
    refreshExpiresAt: { type: 'string', format: 'date-time' },
  },
};

const digest = (token: string) => createHash('sha256').update(token).digest();

export function readBearerToken(header: string | undefined) {
  return header?.match(/^Bearer ([A-Za-z0-9_-]{43})$/iu)?.[1];
}

function sessionResponse(row: SessionRow, accessToken: string, refreshToken: string) {
  return {
    accountId: row.account_id,
    accessToken,
    refreshToken,
    accessExpiresAt: row.access_expires_at.toISOString(),
    refreshExpiresAt: row.refresh_expires_at.toISOString(),
  };
}

export async function issueSession(db: Pick<Pool, 'query'>, accountId: string) {
  const accessToken = randomBytes(32).toString('base64url');
  const refreshToken = randomBytes(32).toString('base64url');
  const { rows } = await db.query<SessionRow>(
    `INSERT INTO seporsee.auth_sessions
       (id, account_id, access_digest, refresh_digest, access_expires_at, refresh_expires_at)
     VALUES ($1, $2, $3, $4, statement_timestamp() + INTERVAL '15 minutes',
       statement_timestamp() + INTERVAL '30 days')
     RETURNING account_id, access_expires_at, refresh_expires_at`,
    [randomUUID(), accountId, digest(accessToken), digest(refreshToken)],
  );
  const row = rows[0];
  if (!row) throw new Error('Session insert returned no row');
  return sessionResponse(row, accessToken, refreshToken);
}

export async function refreshSession(pool: Pool, predecessor: string) {
  const previousDigest = digest(predecessor);
  return inTransaction(pool, async (client) => {
    const accessToken = randomBytes(32).toString('base64url');
    const refreshToken = randomBytes(32).toString('base64url');
    const { rows } = await client.query<SessionRow & { id: string }>(
      `UPDATE seporsee.auth_sessions
       SET access_digest = $2, refresh_digest = $3,
         access_expires_at = LEAST(clock_timestamp() + INTERVAL '15 minutes', refresh_expires_at - INTERVAL '1 millisecond')
       WHERE refresh_digest = $1 AND revoked_at IS NULL
         AND refresh_expires_at > clock_timestamp() + INTERVAL '1 second'
       RETURNING id, account_id, access_expires_at, refresh_expires_at`,
      [previousDigest, digest(accessToken), digest(refreshToken)],
    );
    const row = rows[0];
    if (row) {
      await client.query(
        'INSERT INTO seporsee.consumed_refresh_tokens (digest, session_id) VALUES ($1, $2)',
        [previousDigest, row.id],
      );
      return sessionResponse(row, accessToken, refreshToken);
    }

    // Satu pernyataan baru melihat rotasi yang sudah dikomit oleh permintaan paralel.
    await client.query(
      `UPDATE seporsee.auth_sessions AS session SET revoked_at = clock_timestamp()
       FROM seporsee.consumed_refresh_tokens AS consumed
       WHERE consumed.digest = $1 AND consumed.session_id = session.id
         AND session.revoked_at IS NULL AND session.refresh_expires_at > clock_timestamp()`,
      [previousDigest],
    );
    return undefined;
  });
}

export async function readSessionAccount(pool: Pool, accessToken: string) {
  const { rows } = await pool.query<{
    accountId: string;
    email: string;
    nickname: string;
    emailVerifiedAt: Date;
  }>(
    `SELECT account.id AS "accountId", account.email, account.nickname,
         account.email_verified_at AS "emailVerifiedAt"
     FROM seporsee.auth_sessions AS session
     JOIN seporsee.accounts AS account ON account.id = session.account_id
     WHERE session.access_digest = $1 AND session.revoked_at IS NULL
       AND session.access_expires_at > clock_timestamp()`,
    [digest(accessToken)],
  );
  return rows[0];
}

export async function revokeSession(pool: Pool, accessToken: string) {
  const result = await pool.query(
    `UPDATE seporsee.auth_sessions SET revoked_at = clock_timestamp()
     WHERE access_digest = $1 AND revoked_at IS NULL AND access_expires_at > clock_timestamp()`,
    [digest(accessToken)],
  );
  return result.rowCount === 1;
}
