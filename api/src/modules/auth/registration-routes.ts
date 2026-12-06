import type { FastifyInstance } from 'fastify';

import { errorResponseSchema, sendApiError } from '../../http/errors.ts';
import type { createEmailReplacement, EmailReplacement } from './email-replacement.ts';
import type { createEmailVerification, EmailVerification } from './email-verification.ts';
import { passwordMaxLength, passwordMinLength } from './password-policy.ts';
import type { createEmailRegistration, EmailRegistration } from './registration.ts';

const legalVersionSchema = { type: 'string', minLength: 1, maxLength: 64 };

export function registerEmailRoutes(
  server: FastifyInstance,
  register: ReturnType<typeof createEmailRegistration> | undefined,
  verify: ReturnType<typeof createEmailVerification> | undefined,
  replace: ReturnType<typeof createEmailReplacement> | undefined,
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
            password: {
              type: 'string',
              minLength: passwordMinLength,
              maxLength: passwordMaxLength,
              pattern: '^[^\\uD800-\\uDFFF]*$',
              writeOnly: true,
            },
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
          400: {
            ...errorResponseSchema,
            description: 'Permintaan tidak valid atau kata sandi pernah bocor (WEAK_PASSWORD).',
          },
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
        if (result.status === 400) return sendApiError(reply, 'WEAK_PASSWORD');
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

  for (const { method, url, operationId, summary, change } of [
    {
      method: 'POST',
      url: '/v1/auth/email/resend',
      operationId: 'resendEmailCode',
      summary: 'Kirim ulang kode verifikasi pendaftaran',
      change: false,
    },
    {
      method: 'PATCH',
      url: '/v1/auth/email/address',
      operationId: 'changePendingEmail',
      summary: 'Ubah alamat email pendaftaran dan kirim kode baru',
      change: true,
    },
  ] as const) {
    server.route<{ Body: EmailReplacement }>({
      method,
      url,
      bodyLimit: 1_024,
      schema: {
        operationId,
        summary,
        security: [],
        body: {
          type: 'object',
          additionalProperties: false,
          required: change
            ? ['challengeId', 'operationId', 'email']
            : ['challengeId', 'operationId'],
          properties: {
            challengeId: { type: 'string', format: 'uuid', writeOnly: true },
            operationId: { type: 'string', format: 'uuid', writeOnly: true },
            ...(change ? { email: { type: 'string', format: 'email', maxLength: 254 } } : {}),
          },
        },
        response: {
          202: {
            type: 'object',
            additionalProperties: false,
            required: ['challengeId', 'email', 'expiresAt', 'resendAvailableAt'],
            properties: {
              challengeId: { type: 'string', format: 'uuid' },
              email: { type: 'string', format: 'email' },
              expiresAt: { type: 'string', format: 'date-time' },
              resendAvailableAt: { type: 'string', format: 'date-time' },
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
      async handler(request, reply) {
        if (!replace) return sendApiError(reply, 503);
        try {
          const { status, ...result } = await replace(request.body, request.ip);
          if (status !== 202) return sendApiError(reply, status);
          return reply.code(202).header('cache-control', 'no-store').send(result);
        } catch {
          request.log.warn('Email registration replacement failed');
          return sendApiError(reply, 503);
        }
      },
    });
  }
}
