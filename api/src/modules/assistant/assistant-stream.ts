import { Readable } from 'node:stream';
import type { FastifyInstance } from 'fastify';
import type { Pool } from 'pg';

import { bearerSecurity, withAuthenticatedAccount } from '../../http/auth-guard.ts';
import { sendApiError } from '../../http/errors.ts';
import type { ObjectStorage } from '../../plugins/s3-storage.ts';
import { sendAssistantMessage } from './assistant.ts';
import { assistantErrors, assistantModes, uuid } from './assistant-schemas.ts';
import type { AssistantProvider } from './provider.ts';
import type { AssistantMode } from './tools.ts';

function formatSse(event: string, data: unknown): string {
  return `event: ${event}\ndata: ${JSON.stringify(data)}\n\n`;
}

/** Rute SSE (Server-Sent Events) untuk streaming jawaban Asisten Gizi AI secara real-time. */
export function registerAssistantStreamRoute(
  server: FastifyInstance,
  pool: Pool | undefined,
  provider: AssistantProvider,
  storage?: ObjectStorage,
): void {
  server.post<{
    Params: { id: string };
    Body: {
      mode: AssistantMode;
      message: string;
      scanId?: string;
      scanRevision?: number;
      journalEntryId?: string;
      photos?: { mediaId: string; kind: 'meal' | 'product' }[];
    };
  }>(
    '/v1/conversations/:id/messages/stream',
    {
      bodyLimit: 8_192,
      schema: {
        operationId: 'streamAssistantMessage',
        summary: 'Kirim pesan ke Asisten Gizi AI dan terima jawaban real-time via SSE',
        security: bearerSecurity,
        params: {
          type: 'object',
          additionalProperties: false,
          required: ['id'],
          properties: { id: uuid },
        },
        body: {
          type: 'object',
          additionalProperties: false,
          required: ['mode', 'message'],
          properties: {
            mode: { type: 'string', enum: assistantModes },
            message: { type: 'string', minLength: 1, maxLength: 1_500, pattern: '\\S' },
            scanId: uuid,
            scanRevision: { type: 'integer', minimum: 1, maximum: 2_147_483_646 },
            journalEntryId: uuid,
            photos: {
              type: 'array',
              minItems: 2,
              maxItems: 2,
              items: {
                type: 'object',
                additionalProperties: false,
                required: ['mediaId', 'kind'],
                properties: {
                  mediaId: uuid,
                  kind: { type: 'string', enum: ['meal', 'product'] },
                },
              },
            },
          },
        },
        response: {
          ...assistantErrors,
          200: {
            description: 'Aliran text/event-stream berisi event status, delta, done, atau error',
            type: 'string',
          },
        },
      },
    },
    (request, reply) =>
      withAuthenticatedAccount(
        request,
        reply,
        pool,
        'Assistant stream failed',
        async (db, accountId) => {
          const owned = await db.query(
            'SELECT 1 FROM seporsee.assistant_conversations WHERE account_id = $1 AND id = $2',
            [accountId, request.params.id],
          );
          if (owned.rowCount !== 1) return sendApiError(reply, 404);

          const body = request.body;
          const convId = request.params.id;
          const stream = Readable.from(
            (async function* generate() {
              yield formatSse('status', {
                stage: 'retrieving',
                message: 'Memeriksa profil, catatan jurnal, dan referensi gizi...',
              });
              try {
                const result = await sendAssistantMessage(
                  db,
                  accountId,
                  convId,
                  body,
                  provider,
                  storage,
                );
                if (!('exchange' in result)) {
                  yield formatSse('error', {
                    error:
                      result.status === 400
                        ? 'INVALID_REQUEST'
                        : result.status === 503
                          ? 'SERVICE_UNAVAILABLE'
                          : 'NOT_FOUND',
                    message: body.photos
                      ? 'Gunakan dua foto sejenis yang masih tersedia untuk dibandingkan.'
                      : 'Referensi percakapan atau data terkait tidak ditemukan.',
                  });
                  return;
                }
                yield formatSse('delta', {
                  index: 0,
                  text: result.exchange.assistantMessage.content,
                });
                yield formatSse('done', result.exchange);
              } catch (err) {
                request.log.warn(
                  { err: err instanceof Error ? err.message : 'unknown' },
                  'Assistant stream execution failed',
                );
                yield formatSse('error', {
                  error: 'SERVICE_UNAVAILABLE',
                  message: 'Asisten belum dapat merespons. Coba lagi nanti.',
                });
              }
            })(),
          );
          return reply
            .code(200)
            .header('content-type', 'text/event-stream; charset=utf-8')
            .header('cache-control', 'no-cache, no-transform')
            .header('x-accel-buffering', 'no')
            .send(stream);
        },
      ),
  );
}
