/**
 * Kalkulator gizi label pangan kemasan deterministik berbasis aritmetika `BigInt` (skala 1.000).
 * Mengonversi basis `serving`, `100g`, dan `100ml` tanpa pembulatan antara, lalu membulatkan half-up
 * ke 3 angka desimal sambil mempertahankan perbedaan antara nol terukur (`"0"`) dan nilai kosong.
 */
export const nutrientFields = [
  'energyKcal',
  'proteinG',
  'carbohydrateG',
  'fatG',
  'saturatedFatG',
  'sugarG',
  'fibreG',
  'sodiumMg',
  'saltG',
] as const;

export const decimalPattern = '^(?:0|[1-9][0-9]{0,3})(?:\\.[0-9]{1,3})?$';
const validDecimal = new RegExp(decimalPattern, 'u');
const scale = 1_000n;
type Nutrient = (typeof nutrientFields)[number];
export type Nutrients = Partial<Record<Nutrient, string>>;
export const labelCategories = ['drink', 'snack', 'meal', 'other'] as const;

export interface LabelInput {
  readonly productName: string;
  readonly category?: (typeof labelCategories)[number];
  readonly description?: string;
  readonly basis: 'serving' | '100g' | '100ml';
  readonly servingSize: { readonly amount: string; readonly unit: 'g' | 'ml' };
  readonly packageServings?: string;
  readonly consumedServings: string;
  readonly nutrients: Nutrients;
}

function parseDecimal(value: string) {
  const [integer = '', fraction = ''] = value.split('.');
  return BigInt(integer) * scale + BigInt(fraction.padEnd(3, '0'));
}

function formatDecimal(value: bigint) {
  const fraction = (value % scale).toString().padStart(3, '0').replace(/0+$/u, '');
  return fraction ? `${value / scale}.${fraction}` : String(value / scale);
}

function multiply(nutrients: Nutrients, numerator: bigint, denominator: bigint) {
  const values: Nutrients = {};
  for (const key of nutrientFields) {
    const value = nutrients[key];
    if (value !== undefined) {
      values[key] = formatDecimal(
        (parseDecimal(value) * numerator + denominator / 2n) / denominator,
      );
    }
  }
  return values;
}

export function calculateLabel(label: LabelInput) {
  const amounts = Object.values(label.nutrients);
  if (!amounts.length || !amounts.every((value) => validDecimal.test(value))) return undefined;
  if (!validDecimal.test(label.servingSize.amount) || !validDecimal.test(label.consumedServings))
    return undefined;
  if (label.packageServings !== undefined && !validDecimal.test(label.packageServings))
    return undefined;
  const serving = parseDecimal(label.servingSize.amount);
  const consumed = parseDecimal(label.consumedServings);
  const packageCount =
    label.packageServings === undefined ? undefined : parseDecimal(label.packageServings);
  if (!serving || !consumed || packageCount === 0n) return undefined;
  if (label.basis !== 'serving' && label.basis !== `100${label.servingSize.unit}`) return undefined;

  const servingNumerator = label.basis === 'serving' ? 1n : serving;
  const servingDenominator = label.basis === 'serving' ? 1n : 100n * scale;
  // Hitung setiap total dari angka sumber agar pembulatan per sajian tidak ikut terakumulasi.
  return {
    source: 'user-confirmed-label',
    calculationVersion: 1,
    perServing: multiply(label.nutrients, servingNumerator, servingDenominator),
    perPackage:
      packageCount === undefined
        ? null
        : multiply(label.nutrients, servingNumerator * packageCount, servingDenominator * scale),
    consumed: multiply(label.nutrients, servingNumerator * consumed, servingDenominator * scale),
  };
}
