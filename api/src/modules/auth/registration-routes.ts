import type { FastifyInstance } from 'fastify';

import { errorResponseSchema, sendApiError } from '../../http/errors.ts';
import type { createEmailRegistration, EmailRegistration } from './registration.ts';

const legalVersionSchema = { type: 'string', minLength: 1, maxLength: 64 };

export function registerEmailRoutes(
  server: FastifyInstance,
  register: ReturnType<typeof createEmailRegistration> | undefined,
): void {
  server.post<{ Body: EmailRegistration }>(
    '/v1/auth/register',
    {
      bodyLimit: 8_192,
      schema: {
        operationId: 'registerEmail',
        summary: 'Mulai pendaftaran email dan minta kode verifikasi',
        security: [],
        body: {
          type: 'object',
          additionalProperties: false,
          required: ['nickname', 'email', 'password', 'termsVersion', 'privacyVersion'],
          properties: {
            nickname: { type: 'string', minLength: 1, maxLength: 100, pattern: '\\S' },
            email: { type: 'string', format: 'email', maxLength: 254 },
            password: { type: 'string', minLength: 15, maxLength: 128, writeOnly: true },
            termsVersion: legalVersionSchema,
            privacyVersion: legalVersionSchema,
          },
        },
        response: {
          202: {
            type: 'object',
            additionalProperties: false,
            required: ['challengeId', 'expiresAt'],
            properties: {
              challengeId: { type: 'string', format: 'uuid' },
              expiresAt: { type: 'string', format: 'date-time' },
            },
          },
          400: errorResponseSchema,
          409: errorResponseSchema,
          413: errorResponseSchema,
          429: errorResponseSchema,
          503: errorResponseSchema,
        },
      },
    },
    async (request, reply) => {
      if (!register) return sendApiError(reply, 503);
      try {
        const result = await register(request.body, request.ip);
        if (result.status !== 202) return sendApiError(reply, result.status);
        return reply
          .code(202)
          .header('cache-control', 'no-store')
          .send({ challengeId: result.challengeId, expiresAt: result.expiresAt });
      } catch {
        request.log.warn('Email registration failed');
        return sendApiError(reply, 503);
      }
    },
  );
}
