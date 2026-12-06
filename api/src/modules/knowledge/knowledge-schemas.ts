/** Skema JSON Schema / OpenAPI bersama untuk rute daftar dokumen RAG, pencarian sitasi, dan aksi operator. */
import { errorResponseSchema } from '../../http/errors.ts';

export const uuid = { type: 'string', format: 'uuid' };
export const knowledgeParamsSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['id'],
  properties: { id: uuid },
};
export const knowledgeErrors = {
  400: errorResponseSchema,
  401: errorResponseSchema,
  404: errorResponseSchema,
  409: errorResponseSchema,
  503: errorResponseSchema,
};

export const knowledgeDocumentSchema = {
  type: 'object',
  additionalProperties: false,
  required: [
    'documentId',
    'versionId',
    'slug',
    'title',
    'publisher',
    'versionLabel',
    'pageCount',
    'readablePageCount',
    'referenceUrl',
    'publishedAt',
  ],
  properties: {
    documentId: uuid,
    versionId: uuid,
    slug: { type: 'string' },
    title: { type: 'string' },
    publisher: { type: 'string' },
    versionLabel: { type: 'string' },
    pageCount: { type: 'integer' },
    readablePageCount: { type: 'integer' },
    referenceUrl: { type: 'string', nullable: true },
    publishedAt: { type: 'string', format: 'date-time' },
  },
};

export const knowledgePassageSchema = {
  type: 'object',
  additionalProperties: false,
  required: [
    'chunkId',
    'citationKey',
    'documentSlug',
    'documentTitle',
    'publisher',
    'versionLabel',
    'pageNumber',
    'excerpt',
  ],
  properties: {
    chunkId: uuid,
    citationKey: { type: 'string' },
    documentSlug: { type: 'string' },
    documentTitle: { type: 'string' },
    publisher: { type: 'string' },
    versionLabel: { type: 'string' },
    pageNumber: { type: 'integer' },
    excerpt: { type: 'string' },
  },
};
