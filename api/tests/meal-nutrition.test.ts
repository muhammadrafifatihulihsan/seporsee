import assert from 'node:assert/strict';
import test from 'node:test';

import {
  type CatalogFoodRecord,
  calculateMealNutrition,
} from '../src/modules/food-catalog/meal-nutrition.ts';

const nasi: CatalogFoodRecord = {
  id: '20000000-0000-4000-8000-000000000001',
  foodCode: 'NASI-PUTIH',
  name: 'Nasi Putih',
  aliases: ['nasi'],
  preparation: 'steamed',
  basisGrams: 100,
  ediblePortionRatio: 1,
  defaultServingGrams: 150,
  energyKcal: 180,
  carbohydrateG: 39.8,
  proteinG: 3,
  fatG: 0.3,
  fiberG: 0.4,
  sugarG: 0.1,
  sodiumMg: 2,
  allergens: [],
  calculationNote: 'Basis 100 g nasi matang.',
  sourceCode: 'TKPI_2020_SAMPLE',
  sourceVersion: '2020.1',
  sourceTitle: 'TKPI Kemenkes RI (Sampel Terkurasi)',
};

const ayamGoreng: CatalogFoodRecord = {
  id: '20000000-0000-4000-8000-000000000002',
  foodCode: 'AYAM-GORENG',
  name: 'Ayam Goreng',
  aliases: ['ayam'],
  preparation: 'fried',
  basisGrams: 100,
  ediblePortionRatio: 0.72,
  defaultServingGrams: 100,
  energyKcal: 260,
  carbohydrateG: 4.5,
  proteinG: 25,
  fatG: 16,
  fiberG: 0.2,
  sugarG: 0,
  sodiumMg: 320,
  allergens: [],
  calculationNote: 'Minyak goreng & kulit memengaruhi estimasi lemak.',
  sourceCode: 'TKPI_2020_SAMPLE',
  sourceVersion: '2020.1',
  sourceTitle: 'TKPI Kemenkes RI (Sampel Terkurasi)',
};

const partialItem: CatalogFoodRecord = {
  ...nasi,
  id: '20000000-0000-4000-8000-000000000090',
  foodCode: 'PARTIAL-TEST',
  name: 'Sayur Parsial',
  fiberG: null,
  sodiumMg: null,
};

test('kalkulasi hidangan memakai bagian dapat dimakan, rentang olahan, dan skala porsi deterministik', () => {
  const medium = calculateMealNutrition({
    portionSize: 'medium',
    cookingMethod: 'fried',
    components: [
      { grams: 150, catalog: nasi },
      { grams: 100, catalog: ayamGoreng },
    ],
  });
  assert.equal(medium.completeness, 'complete');
  assert.equal(medium.totalGrams, 250);
  // Nasi 150g * 1.8 = 270; Ayam 100g * 0.72 * 2.6 = 187.2 -> 457.2 kcal
  assert.equal(medium.consumed.energyKcal, '457.2');
  assert.equal(medium.energyRangeKcal?.min, '389');
  assert.equal(medium.energyRangeKcal?.max, '526');
  assert.equal(medium.sodiumLevel, 'moderate');
  assert.equal(medium.fiberLevel, 'low');

  const small = calculateMealNutrition({
    portionSize: 'small',
    cookingMethod: 'fried',
    components: [
      { grams: 150, catalog: nasi },
      { grams: 100, catalog: ayamGoreng },
    ],
  });
  assert.equal(small.totalGrams, 175);
  assert.equal(Number(small.consumed.energyKcal) < Number(medium.consumed.energyKcal), true);
});

test('kalkulasi hidangan membedakan nilai kosong parsial dari nol sebenarnya', () => {
  const result = calculateMealNutrition({
    portionSize: 'grams',
    portionGrams: 200,
    cookingMethod: 'boiled',
    components: [
      { grams: 100, catalog: partialItem },
      { grams: 100, customName: 'Bumbu rahasia' },
    ],
  });
  assert.equal(result.completeness, 'partial');
  assert.ok(result.missingNutrients.includes('energyKcal'));
  assert.equal(result.consumed.energyKcal, '180');
  assert.equal(result.energyRangeKcal, null);
  assert.ok(result.missingNutrients.includes('fibreG'));
  assert.equal(result.consumed.fibreG, undefined);
  assert.equal(result.fiberLevel, null);
  assert.equal(result.sodiumLevel, null);
});
