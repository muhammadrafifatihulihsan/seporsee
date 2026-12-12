/** Skema JSON Schema / OpenAPI bersama untuk pemindaian label gizi (`serving`/`100g`/`100ml`) dan respons gabungan. */
import { errorResponseSchema } from '../../http/errors.ts';
import { decimalPattern, labelCategories, nutrientFields } from './label-nutrition.ts';
import {
  mealConfirmSchema,
  mealDraftSchema,
  mealScanSchema,
  nutrientTotalsSchema,
} from './meal-scan-schemas.ts';

export { mealConfirmSchema, mealDraftSchema };

const uuid = { type: 'string', format: 'uuid' };
const decimal = { type: 'string', pattern: decimalPattern };

export const labelSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['productName', 'basis', 'servingSize', 'consumedServings', 'nutrients'],
  properties: {
    productName: { type: 'string', minLength: 1, maxLength: 200, pattern: '\\S' },
    category: { type: 'string', enum: labelCategories },
    description: { type: 'string', maxLength: 300 },
    basis: { type: 'string', enum: ['serving', '100g', '100ml'] },
    servingSize: {
      type: 'object',
      additionalProperties: false,
      required: ['amount', 'unit'],
      properties: { amount: decimal, unit: { type: 'string', enum: ['g', 'ml'] } },
    },
    packageServings: decimal,
    consumedServings: decimal,
    nutrients: {
      type: 'object',
      additionalProperties: false,
      minProperties: 1,
      properties: Object.fromEntries(nutrientFields.map((key) => [key, decimal])),
    },
  },
};

const labelScanSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['scanId', 'revision', 'kind', 'status', 'label', 'result'],
  properties: {
    scanId: uuid,
    revision: { type: 'integer' },
    kind: { type: 'string', enum: ['label'] },
    status: { type: 'string', enum: ['draft', 'confirmed'] },
    label: labelSchema,
    result: {
      type: 'object',
      nullable: true,
      additionalProperties: false,
      required: ['source', 'calculationVersion', 'perServing', 'perPackage', 'consumed'],
      properties: {
        source: { type: 'string' },
        calculationVersion: { type: 'integer' },
        perServing: nutrientTotalsSchema,
        perPackage: { ...nutrientTotalsSchema, nullable: true },
        consumed: nutrientTotalsSchema,
      },
    },
  },
};

export const scanSchema = { oneOf: [labelScanSchema, mealScanSchema] };
export const scanParamsSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['id'],
  properties: { id: uuid },
};
export const scanErrorResponses = {
  400: errorResponseSchema,
  401: errorResponseSchema,
  404: errorResponseSchema,
  409: errorResponseSchema,
  413: errorResponseSchema,
  415: errorResponseSchema,
  503: errorResponseSchema,
};
