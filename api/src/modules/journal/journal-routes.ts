import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import type { Pool } from 'pg';
import { bearerSecurity, withAuthenticatedAccount } from '../../http/auth-guard.ts';
import { errorResponseSchema, sendApiError } from '../../http/errors.ts';
import type { ObjectStorage } from '../../plugins/s3-storage.ts';
import { readHome } from '../home/home-summary.ts';
import { purgeMediaObjects } from '../media/media.ts';
import { nutrientFields } from '../scans/label-nutrition.ts';
import {
  changeJournalRemoval,
  deleteJournalEntryPermanently,
  editJournalEntry,
  getJournalEntry,
  type JournalEdit,
  type JournalSave,
  listJournalEntries,
  mealTypes,
  saveJournalEntry,
  syncJournalChanges,
} from './journal.ts';

const uuid = { type: 'string', format: 'uuid' };
const instant = { type: 'string', format: 'date-time', maxLength: 40 };
const entryProperties = {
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
const entriesSchema = { type: 'array', items: entrySchema };
const paramsSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['id'],
  properties: { id: uuid },
};
const expectedVersion = { type: 'integer', minimum: 1, maximum: 2_147_483_646 };
const dayProperties = {
  date: { type: 'string', format: 'date' },
  entryCount: { type: 'integer' },
  energyEntryCount: { type: 'integer' },
  proteinEntryCount: { type: 'integer' },
  carbohydrateEntryCount: { type: 'integer' },
  fatEntryCount: { type: 'integer' },
  energyKcal: { type: 'string', nullable: true },
  carbohydrateG: { type: 'string', nullable: true },
  fatG: { type: 'string', nullable: true },
  proteinG: { type: 'string', nullable: true },
};
const daySchema = {
  type: 'object',
  additionalProperties: false,
  required: Object.keys(dayProperties),
  properties: dayProperties,
};
const errors = {
  400: errorResponseSchema,
  401: errorResponseSchema,
  404: errorResponseSchema,
  503: errorResponseSchema,
};

export function registerJournalRoutes(
  server: FastifyInstance,
  pool: Pool | undefined,
  timeZone: string,
  storage?: ObjectStorage,
): void {
  async function handle(
    request: FastifyRequest,
    reply: FastifyReply,
    run: (db: Pool, accountId: string) => Promise<FastifyReply>,
  ) {
    return withAuthenticatedAccount(request, reply, pool, 'Journal or home operation failed', run);
  }

  server.post<{ Body: JournalSave }>(
    '/v1/journal-entries',
    {
      bodyLimit: 2_048,
      schema: {
        operationId: 'addJournalEntry',
        summary: 'Simpan hasil yang dikonfirmasi ke jurnal',
        security: bearerSecurity,
        body: {
          type: 'object',
          additionalProperties: false,
          required: ['saveId', 'scanId', 'scanRevision', 'mealType', 'consumedAt', 'savedAt'],
          properties: {
            saveId: uuid,
            scanId: uuid,
            scanRevision: { type: 'integer', minimum: 1, maximum: 2_147_483_647 },
            mealType: { type: 'string', enum: mealTypes },
            consumedAt: instant,
            savedAt: instant,
          },
        },
        response: {
          ...errors,
          200: entrySchema,
          201: entrySchema,
          409: errorResponseSchema,
          413: errorResponseSchema,
          415: errorResponseSchema,
        },
      },
    },
    (request, reply) =>
      handle(request, reply, async (db, accountId) => {
        const result = await saveJournalEntry(db, accountId, request.body);
        if (!('entry' in result)) return sendApiError(reply, result.status);
        return reply.code(result.status).send(result.entry);
      }),
  );

  server.get<{ Querystring: { limit?: string; before?: string } }>(
    '/v1/journal-entries',
    {
      schema: {
        operationId: 'listJournalEntries',
        summary: 'Lihat riwayat jurnal milik akun aktif',
        security: bearerSecurity,
        querystring: {
          type: 'object',
          additionalProperties: false,
          properties: {
            limit: { type: 'string', pattern: '^(?:[1-9]|[1-4][0-9]|50)$' },
            before: uuid,
          },
        },
        response: {
          ...errors,
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['entries', 'nextCursor'],
            properties: { entries: entriesSchema, nextCursor: { ...uuid, nullable: true } },
          },
        },
      },
    },
    (request, reply) =>
      handle(request, reply, async (db, accountId) =>
        reply.send(
          await listJournalEntries(
            db,
            accountId,
            Number(request.query.limit ?? '20'),
            request.query.before,
          ),
        ),
      ),
  );

  server.get<{ Querystring: { after?: string; limit?: string } }>(
    '/v1/journal-entries/sync',
    {
      schema: {
        operationId: 'syncJournalEntries',
        summary: 'Ambil perubahan jurnal dan penanda hapus setelah kursor',
        security: bearerSecurity,
        querystring: {
          type: 'object',
          additionalProperties: false,
          properties: {
            after: { type: 'string', pattern: '^(?:0|[1-9][0-9]{0,17})$' },
            limit: { type: 'string', pattern: '^(?:[1-9]|[1-9][0-9]|100)$' },
          },
        },
        response: {
          ...errors,
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['cursor', 'hasMore', 'entries', 'deletedEntries', 'deletedMediaEntryIds'],
            properties: {
              cursor: { type: 'string' },
              hasMore: { type: 'boolean' },
              entries: entriesSchema,
              deletedEntries: {
                type: 'array',
                items: {
                  type: 'object',
                  additionalProperties: false,
                  required: ['entryId', 'saveId', 'deletedAt'],
                  properties: { entryId: uuid, saveId: uuid, deletedAt: instant },
                },
              },
              deletedMediaEntryIds: { type: 'array', items: uuid },
            },
          },
        },
      },
    },
    (request, reply) =>
      handle(request, reply, async (db, accountId) =>
        reply.send(
          await syncJournalChanges(
            db,
            accountId,
            request.query.after ?? '0',
            Number(request.query.limit ?? '50'),
          ),
        ),
      ),
  );

  server.delete<{ Params: { id: string }; Querystring: { expectedVersion: string } }>(
    '/v1/journal-entries/:id',
    {
      schema: {
        operationId: 'deleteJournalEntry',
        summary: 'Hapus permanen entri jurnal dan hasilnya',
        security: bearerSecurity,
        params: paramsSchema,
        querystring: {
          type: 'object',
          additionalProperties: false,
          required: ['expectedVersion'],
          properties: { expectedVersion: { type: 'string', pattern: '^[1-9][0-9]{0,9}$' } },
        },
        response: {
          ...errors,
          409: errorResponseSchema,
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['entryId', 'saveId', 'changeSeq', 'deletedAt'],
            properties: {
              entryId: uuid,
              saveId: uuid,
              changeSeq: { type: 'string' },
              deletedAt: instant,
            },
          },
        },
      },
    },
    (request, reply) =>
      handle(request, reply, async (db, accountId) => {
        const expectedVersion = Number(request.query.expectedVersion);
        if (expectedVersion > 2_147_483_646) return sendApiError(reply, 400);
        const result = await deleteJournalEntryPermanently(
          db,
          accountId,
          request.params.id,
          expectedVersion,
        );
        if (!('deleted' in result)) return sendApiError(reply, result.status);
        const mediaIds = result.mediaIds;
        if (storage && mediaIds && mediaIds.length > 0) {
          await purgeMediaObjects(db, storage, mediaIds);
        }
        return reply.send(result.deleted);
      }),
  );

  server.get<{ Params: { id: string } }>(
    '/v1/journal-entries/:id',
    {
      schema: {
        operationId: 'getJournalEntry',
        summary: 'Lihat makanan yang tersimpan di jurnal',
        security: bearerSecurity,
        params: paramsSchema,
        response: { ...errors, 200: entrySchema },
      },
    },
    (request, reply) =>
      handle(request, reply, async (db, accountId) => {
        const entry = await getJournalEntry(db, accountId, request.params.id);
        return entry ? reply.send(entry) : sendApiError(reply, 404);
      }),
  );

  const changeResponses = {
    ...errors,
    200: entrySchema,
    409: errorResponseSchema,
    413: errorResponseSchema,
    415: errorResponseSchema,
  };
  server.patch<{ Params: { id: string }; Body: JournalEdit }>(
    '/v1/journal-entries/:id',
    {
      bodyLimit: 2_048,
      schema: {
        operationId: 'updateJournalEntry',
        summary: 'Ubah rincian entri jurnal dengan versi terkini',
        security: bearerSecurity,
        params: paramsSchema,
        body: {
          type: 'object',
          additionalProperties: false,
          minProperties: 2,
          required: ['expectedVersion'],
          properties: {
            expectedVersion,
            mealType: entryProperties.mealType,
            consumedAt: instant,
            scanRevision: { type: 'integer', minimum: 1, maximum: 2_147_483_647 },
          },
        },
        response: changeResponses,
      },
    },
    (request, reply) =>
      handle(request, reply, async (db, accountId) => {
        const result = await editJournalEntry(db, accountId, request.params.id, request.body);
        return 'entry' in result ? reply.send(result.entry) : sendApiError(reply, result.status);
      }),
  );

  for (const action of [
    {
      path: 'removals',
      operationId: 'removeJournalEntry',
      summary: 'Keluarkan entri dari jurnal',
      remove: true,
    },
    {
      path: 'restorations',
      operationId: 'restoreJournalEntry',
      summary: 'Urungkan pengeluaran entri jurnal',
      remove: false,
    },
  ] as const) {
    server.post<{ Params: { id: string }; Body: { expectedVersion: number } }>(
      `/v1/journal-entries/:id/${action.path}`,
      {
        bodyLimit: 2_048,
        schema: {
          operationId: action.operationId,
          summary: action.summary,
          security: bearerSecurity,
          params: paramsSchema,
          body: {
            type: 'object',
            additionalProperties: false,
            required: ['expectedVersion'],
            properties: { expectedVersion },
          },
          response: changeResponses,
        },
      },
      (request, reply) =>
        handle(request, reply, async (db, accountId) => {
          const result = await changeJournalRemoval(
            db,
            accountId,
            request.params.id,
            request.body.expectedVersion,
            action.remove,
          );
          return 'entry' in result ? reply.send(result.entry) : sendApiError(reply, result.status);
        }),
    );
  }

  server.get(
    '/v1/home',
    {
      schema: {
        operationId: 'getHome',
        summary: 'Lihat ringkasan harian dan tren jurnal',
        security: bearerSecurity,
        querystring: { type: 'object', properties: {}, additionalProperties: false },
        response: {
          ...errors,
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['date', 'summary', 'trend', 'latestEntries'],
            properties: {
              date: dayProperties.date,
              summary: { ...daySchema, nullable: true },
              trend: { type: 'array', items: daySchema },
              latestEntries: entriesSchema,
            },
          },
        },
      },
    },
    (request, reply) =>
      handle(request, reply, async (db, accountId) => {
        const home = await readHome(db, accountId, timeZone);
        return home ? reply.send(home) : sendApiError(reply, 401);
      }),
  );
}
