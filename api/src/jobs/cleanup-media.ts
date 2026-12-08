/**
 * CLI pembersihan satu batch media privat (`pnpm api:cleanup:media`).
 * Menghapus objek S3/R2 yang melewati retensi 10 hari dan menuntaskan penghapusan akun tertunda.
 */
import { loadDatabaseConnection } from '../config/database.ts';
import { loadS3Config } from '../config/s3.ts';
import { cleanupMediaBatch } from '../modules/media/media.ts';
import { createS3Storage } from '../plugins/s3-storage.ts';
import { createDatabasePool } from '../postgres/pool.ts';

try {
  const connection = loadDatabaseConnection('DATABASE_URL', process.env);
  const s3 = loadS3Config(process.env);
  if (!connection || !s3) {
    throw new Error('Set DATABASE_URL and S3 storage variables to run media cleanup');
  }
  const pool = createDatabasePool(connection);
  const storage = createS3Storage(s3, s3.mediaBucket);
  try {
    const counts = await cleanupMediaBatch(pool, storage);
    console.info('Media cleanup completed', counts);
  } finally {
    await pool.end();
  }
} catch {
  console.error('Media cleanup failed. Check database, S3 configuration, migrations, and grants.');
  process.exitCode = 1;
}
