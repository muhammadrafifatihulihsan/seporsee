import { timingSafeEqual } from 'node:crypto';
import type { Pool } from 'pg';

export interface EmailReplacement {
  readonly operationId: string;
  readonly challengeId: string;
  readonly email?: string;
}

export type ReplacementResult =
  | {
      status: 202;
      challengeId: string;
      email: string;
      expiresAt: string;
      resendAvailableAt: string;
    }
  | { status: 400 | 409 | 429 | 503 };

export interface ReplacementReservation {
  readonly request_digest: Buffer;
  readonly replacement_id: string;
  readonly destination: string;
  readonly state: 'sending' | 'completed' | 'failed' | 'conflict';
  readonly expires_at: Date | null;
}

/** Membaca status reservasi operasi kirim ulang atau ganti alamat berdasarkan `operationId`. */
export async function readReplacementOperation(db: Pick<Pool, 'query'>, operationId: string) {
  const { rows } = await db.query<ReplacementReservation>(
    `SELECT request_digest, replacement_id, destination, state, expires_at
     FROM seporsee.email_registration_replacements WHERE operation_id = $1`,
    [operationId],
  );
  return rows[0];
}

/** Memformat tanda terima operasi idempoten; menolak 409 jika payload berbeda untuk `operationId` yang sama. */
export function formatReplacementReceipt(
  operation: ReplacementReservation,
  digest: Buffer,
): ReplacementResult {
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

/** Menandai operasi penggantian yang sedang berjalan menjadi gagal atau konflik secara aman. */
export async function endReplacementOperation(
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
