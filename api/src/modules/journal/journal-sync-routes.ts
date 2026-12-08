import type { FastifyInstance } from 'fastify';
import type { Pool } from 'pg';

import { bearerSecurity, withAuthenticatedAccount } from '../../http/auth-guard.ts';
import { errorResponseSchema, sendApiError } from '../../http/errors.ts';
import type { ObjectStorage } from '../../plugins/s3-storage.ts';
import { purgeMediaObjects } from '../media/media.ts';
import { deleteJournalEntryPermanently, syncJournalChanges } from './journal.ts';
import { entriesSchema, instant, journalErrors, paramsSchema, uuid } from './journal-schemas.ts';

/**
 * Mendaftarkan rute sinkronisasi lintas perangkat (`GET /v1/journal-entries/sync` berbasis `change_seq`)
 * dan penghapusan permanen entri jurnal beserta penanda tombstone (`DELETE /v1/journal-entries/:id`).
 */
export function registerJournalSyncRoutes(
  server: FastifyInstance,
  pool: Pool | undefined,
  storage?: ObjectStorage,
): void {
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
          ...journalErrors,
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
      withAuthenticatedAccount(request, reply, pool, 'Journal sync failed', async (db, accountId) =>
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
          ...journalErrors,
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
      withAuthenticatedAccount(
        request,
        reply,
        pool,
        'Journal permanent delete failed',
        async (db, accountId) => {
          const version = Number(request.query.expectedVersion);
          if (version > 2_147_483_646) return sendApiError(reply, 400);
          const result = await deleteJournalEntryPermanently(
            db,
            accountId,
            request.params.id,
            version,
          );
          if (!('deleted' in result)) return sendApiError(reply, result.status);
          const mediaIds = result.mediaIds;
          if (storage && mediaIds && mediaIds.length > 0) {
            await purgeMediaObjects(db, storage, mediaIds);
          }
          return reply.send(result.deleted);
        },
      ),
  );
}
