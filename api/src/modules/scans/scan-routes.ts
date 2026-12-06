import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import type { Pool } from 'pg';

import { bearerSecurity, withAuthenticatedAccount } from '../../http/auth-guard.ts';
import { errorResponseSchema, sendApiError } from '../../http/errors.ts';
import type { ObjectStorage } from '../../plugins/s3-storage.ts';
import {
  catalogPreparations,
  cookingMethods,
  portionSizes,
} from '../food-catalog/meal-nutrition.ts';
import { decimalPattern, type LabelInput, nutrientFields } from './label-nutrition.ts';
import { confirmLabelScan, createLabelScan, getLabelScan } from './label-scans.ts';
import {
  confirmMealScan,
  createMealScan,
  getMealScan,
  type MealConfirmationInput,
  type MealDraftInput,
} from './meal-scans.ts';
import { proposeLocalMealCandidates, type VisionProvider } from './vision-provider.ts';

const uuid = { type: 'string', format: 'uuid' };
const decimal = { type: 'string', pattern: decimalPattern };
const labelSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['productName', 'basis', 'servingSize', 'consumedServings', 'nutrients'],
  properties: {
    productName: { type: 'string', minLength: 1, maxLength: 200, pattern: '\\S' },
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
const totals = {
  type: 'object',
  additionalProperties: false,
  properties: Object.fromEntries(nutrientFields.map((key) => [key, { type: 'string' }])),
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
        perServing: totals,
        perPackage: { ...totals, nullable: true },
        consumed: totals,
      },
    },
  },
};

const mealDraftSchema = {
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
const mealConfirmSchema = {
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
const mealScanSchema = {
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
    result: {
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
        consumed: totals,
        energyRangeKcal: {
          type: 'object',
          nullable: true,
          additionalProperties: false,
          required: ['min', 'max'],
          properties: { min: { type: 'string' }, max: { type: 'string' } },
        },
        variationLabel: { type: 'string' },
        fiberLevel: { type: 'string', enum: ['low', 'adequate', 'high'], nullable: true },
        sodiumLevel: { type: 'string', enum: ['low', 'moderate', 'high'], nullable: true },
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
    },
  },
};

const scanSchema = { oneOf: [labelScanSchema, mealScanSchema] };
const paramsSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['id'],
  properties: { id: uuid },
};
const errorResponses = {
  400: errorResponseSchema,
  401: errorResponseSchema,
  404: errorResponseSchema,
  409: errorResponseSchema,
  413: errorResponseSchema,
  415: errorResponseSchema,
  503: errorResponseSchema,
};

type CreateBody =
  | { readonly kind: 'label'; readonly label: LabelInput }
  | { readonly kind: 'meal'; readonly meal: MealDraftInput };

type ConfirmBody =
  | { readonly expectedRevision: number; readonly kind?: 'label'; readonly label: LabelInput }
  | {
      readonly expectedRevision: number;
      readonly kind: 'meal';
      readonly meal: MealConfirmationInput;
    };

export function registerScanRoutes(
  server: FastifyInstance,
  pool: Pool | undefined,
  visionProvider: VisionProvider = proposeLocalMealCandidates,
  storage?: ObjectStorage,
): void {
  function handle(
    request: FastifyRequest,
    reply: FastifyReply,
    run: (
      db: Pool,
      accountId: string,
    ) => Promise<{ status: 200 | 201; scan: unknown } | { status: 400 | 404 | 409 }>,
  ) {
    return withAuthenticatedAccount(
      request,
      reply,
      pool,
      'Scan operation failed',
      async (db, id) => {
        const result = await run(db, id);
        if (!('scan' in result)) return sendApiError(reply, result.status);
        return reply.code(result.status).send(result.scan);
      },
    );
  }

  server.post<{ Body: CreateBody }>(
    '/v1/scans',
    {
      bodyLimit: 16_384,
      schema: {
        operationId: 'createScan',
        summary: 'Buat draf pemindaian label gizi atau kandidat analisis hidangan',
        security: bearerSecurity,
        body: {
          oneOf: [
            {
              type: 'object',
              additionalProperties: false,
              required: ['kind', 'label'],
              properties: { kind: { type: 'string', enum: ['label'] }, label: labelSchema },
            },
            {
              type: 'object',
              additionalProperties: false,
              required: ['kind', 'meal'],
              properties: { kind: { type: 'string', enum: ['meal'] }, meal: mealDraftSchema },
            },
          ],
        },
        response: { 201: scanSchema, ...errorResponses },
      },
    },
    (request, reply) =>
      handle(request, reply, (db, accountId) =>
        request.body.kind === 'label'
          ? createLabelScan(db, accountId, request.body.label)
          : createMealScan(db, accountId, request.body.meal, visionProvider, storage),
      ),
  );

  server.get<{ Params: { id: string } }>(
    '/v1/scans/:id',
    {
      schema: {
        operationId: 'getScan',
        summary: 'Lihat revisi aktif pemindaian milik akun',
        security: bearerSecurity,
        params: paramsSchema,
        response: { 200: scanSchema, ...errorResponses },
      },
    },
    (request, reply) =>
      handle(request, reply, async (db, accountId) => {
        const label = await getLabelScan(db, accountId, request.params.id);
        if (label) return { status: 200, scan: label };
        const meal = await getMealScan(db, accountId, request.params.id);
        return meal ? { status: 200, scan: meal } : { status: 404 };
      }),
  );

  server.post<{ Params: { id: string }; Body: ConfirmBody }>(
    '/v1/scans/:id/confirmations',
    {
      bodyLimit: 16_384,
      schema: {
        operationId: 'confirmScan',
        summary: 'Konfirmasi label atau hidangan lalu hitung revisi gizi secara deterministik',
        security: bearerSecurity,
        params: paramsSchema,
        body: {
          oneOf: [
            {
              type: 'object',
              additionalProperties: false,
              required: ['expectedRevision', 'label'],
              properties: {
                expectedRevision: { type: 'integer', minimum: 1, maximum: 2_147_483_646 },
                kind: { type: 'string', enum: ['label'] },
                label: labelSchema,
              },
            },
            {
              type: 'object',
              additionalProperties: false,
              required: ['expectedRevision', 'kind', 'meal'],
              properties: {
                expectedRevision: { type: 'integer', minimum: 1, maximum: 2_147_483_646 },
                kind: { type: 'string', enum: ['meal'] },
                meal: mealConfirmSchema,
              },
            },
          ],
        },
        response: { 201: scanSchema, ...errorResponses },
      },
    },
    (request, reply) =>
      handle(request, reply, (db, accountId) =>
        'label' in request.body
          ? confirmLabelScan(
              db,
              accountId,
              request.params.id,
              request.body.expectedRevision,
              request.body.label,
            )
          : confirmMealScan(
              db,
              accountId,
              request.params.id,
              request.body.expectedRevision,
              request.body.meal,
            ),
      ),
  );
}
