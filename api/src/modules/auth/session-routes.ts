import type { FastifyInstance } from 'fastify';
import type { Pool } from 'pg';

import { errorResponseSchema, sendApiError } from '../../http/errors.ts';
import {
  bearerSecurity,
  readBearerToken,
  readSessionAccount,
  refreshSession,
  revokeSession,
  sessionResponseSchema,
  tokenPattern,
} from './sessions.ts';

export function registerSessionRoutes(server: FastifyInstance, pool: Pool | undefined): void {
  server.post<{ Body: { refreshToken: string } }>(
    '/v1/auth/refresh',
    {
      bodyLimit: 1_024,
      schema: {
        operationId: 'refreshSession',
        summary: 'Rotasi token sesi',
        security: [],
        body: {
          type: 'object',
          additionalProperties: false,
          required: ['refreshToken'],
          properties: { refreshToken: { type: 'string', pattern: tokenPattern, writeOnly: true } },
        },
        response: {
          200: sessionResponseSchema,
          400: errorResponseSchema,
          401: errorResponseSchema,
          413: errorResponseSchema,
          415: errorResponseSchema,
          503: errorResponseSchema,
        },
      },
    },
    async (request, reply) => {
      if (!pool) return sendApiError(reply, 503);
      try {
        const session = await refreshSession(pool, request.body.refreshToken);
        if (!session) return sendApiError(reply, 401);
        return reply.header('cache-control', 'no-store').send(session);
      } catch {
        request.log.warn('Session refresh failed');
        return sendApiError(reply, 503);
      }
    },
  );

  server.post(
    '/v1/auth/logout',
    {
      schema: {
        operationId: 'logout',
        summary: 'Cabut sesi perangkat ini',
        security: bearerSecurity,
        response: { 204: { type: 'null' }, 401: errorResponseSchema, 503: errorResponseSchema },
      },
    },
    async (request, reply) => {
      const token = readBearerToken(request.headers.authorization);
      if (!token) return sendApiError(reply, 401);
      if (!pool) return sendApiError(reply, 503);
      try {
        if (!(await revokeSession(pool, token))) return sendApiError(reply, 401);
        return reply.code(204).header('cache-control', 'no-store').send();
      } catch {
        request.log.warn('Session revocation failed');
        return sendApiError(reply, 503);
      }
    },
  );

  server.get(
    '/v1/me',
    {
      schema: {
        operationId: 'getCurrentAccount',
        summary: 'Lihat akun berdasarkan sesi aktif',
        security: bearerSecurity,
        querystring: { type: 'object', properties: {}, additionalProperties: false },
        response: {
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['accountId', 'email', 'nickname', 'emailVerifiedAt'],
            properties: {
              accountId: { type: 'string', format: 'uuid' },
              email: { type: 'string', format: 'email' },
              nickname: { type: 'string' },
              emailVerifiedAt: { type: 'string', format: 'date-time' },
            },
          },
          400: errorResponseSchema,
          401: errorResponseSchema,
          503: errorResponseSchema,
        },
      },
    },
    async (request, reply) => {
      const token = readBearerToken(request.headers.authorization);
      if (!token) return sendApiError(reply, 401);
      if (!pool) return sendApiError(reply, 503);
      try {
        const account = await readSessionAccount(pool, token);
        if (!account) return sendApiError(reply, 401);
        return reply
          .header('cache-control', 'no-store')
          .send({ ...account, emailVerifiedAt: account.emailVerifiedAt.toISOString() });
      } catch {
        request.log.warn('Session account lookup failed');
        return sendApiError(reply, 503);
      }
    },
  );
}
