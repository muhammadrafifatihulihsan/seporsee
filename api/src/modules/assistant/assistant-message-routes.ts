import type { FastifyInstance } from 'fastify';
import type { Pool } from 'pg';

import { bearerSecurity, withAuthenticatedAccount } from '../../http/auth-guard.ts';
import { sendApiError } from '../../http/errors.ts';
import type { ObjectStorage } from '../../plugins/s3-storage.ts';
import { resolvePreferenceProposal, sendAssistantMessage } from './assistant.ts';
import {
  assistantErrors,
  assistantModes,
  instant,
  messageSchema,
  uuid,
} from './assistant-schemas.ts';
import { registerAssistantStreamRoute } from './assistant-stream.ts';
import type { AssistantProvider } from './provider.ts';
import type { AssistantMode } from './tools.ts';

/**
 * Mendaftarkan rute pesan Asisten Gizi AI (`POST .../messages` JSON, `POST .../messages/stream` SSE,
 * dan `POST .../preference-proposals/:proposalId/resolve`).
 */
export function registerAssistantMessageRoutes(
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
    };
  }>(
    '/v1/conversations/:id/messages',
    {
      bodyLimit: 8_192,
      schema: {
        operationId: 'sendAssistantMessage',
        summary: 'Kirim pesan konsultasi atau perbandingan gizi ke Asisten AI',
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
          },
        },
        response: {
          ...assistantErrors,
          201: {
            type: 'object',
            additionalProperties: false,
            required: ['userMessage', 'assistantMessage'],
            properties: { userMessage: messageSchema, assistantMessage: messageSchema },
          },
        },
      },
    },
    (request, reply) =>
      withAuthenticatedAccount(request, reply, pool, 'Assistant message failed', async (db, id) => {
        const result = await sendAssistantMessage(
          db,
          id,
          request.params.id,
          request.body,
          provider,
        );
        return 'exchange' in result
          ? reply.code(201).send(result.exchange)
          : sendApiError(reply, result.status);
      }),
  );

  server.post<{
    Params: { id: string; proposalId: string };
    Body: { action: 'confirm' | 'dismiss' };
  }>(
    '/v1/conversations/:id/preference-proposals/:proposalId/resolve',
    {
      bodyLimit: 1_024,
      schema: {
        operationId: 'resolvePreferenceProposal',
        summary: 'Konfirmasi atau tolak saran penyimpanan preferensi dari percakapan',
        security: bearerSecurity,
        params: {
          type: 'object',
          additionalProperties: false,
          required: ['id', 'proposalId'],
          properties: { id: uuid, proposalId: uuid },
        },
        body: {
          type: 'object',
          additionalProperties: false,
          required: ['action'],
          properties: { action: { type: 'string', enum: ['confirm', 'dismiss'] } },
        },
        response: {
          ...assistantErrors,
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['proposalId', 'preferenceKey', 'proposedValue', 'status', 'resolvedAt'],
            properties: {
              proposalId: uuid,
              preferenceKey: { type: 'string' },
              proposedValue: { type: 'string' },
              status: { type: 'string', enum: ['confirmed', 'dismissed'] },
              resolvedAt: instant,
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
        'Proposal resolution failed',
        async (db, id) => {
          const result = await resolvePreferenceProposal(
            db,
            id,
            request.params.id,
            request.params.proposalId,
            request.body.action,
          );
          return 'proposal' in result
            ? reply.send(result.proposal)
            : sendApiError(reply, result.status);
        },
      ),
  );

  registerAssistantStreamRoute(server, pool, provider, storage);
}
