/**
 * Alat baca-saja (read-only) untuk menyusun tabel perbandingan dua pangan terkurasi per 100 g
 * dan mengambil potongan pengetahuan RAG berstatus `published` dengan nomor halaman sitasi.
 */
import type { Pool } from 'pg';

import { searchPublishedCatalogFoods } from '../food-catalog/catalog.ts';
import type { CatalogFoodRecord } from '../food-catalog/meal-nutrition.ts';
import { type KnowledgePassage, searchPublishedKnowledge } from '../knowledge/knowledge.ts';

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
  readonly kind: 'catalog' | 'knowledge' | 'web';
  readonly title: string;
  readonly publisher: string;
  readonly version: string;
  readonly pageNumber: number | null;
  readonly excerpt: string;
  readonly url?: string;
}

function formatMetric(value: number | null): string {
  return value === null ? 'Tidak tersedia' : `~${String(value).replace('.', ',')}`;
}

function pickTwoCatalogFoods(
  candidates: readonly CatalogFoodRecord[],
  queryLower: string,
): [CatalogFoodRecord, CatalogFoodRecord] | undefined {
  const scored = candidates
    .map((item) => {
      const nameLower = item.name.toLowerCase();
      let score = queryLower.includes(nameLower) ? 10 : 0;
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
