import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import type { Pool } from 'pg';

import { errorResponseSchema, sendApiError } from '../../http/errors.ts';
import { bearerSecurity, readBearerToken } from '../auth/sessions.ts';
import { registerAccountDeletionRoutes } from './account-deletion-routes.ts';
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
  hasPassword: { type: 'boolean' },
  googleLinked: { type: 'boolean' },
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

/** Mendaftarkan rute profil & onboarding (`GET /v1/me`, `PATCH /v1/me/profile`, `PATCH /v1/me/preferences`). */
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

  registerAccountDeletionRoutes(server, pool);
}
