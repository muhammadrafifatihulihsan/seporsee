/**
 * CLI pengirim satu batch antrean email pemulihan kata sandi (`pnpm api:deliver:password-resets`).
 * Menggunakan lease database agar banyak worker paralel tidak mengirim email duplikat.
 */
import { loadApiConfig } from '../config/env.ts';
import { createAuthEmailSender } from '../modules/auth/email-transport.ts';
import { deliverPasswordResetBatch } from '../modules/auth/password-recovery.ts';
import { createDatabasePool } from '../postgres/pool.ts';

try {
  const config = loadApiConfig();
  if (!config.database || !config.registrationOtpKey)
    throw new Error('Missing local recovery configuration');
  const pool = createDatabasePool(config.database);
  try {
    const counts = await deliverPasswordResetBatch(
      pool,
      config.registrationOtpKey,
      createAuthEmailSender(config.email, 'password-reset'),
    );
    console.info('Password reset delivery completed', counts);
    if (counts.claimed > counts.delivered) process.exitCode = 1;
  } finally {
    await pool.end();
  }
} catch {
  console.error(
    'Password reset delivery failed. Check local configuration, database access, and Mailpit.',
  );
  process.exitCode = 1;
}
