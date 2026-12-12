/** Skema JSON Schema / OpenAPI bersama untuk entri jurnal, pagination kursor, dan status media privat. */
import { errorResponseSchema } from '../../http/errors.ts';
import { nutrientFields } from '../scans/label-nutrition.ts';
import { mealTypes } from './journal-queries.ts';

export const uuid = { type: 'string', format: 'uuid' };
export const instant = { type: 'string', format: 'date-time', maxLength: 40 };

export const entryProperties = {
  entryId: uuid,
  changeSeq: { type: 'string' },
  saveId: uuid,
  scanId: uuid,
  scanRevision: { type: 'integer' },
  entryVersion: { type: 'integer' },
  mealType: { type: 'string', enum: mealTypes },
  consumedAt: instant,
  savedAt: instant,
  photoExpiresAt: instant,
  removedAt: { ...instant, nullable: true },
  restoreUntil: { ...instant, nullable: true },
  mediaId: { ...uuid, nullable: true },
  mediaState: { type: 'string', enum: ['none', 'active', 'expired', 'deleted'] },
  scanKind: { type: 'string', enum: ['label', 'meal'] },
  productName: { type: 'string' },
  productCategory: { type: 'string', nullable: true },
  productDescription: { type: 'string', nullable: true },
  consumedServings: { type: 'string' },
  sourceAttribution: { type: 'string' },
  consumed: {
    type: 'object',
    additionalProperties: false,
    properties: Object.fromEntries(nutrientFields.map((key) => [key, { type: 'string' }])),
  },
};

export const entrySchema = {
  type: 'object',
  additionalProperties: false,
  required: Object.keys(entryProperties),
  properties: entryProperties,
};

export const entriesSchema = { type: 'array', items: entrySchema };

export const paramsSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['id'],
  properties: { id: uuid },
};

export const expectedVersion = { type: 'integer', minimum: 1, maximum: 2_147_483_646 };

export const journalErrors = {
  400: errorResponseSchema,
  401: errorResponseSchema,
  404: errorResponseSchema,
  503: errorResponseSchema,
};

export const journalChangeResponses = {
  ...journalErrors,
  200: entrySchema,
  409: errorResponseSchema,
  413: errorResponseSchema,
  415: errorResponseSchema,
};
