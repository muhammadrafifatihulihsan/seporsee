import type { Pool, PoolClient } from 'pg';

/**
 * Menjalankan pekerjaan database secara atomik dalam satu transaksi PostgreSQL (`BEGIN` / `COMMIT`).
 * Jika `ROLLBACK` gagal saat terjadi kesalahan, koneksi dibuang dari pool agar tidak meninggalkan state rusak.
 */
export async function inTransaction<T>(
  pool: Pool,
  work: (client: PoolClient) => Promise<T>,
): Promise<T> {
  const client = await pool.connect();
  let discard = false;
  try {
    await client.query('BEGIN');
    const result = await work(client);
    await client.query('COMMIT');
    return result;
  } catch (error) {
    try {
      await client.query('ROLLBACK');
    } catch {
      discard = true;
    }
    throw error;
  } finally {
    client.release(discard);
  }
}
