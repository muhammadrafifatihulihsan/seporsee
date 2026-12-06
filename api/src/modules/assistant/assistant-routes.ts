import type { FastifyInstance } from 'fastify';
import type { Pool } from 'pg';

import { bearerSecurity, withAuthenticatedAccount } from '../../http/auth-guard.ts';
import { errorResponseSchema, sendApiError } from '../../http/errors.ts';
import {
  createConversation,
  getConversation,
  listConversations,
  resolvePreferenceProposal,
  sendAssistantMessage,
} from './assistant.ts';
import { type AssistantProvider, runGroundedLocalAssistant } from './provider.ts';
import type { AssistantMode } from './tools.ts';

const uuid = { type: 'string', format: 'uuid' };
const instant = { type: 'string', format: 'date-time' };
const modes = ['consultation', 'comparison'] as const;

const citationSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['citationKey', 'kind', 'title', 'publisher', 'version', 'pageNumber', 'excerpt'],
  properties: {
    citationKey: { type: 'string' },
    kind: { type: 'string', enum: ['catalog', 'knowledge'] },
    title: { type: 'string' },
    publisher: { type: 'string' },
    version: { type: 'string' },
    pageNumber: { type: 'integer', nullable: true },
    excerpt: { type: 'string' },
  },
};

const proposalSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['proposalId', 'preferenceKey', 'proposedValue', 'reason', 'status'],
  properties: {
    proposalId: uuid,
    preferenceKey: { type: 'string' },
    proposedValue: { type: 'string' },
    reason: { type: 'string' },
    status: { type: 'string', enum: ['pending', 'confirmed', 'dismissed'] },
  },
};

const structuredSchema = {
  type: 'object',
  nullable: true,
  additionalProperties: false,
  required: [
    'summary',
    'comparisonTable',
    'allergyNotice',
    'educationNotice',
    'citations',
    'journalPatternNote',
    'preferenceProposal',
    'mutationBlocked',
  ],
  properties: {
    summary: { type: 'string' },
    comparisonTable: {
      type: 'object',
      nullable: true,
      additionalProperties: false,
      required: ['basisLabel', 'leftLabel', 'rightLabel', 'rows', 'note'],
      properties: {
        basisLabel: { type: 'string' },
        leftLabel: { type: 'string' },
        rightLabel: { type: 'string' },
        rows: {
          type: 'array',
          items: {
            type: 'object',
            additionalProperties: false,
            required: ['metric', 'leftValue', 'rightValue'],
            properties: {
              metric: { type: 'string' },
              leftValue: { type: 'string' },
              rightValue: { type: 'string' },
            },
          },
        },
        note: { type: 'string' },
      },
    },
    allergyNotice: { type: 'string', nullable: true },
    educationNotice: { type: 'string' },
    citations: { type: 'array', items: citationSchema },
    journalPatternNote: { type: 'string', nullable: true },
    preferenceProposal: { ...proposalSchema, nullable: true },
    mutationBlocked: { type: 'boolean' },
  },
};

const conversationSchema = {
  type: 'object',
  additionalProperties: false,
  required: [
    'conversationId',
    'mode',
    'title',
    'scanId',
    'scanRevision',
    'journalEntryId',
    'createdAt',
    'updatedAt',
  ],
  properties: {
    conversationId: uuid,
    mode: { type: 'string', enum: modes },
    title: { type: 'string', nullable: true },
    scanId: { ...uuid, nullable: true },
    scanRevision: { type: 'integer', nullable: true },
    journalEntryId: { ...uuid, nullable: true },
    createdAt: instant,
    updatedAt: instant,
  },
};

const messageSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['messageId', 'role', 'mode', 'content', 'structured', 'createdAt'],
  properties: {
    messageId: uuid,
    role: { type: 'string', enum: ['user', 'assistant'] },
    mode: { type: 'string', enum: modes },
    content: { type: 'string' },
    structured: structuredSchema,
    createdAt: instant,
  },
};

const errors = {
  400: errorResponseSchema,
  401: errorResponseSchema,
  404: errorResponseSchema,
  409: errorResponseSchema,
  413: errorResponseSchema,
  415: errorResponseSchema,
  503: errorResponseSchema,
};

export function registerAssistantRoutes(
  server: FastifyInstance,
  pool: Pool | undefined,
  provider: AssistantProvider = runGroundedLocalAssistant,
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
            mode: { type: 'string', enum: modes },
            title: { type: 'string', minLength: 1, maxLength: 160, pattern: '\\S' },
            scanId: uuid,
            scanRevision: { type: 'integer', minimum: 1, maximum: 2_147_483_646 },
            journalEntryId: uuid,
          },
        },
        response: { ...errors, 201: conversationSchema },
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
          ...errors,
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
          ...errors,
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
            mode: { type: 'string', enum: modes },
            message: { type: 'string', minLength: 1, maxLength: 1_500, pattern: '\\S' },
            scanId: uuid,
            scanRevision: { type: 'integer', minimum: 1, maximum: 2_147_483_646 },
            journalEntryId: uuid,
          },
        },
        response: {
          ...errors,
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
          ...errors,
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
}
