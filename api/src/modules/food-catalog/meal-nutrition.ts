import type { Nutrients } from '../scans/label-nutrition.ts';

export const portionSizes = ['small', 'medium', 'large', 'grams'] as const;
export type PortionSize = (typeof portionSizes)[number];

export const cookingMethods = ['fried', 'boiled', 'grilled', 'sauteed'] as const;
export type CookingMethod = (typeof cookingMethods)[number];

export const catalogPreparations = [
  'raw',
  'boiled',
  'fried',
  'grilled',
  'sauteed',
  'steamed',
  'ready',
] as const;
export type CatalogPreparation = (typeof catalogPreparations)[number];

export interface CatalogFoodRecord {
  readonly id: string;
  readonly foodCode: string;
  readonly name: string;
  readonly aliases: readonly string[];
  readonly preparation: CatalogPreparation;
  readonly basisGrams: number;
  readonly ediblePortionRatio: number;
  readonly defaultServingGrams: number;
  readonly energyKcal: number | null;
  readonly carbohydrateG: number | null;
  readonly proteinG: number | null;
  readonly fatG: number | null;
  readonly fiberG: number | null;
  readonly sugarG: number | null;
  readonly sodiumMg: number | null;
  readonly allergens: readonly string[];
  readonly calculationNote: string | null;
  readonly sourceCode: string;
  readonly sourceVersion: string;
  readonly sourceTitle: string;
}

export interface MealComponentInput {
  readonly catalogItemId?: string | undefined;
  readonly customName?: string | undefined;
  readonly preparation: CatalogPreparation;
  readonly grams: number;
}

export interface MealCalculationResult {
  readonly source: string;
  readonly calculationVersion: 1;
  readonly completeness: 'complete' | 'partial';
  readonly totalGrams: number;
  readonly portionSummary: string;
  readonly consumed: Nutrients;
  readonly energyRangeKcal: { readonly min: string; readonly max: string } | null;
  readonly variationLabel: string;
  readonly fiberLevel: 'low' | 'adequate' | 'high' | null;
  readonly sodiumLevel: 'low' | 'moderate' | 'high' | null;
  readonly missingNutrients: readonly string[];
  readonly allergens: readonly string[];
  readonly calculationNotes: readonly string[];
  readonly sources: readonly {
    readonly code: string;
    readonly version: string;
    readonly title: string;
  }[];
}

const PORTION_MULTIPLIERS: Record<Exclude<PortionSize, 'grams'>, number> = {
  small: 0.7,
  medium: 1.0,
  large: 1.35,
};

const PORTION_LABELS: Record<Exclude<PortionSize, 'grams'>, string> = {
  small: 'Kecil',
  medium: 'Sedang',
  large: 'Besar',
};

const COOKING_LABELS: Record<CookingMethod, string> = {
  fried: 'Digoreng',
  boiled: 'Direbus',
  grilled: 'Dipanggang',
  sauteed: 'Ditumis',
};

const NUTRIENT_KEYS = [
  ['energyKcal', 'energyKcal'],
  ['carbohydrateG', 'carbohydrateG'],
  ['proteinG', 'proteinG'],
  ['fatG', 'fatG'],
  ['fiberG', 'fibreG'],
  ['sugarG', 'sugarG'],
  ['sodiumMg', 'sodiumMg'],
] as const;

function formatAmount(value: number) {
  const rounded = Math.round(value * 10) / 10;
  return Object.is(rounded, -0) ? '0' : String(rounded);
}

/**
 * Menghitung estimasi gizi hidangan secara deterministik dari komponen yang telah dikonfirmasi
 * pengguna dan rekaman katalog terkurasi. Nilai hilang tidak pernah diubah menjadi nol.
 */
export function calculateMealNutrition(input: {
  readonly portionSize: PortionSize;
  readonly portionGrams?: number | undefined;
  readonly cookingMethod: CookingMethod;
  readonly components: readonly {
    readonly grams: number;
    readonly catalog?: CatalogFoodRecord | undefined;
    readonly customName?: string | undefined;
  }[];
}): MealCalculationResult {
  const rawTotal = input.components.reduce((sum, item) => sum + item.grams, 0);
  const scale =
    input.portionSize === 'grams'
      ? input.portionGrams && rawTotal > 0
        ? input.portionGrams / rawTotal
        : 1
      : PORTION_MULTIPLIERS[input.portionSize];
  const totalGrams = Math.round(rawTotal * scale);

  const sums: Partial<Record<(typeof NUTRIENT_KEYS)[number][0], number>> = {};
  const missingSet = new Set<string>();
  const allergens = new Set<string>();
  const notes = new Set<string>();
  const sourceMap = new Map<string, { code: string; version: string; title: string }>();
  let unmatchedComponents = 0;

  for (const component of input.components) {
    const scaledGrams = component.grams * scale;
    const item = component.catalog;
    if (!item) {
      unmatchedComponents += 1;
      continue;
    }
    const edibleGrams = scaledGrams * item.ediblePortionRatio;
    const factor = edibleGrams / item.basisGrams;
    sourceMap.set(`${item.sourceCode}@${item.sourceVersion}`, {
      code: item.sourceCode,
      version: item.sourceVersion,
      title: item.sourceTitle,
    });
    for (const allergen of item.allergens) allergens.add(allergen);
    if (item.calculationNote) notes.add(item.calculationNote);
    for (const [sourceKey, targetKey] of NUTRIENT_KEYS) {
      const value = item[sourceKey];
      if (value === null) {
        missingSet.add(targetKey);
      } else {
        sums[sourceKey] = (sums[sourceKey] ?? 0) + value * factor;
      }
    }
  }

  const consumed: Partial<Record<(typeof NUTRIENT_KEYS)[number][1], string>> = {};
  for (const [sourceKey, targetKey] of NUTRIENT_KEYS) {
    const total = sums[sourceKey];
    if (total !== undefined) consumed[targetKey] = formatAmount(total);
  }

  const variance =
    input.cookingMethod === 'fried' ? 0.15 : input.cookingMethod === 'sauteed' ? 0.12 : 0.1;
  const energyValue = sums.energyKcal;
  const energyRangeKcal =
    energyValue !== undefined
      ? {
          min: String(Math.max(0, Math.round(energyValue * (1 - variance)))),
          max: String(Math.round(energyValue * (1 + variance))),
        }
      : null;

  const fiber = sums.fiberG;
  const fiberLevel =
    fiber === undefined ? null : fiber < 2 ? 'low' : fiber <= 6 ? 'adequate' : 'high';
  const sodium = sums.sodiumMg;
  const sodiumLevel =
    sodium === undefined ? null : sodium < 200 ? 'low' : sodium <= 600 ? 'moderate' : 'high';

  const completeness =
    unmatchedComponents === 0 && missingSet.size === 0 && sourceMap.size > 0
      ? 'complete'
      : 'partial';
  if (unmatchedComponents > 0) {
    notes.add('Sebagian komponen belum memiliki padanan katalog sehingga hasil bersifat parsial.');
  }
  const sources = [...sourceMap.values()];
  const portionLabel =
    input.portionSize === 'grams'
      ? `${totalGrams} g`
      : `Porsi ${PORTION_LABELS[input.portionSize].toLowerCase()} (~${totalGrams} g)`;

  return {
    source: sources[0]?.title ?? 'Estimasi parsial tanpa padanan katalog',
    calculationVersion: 1,
    completeness,
    totalGrams,
    portionSummary: `${portionLabel} · ${COOKING_LABELS[input.cookingMethod]}`,
    consumed,
    energyRangeKcal,
    variationLabel:
      input.cookingMethod === 'fried' || input.cookingMethod === 'sauteed'
        ? 'Variasi olah sedang'
        : 'Variasi olah ringan',
    fiberLevel,
    sodiumLevel,
    missingNutrients: [...missingSet],
    allergens: [...allergens].sort(),
    calculationNotes: [...notes],
    sources,
  };
}
