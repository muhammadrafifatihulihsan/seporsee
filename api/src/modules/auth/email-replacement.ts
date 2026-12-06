import { createHmac, randomInt, randomUUID, timingSafeEqual } from 'node:crypto';
import type { Pool } from 'pg';

import { inTransaction } from '../../postgres/transaction.ts';
import { createLocalOtpMailer } from './local-otp-mail.ts';
import {
  claimRegistrationAttempt,
  lockRegistrationAddress,
  registrationOtpDigest,
} from './registration.ts';

export interface EmailReplacement {
  readonly operationId: string;
  readonly challengeId: string;
  readonly email?: string;
}

type Result =
  | {
      status: 202;
      challengeId: string;
      email: string;
      expiresAt: string;
      resendAvailableAt: string;
    }
  | { status: 400 | 409 | 429 | 503 };

interface Reservation {
  readonly request_digest: Buffer;
  readonly replacement_id: string;
  readonly destination: string;
  readonly state: 'sending' | 'completed' | 'failed' | 'conflict';
  readonly expires_at: Date | null;
}

async function readOperation(db: Pick<Pool, 'query'>, operationId: string) {
  const { rows } = await db.query<Reservation>(
    `SELECT request_digest, replacement_id, destination, state, expires_at
     FROM seporsee.email_registration_replacements WHERE operation_id = $1`,
    [operationId],
  );
  return rows[0];
}

function receipt(operation: Reservation, digest: Buffer): Result {
  if (!timingSafeEqual(operation.request_digest, digest)) return { status: 409 };
  if (operation.state === 'conflict') return { status: 409 };
  if (!operation.expires_at) return { status: 503 };
  return {
    status: 202,
    challengeId: operation.replacement_id,
    email: operation.destination,
    expiresAt: operation.expires_at.toISOString(),
    resendAvailableAt: new Date(operation.expires_at.getTime() - 9 * 60_000).toISOString(),
  };
}

async function endOperation(
  db: Pick<Pool, 'query'>,
  operationId: string,
  state: 'failed' | 'conflict',
) {
  await db.query(
    `UPDATE seporsee.email_registration_replacements SET state = $2
     WHERE operation_id = $1 AND state = 'sending'`,
    [operationId, state],
  );
}

export function createEmailReplacement(pool: Pool, key: Buffer, send = createLocalOtpMailer()) {
  return async (input: EmailReplacement, origin: string): Promise<Result> => {
    const operationId = input.operationId.toLowerCase();
    const predecessorId = input.challengeId.toLowerCase();
    const digest = createHmac('sha256', key)
      .update(JSON.stringify(['registration-replacement', predecessorId, input.email ?? null]))
      .digest();
    const previous = await readOperation(pool, operationId);
    if (previous) return receipt(previous, digest);

    const replacementId = randomUUID();
    const reserved = await inTransaction(
      pool,
      async (
        client,
      ): Promise<Result | { destination: string; otp: Buffer; previousEmail: string }> => {
        const target =
          input.email ??
          (
            await client.query<{ email: string }>(
              'SELECT email FROM seporsee.pending_email_registrations WHERE id = $1',
              [predecessorId],
            )
          ).rows[0]?.email;
        if (target) await lockRegistrationAddress(client, target);
        const { rows } = await client.query<{
          email: string;
          otp_digest: Buffer;
          cooling_down: boolean;
        }>(
          `SELECT email, otp_digest, requested_at > clock_timestamp() - INTERVAL '60 seconds' AS cooling_down
         FROM seporsee.pending_email_registrations
         WHERE id = $1 AND sent_at IS NOT NULL
           AND consent_accepted_at > clock_timestamp() - INTERVAL '1 hour'
         FOR UPDATE`,
          [predecessorId],
        );
        const replay = await readOperation(client, operationId);
        if (replay) return receipt(replay, digest);
        const pending = rows[0];
        if (!pending) return { status: 400 };
        if (pending.cooling_down) return { status: 429 };
        if (!(await claimRegistrationAttempt(client, key, origin))) return { status: 429 };

        const destination = input.email ?? pending.email;
        await client.query(
          `UPDATE seporsee.email_registration_replacements SET state = 'failed'
         WHERE state = 'sending' AND reserved_at <= clock_timestamp() - INTERVAL '30 seconds'
           AND (predecessor_id = $1 OR destination_key = lower($2::text))`,
          [predecessorId, destination],
        );
        const { rows: destinationRows } = await client.query<{
          in_use: boolean;
          cooling_down: boolean;
        }>(
          `SELECT (
           EXISTS (SELECT 1 FROM seporsee.accounts WHERE email_key = lower($2::text))
           OR EXISTS (SELECT 1 FROM seporsee.pending_email_registrations
             WHERE email_key = lower($2::text) AND id <> $1)
         ) AS in_use, EXISTS (
           SELECT 1 FROM seporsee.email_registration_replacements
           WHERE (predecessor_id = $1 OR destination_key = lower($2::text))
             AND reserved_at > clock_timestamp() - INTERVAL '60 seconds'
         ) AS cooling_down`,
          [predecessorId, destination],
        );
        if (destinationRows[0]?.in_use) return { status: 409 };
        if (destinationRows[0]?.cooling_down) return { status: 429 };

        const insert = await client.query(
          `INSERT INTO seporsee.email_registration_replacements
           (operation_id, predecessor_id, replacement_id, request_digest, destination)
         VALUES ($1, $2, $3, $4, $5) ON CONFLICT DO NOTHING`,
          [operationId, predecessorId, replacementId, digest, destination],
        );
        if (insert.rowCount === 1) {
          return { destination, otp: pending.otp_digest, previousEmail: pending.email };
        }
        const duplicate = await readOperation(client, operationId);
        return duplicate ? receipt(duplicate, digest) : { status: 429 };
      },
    );
    if ('status' in reserved) return reserved;

    // Kode lama masih bisa diverifikasi selama SMTP belum mengonfirmasi penerimaan.
    const { destination, otp, previousEmail } = reserved;
    let code: string;
    do {
      code = String(randomInt(1_000_000)).padStart(6, '0');
    } while (timingSafeEqual(otp, registrationOtpDigest(key, predecessorId, previousEmail, code)));
    try {
      await send({ recipient: destination, challengeId: replacementId, code });
    } catch {
      await endOperation(pool, operationId, 'failed');
      return { status: 503 };
    }

    try {
      return await inTransaction(pool, async (client): Promise<Result> => {
        const pending = await client.query(
          `SELECT id FROM seporsee.pending_email_registrations
           WHERE id = $1 AND consent_accepted_at > clock_timestamp() - INTERVAL '1 hour'
           FOR UPDATE`,
          [predecessorId],
        );
        if (!pending.rowCount) {
          await endOperation(client, operationId, 'conflict');
          return { status: 409 };
        }
        const operation = await client.query(
          `SELECT operation_id FROM seporsee.email_registration_replacements
           WHERE operation_id = $1 AND state = 'sending'
             AND reserved_at > clock_timestamp() - INTERVAL '30 seconds'
           FOR UPDATE`,
          [operationId],
        );
        if (!operation.rowCount) {
          await endOperation(client, operationId, 'failed');
          return { status: 503 };
        }
        const updated = await client.query<{ expires_at: Date }>(
          `UPDATE seporsee.pending_email_registrations
           SET id = $2, email = $3, otp_digest = $4, attempts = 0,
             requested_at = statement_timestamp(), sent_at = statement_timestamp(),
             expires_at = statement_timestamp() + INTERVAL '10 minutes'
           WHERE id = $1 AND NOT EXISTS (
             SELECT 1 FROM seporsee.accounts WHERE email_key = lower($3::text)
           )
           RETURNING expires_at`,
          [
            predecessorId,
            replacementId,
            destination,
            registrationOtpDigest(key, replacementId, destination, code),
          ],
        );
        const expiry = updated.rows[0]?.expires_at;
        if (!expiry) {
          await endOperation(client, operationId, 'conflict');
          return { status: 409 };
        }
        await client.query(
          `UPDATE seporsee.email_registration_replacements
           SET state = 'completed', expires_at = $2 WHERE operation_id = $1`,
          [operationId, expiry],
        );
        return receipt(
          {
            request_digest: digest,
            replacement_id: replacementId,
            destination,
            state: 'completed',
            expires_at: expiry,
          },
          digest,
        );
      });
    } catch (error) {
      if ((error as { code?: string }).code !== '23505') throw error;
      await endOperation(pool, operationId, 'conflict');
      return { status: 409 };
    }
  };
}
