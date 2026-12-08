import { createHmac } from 'node:crypto';
import { verify } from '@node-rs/argon2';
import type { Pool } from 'pg';

import { inTransaction } from '../../postgres/transaction.ts';
import { issueSession } from './sessions.ts';

// Hash sintetis memakai biaya Argon2id yang sama, agar akun tidak dikenal tetap menjalani verifikasi.
const dummyHash =
  '$argon2id$v=19$m=19456,t=2,p=1$EoYrv99dTLwCiYX8+cSvGQ$6SltPPO+4mq93d+MbFtrtOzHV5hbr9Ec6vj2cEzaG1s';

async function claimAttempt(
  pool: Pool,
  key: Buffer,
  scope: 'address' | 'origin',
  value: string,
  maximum: number,
) {
  const digest = createHmac('sha256', key)
    .update(JSON.stringify(['password-login', scope, value]))
    .digest();
  const result = await pool.query(
    `INSERT INTO seporsee.password_login_limits AS limit_row
       (attempt_digest, window_started_at, attempts)
     VALUES ($1, date_bin(INTERVAL '15 minutes', statement_timestamp(), TIMESTAMPTZ '2000-01-01 00:00:00Z'), 1)
     ON CONFLICT (attempt_digest) DO UPDATE SET
       window_started_at = EXCLUDED.window_started_at,
       attempts = CASE WHEN limit_row.window_started_at = EXCLUDED.window_started_at
         THEN limit_row.attempts + 1 ELSE 1 END
     WHERE limit_row.window_started_at < EXCLUDED.window_started_at
       OR (limit_row.window_started_at = EXCLUDED.window_started_at AND limit_row.attempts < $2)`,
    [digest, maximum],
  );
  return result.rowCount === 1;
}

/**
 * Memverifikasi login email+sandi dengan pembatasan laju per asal (30/15 mnt) dan per alamat (6/15 mnt).
 * Menjalankan verifikasi Argon2id sintetis untuk akun tak dikenal agar waktu respons tetap netral.
 */
export async function signInWithPassword(
  pool: Pool,
  key: Buffer,
  email: string,
  password: string,
  origin: string,
) {
  if (!(await claimAttempt(pool, key, 'origin', origin, 30))) return { status: 429 } as const;
  if (!(await claimAttempt(pool, key, 'address', email.toLowerCase(), 6)))
    return { status: 429 } as const;

  const { rows } = await pool.query<{ id: string; password_hash: string | null }>(
    'SELECT id, password_hash FROM seporsee.accounts WHERE email_key = lower($1::text)',
    [email],
  );
  const account = rows[0];
  const matches = await verify(account?.password_hash ?? dummyHash, password);
  if (!matches || !account?.password_hash) return { status: 401 } as const;

  return inTransaction(pool, async (client) => {
    // Periksa kembali hash sebelum membuat sesi agar reset paralel tidak meloloskan sandi lama.
    const confirmed = await client.query(
      'SELECT id FROM seporsee.accounts WHERE id = $1 AND password_hash = $2 FOR SHARE',
      [account.id, account.password_hash],
    );
    if (confirmed.rowCount !== 1) return { status: 401 } as const;
    return { status: 200, session: await issueSession(client, account.id) } as const;
  });
}
