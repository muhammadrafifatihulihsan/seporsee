import { fileURLToPath } from 'node:url';

import { type ApiConfig, loadApiConfig } from '../config/env.ts';
import { extractSafeErrorCode } from '../http/errors.ts';
import { createAuthEmailSender } from '../modules/auth/email-transport.ts';
import { deliverPasswordResetBatch } from '../modules/auth/password-recovery.ts';
import { cleanupRegistrationBatch } from '../modules/auth/registration-cleanup.ts';
import { cleanupMediaBatch } from '../modules/media/media.ts';
import { createS3Storage } from '../plugins/s3-storage.ts';
import { createDatabasePool } from '../postgres/pool.ts';

const RESET_INTERVAL_MS = 30_000;
const CLEANUP_INTERVAL_MS = 5 * 60_000;

/**
 * Menjalankan seluruh pekerjaan latar belakang (kirim reset sandi, bersihkan sesi/OTP,
 * bersihkan foto 10 hari) secara aman dengan shutdown teratur untuk lokal maupun produksi.
 */
export function startBackgroundWorker(config: ApiConfig) {
  if (!config.database) throw new Error('DATABASE_URL is required to run background jobs');
  const pool = createDatabasePool(config.database);
  const storage = config.s3 ? createS3Storage(config.s3, config.s3.mediaBucket) : undefined;
  const resetMailer = createAuthEmailSender(config.email, 'password-reset');
  let stopped = false;
  let runningReset = false;
  let runningCleanup = false;

  async function runResetTick() {
    if (stopped || runningReset || !config.registrationOtpKey) return;
    runningReset = true;
    try {
      const result = await deliverPasswordResetBatch(pool, config.registrationOtpKey, resetMailer);
      if (result.claimed > 0) console.info('Worker: password reset batch', result);
    } catch (error) {
      console.warn('Worker: password reset tick failed', {
        errorCode: extractSafeErrorCode(error),
      });
    } finally {
      runningReset = false;
    }
  }

  async function runCleanupTick() {
    if (stopped || runningCleanup) return;
    runningCleanup = true;
    try {
      const auth = await cleanupRegistrationBatch(pool);
      const media = storage ? await cleanupMediaBatch(pool, storage) : undefined;
      console.info('Worker: cleanup batch', { auth, media: media ?? 's3-disabled' });
    } catch (error) {
      console.warn('Worker: cleanup tick failed', {
        errorCode: extractSafeErrorCode(error),
      });
    } finally {
      runningCleanup = false;
    }
  }

  const resetTimer = setInterval(() => void runResetTick(), RESET_INTERVAL_MS);
  const cleanupTimer = setInterval(() => void runCleanupTick(), CLEANUP_INTERVAL_MS);
  resetTimer.unref();
  cleanupTimer.unref();
  void runResetTick();
  void runCleanupTick();

  return async function stop() {
    stopped = true;
    clearInterval(resetTimer);
    clearInterval(cleanupTimer);
    await pool.end();
  };
}

const isEntrypoint =
  process.argv[1] !== undefined && fileURLToPath(import.meta.url) === process.argv[1];

if (isEntrypoint) {
  const stop = startBackgroundWorker(loadApiConfig());
  console.info('seporsee background worker started');
  for (const signal of ['SIGINT', 'SIGTERM'] as const) {
    process.once(signal, () => {
      void stop().finally(() => process.exit(0));
    });
  }
}
