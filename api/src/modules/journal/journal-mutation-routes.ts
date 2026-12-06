import type { FastifyInstance } from 'fastify';
import type { Pool } from 'pg';

import { bearerSecurity, withAuthenticatedAccount } from '../../http/auth-guard.ts';
import { sendApiError } from '../../http/errors.ts';
import { changeJournalRemoval, editJournalEntry, type JournalEdit } from './journal.ts';
import {
  entryProperties,
  expectedVersion,
  instant,
  journalChangeResponses,
  paramsSchema,
} from './journal-schemas.ts';

/**
 * Mendaftarkan rute mutasi entri jurnal berversi (`PATCH /v1/journal-entries/:id`, `POST .../removals`,
 * dan `POST .../restorations` dalam jendela undo 5 menit) memakai `expectedVersion`.
 */
export function registerJournalMutationRoutes(
  server: FastifyInstance,
  pool: Pool | undefined,
): void {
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
        response: journalChangeResponses,
      },
    },
    (request, reply) =>
      withAuthenticatedAccount(
        request,
        reply,
        pool,
        'Journal edit failed',
        async (db, accountId) => {
          const result = await editJournalEntry(db, accountId, request.params.id, request.body);
          return 'entry' in result ? reply.send(result.entry) : sendApiError(reply, result.status);
        },
      ),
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
          response: journalChangeResponses,
        },
      },
      (request, reply) =>
        withAuthenticatedAccount(
          request,
          reply,
          pool,
          'Journal removal change failed',
          async (db, accountId) => {
            const result = await changeJournalRemoval(
              db,
              accountId,
              request.params.id,
              request.body.expectedVersion,
              action.remove,
            );
            return 'entry' in result
              ? reply.send(result.entry)
              : sendApiError(reply, result.status);
          },
        ),
    );
  }
}
