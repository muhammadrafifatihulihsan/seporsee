import { createHmac, randomBytes, randomUUID } from 'node:crypto';
import type { Pool } from 'pg';

import { inTransaction } from '../../postgres/transaction.ts';
import { findCurrentLegalDocuments } from '../legal/repository.ts';
import {
  createGoogleIdTokenVerifier,
  type GoogleTokenVerifier,
  type VerifiedGoogleIdentity,
  verifyGoogleJwtWithKeys,
} from './google-jwt.ts';
import { hashSessionToken, issueSession } from './sessions.ts';

export { createGoogleIdTokenVerifier, type GoogleTokenVerifier, verifyGoogleJwtWithKeys };

const CHALLENGE_TTL_MINUTES = 5;
const MAX_CHALLENGES_PER_ORIGIN = 30;

async function allowGoogleChallengeOrigin(pool: Pool, key: Buffer, origin: string) {
  const digest = createHmac('sha256', key)
    .update(JSON.stringify(['google-challenge', 'origin', origin]))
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
    [digest, MAX_CHALLENGES_PER_ORIGIN],
  );
  return result.rowCount === 1;
}

/** Menerbitkan nonce sekali pakai (TTL 5 menit) untuk alur masuk Google, dibatasi 30/15 mnt per asal. */
export async function createGoogleChallenge(pool: Pool, rateLimitKey?: Buffer, origin?: string) {
  if (rateLimitKey && origin && !(await allowGoogleChallengeOrigin(pool, rateLimitKey, origin))) {
    return { status: 429 } as const;
  }
  const challengeId = randomUUID();
  const nonce = randomBytes(24).toString('base64url');
  const { rows } = await pool.query<{ expiresAt: Date }>(
    `INSERT INTO seporsee.google_auth_challenges (id, nonce_digest, expires_at)
     VALUES ($1, $2, clock_timestamp() + make_interval(mins => $3))
     RETURNING expires_at AS "expiresAt"`,
    [challengeId, hashSessionToken(nonce), CHALLENGE_TTL_MINUTES],
  );
  const row = rows[0];
  if (!row) throw new Error('Google challenge insert returned no row');
  return {
    status: 201,
    challenge: { challengeId, nonce, expiresAt: row.expiresAt.toISOString() },
  } as const;
}

async function consumeChallenge(
  client: Pick<Pool, 'query'>,
  challengeId: string,
  nonce: string | undefined,
) {
  if (!nonce) return false;
  const consumed = await client.query(
    `UPDATE seporsee.google_auth_challenges SET consumed_at = clock_timestamp()
     WHERE id = $1 AND nonce_digest = $2 AND consumed_at IS NULL AND expires_at > clock_timestamp()`,
    [challengeId, hashSessionToken(nonce)],
  );
  return consumed.rowCount === 1;
}

function fallbackNickname(identity: VerifiedGoogleIdentity) {
  if (identity.name) return identity.name.slice(0, 100);
  const localPart = identity.email.split('@')[0]?.trim() || 'Pengguna';
  return localPart.slice(0, 100);
}

/** Memverifikasi ID token Google & nonce sekali pakai; menolak penautan otomatis saat email bertabrakan (`409`). */
export async function signInWithGoogle(
  pool: Pool,
  verifier: GoogleTokenVerifier,
  timeZone: string,
  input: {
    readonly challengeId: string;
    readonly idToken: string;
    readonly termsVersion?: string | undefined;
    readonly privacyVersion?: string | undefined;
  },
) {
  const identity = await verifier(input.idToken);
  if (!identity?.emailVerified) return { status: 401 } as const;

  return inTransaction(pool, async (client) => {
    if (!(await consumeChallenge(client, input.challengeId, identity.nonce))) {
      return { status: 401 } as const;
    }

    const linked = await client.query<{ account_id: string }>(
      `SELECT account_id FROM seporsee.auth_provider_identities
       WHERE provider = 'google' AND provider_subject = $1`,
      [identity.subject],
    );
    const linkedAccountId = linked.rows[0]?.account_id;
    if (linkedAccountId) {
      return { status: 200, session: await issueSession(client, linkedAccountId) } as const;
    }

    // Alamat yang sudah dimiliki akun lain tidak boleh ditautkan otomatis tanpa bukti kepemilikan.
    const collision = await client.query(
      'SELECT id FROM seporsee.accounts WHERE email_key = lower($1::text)',
      [identity.email],
    );
    if (collision.rowCount !== 0) return { status: 'ACCOUNT_LINK_REQUIRED' } as const;

    if (!input.termsVersion || !input.privacyVersion) return { status: 400 } as const;
    const legal = await findCurrentLegalDocuments(client, timeZone);
    if (
      !legal ||
      legal.terms.version !== input.termsVersion ||
      legal.privacy.version !== input.privacyVersion
    ) {
      return { status: 400 } as const;
    }

    const accountId = randomUUID();
    await client.query(
      `INSERT INTO seporsee.accounts (id, email, nickname, password_hash, email_verified_at)
       VALUES ($1, $2, $3, NULL, clock_timestamp())`,
      [accountId, identity.email, fallbackNickname(identity)],
    );
    await client.query(
      `INSERT INTO seporsee.account_legal_consents (account_id, kind, version, accepted_at)
       VALUES ($1, 'terms', $2, clock_timestamp()), ($1, 'privacy', $3, clock_timestamp())`,
      [accountId, input.termsVersion, input.privacyVersion],
    );
    await client.query(
      `INSERT INTO seporsee.auth_provider_identities (provider, provider_subject, account_id, email)
       VALUES ('google', $1, $2, $3)`,
      [identity.subject, accountId, identity.email],
    );
    return { status: 201, session: await issueSession(client, accountId) } as const;
  });
}

/** Menautkan identitas Google ke akun aktif setelah pemilik terautentikasi membuktikan kepemilikan sesi. */
export async function linkGoogleAccount(
  pool: Pool,
  verifier: GoogleTokenVerifier,
  accountId: string,
  input: { readonly challengeId: string; readonly idToken: string },
) {
  const identity = await verifier(input.idToken);
  if (!identity?.emailVerified) return { status: 401 } as const;

  return inTransaction(pool, async (client) => {
    if (!(await consumeChallenge(client, input.challengeId, identity.nonce))) {
      return { status: 401 } as const;
    }
    const existingSubject = await client.query<{ account_id: string }>(
      `SELECT account_id FROM seporsee.auth_provider_identities
       WHERE provider = 'google' AND provider_subject = $1`,
      [identity.subject],
    );
    if (existingSubject.rows[0] && existingSubject.rows[0].account_id !== accountId) {
      return { status: 409 } as const;
    }
    if (existingSubject.rows[0]?.account_id === accountId) {
      return {
        status: 200,
        linked: { linked: true, provider: 'google', email: identity.email },
      } as const;
    }
    const existingForAccount = await client.query(
      `SELECT 1 FROM seporsee.auth_provider_identities WHERE account_id = $1 AND provider = 'google'`,
      [accountId],
    );
    if (existingForAccount.rowCount !== 0) return { status: 409 } as const;

    await client.query(
      `INSERT INTO seporsee.auth_provider_identities (provider, provider_subject, account_id, email)
       VALUES ('google', $1, $2, $3)`,
      [identity.subject, accountId, identity.email],
    );
    return {
      status: 200,
      linked: { linked: true, provider: 'google', email: identity.email },
    } as const;
  });
}
