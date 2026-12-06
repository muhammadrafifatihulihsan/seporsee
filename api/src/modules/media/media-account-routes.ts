import type { FastifyInstance } from 'fastify';
import type { Pool } from 'pg';

import { bearerSecurity, withAuthenticatedAccount } from '../../http/auth-guard.ts';
import { errorResponseSchema } from '../../http/errors.ts';
import type { ObjectStorage } from '../../plugins/s3-storage.ts';
import { deleteAllAccountMedia, listAccountMedia } from './media-account.ts';

const uuidOrNull = { anyOf: [{ type: 'string', format: 'uuid' }, { type: 'null' }] };
const accountMediaItemSchema = {
  type: 'object',
  additionalProperties: false,
  required: [
    'mediaId',
    'purpose',
    'journalEntryId',
    'scanId',
    'contentType',
    'byteSize',
    'width',
    'height',
    'state',
    'expiresAt',
    'createdAt',
  ],
  properties: {
    mediaId: { type: 'string', format: 'uuid' },
    purpose: { type: 'string', enum: ['scan_draft', 'journal_photo', 'journal_thumbnail'] },
    journalEntryId: uuidOrNull,
    scanId: uuidOrNull,
    contentType: { type: 'string', enum: ['image/jpeg', 'image/png'] },
    byteSize: { type: 'integer' },
    width: { type: 'integer' },
    height: { type: 'integer' },
    state: { type: 'string', enum: ['active', 'expired', 'deleted'] },
    expiresAt: { type: 'string', format: 'date-time' },
    createdAt: { type: 'string', format: 'date-time' },
  },
};
const errors = {
  400: errorResponseSchema,
  401: errorResponseSchema,
  503: errorResponseSchema,
};

/** Rute manajemen foto tersimpan untuk layar Profil & Pengaturan. */
export function registerAccountMediaRoutes(
  server: FastifyInstance,
  pool: Pool | undefined,
  storage: ObjectStorage | undefined,
): void {
  server.get<{ Querystring: { limit?: string } }>(
    '/v1/me/media',
    {
      schema: {
        operationId: 'listAccountMedia',
        summary: 'Lihat daftar foto privat aktif yang masih tersimpan di server',
        security: bearerSecurity,
        querystring: {
          type: 'object',
          additionalProperties: false,
          properties: { limit: { type: 'string', pattern: '^(?:[1-9]|[1-4][0-9]|50)$' } },
        },
        response: {
          ...errors,
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['items'],
            properties: { items: { type: 'array', items: accountMediaItemSchema } },
          },
        },
      },
    },
    (request, reply) =>
      withAuthenticatedAccount(request, reply, pool, 'Account media list failed', async (db, id) =>
        reply.send(await listAccountMedia(db, id, Number(request.query.limit ?? '30'))),
      ),
  );

  server.delete(
    '/v1/me/media',
    {
      schema: {
        operationId: 'deleteAllAccountMedia',
        summary: 'Hapus semua foto privat akun di server tanpa menghapus data gizi jurnal',
        security: bearerSecurity,
        response: {
          ...errors,
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['deletedCount', 'affectedEntries'],
            properties: {
              deletedCount: { type: 'integer' },
              affectedEntries: { type: 'integer' },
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
        'Account media bulk deletion failed',
        async (db, id) => reply.send(await deleteAllAccountMedia(db, storage, id)),
      ),
  );
}
