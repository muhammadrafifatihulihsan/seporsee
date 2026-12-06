import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import type { Pool } from 'pg';
import { withAuthenticatedAccount } from '../../http/auth-guard.ts';
import { errorResponseSchema, sendApiError } from '../../http/errors.ts';
import { bearerSecurity, readBearerToken, tokenPattern } from '../auth/sessions.ts';
import {
  getAccountDataSummary,
  getAccountDeletionStatus,
  requestAccountDeletion,
} from './account-deletion.ts';
import {
  explanationStyles,
  focusChoices,
  getAccountProfile,
  knownAllergens,
  normalizePreferences,
  type PreferencesUpdate,
  updateAccountPreferences,
  updateNickname,
} from './account-profile.ts';

const preferenceProperties = {
  focuses: {
    type: 'array',
    maxItems: focusChoices.length,
    uniqueItems: true,
    items: { type: 'string', enum: focusChoices },
  },
  allergies: {
    oneOf: [
      {
        type: 'object',
        additionalProperties: false,
        required: ['status'],
        properties: { status: { type: 'string', enum: ['unanswered', 'none'] } },
      },
      {
        type: 'object',
        additionalProperties: false,
        required: ['status', 'known', 'custom'],
        properties: {
          status: { type: 'string', enum: ['reported'] },
          known: {
            type: 'array',
            uniqueItems: true,
            maxItems: knownAllergens.length,
            items: { type: 'string', enum: knownAllergens },
          },
          custom: {
            type: 'array',
            maxItems: 20,
            uniqueItems: true,
            items: { type: 'string', minLength: 1, maxLength: 60, pattern: '\\S' },
          },
        },
      },
    ],
  },
  explanationStyle: { type: 'string', enum: explanationStyles },
  showHomeSummary: { type: 'boolean' },
  onboardingStep: { type: 'integer', enum: [1, 2, 3, 4] },
};

const profileProperties = {
  accountId: { type: 'string', format: 'uuid' },
  email: { type: 'string', format: 'email' },
  nickname: { type: 'string' },
  emailVerifiedAt: { type: 'string', format: 'date-time' },
  ...preferenceProperties,
};

const profileResponses = {
  200: {
    type: 'object',
    additionalProperties: false,
    required: Object.keys(profileProperties),
    properties: profileProperties,
  },
  400: errorResponseSchema,
  401: errorResponseSchema,
  503: errorResponseSchema,
};

export function registerProfileRoutes(server: FastifyInstance, pool: Pool | undefined): void {
  async function sendProfile(
    request: FastifyRequest,
    reply: FastifyReply,
    find: (db: Pool, token: string) => ReturnType<typeof getAccountProfile>,
  ) {
    const token = readBearerToken(request.headers.authorization);
    if (!token) return sendApiError(reply, 401);
    if (!pool) return sendApiError(reply, 503);
    try {
      const account = await find(pool, token);
      if (!account) return sendApiError(reply, 401);
      return reply
        .header('cache-control', 'no-store')
        .send({ ...account, emailVerifiedAt: account.emailVerifiedAt.toISOString() });
    } catch {
      request.log.warn('Account profile operation failed');
      return sendApiError(reply, 503);
    }
  }

  server.get(
    '/v1/me',
    {
      schema: {
        operationId: 'getCurrentAccount',
        summary: 'Lihat profil dan preferensi akun aktif',
        security: bearerSecurity,
        querystring: { type: 'object', properties: {}, additionalProperties: false },
        response: profileResponses,
      },
    },
    (request, reply) => sendProfile(request, reply, getAccountProfile),
  );

  server.patch<{ Body: { nickname: string } }>(
    '/v1/me/profile',
    {
      bodyLimit: 2_048,
      schema: {
        operationId: 'updateProfile',
        summary: 'Ubah nama panggilan akun aktif',
        security: bearerSecurity,
        body: {
          type: 'object',
          additionalProperties: false,
          required: ['nickname'],
          properties: {
            nickname: { type: 'string', minLength: 1, maxLength: 100, pattern: '\\S' },
          },
        },
        response: { ...profileResponses, 413: errorResponseSchema, 415: errorResponseSchema },
      },
    },
    (request, reply) =>
      sendProfile(request, reply, (db, token) => updateNickname(db, token, request.body.nickname)),
  );

  server.patch<{ Body: PreferencesUpdate }>(
    '/v1/me/preferences',
    {
      bodyLimit: 8_192,
      schema: {
        operationId: 'updatePreferences',
        summary: 'Simpan preferensi dan progres onboarding akun aktif',
        security: bearerSecurity,
        body: {
          type: 'object',
          additionalProperties: false,
          minProperties: 1,
          properties: preferenceProperties,
        },
        response: { ...profileResponses, 413: errorResponseSchema, 415: errorResponseSchema },
      },
    },
    (request, reply) => {
      const preferences = normalizePreferences(request.body);
      if (!preferences) return sendApiError(reply, 400);
      return sendProfile(request, reply, (db, token) =>
        updateAccountPreferences(db, token, preferences),
      );
    },
  );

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
              earliestMediaExpiresAt: { type: 'string', format: 'date-time', nullable: true },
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
              requestedAt: { type: 'string', format: 'date-time' },
              completedAt: { type: 'string', format: 'date-time', nullable: true },
              expiresAt: { type: 'string', format: 'date-time' },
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
              requestedAt: { type: 'string', format: 'date-time' },
              completedAt: { type: 'string', format: 'date-time', nullable: true },
              expiresAt: { type: 'string', format: 'date-time' },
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
