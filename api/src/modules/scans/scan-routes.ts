import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import type { Pool } from 'pg';

import { errorResponseSchema, sendApiError } from '../../http/errors.ts';
import { bearerSecurity, readBearerToken, resolveAccessOwner } from '../auth/sessions.ts';
import { decimalPattern, type LabelInput, nutrientFields } from './label-nutrition.ts';
import { confirmLabelScan, createLabelScan, getLabelScan } from './label-scans.ts';

const decimal = { type: 'string', pattern: decimalPattern };
const labelSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['productName', 'basis', 'servingSize', 'consumedServings', 'nutrients'],
  properties: {
    productName: { type: 'string', minLength: 1, maxLength: 200, pattern: '\\S' },
    basis: { type: 'string', enum: ['serving', '100g', '100ml'] },
    servingSize: {
      type: 'object',
      additionalProperties: false,
      required: ['amount', 'unit'],
      properties: { amount: decimal, unit: { type: 'string', enum: ['g', 'ml'] } },
    },
    packageServings: decimal,
    consumedServings: decimal,
    nutrients: {
      type: 'object',
      additionalProperties: false,
      minProperties: 1,
      properties: Object.fromEntries(nutrientFields.map((key) => [key, decimal])),
    },
  },
};
const totals = {
  type: 'object',
  additionalProperties: false,
  properties: Object.fromEntries(nutrientFields.map((key) => [key, { type: 'string' }])),
};
const scanSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['scanId', 'revision', 'kind', 'status', 'label', 'result'],
  properties: {
    scanId: { type: 'string', format: 'uuid' },
    revision: { type: 'integer' },
    kind: { type: 'string', enum: ['label'] },
    status: { type: 'string', enum: ['draft', 'confirmed'] },
    label: labelSchema,
    result: {
      type: 'object',
      nullable: true,
      additionalProperties: false,
      required: ['source', 'calculationVersion', 'perServing', 'perPackage', 'consumed'],
      properties: {
        source: { type: 'string' },
        calculationVersion: { type: 'integer' },
        perServing: totals,
        perPackage: { ...totals, nullable: true },
        consumed: totals,
      },
    },
  },
};
const paramsSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['id'],
  properties: { id: { type: 'string', format: 'uuid' } },
};
const errorResponses = {
  400: errorResponseSchema,
  401: errorResponseSchema,
  404: errorResponseSchema,
  409: errorResponseSchema,
  413: errorResponseSchema,
  415: errorResponseSchema,
  503: errorResponseSchema,
};
type Scan = NonNullable<Awaited<ReturnType<typeof getLabelScan>>>;
type ScanResult = { status: 200 | 201; scan: Scan } | { status: 400 | 404 | 409 };

export function registerScanRoutes(server: FastifyInstance, pool: Pool | undefined): void {
  async function handle(
    request: FastifyRequest,
    reply: FastifyReply,
    run: (db: Pool, accountId: string) => Promise<ScanResult>,
  ) {
    const token = readBearerToken(request.headers.authorization);
    if (!token) return sendApiError(reply, 401);
    if (!pool) return sendApiError(reply, 503);
    try {
      const accountId = await resolveAccessOwner(pool, token);
      if (!accountId) return sendApiError(reply, 401);
      const result = await run(pool, accountId);
      if (!('scan' in result)) return sendApiError(reply, result.status);
      return reply.code(result.status).header('cache-control', 'no-store').send(result.scan);
    } catch {
      request.log.warn('Scan operation failed');
      return sendApiError(reply, 503);
    }
  }

  server.post<{ Body: { kind: 'label'; label: LabelInput } }>(
    '/v1/scans',
    {
      bodyLimit: 8_192,
      schema: {
        operationId: 'createScan',
        summary: 'Simpan draf dari data label gizi',
        security: bearerSecurity,
        body: {
          type: 'object',
          additionalProperties: false,
          required: ['kind', 'label'],
          properties: { kind: { type: 'string', enum: ['label'] }, label: labelSchema },
        },
        response: { 201: scanSchema, ...errorResponses },
      },
    },
    (request, reply) =>
      handle(request, reply, (db, accountId) => createLabelScan(db, accountId, request.body.label)),
  );

  server.get<{ Params: { id: string } }>(
    '/v1/scans/:id',
    {
      schema: {
        operationId: 'getScan',
        summary: 'Lihat revisi aktif pemindaian milik akun',
        security: bearerSecurity,
        params: paramsSchema,
        response: { 200: scanSchema, ...errorResponses },
      },
    },
    (request, reply) =>
      handle(request, reply, async (db, accountId) => {
        const scan = await getLabelScan(db, accountId, request.params.id);
        return scan ? { status: 200, scan } : { status: 404 };
      }),
  );

  server.post<{ Params: { id: string }; Body: { expectedRevision: number; label: LabelInput } }>(
    '/v1/scans/:id/confirmations',
    {
      bodyLimit: 8_192,
      schema: {
        operationId: 'confirmScan',
        summary: 'Konfirmasi label dan hitung revisi gizi',
        security: bearerSecurity,
        params: paramsSchema,
        body: {
          type: 'object',
          additionalProperties: false,
          required: ['expectedRevision', 'label'],
          properties: {
            expectedRevision: { type: 'integer', minimum: 1, maximum: 2_147_483_646 },
            label: labelSchema,
          },
        },
        response: { 201: scanSchema, ...errorResponses },
      },
    },
    (request, reply) =>
      handle(request, reply, (db, accountId) =>
        confirmLabelScan(
          db,
          accountId,
          request.params.id,
          request.body.expectedRevision,
          request.body.label,
        ),
      ),
  );
}
