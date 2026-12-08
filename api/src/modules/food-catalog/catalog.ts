import type { Pool } from 'pg';

import type { CatalogFoodRecord, CatalogPreparation } from './meal-nutrition.ts';

interface CatalogRow {
  readonly id: string;
  readonly foodCode: string;
  readonly name: string;
  readonly aliases: string[];
  readonly preparation: CatalogPreparation;
  readonly basisGrams: string;
  readonly ediblePortionRatio: string;
  readonly defaultServingGrams: string;
  readonly energyKcal: string | null;
  readonly carbohydrateG: string | null;
  readonly proteinG: string | null;
  readonly fatG: string | null;
  readonly fiberG: string | null;
  readonly sugarG: string | null;
  readonly sodiumMg: string | null;
  readonly allergens: string[];
  readonly calculationNote: string | null;
  readonly sourceCode: string;
  readonly sourceVersion: string;
  readonly sourceTitle: string;
}

const selectColumns = `item.id, item.food_code AS "foodCode", item.name, item.aliases,
  item.preparation, item.basis_grams::text AS "basisGrams",
  item.edible_portion_ratio::text AS "ediblePortionRatio",
  item.default_serving_grams::text AS "defaultServingGrams",
  item.energy_kcal::text AS "energyKcal", item.carbohydrate_g::text AS "carbohydrateG",
  item.protein_g::text AS "proteinG", item.fat_g::text AS "fatG",
  item.fiber_g::text AS "fiberG", item.sugar_g::text AS "sugarG",
  item.sodium_mg::text AS "sodiumMg", item.allergens,
  item.calculation_note AS "calculationNote",
  source.code AS "sourceCode", source.version AS "sourceVersion", source.title AS "sourceTitle"`;

function toNumber(value: string | null): number | null {
  return value === null ? null : Number(value);
}

function mapCatalogRow(row: CatalogRow): CatalogFoodRecord {
  return {
    id: row.id,
    foodCode: row.foodCode,
    name: row.name,
    aliases: row.aliases,
    preparation: row.preparation,
    basisGrams: Number(row.basisGrams),
    ediblePortionRatio: Number(row.ediblePortionRatio),
    defaultServingGrams: Number(row.defaultServingGrams),
    energyKcal: toNumber(row.energyKcal),
    carbohydrateG: toNumber(row.carbohydrateG),
    proteinG: toNumber(row.proteinG),
    fatG: toNumber(row.fatG),
    fiberG: toNumber(row.fiberG),
    sugarG: toNumber(row.sugarG),
    sodiumMg: toNumber(row.sodiumMg),
    allergens: row.allergens,
    calculationNote: row.calculationNote,
    sourceCode: row.sourceCode,
    sourceVersion: row.sourceVersion,
    sourceTitle: row.sourceTitle,
  };
}

/** Hanya membaca katalog berstatus published agar draf dan versi dicabut tidak pernah tampil. */
export async function searchPublishedCatalogFoods(
  pool: Pick<Pool, 'query'>,
  options: {
    readonly query?: string | undefined;
    readonly preparation?: CatalogPreparation | undefined;
    readonly limit?: number | undefined;
  },
): Promise<CatalogFoodRecord[]> {
  const limit = Math.min(Math.max(options.limit ?? 20, 1), 50);
  const cleaned = options.query?.trim() ?? '';
  if (!cleaned) {
    const { rows } = await pool.query<CatalogRow>(
      `SELECT ${selectColumns}
       FROM seporsee.food_catalog_items AS item
       JOIN seporsee.catalog_sources AS source ON source.id = item.source_id
       WHERE source.status = 'published'
         AND ($1::text IS NULL OR item.preparation = $1)
       ORDER BY item.name ASC, item.preparation ASC LIMIT $2`,
      [options.preparation ?? null, limit],
    );
    return rows.map(mapCatalogRow);
  }
  const { rows } = await pool.query<CatalogRow>(
    `SELECT ${selectColumns}
     FROM seporsee.food_catalog_items AS item
     JOIN seporsee.catalog_sources AS source ON source.id = item.source_id
     WHERE source.status = 'published'
       AND ($2::text IS NULL OR item.preparation = $2)
       AND (
         item.search_vector @@ plainto_tsquery('simple', $1)
         OR lower(item.name) LIKE '%' || lower($1) || '%'
         OR lower(item.search_aliases) LIKE '%' || lower($1) || '%'
       )
     ORDER BY ts_rank_cd(item.search_vector, plainto_tsquery('simple', $1)) DESC, item.name ASC
     LIMIT $3`,
    [cleaned, options.preparation ?? null, limit],
  );
  return rows.map(mapCatalogRow);
}

export async function findPublishedCatalogItemsByIds(
  pool: Pick<Pool, 'query'>,
  ids: readonly string[],
): Promise<Map<string, CatalogFoodRecord>> {
  if (ids.length === 0) return new Map();
  const { rows } = await pool.query<CatalogRow>(
    `SELECT ${selectColumns}
     FROM seporsee.food_catalog_items AS item
     JOIN seporsee.catalog_sources AS source ON source.id = item.source_id
     WHERE source.status = 'published' AND item.id = ANY($1::uuid[])`,
    [ids],
  );
  return new Map(rows.map((row) => [row.id, mapCatalogRow(row)]));
}
