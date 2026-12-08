import { createHmac, randomInt, randomUUID } from 'node:crypto';
import type { Pool } from 'pg';

import { inTransaction } from '../../postgres/transaction.ts';
import { findCurrentLegalDocuments } from '../legal/repository.ts';
import { createLocalOtpMailer } from './local-otp-mail.ts';
import { hashPassword, isCompromisedPassword } from './password-policy.ts';

export interface EmailRegistration {
  readonly nickname: string;
  readonly email: string;
  readonly password: string;
  readonly termsVersion: string;
  readonly privacyVersion: string;
}

type RegistrationResult =
  | { status: 202; challengeId: string; expiresAt: string }
  | { status: 400 | 409 | 429 | 503 };

/** Menghitung HMAC-SHA256 OTP pendaftaran yang terikat pada `challengeId`, email tepat, dan kode 6 digit. */
export function registrationOtpDigest(
  key: Buffer,
  challengeId: string,
  email: string,
  code: string,
) {
  return createHmac('sha256', key)
    .update(JSON.stringify(['registration-otp', challengeId, email, code]))
    .digest();
}

/**
 * Membuat pendaftaran tertunda, memvalidasi versi dokumen legal aktif, menahan sandi bocor,
 * dan mengirim satu kode OTP ke alamat tujuan sambil menyamarkan keberadaan akun lama.
 */
export function createEmailRegistration(
  pool: Pool,
  key: Buffer,
  timeZone: string,
  send = createLocalOtpMailer(),
) {
  return async (input: EmailRegistration, origin: string): Promise<RegistrationResult> => {
    if (!(await claimRegistrationAttempt(pool, key, origin))) return { status: 429 };
    if (isCompromisedPassword(input.password)) return { status: 400 };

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
    const otpDigest = registrationOtpDigest(key, challengeId, input.email, code);
    const passwordHash = await hashPassword(input.password);

    const { rows } = await inTransaction(pool, async (client) => {
      await lockRegistrationAddress(client, input.email);
      // Baca reservasi setelah mendapat kunci baris agar perubahan alamat paralel terlihat.
      await client.query(
        'SELECT id FROM seporsee.pending_email_registrations WHERE email_key = lower($1::text) FOR UPDATE',
        [input.email],
      );
      return client.query<{ expires_at: Date; send_code: boolean }>(
        `
      WITH existing AS (SELECT 1 FROM seporsee.accounts WHERE email_key = lower($2::text)),
      issued AS (
        INSERT INTO seporsee.pending_email_registrations AS pending
          (id, email, nickname, password_hash, terms_version, privacy_version, otp_digest,
            requested_at, expires_at)
        SELECT $1, $2, $3, $4, $5, $6, $7, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP + INTERVAL '10 minutes'
        WHERE NOT EXISTS (SELECT 1 FROM existing)
          AND NOT EXISTS (
            SELECT 1 FROM seporsee.email_registration_replacements
            WHERE destination_key = lower($2::text)
              AND reserved_at > clock_timestamp() - INTERVAL '60 seconds'
          )
        ON CONFLICT (email_key) DO UPDATE SET
          id = EXCLUDED.id, email = EXCLUDED.email, nickname = EXCLUDED.nickname,
          password_hash = EXCLUDED.password_hash, terms_version = EXCLUDED.terms_version,
          privacy_version = EXCLUDED.privacy_version, otp_digest = EXCLUDED.otp_digest,
          requested_at = EXCLUDED.requested_at, expires_at = EXCLUDED.expires_at,
          consent_accepted_at = EXCLUDED.consent_accepted_at,
          sent_at = NULL, attempts = 0
        WHERE pending.requested_at <= CURRENT_TIMESTAMP - INTERVAL '60 seconds'
          AND NOT EXISTS (
            SELECT 1 FROM seporsee.email_registration_replacements
            WHERE predecessor_id = pending.id AND state = 'sending'
              AND reserved_at > clock_timestamp() - INTERVAL '30 seconds'
          )
        RETURNING expires_at
      )
      SELECT expires_at, TRUE AS send_code FROM issued
      UNION ALL
      SELECT CURRENT_TIMESTAMP + INTERVAL '10 minutes', FALSE AS send_code FROM existing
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
    });
    const pending = rows[0];
    if (!pending) return { status: 429 };

    if (pending.send_code) {
      await send({ recipient: input.email, challengeId, code });
      await pool.query(
        'UPDATE seporsee.pending_email_registrations SET sent_at = CURRENT_TIMESTAMP WHERE id = $1',
        [challengeId],
      );
    }
    return { status: 202, challengeId, expiresAt: pending.expires_at.toISOString() };
  };
}

export async function lockRegistrationAddress(
  db: Pick<Pool, 'query'>,
  email: string,
): Promise<void> {
  // Serialisasi pendaftaran dan penggantian kode pada tujuan yang sama.
  await db.query('SELECT pg_advisory_xact_lock(hashtextextended(lower($1::text), 0))', [email]);
}

export async function claimRegistrationAttempt(
  db: Pick<Pool, 'query'>,
  key: Buffer,
  origin: string,
): Promise<boolean> {
  const originDigest = createHmac('sha256', key).update(`registration-origin:${origin}`).digest();
  const budget = await db.query(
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
  return budget.rowCount === 1;
}
