import type { Pool } from 'pg';

const batchSize = 200;

export async function cleanupRegistrationBatch(pool: Pool) {
  const { rows } = await pool.query<{
    pending: number;
    replacements: number;
    rateLimits: number;
  }>(
    `
    WITH expired_pending AS (
      SELECT id FROM seporsee.pending_email_registrations
      WHERE consent_accepted_at <= statement_timestamp() - INTERVAL '1 hour'
        AND expires_at <= statement_timestamp()
      ORDER BY consent_accepted_at, id LIMIT $1 FOR UPDATE SKIP LOCKED
    ), removed_pending AS (
      DELETE FROM seporsee.pending_email_registrations AS pending
      USING expired_pending WHERE pending.id = expired_pending.id RETURNING 1
    ), expired_replacements AS (
      SELECT operation_id FROM seporsee.email_registration_replacements
      WHERE reserved_at <= statement_timestamp() - INTERVAL '1 hour'
      ORDER BY reserved_at, operation_id LIMIT $1 FOR UPDATE SKIP LOCKED
    ), removed_replacements AS (
      DELETE FROM seporsee.email_registration_replacements AS replacement
      USING expired_replacements WHERE replacement.operation_id = expired_replacements.operation_id
      RETURNING 1
    ), expired_limits AS (
      SELECT origin_digest FROM seporsee.registration_rate_limits
      WHERE window_started_at < date_trunc('hour', statement_timestamp())
      ORDER BY window_started_at, origin_digest LIMIT $1 FOR UPDATE SKIP LOCKED
    ), removed_limits AS (
      DELETE FROM seporsee.registration_rate_limits AS budget
      USING expired_limits WHERE budget.origin_digest = expired_limits.origin_digest RETURNING 1
    )
    SELECT (SELECT count(*)::int FROM removed_pending) AS pending,
      (SELECT count(*)::int FROM removed_replacements) AS replacements,
      (SELECT count(*)::int FROM removed_limits) AS "rateLimits"
    `,
    [batchSize],
  );
  return rows[0];
}
