import {
  createPublicKey,
  createVerify,
  randomBytes,
  randomUUID,
  type webcrypto,
} from 'node:crypto';
import type { Pool } from 'pg';

import { inTransaction } from '../../postgres/transaction.ts';
import { findCurrentLegalDocuments } from '../legal/repository.ts';
import { hashSessionToken, issueSession } from './sessions.ts';

type GoogleJwk = webcrypto.JsonWebKey & { readonly kid?: string };

const GOOGLE_ISSUERS = new Set(['accounts.google.com', 'https://accounts.google.com']);
const GOOGLE_JWKS_URL = 'https://www.googleapis.com/oauth2/v3/certs';
const CHALLENGE_TTL_MINUTES = 5;

export interface VerifiedGoogleIdentity {
  readonly subject: string;
  readonly email: string;
  readonly emailVerified: boolean;
  readonly name: string | undefined;
  readonly nonce: string | undefined;
}

export type GoogleTokenVerifier = (idToken: string) => Promise<VerifiedGoogleIdentity | undefined>;

interface JwtHeader {
  readonly alg?: unknown;
  readonly kid?: unknown;
}

interface JwtClaims {
  readonly iss?: unknown;
  readonly aud?: unknown;
  readonly exp?: unknown;
  readonly iat?: unknown;
  readonly sub?: unknown;
  readonly email?: unknown;
  readonly email_verified?: unknown;
  readonly name?: unknown;
  readonly nonce?: unknown;
}

function parseJsonSegment<T>(segment: string): T | undefined {
  try {
    return JSON.parse(Buffer.from(segment, 'base64url').toString('utf8')) as T;
  } catch {
    return undefined;
  }
}

/** Memverifikasi tanda tangan RS256 serta klaim issuer, audience, kedaluwarsa, dan email Google. */
export function verifyGoogleJwtWithKeys(
  idToken: string,
  expectedAudience: string,
  keys: readonly GoogleJwk[],
  nowSeconds = Math.floor(Date.now() / 1_000),
): VerifiedGoogleIdentity | undefined {
  const parts = idToken.split('.');
  if (parts.length !== 3) return undefined;
  const [rawHeader, rawPayload, rawSignature] = parts;
  if (!rawHeader || !rawPayload || !rawSignature) return undefined;
  const header = parseJsonSegment<JwtHeader>(rawHeader);
  const claims = parseJsonSegment<JwtClaims>(rawPayload);
  if (!header || !claims || header.alg !== 'RS256' || typeof header.kid !== 'string') {
    return undefined;
  }
  const jwk = keys.find((candidate) => candidate.kid === header.kid);
  if (!jwk) return undefined;

  let signatureValid = false;
  try {
    const publicKey = createPublicKey({ key: jwk, format: 'jwk' });
    const verifier = createVerify('RSA-SHA256');
    verifier.update(`${rawHeader}.${rawPayload}`);
    verifier.end();
    signatureValid = verifier.verify(publicKey, Buffer.from(rawSignature, 'base64url'));
  } catch {
    return undefined;
  }
  if (!signatureValid) return undefined;

  if (
    typeof claims.iss !== 'string' ||
    !GOOGLE_ISSUERS.has(claims.iss) ||
    claims.aud !== expectedAudience ||
    typeof claims.exp !== 'number' ||
    claims.exp <= nowSeconds ||
    typeof claims.sub !== 'string' ||
    claims.sub.length === 0 ||
    claims.sub.length > 255 ||
    typeof claims.email !== 'string' ||
    !/^[^@\s]+@[^@\s]+$/u.test(claims.email) ||
    claims.email_verified !== true
  ) {
    return undefined;
  }
  return {
    subject: claims.sub,
    email: claims.email,
    emailVerified: true,
    name: typeof claims.name === 'string' && claims.name.trim() ? claims.name.trim() : undefined,
    nonce: typeof claims.nonce === 'string' ? claims.nonce : undefined,
  };
}

/** Verifier produksi yang mengambil JWKS Google dan menyimpannya sementara sesuai Cache-Control. */
export function createGoogleIdTokenVerifier(
  expectedAudience: string,
  fetchImpl: typeof fetch = fetch,
  jwksUrl = GOOGLE_JWKS_URL,
): GoogleTokenVerifier {
  let cached: { keys: GoogleJwk[]; expiresAt: number } | undefined;

  async function loadKeys(forceRefresh = false) {
    if (!forceRefresh && cached && Date.now() < cached.expiresAt) return cached.keys;
    const response = await fetchImpl(jwksUrl, { signal: AbortSignal.timeout(5_000) });
    if (!response.ok) return undefined;
    const body = (await response.json()) as { keys?: GoogleJwk[] };
    if (!Array.isArray(body.keys)) return undefined;
    const maxAgeMatch = response.headers.get('cache-control')?.match(/max-age=(\d+)/iu);
    const maxAgeSeconds = maxAgeMatch ? Math.min(Number(maxAgeMatch[1]), 3_600) : 300;
    cached = { keys: body.keys, expiresAt: Date.now() + maxAgeSeconds * 1_000 };
    return cached.keys;
  }

  return async (idToken: string) => {
    const keys = await loadKeys(false);
    if (!keys) return undefined;
    const first = verifyGoogleJwtWithKeys(idToken, expectedAudience, keys);
    if (first) return first;
    // Rotasi kunci Google ditangani dengan satu kali muat ulang JWKS.
    const refreshed = await loadKeys(true);
    return refreshed ? verifyGoogleJwtWithKeys(idToken, expectedAudience, refreshed) : undefined;
  };
}

export async function createGoogleChallenge(pool: Pool) {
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
  return { challengeId, nonce, expiresAt: row.expiresAt.toISOString() };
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
