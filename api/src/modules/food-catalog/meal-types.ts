/**
 * Kontrak tipe domain untuk katalog pangan terkurasi dan perhitungan estimasi gizi hidangan
 * (skala porsi, cara olah, rasio bagian dapat dimakan, serta satuan gram/kkal/mg).
 */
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
  readonly calculationVersion: 1 | 2;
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
