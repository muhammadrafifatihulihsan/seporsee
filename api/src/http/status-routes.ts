import type { FastifyInstance } from 'fastify';

import { errorResponseSchema, extractSafeErrorCode, sendApiError } from './errors.ts';

const serviceName = 'seporsee-api';
const statusProperties = {
  status: { type: 'string', enum: ['ok'] },
  service: { type: 'string', enum: [serviceName] },
};
const livenessSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['status', 'service', 'timeZone', 'message'],
  properties: {
    ...statusProperties,
    timeZone: { type: 'string', example: 'Asia/Jakarta' },
    message: { type: 'string' },
  },
};
const readinessSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['status', 'service'],
  properties: statusProperties,
};

/**
 * Mendaftarkan endpoint liveness (`GET /`, `GET /health`) dan readiness PostgreSQL (`GET /ready`).
 * Readiness sengaja dipisah dari DeepSeek dan pengiriman email agar gangguan pihak ketiga tidak menjatuhkan API.
 */
export function registerStatusRoutes(
  server: FastifyInstance,
  timeZone: string,
  checkDatabase: () => Promise<boolean>,
): void {
  for (const [url, operationId] of [
    ['/', 'getRoot'],
    ['/health', 'getHealth'],
  ] as const) {
    server.get(
      url,
      {
        schema: {
          operationId,
          summary: 'Periksa status proses API',
          response: { 200: livenessSchema, 500: errorResponseSchema },
        },
      },
      async (_request, reply) => {
        reply.header('cache-control', 'no-store');
        return {
          status: 'ok',
          service: serviceName,
          timeZone,
          message: 'Layanan dasar backend seporsee siap dikembangkan.',
        };
      },
    );
  }

  server.get(
    '/ready',
    {
      schema: {
        operationId: 'getReadiness',
        summary: 'Periksa kesiapan API dan PostgreSQL',
        querystring: { type: 'object', additionalProperties: false, properties: {} },
        response: {
          200: readinessSchema,
          400: errorResponseSchema,
          500: errorResponseSchema,
          503: errorResponseSchema,
        },
      },
    },
    async (request, reply) => {
      try {
        if (await checkDatabase()) {
          reply.header('cache-control', 'no-store');
          return { status: 'ok', service: serviceName };
        }
        request.log.warn({ errorCode: 'DATABASE_NOT_READY' }, 'PostgreSQL readiness check failed');
      } catch (error) {
        request.log.warn(
          { errorCode: extractSafeErrorCode(error) },
          'PostgreSQL readiness check failed',
        );
      }
      return sendApiError(reply, 503);
    },
  );
}
