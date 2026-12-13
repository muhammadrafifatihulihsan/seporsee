import type { FastifyInstance } from 'fastify';
import type { Pool } from 'pg';

import { errorResponseSchema, extractSafeErrorCode, sendApiError } from '../../http/errors.ts';
import { findCurrentLegalDocuments } from './repository.ts';

const legalDocumentSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['version', 'effectiveDate', 'title', 'body'],
  properties: {
    version: { type: 'string', example: 'v1.0' },
    effectiveDate: { type: 'string', format: 'date', example: '2001-01-01' },
    title: { type: 'string', example: 'Judul dokumen' },
    body: { type: 'string', example: 'Teks dokumen contoh.' },
  },
};

/** Mendaftarkan endpoint publik `GET /v1/legal/current` untuk membaca syarat & kebijakan privasi aktif. */
export function registerLegalRoutes(
  server: FastifyInstance,
  pool: Pool | undefined,
  timeZone: string,
): void {
  server.get(
    '/v1/legal/current',
    {
      schema: {
        operationId: 'getLegalVersions',
        summary: 'Ambil syarat dan kebijakan privasi yang berlaku',
        security: [],
        querystring: { type: 'object', additionalProperties: false, properties: {} },
        response: {
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['terms', 'privacy'],
            properties: { terms: legalDocumentSchema, privacy: legalDocumentSchema },
          },
          400: errorResponseSchema,
          503: errorResponseSchema,
        },
      },
    },
    async (request, reply) => {
      try {
        const documents = await findCurrentLegalDocuments(pool, timeZone);
        if (documents) {
          reply.header('cache-control', 'no-store');
          return documents;
        }
      } catch (error) {
        request.log.warn(
          { errorCode: extractSafeErrorCode(error) },
          'Legal document lookup failed',
        );
      }
      return sendApiError(reply, 503);
    },
  );
}
