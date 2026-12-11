import type { FastifyInstance } from 'fastify';
import type { Pool } from 'pg';

import { bearerSecurity, withAuthenticatedAccount } from '../../http/auth-guard.ts';
import { sendApiError } from '../../http/errors.ts';
import type { ObjectStorage } from '../../plugins/s3-storage.ts';
import {
  createConversation,
  deleteConversation,
  getConversation,
  listConversations,
} from './assistant.ts';
import { registerAssistantMessageRoutes } from './assistant-message-routes.ts';
import {
  assistantErrors,
  assistantModes,
  conversationSchema,
  messageSchema,
  proposalSchema,
  uuid,
} from './assistant-schemas.ts';
import { type AssistantProvider, runGroundedLocalAssistant } from './provider.ts';
import type { AssistantMode } from './tools.ts';

/**
 * Mendaftarkan rute siklus hidup percakapan Asisten Gizi AI (`POST/GET /v1/conversations`,
 * `GET/DELETE /v1/conversations/:id`) beserta sub-rute pengiriman pesan dan resolusi preferensi.
 */
export function registerAssistantRoutes(
  server: FastifyInstance,
  pool: Pool | undefined,
  provider: AssistantProvider = runGroundedLocalAssistant,
  storage?: ObjectStorage,
): void {
  server.post<{
    Body: {
      mode: AssistantMode;
      title?: string;
      scanId?: string;
      scanRevision?: number;
      journalEntryId?: string;
    };
  }>(
    '/v1/conversations',
    {
      bodyLimit: 4_096,
      schema: {
        operationId: 'createConversation',
        summary: 'Mulai percakapan Asisten Gizi AI untuk konsultasi atau perbandingan',
        security: bearerSecurity,
        body: {
          type: 'object',
          additionalProperties: false,
          required: ['mode'],
          properties: {
            mode: { type: 'string', enum: assistantModes },
            title: { type: 'string', minLength: 1, maxLength: 160, pattern: '\\S' },
            scanId: uuid,
            scanRevision: { type: 'integer', minimum: 1, maximum: 2_147_483_646 },
            journalEntryId: uuid,
          },
        },
        response: { ...assistantErrors, 201: conversationSchema },
      },
    },
    (request, reply) =>
      withAuthenticatedAccount(
        request,
        reply,
        pool,
        'Conversation create failed',
        async (db, id) => {
          const result = await createConversation(db, id, request.body);
          return 'conversation' in result
            ? reply.code(201).send(result.conversation)
            : sendApiError(reply, result.status);
        },
      ),
  );

  server.get<{ Querystring: { limit?: string } }>(
    '/v1/conversations',
    {
      schema: {
        operationId: 'listConversations',
        summary: 'Lihat daftar percakapan Asisten Gizi AI milik akun aktif',
        security: bearerSecurity,
        querystring: {
          type: 'object',
          additionalProperties: false,
          properties: { limit: { type: 'string', pattern: '^(?:[1-9]|[1-4][0-9]|50)$' } },
        },
        response: {
          ...assistantErrors,
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['conversations'],
            properties: { conversations: { type: 'array', items: conversationSchema } },
          },
        },
      },
    },
    (request, reply) =>
      withAuthenticatedAccount(request, reply, pool, 'Conversation list failed', async (db, id) =>
        reply.send(await listConversations(db, id, Number(request.query.limit ?? '20'))),
      ),
  );

  server.get<{ Params: { id: string } }>(
    '/v1/conversations/:id',
    {
      schema: {
        operationId: 'getConversation',
        summary: 'Lihat rincian percakapan dan seluruh pesannya',
        security: bearerSecurity,
        params: {
          type: 'object',
          additionalProperties: false,
          required: ['id'],
          properties: { id: uuid },
        },
        response: {
          ...assistantErrors,
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['conversation', 'messages', 'preferenceProposals'],
            properties: {
              conversation: conversationSchema,
              messages: { type: 'array', items: messageSchema },
              preferenceProposals: { type: 'array', items: proposalSchema },
            },
          },
        },
      },
    },
    (request, reply) =>
      withAuthenticatedAccount(request, reply, pool, 'Conversation read failed', async (db, id) => {
        const detail = await getConversation(db, id, request.params.id);
        return detail ? reply.send(detail) : sendApiError(reply, 404);
      }),
  );

  server.delete<{ Params: { id: string } }>(
    '/v1/conversations/:id',
    {
      schema: {
        operationId: 'deleteConversation',
        summary: 'Hapus percakapan Asisten Gizi AI milik akun aktif',
        security: bearerSecurity,
        params: {
          type: 'object',
          additionalProperties: false,
          required: ['id'],
          properties: { id: uuid },
        },
        response: { ...assistantErrors, 204: { type: 'null' } },
      },
    },
    (request, reply) =>
      withAuthenticatedAccount(
        request,
        reply,
        pool,
        'Conversation delete failed',
        async (db, id) => {
          const result = await deleteConversation(db, id, request.params.id);
          return result.status === 204 ? reply.code(204).send() : sendApiError(reply, 404);
        },
      ),
  );

  registerAssistantMessageRoutes(server, pool, provider, storage);
}
