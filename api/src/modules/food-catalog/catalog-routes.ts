import type { FastifyInstance } from 'fastify';
import type { Pool } from 'pg';

import { bearerSecurity, withAuthenticatedAccount } from '../../http/auth-guard.ts';
import { errorResponseSchema } from '../../http/errors.ts';
import { searchPublishedCatalogFoods } from './catalog.ts';
import { type CatalogPreparation, catalogPreparations } from './meal-nutrition.ts';

const nullableNum = { type: 'number', nullable: true };
const catalogItemSchema = {
  type: 'object',
  additionalProperties: false,
  required: [
    'id',
    'foodCode',
    'name',
    'aliases',
    'preparation',
    'basisGrams',
    'ediblePortionRatio',
    'defaultServingGrams',
    'energyKcal',
    'carbohydrateG',
    'proteinG',
    'fatG',
    'fiberG',
    'sugarG',
    'sodiumMg',
    'allergens',
    'calculationNote',
    'sourceCode',
    'sourceVersion',
    'sourceTitle',
  ],
  properties: {
    id: { type: 'string', format: 'uuid' },
    foodCode: { type: 'string' },
    name: { type: 'string' },
    aliases: { type: 'array', items: { type: 'string' } },
    preparation: { type: 'string', enum: catalogPreparations },
    basisGrams: { type: 'number' },
    ediblePortionRatio: { type: 'number' },
    defaultServingGrams: { type: 'number' },
    energyKcal: nullableNum,
    carbohydrateG: nullableNum,
    proteinG: nullableNum,
    fatG: nullableNum,
    fiberG: nullableNum,
    sugarG: nullableNum,
    sodiumMg: nullableNum,
    allergens: { type: 'array', items: { type: 'string' } },
    calculationNote: { type: 'string', nullable: true },
    sourceCode: { type: 'string' },
    sourceVersion: { type: 'string' },
    sourceTitle: { type: 'string' },
  },
};

/** Mendaftarkan `GET /v1/catalog/foods` untuk mencari item pangan hanya dari sumber katalog berstatus `published`. */
export function registerCatalogRoutes(server: FastifyInstance, pool: Pool | undefined): void {
  server.get<{
    Querystring: { q?: string; preparation?: CatalogPreparation; limit?: string };
  }>(
    '/v1/catalog/foods',
    {
      schema: {
        operationId: 'searchCatalogFoods',
        summary: 'Cari komposisi pangan terkurasi untuk koreksi dan perbandingan',
        security: bearerSecurity,
        querystring: {
          type: 'object',
          additionalProperties: false,
          properties: {
            q: { type: 'string', minLength: 1, maxLength: 120 },
            preparation: { type: 'string', enum: catalogPreparations },
            limit: { type: 'string', pattern: '^(?:[1-9]|[1-4][0-9]|50)$' },
          },
        },
        response: {
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['items'],
            properties: { items: { type: 'array', items: catalogItemSchema } },
          },
          400: errorResponseSchema,
          401: errorResponseSchema,
          503: errorResponseSchema,
        },
      },
    },
    (request, reply) =>
      withAuthenticatedAccount(request, reply, pool, 'Catalog search failed', async (db) => {
        const items = await searchPublishedCatalogFoods(db, {
          query: request.query.q,
          preparation: request.query.preparation,
          limit: request.query.limit ? Number(request.query.limit) : 20,
        });
        return reply.send({ items });
      }),
  );
}
