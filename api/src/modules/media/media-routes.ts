import type { FastifyInstance } from 'fastify';
import type { Pool } from 'pg';

import { bearerSecurity, withAuthenticatedAccount } from '../../http/auth-guard.ts';
import { errorResponseSchema, sendApiError } from '../../http/errors.ts';
import type { ObjectStorage } from '../../plugins/s3-storage.ts';
import { getJournalEntry } from '../journal/journal.ts';
import { entrySchema } from '../journal/journal-routes.ts';
import { MAX_IMAGE_BYTES, sanitizeImage } from './image-validator.ts';
import { deleteJournalMedia, type MediaPurpose, readMediaContent, uploadMedia } from './media.ts';
import { registerAccountMediaRoutes } from './media-account-routes.ts';

const uuid = { type: 'string', format: 'uuid' };
const mediaSchema = {
  type: 'object',
  additionalProperties: false,
  required: [
    'mediaId',
    'purpose',
    'contentType',
    'byteSize',
    'width',
    'height',
    'state',
    'expiresAt',
  ],
  properties: {
    mediaId: uuid,
    purpose: { type: 'string', enum: ['scan_draft', 'journal_photo', 'journal_thumbnail'] },
    contentType: { type: 'string', enum: ['image/jpeg', 'image/png'] },
    byteSize: { type: 'integer' },
    width: { type: 'integer' },
    height: { type: 'integer' },
    state: { type: 'string', enum: ['active', 'expired', 'deleted'] },
    expiresAt: { type: 'string', format: 'date-time' },
  },
};
const errors = {
  400: errorResponseSchema,
  401: errorResponseSchema,
  404: errorResponseSchema,
  409: errorResponseSchema,
  410: errorResponseSchema,
  413: errorResponseSchema,
  415: errorResponseSchema,
  503: errorResponseSchema,
};

/** Unggah dan baca foto privat. Penyimpanan objek yang tidak dikonfigurasi menjawab 503. */
export function registerMediaRoutes(
  server: FastifyInstance,
  pool: Pool | undefined,
  storage: ObjectStorage | undefined,
): void {
  // Parser mentah hanya berlaku untuk rute unggah agar rute JSON lain tidak berubah.
  server.register(async (scope) => {
    scope.addContentTypeParser(
      ['image/jpeg', 'image/png'],
      { parseAs: 'buffer', bodyLimit: MAX_IMAGE_BYTES },
      (_request, body, done) => done(null, body),
    );

    scope.post<{
      Querystring: { purpose: MediaPurpose; scanId?: string; entryId?: string };
      Body: Buffer;
    }>(
      '/v1/media/uploads',
      {
        bodyLimit: MAX_IMAGE_BYTES,
        schema: {
          operationId: 'uploadMedia',
          summary: 'Unggah foto privat untuk draf pemindaian atau entri jurnal',
          security: bearerSecurity,
          querystring: {
            type: 'object',
            additionalProperties: false,
            required: ['purpose'],
            properties: {
              purpose: { type: 'string', enum: ['scan_draft', 'journal_photo'] },
              scanId: uuid,
              entryId: uuid,
            },
          },
          response: { ...errors, 200: mediaSchema, 201: mediaSchema },
        },
      },
      (request, reply) =>
        withAuthenticatedAccount(request, reply, pool, 'Media upload failed', async (db, id) => {
          if (!storage) return sendApiError(reply, 503);
          if (!Buffer.isBuffer(request.body)) return sendApiError(reply, 415);
          const checked = sanitizeImage(request.body, request.headers['content-type'] ?? '');
          if (!checked.ok) {
            return sendApiError(reply, checked.reason === 'TOO_LARGE' ? 413 : 415);
          }
          const result = await uploadMedia(db, storage, id, {
            purpose: request.query.purpose,
            scanId: request.query.scanId,
            entryId: request.query.entryId,
            image: checked.image,
          });
          return 'media' in result
            ? reply.code(result.status).send(result.media)
            : sendApiError(reply, result.status);
        }),
    );
  });

  server.get<{ Params: { id: string } }>(
    '/v1/media/:id/content',
    {
      schema: {
        operationId: 'getMediaContent',
        summary: 'Unduh foto privat milik akun selama masih aktif',
        security: bearerSecurity,
        params: {
          type: 'object',
          additionalProperties: false,
          required: ['id'],
          properties: { id: uuid },
        },
        response: errors,
      },
    },
    (request, reply) =>
      withAuthenticatedAccount(request, reply, pool, 'Media read failed', async (db, id) => {
        if (!storage) return sendApiError(reply, 503);
        const result = await readMediaContent(db, storage, id, request.params.id);
        if (!('body' in result) || !result.body || !result.contentType) {
          return sendApiError(reply, result.status === 200 ? 500 : result.status);
        }
        return reply
          .header('cache-control', 'private, no-store')
          .header('x-content-type-options', 'nosniff')
          .type(result.contentType)
          .send(result.body);
      }),
  );

  server.delete<{ Params: { id: string } }>(
    '/v1/journal-entries/:id/media',
    {
      schema: {
        operationId: 'deleteJournalMedia',
        summary: 'Hapus foto server entri jurnal tanpa menghapus hasil gizinya',
        security: bearerSecurity,
        params: {
          type: 'object',
          additionalProperties: false,
          required: ['id'],
          properties: { id: uuid },
        },
        response: { ...errors, 200: entrySchema },
      },
    },
    (request, reply) =>
      withAuthenticatedAccount(request, reply, pool, 'Media deletion failed', async (db, id) => {
        const result = await deleteJournalMedia(db, storage, id, request.params.id);
        if (result.status !== 200) return sendApiError(reply, result.status);
        const entry = await getJournalEntry(db, id, request.params.id);
        return entry ? reply.send(entry) : sendApiError(reply, 404);
      }),
  );

  registerAccountMediaRoutes(server, pool, storage);
}
