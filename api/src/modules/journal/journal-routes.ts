import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import type { Pool } from 'pg';

import { bearerSecurity, withAuthenticatedAccount } from '../../http/auth-guard.ts';
import { sendApiError } from '../../http/errors.ts';
import type { ObjectStorage } from '../../plugins/s3-storage.ts';
import { registerHomeRoutes } from '../home/home-routes.ts';
import {
  getJournalEntry,
  type JournalSave,
  listJournalEntries,
  mealTypes,
  saveJournalEntry,
} from './journal.ts';
import { registerJournalMutationRoutes } from './journal-mutation-routes.ts';
import {
  entriesSchema,
  entrySchema,
  instant,
  journalChangeResponses,
  journalErrors,
  paramsSchema,
  uuid,
} from './journal-schemas.ts';
import { registerJournalSyncRoutes } from './journal-sync-routes.ts';

export { entrySchema };

/**
 * Mendaftarkan seluruh rute jurnal (`POST/GET /v1/journal-entries`, `GET /v1/journal-entries/:id`),
 * mutasi berversi, sinkronisasi kursor, hapus permanen, serta ringkasan Beranda (`GET /v1/home`).
 */
export function registerJournalRoutes(
  server: FastifyInstance,
  pool: Pool | undefined,
  timeZone: string,
  storage?: ObjectStorage,
): void {
  const handle = (
    request: FastifyRequest,
    reply: FastifyReply,
    run: (db: Pool, accountId: string) => Promise<FastifyReply>,
  ) => withAuthenticatedAccount(request, reply, pool, 'Journal operation failed', run);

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
        response: { ...journalChangeResponses, 201: entrySchema },
      },
    },
    (request, reply) =>
      handle(request, reply, async (db, accountId) => {
        const result = await saveJournalEntry(db, accountId, request.body);
        return 'entry' in result
          ? reply.code(result.status).send(result.entry)
          : sendApiError(reply, result.status);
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
          ...journalErrors,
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

  registerJournalSyncRoutes(server, pool, storage);

  server.get<{ Params: { id: string } }>(
    '/v1/journal-entries/:id',
    {
      schema: {
        operationId: 'getJournalEntry',
        summary: 'Lihat makanan yang tersimpan di jurnal',
        security: bearerSecurity,
        params: paramsSchema,
        response: { ...journalErrors, 200: entrySchema },
      },
    },
    (request, reply) =>
      handle(request, reply, async (db, accountId) => {
        const entry = await getJournalEntry(db, accountId, request.params.id);
        return entry ? reply.send(entry) : sendApiError(reply, 404);
      }),
  );

  registerJournalMutationRoutes(server, pool);
  registerHomeRoutes(server, pool, timeZone);
}
