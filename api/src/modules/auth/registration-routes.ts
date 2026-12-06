import type { FastifyInstance } from 'fastify';

import { errorResponseSchema, sendApiError } from '../../http/errors.ts';
import type { createEmailVerification, EmailVerification } from './email-verification.ts';
import type { createEmailRegistration, EmailRegistration } from './registration.ts';

const legalVersionSchema = { type: 'string', minLength: 1, maxLength: 64 };

export function registerEmailRoutes(
  server: FastifyInstance,
  register: ReturnType<typeof createEmailRegistration> | undefined,
  verify: ReturnType<typeof createEmailVerification> | undefined,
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
          415: errorResponseSchema,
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

  server.post<{ Body: EmailVerification }>(
    '/v1/auth/email/verify',
    {
      bodyLimit: 1_024,
      schema: {
        operationId: 'verifyEmail',
        summary: 'Verifikasi email pendaftaran dan buat sesi',
        security: [],
        body: {
          type: 'object',
          additionalProperties: false,
          required: ['challengeId', 'code'],
          properties: {
            challengeId: { type: 'string', format: 'uuid' },
            code: {
              type: 'string',
              minLength: 6,
              maxLength: 6,
              pattern: '^[0-9]{6}$',
              writeOnly: true,
            },
          },
        },
        response: {
          200: {
            type: 'object',
            additionalProperties: false,
            required: [
              'accountId',
              'accessToken',
              'refreshToken',
              'accessExpiresAt',
              'refreshExpiresAt',
            ],
            properties: {
              accountId: { type: 'string', format: 'uuid' },
              accessToken: { type: 'string' },
              refreshToken: { type: 'string' },
              accessExpiresAt: { type: 'string', format: 'date-time' },
              refreshExpiresAt: { type: 'string', format: 'date-time' },
            },
          },
          400: errorResponseSchema,
          413: errorResponseSchema,
          415: errorResponseSchema,
          503: errorResponseSchema,
        },
      },
    },
    async (request, reply) => {
      if (!verify) return sendApiError(reply, 503);
      try {
        const session = await verify(request.body);
        if (!session) return sendApiError(reply, 400);
        return reply.header('cache-control', 'no-store').send(session);
      } catch {
        request.log.warn('Email verification failed');
        return sendApiError(reply, 503);
      }
    },
  );
}
