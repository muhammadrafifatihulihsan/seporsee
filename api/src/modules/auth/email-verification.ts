import { createHash, randomBytes, randomUUID, timingSafeEqual } from 'node:crypto';
import type { Pool } from 'pg';

import { registrationOtpDigest } from './registration.ts';

export interface EmailVerification {
  readonly challengeId: string;
  readonly code: string;
}

interface PendingRegistration {
  readonly email: string;
  readonly nickname: string;
  readonly password_hash: string;
  readonly terms_version: string;
  readonly privacy_version: string;
  readonly requested_at: Date;
  readonly otp_digest: Buffer;
}

interface RegistrationSession {
  readonly accountId: string;
  readonly accessToken: string;
  readonly refreshToken: string;
  readonly accessExpiresAt: string;
  readonly refreshExpiresAt: string;
}

export function createEmailVerification(pool: Pool, key: Buffer) {
  return async ({
    challengeId,
    code,
  }: EmailVerification): Promise<RegistrationSession | undefined> => {
    const client = await pool.connect();
    let discardConnection = false;
    try {
      await client.query('BEGIN');
      // Kunci baris sampai kode dikonsumsi atau percobaan gagal dicatat.
      const { rows } = await client.query<PendingRegistration>(
        `
        SELECT email, nickname, password_hash, terms_version, privacy_version, requested_at, otp_digest
        FROM seporsee.pending_email_registrations
        WHERE id = $1 AND sent_at IS NOT NULL AND expires_at > clock_timestamp() AND attempts < 5
        FOR UPDATE
        `,
        [challengeId],
      );
      const pending = rows[0];
      if (!pending) {
        await client.query('COMMIT');
        return undefined;
      }

      const candidateDigest = registrationOtpDigest(key, challengeId, pending.email, code);
      if (!timingSafeEqual(candidateDigest, pending.otp_digest)) {
        await client.query(
          'UPDATE seporsee.pending_email_registrations SET attempts = attempts + 1 WHERE id = $1',
          [challengeId],
        );
        await client.query('COMMIT');
        return undefined;
      }

      const accountId = randomUUID();
      const account = await client.query(
        `
        INSERT INTO seporsee.accounts (id, email, nickname, password_hash, email_verified_at)
        VALUES ($1, $2, $3, $4, CURRENT_TIMESTAMP)
        ON CONFLICT (email_key) DO NOTHING
        `,
        [accountId, pending.email, pending.nickname, pending.password_hash],
      );
      await client.query('DELETE FROM seporsee.pending_email_registrations WHERE id = $1', [
        challengeId,
      ]);
      if (account.rowCount === 0) {
        await client.query('COMMIT');
        return undefined;
      }

      await client.query(
        `
        INSERT INTO seporsee.account_legal_consents (account_id, kind, version, accepted_at)
        VALUES ($1, 'terms', $2, $4), ($1, 'privacy', $3, $4)
        `,
        [accountId, pending.terms_version, pending.privacy_version, pending.requested_at],
      );
      const accessToken = randomBytes(32).toString('base64url');
      const refreshToken = randomBytes(32).toString('base64url');
      const session = await client.query<{ access_expires_at: Date; refresh_expires_at: Date }>(
        `
        INSERT INTO seporsee.auth_sessions
          (id, account_id, access_digest, refresh_digest, access_expires_at, refresh_expires_at)
        VALUES ($1, $2, $3, $4, CURRENT_TIMESTAMP + INTERVAL '15 minutes',
          CURRENT_TIMESTAMP + INTERVAL '30 days')
        RETURNING access_expires_at, refresh_expires_at
        `,
        [
          randomUUID(),
          accountId,
          createHash('sha256').update(accessToken).digest(),
          createHash('sha256').update(refreshToken).digest(),
        ],
      );
      const expiry = session.rows[0];
      if (!expiry) throw new Error('Missing session expiration');
      await client.query('COMMIT');
      return {
        accountId,
        accessToken,
        refreshToken,
        accessExpiresAt: expiry.access_expires_at.toISOString(),
        refreshExpiresAt: expiry.refresh_expires_at.toISOString(),
      };
    } catch (error) {
      try {
        await client.query('ROLLBACK');
      } catch {
        discardConnection = true;
      }
      throw error;
    } finally {
      client.release(discardConnection);
    }
  };
}
