import type { Pool } from 'pg';

import { searchPublishedCatalogFoods } from '../food-catalog/catalog.ts';
import type { CatalogFoodRecord } from '../food-catalog/meal-nutrition.ts';
import { type KnowledgePassage, searchPublishedKnowledge } from '../knowledge/knowledge.ts';

export type AssistantMode = 'consultation' | 'comparison';

export interface AccountAssistantContext {
  readonly focuses: readonly string[];
  readonly explanationStyle: 'unset' | 'concise' | 'detailed';
  readonly reportedAllergens: readonly string[];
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

export interface ComparisonTable {
  readonly basisLabel: string;
  readonly leftLabel: string;
  readonly rightLabel: string;
  readonly rows: readonly {
    readonly metric: string;
    readonly leftValue: string;
    readonly rightValue: string;
  }[];
  readonly note: string;
}

export interface AuthorizedCitation {
  readonly citationKey: string;
  readonly kind: 'catalog' | 'knowledge';
  readonly title: string;
  readonly publisher: string;
  readonly version: string;
  readonly pageNumber: number | null;
  readonly excerpt: string;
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
  const { rows } = await pool.query<{
    focuses: string[];
    explanation_style: 'unset' | 'concise' | 'detailed';
    allergies: { status?: string; known?: string[]; custom?: string[] };
  }>('SELECT focuses, explanation_style, allergies FROM seporsee.accounts WHERE id = $1', [
    accountId,
  ]);
  const row = rows[0];
  const reportedAllergens =
    row?.allergies?.status === 'reported'
      ? [...(row.allergies.known ?? []), ...(row.allergies.custom ?? [])]
      : [];
  return {
    focuses: row?.focuses ?? [],
    explanationStyle: row?.explanation_style ?? 'unset',
    reportedAllergens,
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
    const { rows } = await pool.query<{
      id: string;
      title: string;
      portionSummary: string;
      energyKcal: string | null;
      proteinG: string | null;
      carbohydrateG: string | null;
      fatG: string | null;
      source: string;
      allergens: string[] | null;
      mediaExpired: boolean;
    }>(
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
    return {
      ok: true,
      context: {
        kind: 'journal',
        id: row.id,
        title: row.title,
        portionSummary: row.portionSummary,
        energyKcal: row.energyKcal,
        proteinG: row.proteinG,
        carbohydrateG: row.carbohydrateG,
        fatG: row.fatG,
        source: row.source,
        allergens: row.allergens ?? [],
        mediaExpired: row.mediaExpired,
      },
    };
  }

  if (ref.scanId) {
    const { rows } = await pool.query<{
      id: string;
      title: string;
      portionSummary: string;
      energyKcal: string | null;
      proteinG: string | null;
      carbohydrateG: string | null;
      fatG: string | null;
      source: string;
      allergens: string[] | null;
    }>(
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
      context: {
        kind: 'scan',
        id: row.id,
        title: row.title,
        portionSummary: row.portionSummary,
        energyKcal: row.energyKcal,
        proteinG: row.proteinG,
        carbohydrateG: row.carbohydrateG,
        fatG: row.fatG,
        source: row.source,
        allergens: row.allergens ?? [],
        mediaExpired: false,
      },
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

function formatMetric(value: number | null): string {
  if (value === null) return 'Tidak tersedia';
  return `~${String(value).replace('.', ',')}`;
}

function pickTwoCatalogFoods(
  candidates: readonly CatalogFoodRecord[],
  queryLower: string,
): [CatalogFoodRecord, CatalogFoodRecord] | undefined {
  const scored = candidates
    .map((item) => {
      const nameLower = item.name.toLowerCase();
      let score = 0;
      if (queryLower.includes(nameLower)) score += 10;
      for (const word of nameLower.split(/\s+/u)) {
        if (word.length >= 3 && queryLower.includes(word)) score += 3;
      }
      if (queryLower.includes('goreng') && item.preparation === 'fried') score += 5;
      if (queryLower.includes('rebus') && item.preparation === 'boiled') score += 5;
      if (queryLower.includes('mentah') && item.preparation === 'raw') score += 5;
      return { item, score };
    })
    .filter((entry) => entry.score > 0)
    .sort((a, b) => b.score - a.score);
  const first = scored[0]?.item;
  const second = scored.find((entry) => entry.item.id !== first?.id)?.item;
  return first && second ? [first, second] : undefined;
}

export async function buildCatalogComparison(
  pool: Pool,
  message: string,
): Promise<{
  readonly table: ComparisonTable | null;
  readonly allergens: readonly string[];
  readonly citations: readonly AuthorizedCitation[];
}> {
  const all = await searchPublishedCatalogFoods(pool, { limit: 50 });
  const pair = pickTwoCatalogFoods(all, message.toLowerCase());
  if (!pair) return { table: null, allergens: [], citations: [] };
  const [left, right] = pair;
  const allergens = [...new Set([...left.allergens, ...right.allergens])].sort();
  const note =
    [left.calculationNote, right.calculationNote].filter(Boolean).join(' ') ||
    'Perbandingan dinormalisasi per 100 g bagian dapat dimakan.';

  const table: ComparisonTable = {
    basisLabel: `Zat gizi / ${left.basisGrams} g`,
    leftLabel: left.name,
    rightLabel: right.name,
    rows: [
      {
        metric: 'Energi (kkal)',
        leftValue: formatMetric(left.energyKcal),
        rightValue: formatMetric(right.energyKcal),
      },
      {
        metric: 'Protein (g)',
        leftValue: formatMetric(left.proteinG),
        rightValue: formatMetric(right.proteinG),
      },
      {
        metric: 'Lemak (g)',
        leftValue: formatMetric(left.fatG),
        rightValue: formatMetric(right.fatG),
      },
      {
        metric: 'Karbohidrat (g)',
        leftValue: formatMetric(left.carbohydrateG),
        rightValue: formatMetric(right.carbohydrateG),
      },
    ],
    note,
  };

  const citationMap = new Map<string, AuthorizedCitation>();
  for (const item of [left, right]) {
    const key = `catalog:${item.sourceCode}:${item.sourceVersion}:${item.foodCode}`;
    citationMap.set(key, {
      citationKey: key,
      kind: 'catalog',
      title: item.sourceTitle,
      publisher: 'Kementerian Kesehatan RI',
      version: item.sourceVersion,
      pageNumber: null,
      excerpt: `${item.name} (${item.preparation}): ${item.energyKcal ?? '-'} kkal, protein ${item.proteinG ?? '-'} g, lemak ${item.fatG ?? '-'} g per ${item.basisGrams} g.`,
    });
  }
  return { table, allergens, citations: [...citationMap.values()] };
}

export async function searchAuthorizedKnowledge(
  pool: Pool,
  query: string,
): Promise<{
  readonly passages: readonly KnowledgePassage[];
  readonly citations: readonly AuthorizedCitation[];
}> {
  const passages = await searchPublishedKnowledge(pool, query, 4);
  const citations: AuthorizedCitation[] = passages.map((passage) => ({
    citationKey: passage.citationKey,
    kind: 'knowledge',
    title: passage.documentTitle,
    publisher: passage.publisher,
    version: passage.versionLabel,
    pageNumber: passage.pageNumber,
    excerpt: passage.excerpt.slice(0, 260),
  }));
  return { passages, citations };
}
