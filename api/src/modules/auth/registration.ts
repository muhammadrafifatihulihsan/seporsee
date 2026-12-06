import { createHmac, randomInt, randomUUID } from 'node:crypto';
import { hash } from '@node-rs/argon2';
import type { Pool } from 'pg';

import { findCurrentLegalDocuments } from '../legal/repository.ts';
import { createLocalOtpMailer } from './local-otp-mail.ts';

export interface EmailRegistration {
  readonly nickname: string;
  readonly email: string;
  readonly password: string;
  readonly termsVersion: string;
  readonly privacyVersion: string;
}

type RegistrationResult =
  | { status: 202; challengeId: string; expiresAt: string }
  | { status: 409 | 429 | 503 };

export function createEmailRegistration(
  pool: Pool,
  key: Buffer,
  timeZone: string,
  send = createLocalOtpMailer(),
) {
  return async (input: EmailRegistration, origin: string): Promise<RegistrationResult> => {
    const originDigest = createHmac('sha256', key).update(`registration-origin:${origin}`).digest();
    const budget = await pool.query(
      `
      INSERT INTO seporsee.registration_rate_limits AS limits
        (origin_digest, window_started_at, attempts)
      VALUES ($1, date_trunc('hour', CURRENT_TIMESTAMP), 1)
      ON CONFLICT (origin_digest) DO UPDATE SET
        window_started_at = EXCLUDED.window_started_at,
        attempts = CASE WHEN limits.window_started_at = EXCLUDED.window_started_at
          THEN limits.attempts + 1 ELSE 1 END
      WHERE limits.window_started_at <> EXCLUDED.window_started_at OR limits.attempts < 6
      `,
      [originDigest],
    );
    if (budget.rowCount === 0) return { status: 429 };

    const legal = await findCurrentLegalDocuments(pool, timeZone);
    if (!legal) return { status: 503 };
    if (
      legal.terms.version !== input.termsVersion ||
      legal.privacy.version !== input.privacyVersion
    ) {
      return { status: 409 };
    }

    const challengeId = randomUUID();
    const code = String(randomInt(1_000_000)).padStart(6, '0');
    const otpDigest = createHmac('sha256', key)
      .update(JSON.stringify(['registration-otp', challengeId, input.email, code]))
      .digest();
    // Versi pustaka yang dipatok memakai Argon2id dan database memeriksa format hash.
    const passwordHash = await hash(input.password, {
      memoryCost: 19_456,
      timeCost: 2,
      parallelism: 1,
    });

    // Konflik alamat ditangani di database supaya dua permintaan tidak mengirim dua kode.
    const { rows } = await pool.query<{ expires_at: Date }>(
      `
      INSERT INTO seporsee.pending_email_registrations AS pending
        (id, email, nickname, password_hash, terms_version, privacy_version, otp_digest,
          requested_at, expires_at)
      VALUES ($1, $2, $3, $4, $5, $6, $7, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP + INTERVAL '10 minutes')
      ON CONFLICT (email_key) DO UPDATE SET
        id = EXCLUDED.id, email = EXCLUDED.email, nickname = EXCLUDED.nickname,
        password_hash = EXCLUDED.password_hash, terms_version = EXCLUDED.terms_version,
        privacy_version = EXCLUDED.privacy_version, otp_digest = EXCLUDED.otp_digest,
        requested_at = EXCLUDED.requested_at, expires_at = EXCLUDED.expires_at, sent_at = NULL
      WHERE pending.requested_at <= CURRENT_TIMESTAMP - INTERVAL '60 seconds'
      RETURNING expires_at
      `,
      [
        challengeId,
        input.email,
        input.nickname.trim(),
        passwordHash,
        input.termsVersion,
        input.privacyVersion,
        otpDigest,
      ],
    );
    const pending = rows[0];
    if (!pending) return { status: 429 };

    await send({ recipient: input.email, challengeId, code });
    await pool.query(
      'UPDATE seporsee.pending_email_registrations SET sent_at = CURRENT_TIMESTAMP WHERE id = $1',
      [challengeId],
    );
    return { status: 202, challengeId, expiresAt: pending.expires_at.toISOString() };
  };
}
