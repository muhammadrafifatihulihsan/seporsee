/** Skema JSON Schema / OpenAPI bersama untuk percakapan, pesan terstruktur, tabel perbandingan, sitasi, dan usulan preferensi. */
import { errorResponseSchema } from '../../http/errors.ts';

export const uuid = { type: 'string', format: 'uuid' };
export const instant = { type: 'string', format: 'date-time' };
export const assistantModes = ['consultation', 'comparison'] as const;

const citationSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['citationKey', 'kind', 'title', 'publisher', 'version', 'pageNumber', 'excerpt'],
  properties: {
    citationKey: { type: 'string' },
    kind: { type: 'string', enum: ['catalog', 'knowledge', 'web'] },
    title: { type: 'string' },
    publisher: { type: 'string' },
    version: { type: 'string' },
    pageNumber: { type: 'integer', nullable: true },
    excerpt: { type: 'string' },
    url: { type: 'string', format: 'uri' },
  },
};

export const proposalSchema = {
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

export const conversationSchema = {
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
    mode: { type: 'string', enum: assistantModes },
    title: { type: 'string', nullable: true },
    scanId: { ...uuid, nullable: true },
    scanRevision: { type: 'integer', nullable: true },
    journalEntryId: { ...uuid, nullable: true },
    createdAt: instant,
    updatedAt: instant,
  },
};

export const messageSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['messageId', 'role', 'mode', 'content', 'structured', 'createdAt'],
  properties: {
    messageId: uuid,
    role: { type: 'string', enum: ['user', 'assistant'] },
    mode: { type: 'string', enum: assistantModes },
    content: { type: 'string' },
    structured: structuredSchema,
    createdAt: instant,
  },
};

export const assistantErrors = {
  400: errorResponseSchema,
  401: errorResponseSchema,
  404: errorResponseSchema,
  409: errorResponseSchema,
  413: errorResponseSchema,
  415: errorResponseSchema,
  503: errorResponseSchema,
};
