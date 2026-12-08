import type { Pool } from 'pg';

import { inTransaction } from '../../postgres/transaction.ts';
import { listJournalEntries } from '../journal/journal.ts';

interface DayTotals {
  date: string;
  entryCount: number;
  energyEntryCount: number;
  proteinEntryCount: number;
  carbohydrateEntryCount: number;
  fatEntryCount: number;
  energyKcal: string | null;
  proteinG: string | null;
  carbohydrateG: string | null;
  fatG: string | null;
}

/**
 * Membaca ringkasan gizi harian dan seri tren 7 hari dalam transaksi `REPEATABLE READ READ ONLY`.
 * Membedakan nilai terukur nol dari data kosong (`null`) memakai jumlah entri kontributor per zat gizi.
 */
export async function readHome(pool: Pool, accountId: string, timeZone: string) {
  return inTransaction(pool, async (client) => {
    // Ringkasan dan riwayat pendek dibaca dari cuplikan data yang sama.
    await client.query('SET TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY');
    const settings = await client.query<{ show_home_summary: boolean; date: string }>(
      `SELECT show_home_summary, to_char(timezone($2, transaction_timestamp())::date, 'YYYY-MM-DD') AS date
       FROM seporsee.accounts WHERE id = $1`,
      [accountId, timeZone],
    );
    const account = settings.rows[0];
    if (!account) return undefined;
    const { entries: latestEntries } = await listJournalEntries(client, accountId, 5);
    if (!account.show_home_summary)
      return { date: account.date, summary: null, trend: [], latestEntries };
    const { rows: trend } = await client.query<DayTotals>(
      `WITH totals AS (
         SELECT timezone($2, entry.consumed_at)::date AS date,
           count(*)::integer AS "entryCount",
           count(revision.result->'consumed'->>'energyKcal')::integer AS "energyEntryCount",
           count(revision.result->'consumed'->>'proteinG')::integer AS "proteinEntryCount",
           count(revision.result->'consumed'->>'carbohydrateG')::integer AS "carbohydrateEntryCount",
           count(revision.result->'consumed'->>'fatG')::integer AS "fatEntryCount",
           sum((revision.result->'consumed'->>'energyKcal')::numeric)::text AS "energyKcal",
           sum((revision.result->'consumed'->>'proteinG')::numeric)::text AS "proteinG",
           sum((revision.result->'consumed'->>'carbohydrateG')::numeric)::text AS "carbohydrateG",
           sum((revision.result->'consumed'->>'fatG')::numeric)::text AS "fatG"
         FROM seporsee.journal_entries AS entry
         JOIN seporsee.scan_revisions AS revision ON revision.scan_id = entry.scan_id AND revision.revision = entry.scan_revision
         WHERE entry.account_id = $1 AND entry.removed_at IS NULL
           AND entry.consumed_at >= (($3::date - 6)::timestamp AT TIME ZONE $2)
           AND entry.consumed_at < (($3::date + 1)::timestamp AT TIME ZONE $2)
         GROUP BY 1
       )
       SELECT to_char($3::date - offset_days, 'YYYY-MM-DD') AS date,
         COALESCE(totals."entryCount", 0) AS "entryCount",
         COALESCE(totals."energyEntryCount", 0) AS "energyEntryCount",
         COALESCE(totals."proteinEntryCount", 0) AS "proteinEntryCount",
         COALESCE(totals."carbohydrateEntryCount", 0) AS "carbohydrateEntryCount",
         COALESCE(totals."fatEntryCount", 0) AS "fatEntryCount",
         totals."energyKcal", totals."proteinG", totals."carbohydrateG", totals."fatG"
       FROM generate_series(6, 0, -1) AS offset_days
       LEFT JOIN totals ON totals.date = $3::date - offset_days
       ORDER BY offset_days DESC`,
      [accountId, timeZone, account.date],
    );
    return { date: account.date, summary: trend.at(-1) ?? null, trend, latestEntries };
  });
}
