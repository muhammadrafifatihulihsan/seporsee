/** Skema JSON Schema / OpenAPI untuk draf, konfirmasi, dan respons pemindaian hidangan siap santap. */
import {
  catalogPreparations,
  cookingMethods,
  portionSizes,
} from '../food-catalog/meal-nutrition.ts';
import { nutrientFields } from './label-nutrition.ts';

const uuid = { type: 'string', format: 'uuid' };
export const nutrientTotalsSchema = {
  type: 'object',
  additionalProperties: false,
  properties: Object.fromEntries(nutrientFields.map((key) => [key, { type: 'string' }])),
};

export const mealDraftSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['portionSize', 'cookingMethod'],
  properties: {
    portionSize: { type: 'string', enum: portionSizes },
    portionGrams: { type: 'number', minimum: 1, maximum: 5_000 },
    cookingMethod: { type: 'string', enum: cookingMethods },
    description: { type: 'string', maxLength: 500 },
    mediaId: uuid,
  },
};

const mealComponentSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['preparation', 'grams'],
  properties: {
    catalogItemId: uuid,
    customName: { type: 'string', minLength: 1, maxLength: 120, pattern: '\\S' },
    preparation: { type: 'string', enum: catalogPreparations },
    grams: { type: 'number', minimum: 1, maximum: 5_000 },
  },
};

export const mealConfirmSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['title', 'portionSize', 'cookingMethod', 'components'],
  properties: {
    title: { type: 'string', minLength: 1, maxLength: 200, pattern: '\\S' },
    portionSize: { type: 'string', enum: portionSizes },
    portionGrams: { type: 'number', minimum: 1, maximum: 5_000 },
    cookingMethod: { type: 'string', enum: cookingMethods },
    description: { type: 'string', maxLength: 500 },
    components: { type: 'array', minItems: 1, maxItems: 20, items: mealComponentSchema },
  },
};

const mealResultSchema = {
  type: 'object',
  nullable: true,
  additionalProperties: false,
  required: [
    'source',
    'calculationVersion',
    'completeness',
    'totalGrams',
    'portionSummary',
    'consumed',
    'energyRangeKcal',
    'variationLabel',
    'fiberLevel',
    'sodiumLevel',
    'missingNutrients',
    'allergens',
    'calculationNotes',
    'sources',
  ],
  properties: {
    source: { type: 'string' },
    calculationVersion: { type: 'integer' },
    completeness: { type: 'string', enum: ['complete', 'partial'] },
    totalGrams: { type: 'number' },
    portionSummary: { type: 'string' },
    consumed: nutrientTotalsSchema,
    energyRangeKcal: {
      type: 'object',
      nullable: true,
      additionalProperties: false,
      required: ['min', 'max'],
      properties: { min: { type: 'string' }, max: { type: 'string' } },
    },
    variationLabel: { type: 'string' },
    fiberLevel: { type: 'string', enum: ['low', 'adequate', 'high', null], nullable: true },
    sodiumLevel: { type: 'string', enum: ['low', 'moderate', 'high', null], nullable: true },
    missingNutrients: { type: 'array', items: { type: 'string' } },
    allergens: { type: 'array', items: { type: 'string' } },
    calculationNotes: { type: 'array', items: { type: 'string' } },
    sources: {
      type: 'array',
      items: {
        type: 'object',
        additionalProperties: false,
        required: ['code', 'version', 'title'],
        properties: {
          code: { type: 'string' },
          version: { type: 'string' },
          title: { type: 'string' },
        },
      },
    },
  },
};

export const mealScanSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['scanId', 'revision', 'kind', 'status', 'mediaId', 'meal', 'candidates', 'result'],
  properties: {
    scanId: uuid,
    revision: { type: 'integer' },
    kind: { type: 'string', enum: ['meal'] },
    status: { type: 'string', enum: ['needs_confirmation', 'confirmed'] },
    mediaId: { ...uuid, nullable: true },
    meal: {
      type: 'object',
      additionalProperties: false,
      required: ['title', 'portionSize', 'portionSummary', 'cookingMethod', 'components'],
      properties: {
        title: { type: 'string' },
        portionSize: { type: 'string', enum: portionSizes },
        portionGrams: { type: 'number' },
        portionSummary: { type: 'string' },
        cookingMethod: { type: 'string', enum: cookingMethods },
        description: { type: 'string' },
        components: { type: 'array', items: mealComponentSchema },
      },
    },
    candidates: {
      type: 'array',
      items: {
        type: 'object',
        additionalProperties: false,
        required: [
          'catalogItemId',
          'name',
          'preparation',
          'estimatedGrams',
          'confidence',
          'origin',
        ],
        properties: {
          catalogItemId: { ...uuid, nullable: true },
          name: { type: 'string' },
          preparation: { type: 'string', enum: catalogPreparations },
          estimatedGrams: { type: 'number' },
          confidence: { type: 'string', enum: ['high', 'medium', 'low'] },
          origin: { type: 'string', enum: ['deepseek-vision', 'local-catalog-matcher'] },
        },
      },
    },
    result: mealResultSchema,
  },
};
