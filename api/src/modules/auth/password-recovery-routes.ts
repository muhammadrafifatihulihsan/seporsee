import type { FastifyInstance } from 'fastify';
import type { Pool } from 'pg';

import { errorResponseSchema, sendApiError } from '../../http/errors.ts';
import type { RegistrationOtpEmail } from './local-otp-mail.ts';
import {
  isCompromisedPassword,
  passwordMaxLength,
  passwordMinLength,
  passwordUnicodePattern,
} from './password-policy.ts';
import {
  confirmPasswordReset,
  deliverPasswordResetBatch,
  requestPasswordReset,
} from './password-recovery.ts';
import { tokenPattern } from './sessions.ts';

const errors = {
  400: errorResponseSchema,
  413: errorResponseSchema,
  415: errorResponseSchema,
  503: errorResponseSchema,
};

/**
 * Mendaftarkan endpoint pemulihan kata sandi (`reset-requests` netral 202 dan `resets` sekali pakai 204).
 * Memvalidasi sandi baru terhadap kebijakan panjang 15–128 karakter dan daftar sandi bocor.
 */
export function registerPasswordRecoveryRoutes(
  server: FastifyInstance,
  pool: Pool | undefined,
  key: Buffer | undefined,
  sendPasswordReset?: (email: RegistrationOtpEmail) => Promise<void>,
): void {
  server.post<{ Body: { email: string } }>(
    '/v1/auth/password/reset-requests',
    {
      bodyLimit: 1_024,
      schema: {
        operationId: 'requestPasswordReset',
        summary: 'Minta pemulihan kata sandi',
        security: [],
        body: {
          type: 'object',
          additionalProperties: false,
          required: ['email'],
          properties: { email: { type: 'string', format: 'email', maxLength: 254 } },
        },
        response: {
          ...errors,
          202: {
            type: 'object',
            additionalProperties: false,
            required: ['message'],
            properties: { message: { type: 'string' } },
          },
        },
      },
    },
    async (request, reply) => {
      if (!pool || !key) return sendApiError(reply, 503);
      try {
        await requestPasswordReset(pool, key, request.body.email, request.ip);
        if (sendPasswordReset) {
          // Kirim segera di latar belakang agar email reset langsung diterima tanpa menunggu poll worker,
          // namun tetap memakai lease `FOR UPDATE SKIP LOCKED` dan respons 202 netral.
          void deliverPasswordResetBatch(pool, key, sendPasswordReset).catch(() => {
            request.log.warn('Immediate password reset delivery failed');
          });
        }
        return reply.code(202).header('cache-control', 'no-store').send({
          message: 'Jika akun memenuhi syarat, email pemulihan akan dikirim.',
        });
      } catch {
        request.log.warn('Password reset request failed');
        return sendApiError(reply, 503);
      }
    },
  );

  server.post<{ Body: { token: string; password: string } }>(
    '/v1/auth/password/resets',
    {
      bodyLimit: 4_096,
      schema: {
        operationId: 'confirmPasswordReset',
        summary: 'Ganti kata sandi dengan token pemulihan',
        security: [],
        body: {
          type: 'object',
          additionalProperties: false,
          required: ['token', 'password'],
          properties: {
            token: { type: 'string', pattern: tokenPattern, writeOnly: true },
            password: {
              type: 'string',
              minLength: passwordMinLength,
              maxLength: passwordMaxLength,
              pattern: passwordUnicodePattern,
              writeOnly: true,
            },
          },
        },
        response: { ...errors, 204: { type: 'null' } },
      },
    },
    async (request, reply) => {
      if (!pool || !key) return sendApiError(reply, 503);
      const { token, password } = request.body;
      if (isCompromisedPassword(password)) return sendApiError(reply, 'WEAK_PASSWORD');
      try {
        if (!(await confirmPasswordReset(pool, token, password))) return sendApiError(reply, 400);
        return reply.code(204).header('cache-control', 'no-store').send();
      } catch {
        request.log.warn('Password reset confirmation failed');
        return sendApiError(reply, 503);
      }
    },
  );
}
