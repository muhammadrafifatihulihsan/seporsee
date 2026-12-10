import { createHash, timingSafeEqual } from 'node:crypto';
import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import type { Pool } from 'pg';

import { bearerSecurity, withAuthenticatedAccount } from '../../http/auth-guard.ts';
import { sendApiError } from '../../http/errors.ts';
import {
  listPublishedKnowledgeDocuments,
  publishKnowledgeVersion,
  revokeKnowledgeVersion,
  searchPublishedKnowledge,
} from './knowledge.ts';
import {
  knowledgeDocumentSchema,
  knowledgeErrors,
  knowledgeParamsSchema,
  knowledgePassageSchema,
  uuid,
} from './knowledge-schemas.ts';

function matchesOperatorKey(provided: string | undefined, expected: string | undefined): boolean {
  if (!provided || !expected) return false;
  const a = createHash('sha256').update(provided).digest();
  const b = createHash('sha256').update(expected).digest();
  return timingSafeEqual(a, b);
}

/** Rute publik terautentikasi untuk membaca & mencari RAG, serta rute operator terbit/cabut. */
export function registerKnowledgeRoutes(
  server: FastifyInstance,
  pool: Pool | undefined,
  operatorApiKey: string | undefined,
): void {
  server.get(
    '/v1/knowledge/documents',
    {
      schema: {
        operationId: 'listKnowledgeDocuments',
        summary: 'Lihat daftar dokumen referensi gizi aktif yang dirujuk RAG',
        security: bearerSecurity,
        querystring: { type: 'object', properties: {}, additionalProperties: false },
        response: {
          ...knowledgeErrors,
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['documents'],
            properties: { documents: { type: 'array', items: knowledgeDocumentSchema } },
          },
        },
      },
    },
    (request, reply) =>
      withAuthenticatedAccount(request, reply, pool, 'Knowledge list failed', async (db) =>
        reply.send({ documents: await listPublishedKnowledgeDocuments(db) }),
      ),
  );

  server.get<{ Querystring: { q: string; limit?: string } }>(
    '/v1/knowledge/search',
    {
      schema: {
        operationId: 'searchKnowledge',
        summary: 'Cari kutipan bernomor halaman dari dokumen gizi terbit (RAG)',
        security: bearerSecurity,
        querystring: {
          type: 'object',
          additionalProperties: false,
          required: ['q'],
          properties: {
            q: { type: 'string', minLength: 2, maxLength: 200, pattern: '\\S' },
            limit: { type: 'string', pattern: '^(?:[1-9]|1[0-5])$' },
          },
        },
        response: {
          ...knowledgeErrors,
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['passages'],
            properties: { passages: { type: 'array', items: knowledgePassageSchema } },
          },
        },
      },
    },
    (request, reply) =>
      withAuthenticatedAccount(request, reply, pool, 'Knowledge search failed', async (db) =>
        reply.send({
          passages: await searchPublishedKnowledge(
            db,
            request.query.q,
            Number(request.query.limit ?? '5'),
          ),
        }),
      ),
  );

  async function withOperator(
    request: FastifyRequest,
    reply: FastifyReply,
    run: (db: Pool) => Promise<FastifyReply>,
  ) {
    if (!pool || !operatorApiKey) return sendApiError(reply, 503);
    const token = request.headers['x-operator-token'];
    if (typeof token !== 'string' || !matchesOperatorKey(token, operatorApiKey)) {
      return sendApiError(reply, 401);
    }
    try {
      reply.header('cache-control', 'no-store');
      return await run(pool);
    } catch {
      request.log.warn('Operator knowledge action failed');
      return sendApiError(reply, 503);
    }
  }

  server.post<{
    Params: { id: string };
    Body: { reviewNotes: string; allowPartialPages?: boolean };
  }>(
    '/v1/internal/knowledge/versions/:id/publish',
    {
      bodyLimit: 2_048,
      schema: {
        operationId: 'publishKnowledgeVersionOp',
        summary: 'Terbitkan versi dokumen RAG setelah peninjauan operator',
        security: [{ operatorToken: [] }],
        params: knowledgeParamsSchema,
        body: {
          type: 'object',
          additionalProperties: false,
          required: ['reviewNotes'],
          properties: {
            reviewNotes: { type: 'string', minLength: 3, maxLength: 500, pattern: '\\S' },
            allowPartialPages: { type: 'boolean' },
          },
        },
        response: {
          ...knowledgeErrors,
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['versionId', 'documentId', 'status'],
            properties: { versionId: uuid, documentId: uuid, status: { type: 'string' } },
          },
        },
      },
    },
    (req, reply) =>
      withOperator(req, reply, async (db) => {
        const res = await publishKnowledgeVersion(db, req.params.id, req.body.reviewNotes, {
          allowPartialPages: Boolean(req.body.allowPartialPages),
        });
        return res.ok
          ? reply.send({
              versionId: res.versionId,
              documentId: res.documentId,
              status: 'published',
            })
          : sendApiError(reply, res.reason === 'NOT_FOUND' ? 404 : 409);
      }),
  );

  server.post<{ Params: { id: string }; Body: { reason: string } }>(
    '/v1/internal/knowledge/versions/:id/revoke',
    {
      bodyLimit: 2_048,
      schema: {
        operationId: 'revokeKnowledgeVersionOp',
        summary: 'Cabut versi dokumen RAG agar tidak lagi dikutip asisten',
        security: [{ operatorToken: [] }],
        params: knowledgeParamsSchema,
        body: {
          type: 'object',
          additionalProperties: false,
          required: ['reason'],
          properties: { reason: { type: 'string', minLength: 3, maxLength: 500, pattern: '\\S' } },
        },
        response: {
          ...knowledgeErrors,
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['versionId', 'status'],
            properties: { versionId: uuid, status: { type: 'string' } },
          },
        },
      },
    },
    (req, reply) =>
      withOperator(req, reply, async (db) =>
        (await revokeKnowledgeVersion(db, req.params.id, req.body.reason))
          ? reply.send({ versionId: req.params.id, status: 'revoked' })
          : sendApiError(reply, 404),
      ),
  );
}
