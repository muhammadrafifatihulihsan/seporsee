import { createHmac, randomUUID, timingSafeEqual } from 'node:crypto';
import type { Pool } from 'pg';

import { inTransaction } from '../../postgres/transaction.ts';
import { createLocalPasswordResetMailer } from './local-otp-mail.ts';
import { hashPassword } from './password-policy.ts';
import { claimRegistrationAttempt } from './registration.ts';
import { hashSessionToken } from './sessions.ts';

function resetToken(key: Buffer, requestId: string) {
  return createHmac('sha256', key).update(`password-reset-token:${requestId}`).digest('base64url');
}

/** Mengantrekan permintaan reset sandi (TTL 10 menit, cooldown 60 detik) tanpa membocorkan status email. */
export async function requestPasswordReset(pool: Pool, key: Buffer, email: string, origin: string) {
  if (!(await claimRegistrationAttempt(pool, key, `password-reset:${origin}`))) return;
  await inTransaction(pool, async (client) => {
    const account = await client.query<{ id: string }>(
      'SELECT id FROM seporsee.accounts WHERE email_key = lower($1::text) FOR NO KEY UPDATE',
      [email],
    );
    const id = account.rows[0]?.id;
    if (!id) return;
    const requestId = randomUUID();
    await client.query(
      `INSERT INTO seporsee.password_resets (id, account_id, token_digest, requested_at, expires_at)
       SELECT $1, $2, $3, statement_timestamp(), statement_timestamp() + INTERVAL '10 minutes'
       WHERE NOT EXISTS (SELECT 1 FROM seporsee.password_resets WHERE account_id = $2
         AND requested_at > statement_timestamp() - INTERVAL '60 seconds')`,
      [requestId, id, hashSessionToken(resetToken(key, requestId))],
    );
  });
}

/** Mengirim satu batch email reset sandi tertunda secara aman memakai lease `FOR UPDATE SKIP LOCKED`. */
export async function deliverPasswordResetBatch(
  pool: Pool,
  key: Buffer,
  send = createLocalPasswordResetMailer(),
) {
  const { rows } = await pool.query<{
    id: string;
    email: string;
    delivery_attempts: number;
    token_digest: Buffer;
  }>(
    `WITH due AS (
       SELECT id FROM seporsee.password_resets
       WHERE sent_at IS NULL AND consumed_at IS NULL AND delivery_attempts < 3
         AND expires_at > statement_timestamp()
         AND (lease_until IS NULL OR lease_until <= statement_timestamp())
       ORDER BY requested_at, id LIMIT 8 FOR UPDATE SKIP LOCKED
     )
     UPDATE seporsee.password_resets AS reset
     SET delivery_attempts = reset.delivery_attempts + 1,
       lease_until = statement_timestamp() + INTERVAL '30 seconds'
     FROM due, seporsee.accounts AS account
     WHERE reset.id = due.id AND account.id = reset.account_id
     RETURNING reset.id, account.email, reset.delivery_attempts, reset.token_digest`,
  );
  const delivered = await Promise.all(
    rows.map(async ({ id, email, delivery_attempts, token_digest }) => {
      const code = resetToken(key, id);
      if (!timingSafeEqual(hashSessionToken(code), token_digest)) return false;
      try {
        await send({ recipient: email, challengeId: id, code });
      } catch {
        return false;
      }
      const status = await pool.query(
        `UPDATE seporsee.password_resets SET sent_at = clock_timestamp(), lease_until = NULL
       WHERE id = $1 AND delivery_attempts = $2 AND consumed_at IS NULL AND sent_at IS NULL
         AND expires_at > clock_timestamp() AND lease_until > clock_timestamp()`,
        [id, delivery_attempts],
      );
      return status.rowCount === 1;
    }),
  );
  return { claimed: delivered.length, delivered: delivered.filter(Boolean).length };
}

export async function confirmPasswordReset(pool: Pool, token: string, password: string) {
  const digest = hashSessionToken(token);
  const { rows } = await pool.query<{ account_id: string }>(
    `SELECT account_id FROM seporsee.password_resets WHERE token_digest = $1
       AND sent_at IS NOT NULL AND consumed_at IS NULL AND expires_at > clock_timestamp()`,
    [digest],
  );
  const accountId = rows[0]?.account_id;
  if (!accountId) return false;
  const newHash = await hashPassword(password);
  return inTransaction(pool, async (client) => {
    // Urutan kunci akun lebih dahulu mencegah dua token akun yang sama dipakai bersamaan.
    const locked = await client.query('SELECT id FROM seporsee.accounts WHERE id = $1 FOR UPDATE', [
      accountId,
    ]);
    if (locked.rowCount !== 1) return false;
    const consumed = await client.query(
      `UPDATE seporsee.password_resets SET consumed_at = clock_timestamp()
       WHERE token_digest = $1 AND account_id = $2 AND sent_at IS NOT NULL
         AND consumed_at IS NULL AND expires_at > clock_timestamp()`,
      [digest, accountId],
    );
    if (consumed.rowCount !== 1) return false;
    await client.query('UPDATE seporsee.accounts SET password_hash = $2 WHERE id = $1', [
      accountId,
      newHash,
    ]);
    await client.query(
      'UPDATE seporsee.auth_sessions SET revoked_at = clock_timestamp() WHERE account_id = $1 AND revoked_at IS NULL',
      [accountId],
    );
    await client.query(
      'UPDATE seporsee.password_resets SET consumed_at = clock_timestamp() WHERE account_id = $1 AND consumed_at IS NULL',
      [accountId],
    );
    return true;
  });
}
