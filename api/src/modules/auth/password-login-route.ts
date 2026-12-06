import type { FastifyInstance } from 'fastify';
import type { Pool } from 'pg';

import { errorResponseSchema, sendApiError } from '../../http/errors.ts';
import { signInWithPassword } from './password-login.ts';
import { passwordMaxLength, passwordUnicodePattern } from './password-policy.ts';
import { sessionResponseSchema } from './sessions.ts';

/** Mendaftarkan endpoint `POST /v1/auth/login` dengan pesan kesalahan kredensial yang netral (`INVALID_CREDENTIALS`). */
export function registerPasswordLoginRoute(
  server: FastifyInstance,
  pool: Pool | undefined,
  key: Buffer | undefined,
): void {
  server.post<{ Body: { email: string; password: string } }>(
    '/v1/auth/login',
    {
      bodyLimit: 4_096,
      schema: {
        operationId: 'signInPassword',
        summary: 'Masuk dengan email dan kata sandi',
        security: [],
        body: {
          type: 'object',
          additionalProperties: false,
          required: ['email', 'password'],
          properties: {
            email: { type: 'string', format: 'email', maxLength: 254 },
            password: {
              type: 'string',
              minLength: 1,
              maxLength: passwordMaxLength,
              pattern: passwordUnicodePattern,
              writeOnly: true,
            },
          },
        },
        response: {
          200: sessionResponseSchema,
          400: errorResponseSchema,
          401: errorResponseSchema,
          413: errorResponseSchema,
          415: errorResponseSchema,
          429: errorResponseSchema,
          503: errorResponseSchema,
        },
      },
    },
    async (request, reply) => {
      if (!pool || !key) return sendApiError(reply, 503);
      try {
        const { email, password } = request.body;
        const result = await signInWithPassword(pool, key, email, password, request.ip);
        if (result.status === 401) return sendApiError(reply, 'INVALID_CREDENTIALS');
        if (result.status === 429) return sendApiError(reply, 429);
        return reply.header('cache-control', 'no-store').send(result.session);
      } catch {
        request.log.warn('Password sign-in failed');
        return sendApiError(reply, 503);
      }
    },
  );
}
