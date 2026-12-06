import assert from 'node:assert/strict';
import { createSign, generateKeyPairSync, type KeyObject, type webcrypto } from 'node:crypto';
import test from 'node:test';

import { verifyGoogleJwtWithKeys } from '../src/modules/auth/google-auth.ts';

function signJwt(privateKey: KeyObject, header: object, payload: object) {
  const encodedHeader = Buffer.from(JSON.stringify(header)).toString('base64url');
  const encodedPayload = Buffer.from(JSON.stringify(payload)).toString('base64url');
  const signer = createSign('RSA-SHA256');
  signer.update(`${encodedHeader}.${encodedPayload}`);
  signer.end();
  const sig = signer.sign(privateKey).toString('base64url');
  return `${encodedHeader}.${encodedPayload}.${sig}`;
}

test('verifikasi JWT Google memeriksa tanda tangan RS256, issuer, audience, expiry dan email_verified', () => {
  const { publicKey, privateKey } = generateKeyPairSync('rsa', { modulusLength: 2048 });
  const jwk = { ...(publicKey.export({ format: 'jwk' }) as webcrypto.JsonWebKey), kid: 'key-1' };
  const now = 1_800_000_000;
  const baseClaims = {
    iss: 'https://accounts.google.com',
    aud: 'seporsee-web-client.apps.googleusercontent.com',
    exp: now + 300,
    sub: 'google-sub-123',
    email: 'pengguna@example.invalid',
    email_verified: true,
    name: 'Rafi Uji',
    nonce: 'nonce-abc',
  };

  const valid = signJwt(privateKey, { alg: 'RS256', kid: 'key-1' }, baseClaims);
  assert.deepEqual(verifyGoogleJwtWithKeys(valid, baseClaims.aud, [jwk], now), {
    subject: 'google-sub-123',
    email: 'pengguna@example.invalid',
    emailVerified: true,
    name: 'Rafi Uji',
    nonce: 'nonce-abc',
  });

  assert.equal(verifyGoogleJwtWithKeys(valid, 'wrong-audience', [jwk], now), undefined);
  assert.equal(verifyGoogleJwtWithKeys(valid, baseClaims.aud, [jwk], now + 301), undefined);
  assert.equal(
    verifyGoogleJwtWithKeys(
      signJwt(
        privateKey,
        { alg: 'RS256', kid: 'key-1' },
        { ...baseClaims, iss: 'https://evil.invalid' },
      ),
      baseClaims.aud,
      [jwk],
      now,
    ),
    undefined,
  );
  assert.equal(
    verifyGoogleJwtWithKeys(
      signJwt(privateKey, { alg: 'RS256', kid: 'key-1' }, { ...baseClaims, email_verified: false }),
      baseClaims.aud,
      [jwk],
      now,
    ),
    undefined,
  );
  assert.equal(
    verifyGoogleJwtWithKeys(
      signJwt(privateKey, { alg: 'none', kid: 'key-1' }, baseClaims),
      baseClaims.aud,
      [jwk],
      now,
    ),
    undefined,
  );
});
