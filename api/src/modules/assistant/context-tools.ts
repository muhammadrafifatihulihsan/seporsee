import type { Pool } from 'pg';

export type AssistantMode = 'consultation' | 'comparison';

export interface ConfirmedPreference {
  readonly preferenceKey: string;
  readonly proposedValue: string;
}

export interface AccountAssistantContext {
  readonly focuses: readonly string[];
  readonly explanationStyle: 'unset' | 'concise' | 'detailed';
  readonly reportedAllergens: readonly string[];
  readonly confirmedPreferences: readonly ConfirmedPreference[];
}

export interface OwnedReferenceContext {
  readonly kind: 'scan' | 'journal';
  readonly id: string;
  readonly title: string;
  readonly portionSummary: string;
  readonly energyKcal: string | null;
  readonly proteinG: string | null;
  readonly carbohydrateG: string | null;
  readonly fatG: string | null;
  readonly source: string;
  readonly allergens: readonly string[];
  readonly mediaExpired: boolean;
}

export interface JournalPatternObservation {
  readonly hasSufficientEvidence: boolean;
  readonly entryCount14d: number;
  readonly sweetEntryCount14d: number;
  readonly summary: string | null;
}

export async function readAssistantAccountContext(
  pool: Pool,
  accountId: string,
): Promise<AccountAssistantContext> {
  const [accountRes, prefsRes] = await Promise.all([
    pool.query<{
      focuses: string[];
      explanation_style: 'unset' | 'concise' | 'detailed';
      allergies: { status?: string; known?: string[]; custom?: string[] };
    }>('SELECT focuses, explanation_style, allergies FROM seporsee.accounts WHERE id = $1', [
      accountId,
    ]),
    pool.query<ConfirmedPreference>(
      `SELECT preference_key AS "preferenceKey", proposed_value AS "proposedValue"
       FROM seporsee.assistant_preference_proposals
       WHERE account_id = $1 AND status = 'confirmed'
       ORDER BY resolved_at DESC LIMIT 10`,
      [accountId],
    ),
  ]);
  const row = accountRes.rows[0];
  const reportedAllergens =
    row?.allergies?.status === 'reported'
      ? [...(row.allergies.known ?? []), ...(row.allergies.custom ?? [])]
      : [];
  return {
    focuses: row?.focuses ?? [],
    explanationStyle: row?.explanation_style ?? 'unset',
    reportedAllergens,
    confirmedPreferences: prefsRes.rows,
  };
}

/** Membaca referensi scan atau jurnal milik pemanggil. Tetap tersedia walau foto server kedaluwarsa. */
export async function readOwnedReferenceContext(
  pool: Pool,
  accountId: string,
  ref: {
    readonly scanId?: string | null | undefined;
    readonly scanRevision?: number | null | undefined;
    readonly journalEntryId?: string | null | undefined;
  },
): Promise<{ ok: true; context: OwnedReferenceContext | null } | { ok: false }> {
  if (ref.journalEntryId) {
    const { rows } = await pool.query<Omit<OwnedReferenceContext, 'kind'>>(
      `SELECT entry.id,
         COALESCE(rev.label->>'productName', rev.meal->>'title', 'Sajian') AS title,
         COALESCE(rev.label->>'consumedServings', rev.meal->>'portionSummary', '') AS "portionSummary",
         rev.result->'consumed'->>'energyKcal' AS "energyKcal",
         rev.result->'consumed'->>'proteinG' AS "proteinG",
         rev.result->'consumed'->>'carbohydrateG' AS "carbohydrateG",
         rev.result->'consumed'->>'fatG' AS "fatG",
         COALESCE(rev.result->>'source', '') AS source,
         ARRAY(SELECT jsonb_array_elements_text(COALESCE(rev.result->'allergens', '[]'::jsonb))) AS allergens,
         (entry.photo_expires_at <= clock_timestamp() OR entry.media_deleted_at IS NOT NULL) AS "mediaExpired"
       FROM seporsee.journal_entries AS entry
       JOIN seporsee.scan_revisions AS rev
         ON rev.scan_id = entry.scan_id AND rev.revision = entry.scan_revision
       WHERE entry.account_id = $1 AND entry.id = $2`,
      [accountId, ref.journalEntryId],
    );
    const row = rows[0];
    if (!row) return { ok: false };
    return { ok: true, context: { ...row, kind: 'journal', allergens: row.allergens ?? [] } };
  }

  if (ref.scanId) {
    const { rows } = await pool.query<Omit<OwnedReferenceContext, 'kind' | 'mediaExpired'>>(
      `SELECT scan.id,
         COALESCE(rev.label->>'productName', rev.meal->>'title', 'Sajian') AS title,
         COALESCE(rev.label->>'consumedServings', rev.meal->>'portionSummary', '') AS "portionSummary",
         rev.result->'consumed'->>'energyKcal' AS "energyKcal",
         rev.result->'consumed'->>'proteinG' AS "proteinG",
         rev.result->'consumed'->>'carbohydrateG' AS "carbohydrateG",
         rev.result->'consumed'->>'fatG' AS "fatG",
         COALESCE(rev.result->>'source', '') AS source,
         ARRAY(SELECT jsonb_array_elements_text(COALESCE(rev.result->'allergens', '[]'::jsonb))) AS allergens
       FROM seporsee.scans AS scan
       JOIN seporsee.scan_revisions AS rev
         ON rev.scan_id = scan.id AND rev.revision = COALESCE($3::integer, scan.current_revision)
       WHERE scan.account_id = $1 AND scan.id = $2`,
      [accountId, ref.scanId, ref.scanRevision ?? null],
    );
    const row = rows[0];
    if (!row) return { ok: false };
    return {
      ok: true,
      context: { ...row, kind: 'scan', allergens: row.allergens ?? [], mediaExpired: false },
    };
  }

  return { ok: true, context: null };
}

/** Hanya melaporkan pola jurnal apabila tersedia minimal 3 catatan terkonfirmasi yang relevan. */
export async function readJournalPatterns(
  pool: Pool,
  accountId: string,
): Promise<JournalPatternObservation> {
  const { rows } = await pool.query<{ entryCount14d: number; sweetEntryCount14d: number }>(
    `SELECT count(*)::integer AS "entryCount14d",
       count(*) FILTER (
         WHERE COALESCE((rev.result->'consumed'->>'sugarG')::numeric, 0) >= 12
           OR lower(COALESCE(rev.label->>'productName', rev.meal->>'title', '')) LIKE '%manis%'
       )::integer AS "sweetEntryCount14d"
     FROM seporsee.journal_entries AS entry
     JOIN seporsee.scan_revisions AS rev
       ON rev.scan_id = entry.scan_id AND rev.revision = entry.scan_revision
     WHERE entry.account_id = $1 AND entry.removed_at IS NULL
       AND entry.consumed_at >= clock_timestamp() - INTERVAL '14 days'`,
    [accountId],
  );
  const row = rows[0] ?? { entryCount14d: 0, sweetEntryCount14d: 0 };
  const hasSufficientEvidence = row.sweetEntryCount14d >= 3;
  return {
    hasSufficientEvidence,
    entryCount14d: row.entryCount14d,
    sweetEntryCount14d: row.sweetEntryCount14d,
    summary: hasSufficientEvidence
      ? `Dalam 14 hari terakhir tercatat ${row.sweetEntryCount14d} dari ${row.entryCount14d} entri jurnal bernuansa manis atau bergula tinggi.`
      : null,
  };
}
