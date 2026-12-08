import type { Pool } from 'pg';

const batchSize = 200;

/**
 * Membersihkan satu batch (maksimal 200 baris per tabel) state autentikasi kedaluwarsa memakai `SKIP LOCKED`.
 * Menjaga OTP aktif, jendela rate limit berjalan, dan sesi yang masih berlaku agar tetap aman.
 */
export async function cleanupRegistrationBatch(pool: Pool) {
  const { rows } = await pool.query<{
    pending: number;
    replacements: number;
    rateLimits: number;
    loginLimits: number;
    passwordResets: number;
    sessions: number;
    deletionReceipts: number;
    googleChallenges: number;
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
    ), expired_login_limits AS (
      SELECT attempt_digest FROM seporsee.password_login_limits
      WHERE window_started_at <= statement_timestamp() - INTERVAL '15 minutes'
      ORDER BY window_started_at, attempt_digest LIMIT $1 FOR UPDATE SKIP LOCKED
    ), removed_login_limits AS (
      DELETE FROM seporsee.password_login_limits AS budget
      USING expired_login_limits WHERE budget.attempt_digest = expired_login_limits.attempt_digest
      RETURNING 1
    ), expired_password_resets AS (
      SELECT id FROM seporsee.password_resets WHERE expires_at <= statement_timestamp()
      ORDER BY expires_at, id LIMIT $1 FOR UPDATE SKIP LOCKED
    ), removed_password_resets AS (
      DELETE FROM seporsee.password_resets AS reset
      USING expired_password_resets WHERE reset.id = expired_password_resets.id RETURNING 1
    ), expired_sessions AS (
      SELECT id FROM seporsee.auth_sessions WHERE refresh_expires_at <= statement_timestamp()
      ORDER BY refresh_expires_at, id LIMIT $1 FOR UPDATE SKIP LOCKED
    ), removed_sessions AS (
      DELETE FROM seporsee.auth_sessions AS session
      USING expired_sessions WHERE session.id = expired_sessions.id RETURNING 1
    ), expired_deletions AS (
      SELECT id FROM seporsee.account_deletions WHERE expires_at <= statement_timestamp()
      ORDER BY expires_at, id LIMIT $1 FOR UPDATE SKIP LOCKED
    ), removed_deletions AS (
      DELETE FROM seporsee.account_deletions AS receipt
      USING expired_deletions WHERE receipt.id = expired_deletions.id RETURNING 1
    ), expired_google_challenges AS (
      SELECT id FROM seporsee.google_auth_challenges WHERE expires_at <= statement_timestamp()
      ORDER BY expires_at, id LIMIT $1 FOR UPDATE SKIP LOCKED
    ), removed_google_challenges AS (
      DELETE FROM seporsee.google_auth_challenges AS challenge
      USING expired_google_challenges WHERE challenge.id = expired_google_challenges.id RETURNING 1
    )
    SELECT (SELECT count(*)::int FROM removed_pending) AS pending,
      (SELECT count(*)::int FROM removed_replacements) AS replacements,
      (SELECT count(*)::int FROM removed_limits) AS "rateLimits",
      (SELECT count(*)::int FROM removed_login_limits) AS "loginLimits",
      (SELECT count(*)::int FROM removed_password_resets) AS "passwordResets",
      (SELECT count(*)::int FROM removed_sessions) AS sessions,
      (SELECT count(*)::int FROM removed_deletions) AS "deletionReceipts",
      (SELECT count(*)::int FROM removed_google_challenges) AS "googleChallenges"
    `,
    [batchSize],
  );
  return rows[0];
}
