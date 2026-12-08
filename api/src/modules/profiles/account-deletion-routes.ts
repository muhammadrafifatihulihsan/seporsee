import type { FastifyInstance } from 'fastify';
import type { Pool } from 'pg';

import { bearerSecurity, withAuthenticatedAccount } from '../../http/auth-guard.ts';
import { errorResponseSchema, sendApiError } from '../../http/errors.ts';
import { tokenPattern } from '../auth/sessions.ts';
import {
  getAccountDataSummary,
  getAccountDeletionStatus,
  requestAccountDeletion,
} from './account-deletion.ts';

const instant = { type: 'string', format: 'date-time' };

/**
 * Mendaftarkan rute ringkasan data akun (`GET /v1/me/data-summary`), permintaan hapus akun (`POST /v1/me/deletions`),
 * dan pengecekan status penghapusan berbasis header `x-deletion-receipt` (`GET /v1/me/deletions/status`).
 */
export function registerAccountDeletionRoutes(
  server: FastifyInstance,
  pool: Pool | undefined,
): void {
  server.get(
    '/v1/me/data-summary',
    {
      schema: {
        operationId: 'getAccountDataSummary',
        summary: 'Lihat ringkasan foto dan data tersimpan milik akun aktif',
        security: bearerSecurity,
        querystring: { type: 'object', properties: {}, additionalProperties: false },
        response: {
          200: {
            type: 'object',
            additionalProperties: false,
            required: [
              'journalEntryCount',
              'activeMediaCount',
              'expiredMediaCount',
              'earliestMediaExpiresAt',
              'conversationCount',
            ],
            properties: {
              journalEntryCount: { type: 'integer' },
              activeMediaCount: { type: 'integer' },
              expiredMediaCount: { type: 'integer' },
              earliestMediaExpiresAt: { ...instant, nullable: true },
              conversationCount: { type: 'integer' },
            },
          },
          400: errorResponseSchema,
          401: errorResponseSchema,
          503: errorResponseSchema,
        },
      },
    },
    (request, reply) =>
      withAuthenticatedAccount(
        request,
        reply,
        pool,
        'Account data summary failed',
        async (db, id) => reply.send(await getAccountDataSummary(db, id)),
      ),
  );

  server.post<{ Body: { confirmation: string; password?: string } }>(
    '/v1/me/deletions',
    {
      bodyLimit: 2_048,
      schema: {
        operationId: 'requestAccountDeletion',
        summary: 'Hapus akun dan seluruh data setelah konfirmasi akhir',
        security: bearerSecurity,
        body: {
          type: 'object',
          additionalProperties: false,
          required: ['confirmation'],
          properties: {
            confirmation: { type: 'string', enum: ['HAPUS AKUN'] },
            password: { type: 'string', minLength: 1, maxLength: 512 },
          },
        },
        response: {
          202: {
            type: 'object',
            additionalProperties: false,
            required: ['receiptToken', 'status', 'requestedAt', 'completedAt', 'expiresAt'],
            properties: {
              receiptToken: { type: 'string' },
              status: { type: 'string', enum: ['pending', 'completed'] },
              requestedAt: instant,
              completedAt: { ...instant, nullable: true },
              expiresAt: instant,
            },
          },
          400: errorResponseSchema,
          401: errorResponseSchema,
          404: errorResponseSchema,
          413: errorResponseSchema,
          415: errorResponseSchema,
          503: errorResponseSchema,
        },
      },
    },
    (request, reply) =>
      withAuthenticatedAccount(request, reply, pool, 'Account deletion failed', async (db, id) => {
        const result = await requestAccountDeletion(db, id, request.body.password);
        if ('receipt' in result) return reply.code(202).send(result.receipt);
        return result.status === 401
          ? sendApiError(reply, 'INVALID_CREDENTIALS')
          : sendApiError(reply, result.status);
      }),
  );

  server.get<{ Headers: { 'x-deletion-receipt': string } }>(
    '/v1/me/deletions/status',
    {
      schema: {
        operationId: 'getAccountDeletionStatus',
        summary: 'Lihat status penghapusan akun memakai struk dari header',
        headers: {
          type: 'object',
          required: ['x-deletion-receipt'],
          properties: { 'x-deletion-receipt': { type: 'string', pattern: tokenPattern } },
        },
        response: {
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['status', 'requestedAt', 'completedAt', 'expiresAt'],
            properties: {
              status: { type: 'string', enum: ['pending', 'completed'] },
              requestedAt: instant,
              completedAt: { ...instant, nullable: true },
              expiresAt: instant,
            },
          },
          400: errorResponseSchema,
          404: errorResponseSchema,
          503: errorResponseSchema,
        },
      },
    },
    async (request, reply) => {
      if (!pool) return sendApiError(reply, 503);
      try {
        const status = await getAccountDeletionStatus(pool, request.headers['x-deletion-receipt']);
        if (!status) return sendApiError(reply, 404);
        return reply.header('cache-control', 'no-store').send(status);
      } catch {
        request.log.warn('Account deletion status failed');
        return sendApiError(reply, 503);
      }
    },
  );
}
