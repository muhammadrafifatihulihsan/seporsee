import type { FastifyInstance } from 'fastify';
import type { Pool } from 'pg';

import { bearerSecurity, withAuthenticatedAccount } from '../../http/auth-guard.ts';
import { errorResponseSchema, sendApiError } from '../../http/errors.ts';
import {
  createGoogleChallenge,
  type GoogleTokenVerifier,
  linkGoogleAccount,
  signInWithGoogle,
} from './google-auth.ts';
import { sessionResponseSchema } from './sessions.ts';

const uuid = { type: 'string', format: 'uuid' };
const errors = {
  400: errorResponseSchema,
  401: errorResponseSchema,
  409: errorResponseSchema,
  413: errorResponseSchema,
  415: errorResponseSchema,
  503: errorResponseSchema,
};

/**
 * Mendaftarkan rute autentikasi Google Android (`challenges`, `google`, dan `google/link`).
 * Seluruh respons sesi diberi header `cache-control: no-store`.
 */
export function registerGoogleAuthRoutes(
  server: FastifyInstance,
  pool: Pool | undefined,
  timeZone: string,
  verifier: GoogleTokenVerifier | undefined,
  authRateLimitKey?: Buffer,
): void {
  server.post(
    '/v1/auth/google/challenges',
    {
      bodyLimit: 1_024,
      schema: {
        operationId: 'createGoogleChallenge',
        summary: 'Terbitkan nonce sekali pakai untuk masuk dengan Google di Android',
        response: {
          201: {
            type: 'object',
            additionalProperties: false,
            required: ['challengeId', 'nonce', 'expiresAt'],
            properties: {
              challengeId: uuid,
              nonce: { type: 'string' },
              expiresAt: { type: 'string', format: 'date-time' },
            },
          },
          429: errorResponseSchema,
          503: errorResponseSchema,
        },
      },
    },
    async (request, reply) => {
      if (!pool || !verifier) return sendApiError(reply, 503);
      try {
        const result = await createGoogleChallenge(pool, authRateLimitKey, request.ip);
        if (!('challenge' in result)) return sendApiError(reply, result.status);
        return reply.code(201).header('cache-control', 'no-store').send(result.challenge);
      } catch {
        request.log.warn('Google challenge issuance failed');
        return sendApiError(reply, 503);
      }
    },
  );

  server.post<{
    Body: { challengeId: string; idToken: string; termsVersion?: string; privacyVersion?: string };
  }>(
    '/v1/auth/google',
    {
      bodyLimit: 8_192,
      schema: {
        operationId: 'signInWithGoogle',
        summary: 'Masuk atau daftar dengan token identitas Google tanpa OTP email',
        body: {
          type: 'object',
          additionalProperties: false,
          required: ['challengeId', 'idToken'],
          properties: {
            challengeId: uuid,
            idToken: { type: 'string', minLength: 20, maxLength: 6_000 },
            termsVersion: { type: 'string', minLength: 1, maxLength: 64 },
            privacyVersion: { type: 'string', minLength: 1, maxLength: 64 },
          },
        },
        response: { ...errors, 200: sessionResponseSchema, 201: sessionResponseSchema },
      },
    },
    async (request, reply) => {
      if (!pool || !verifier) return sendApiError(reply, 503);
      try {
        const result = await signInWithGoogle(pool, verifier, timeZone, request.body);
        if ('session' in result && result.session) {
          return reply
            .code(result.status as 200 | 201)
            .header('cache-control', 'no-store')
            .send(result.session);
        }
        return sendApiError(reply, 'session' in result ? 500 : result.status);
      } catch {
        request.log.warn('Google authentication failed');
        return sendApiError(reply, 503);
      }
    },
  );

  server.post<{ Body: { challengeId: string; idToken: string } }>(
    '/v1/auth/google/link',
    {
      bodyLimit: 8_192,
      schema: {
        operationId: 'linkGoogleAccount',
        summary: 'Tautkan identitas Google ke akun aktif setelah pembuktian kepemilikan',
        security: bearerSecurity,
        body: {
          type: 'object',
          additionalProperties: false,
          required: ['challengeId', 'idToken'],
          properties: {
            challengeId: uuid,
            idToken: { type: 'string', minLength: 20, maxLength: 6_000 },
          },
        },
        response: {
          ...errors,
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['linked', 'provider', 'email'],
            properties: {
              linked: { type: 'boolean' },
              provider: { type: 'string', enum: ['google'] },
              email: { type: 'string', format: 'email' },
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
        'Google link failed',
        async (db, accountId) => {
          if (!verifier) return sendApiError(reply, 503);
          const result = await linkGoogleAccount(db, verifier, accountId, request.body);
          return 'linked' in result
            ? reply.send(result.linked)
            : sendApiError(reply, result.status);
        },
      ),
  );
}
