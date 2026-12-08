import { createPublicKey, createVerify, type webcrypto } from 'node:crypto';

const GOOGLE_ISSUERS = new Set(['accounts.google.com', 'https://accounts.google.com']);
const GOOGLE_JWKS_URL = 'https://www.googleapis.com/oauth2/v3/certs';

type GoogleJwk = webcrypto.JsonWebKey & { readonly kid?: string };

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

  try {
    const publicKey = createPublicKey({ key: jwk, format: 'jwk' });
    const verifier = createVerify('RSA-SHA256');
    verifier.update(`${rawHeader}.${rawPayload}`);
    verifier.end();
    if (!verifier.verify(publicKey, Buffer.from(rawSignature, 'base64url'))) return undefined;
  } catch {
    return undefined;
  }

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
