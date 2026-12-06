/**
 * CLI pembersihan satu batch state autentikasi kedaluwarsa (`pnpm api:cleanup:registration`).
 * Memangkas OTP pendaftaran, batas laju lama, token reset sandi, dan sesi yang telah berakhir.
 */
import { loadDatabaseConnection } from '../config/database.ts';
import { cleanupRegistrationBatch } from '../modules/auth/registration-cleanup.ts';
import { createDatabasePool } from '../postgres/pool.ts';

try {
  const connection = loadDatabaseConnection('DATABASE_URL', process.env);
  if (!connection) throw new Error('Missing database connection');
  const pool = createDatabasePool(connection);
  try {
    const counts = await cleanupRegistrationBatch(pool);
    console.info('Registration cleanup completed', counts);
  } finally {
    await pool.end();
  }
} catch {
  console.error(
    'Registration cleanup failed. Check the database connection, migrations, and grants.',
  );
  process.exitCode = 1;
}
