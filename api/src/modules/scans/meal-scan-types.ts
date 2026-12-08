/** Tipe data dan pemformat respons pemindaian hidangan (kandidat komponen, porsi, dan hasil kalkulasi gizi). */
import type {
  CookingMethod,
  MealCalculationResult,
  MealComponentInput,
  PortionSize,
} from '../food-catalog/meal-nutrition.ts';
import type { MealCandidate } from './vision-provider.ts';

export interface MealDraftInput {
  readonly portionSize: PortionSize;
  readonly portionGrams?: number | undefined;
  readonly cookingMethod: CookingMethod;
  readonly description?: string | undefined;
  readonly mediaId?: string | undefined;
}

export interface MealConfirmationInput {
  readonly title: string;
  readonly portionSize: PortionSize;
  readonly portionGrams?: number | undefined;
  readonly cookingMethod: CookingMethod;
  readonly description?: string | undefined;
  readonly components: readonly MealComponentInput[];
}

export interface StoredMealPayload {
  readonly title: string;
  readonly portionSize: PortionSize;
  readonly portionGrams?: number | undefined;
  readonly portionSummary: string;
  readonly cookingMethod: CookingMethod;
  readonly description?: string | undefined;
  readonly components: readonly MealComponentInput[];
}

export interface MealScanRow {
  readonly scanId: string;
  readonly revision: number;
  readonly mediaId: string | null;
  readonly meal: StoredMealPayload;
  readonly candidates: readonly MealCandidate[] | null;
  readonly result: MealCalculationResult | null;
}

export function formatMealScan(row: MealScanRow) {
  return {
    scanId: row.scanId,
    revision: row.revision,
    kind: 'meal' as const,
    status: row.result ? ('confirmed' as const) : ('needs_confirmation' as const),
    mediaId: row.mediaId,
    meal: row.meal,
    candidates: row.candidates ?? [],
    result: row.result,
  };
}
