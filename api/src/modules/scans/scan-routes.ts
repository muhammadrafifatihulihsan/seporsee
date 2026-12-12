import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import type { Pool } from 'pg';

import { bearerSecurity, withAuthenticatedAccount } from '../../http/auth-guard.ts';
import { sendApiError } from '../../http/errors.ts';
import type { ObjectStorage } from '../../plugins/s3-storage.ts';
import type { LabelInput } from './label-nutrition.ts';
import { confirmLabelScan, createLabelScan, getLabelScan } from './label-scans.ts';
import { type LabelVisionProvider, labelAnalysisSchema } from './label-vision.ts';
import {
  confirmMealScan,
  createMealScan,
  getMealScan,
  type MealConfirmationInput,
  type MealDraftInput,
} from './meal-scans.ts';
import { loadDraftMediaImage } from './scan-draft-media.ts';
import {
  labelSchema,
  mealConfirmSchema,
  mealDraftSchema,
  scanErrorResponses,
  scanParamsSchema,
  scanSchema,
} from './scan-schemas.ts';
import { proposeLocalMealCandidates, type VisionProvider } from './vision-provider.ts';

type CreateBody =
  | { readonly kind: 'label'; readonly label: LabelInput }
  | { readonly kind: 'meal'; readonly meal: MealDraftInput };

type ConfirmBody =
  | { readonly expectedRevision: number; readonly kind?: 'label'; readonly label: LabelInput }
  | {
      readonly expectedRevision: number;
      readonly kind: 'meal';
      readonly meal: MealConfirmationInput;
    };

/**
 * Mendaftarkan rute pemindaian label dan hidangan (`POST /v1/scans`, `GET /v1/scans/:id?revision=`,
 * dan `POST /v1/scans/:id/confirmations`) dengan isolasi kepemilikan per akun.
 */
export function registerScanRoutes(
  server: FastifyInstance,
  pool: Pool | undefined,
  visionProvider: VisionProvider = proposeLocalMealCandidates,
  storage?: ObjectStorage,
  labelVision?: LabelVisionProvider,
): void {
  const handle = (
    request: FastifyRequest,
    reply: FastifyReply,
    run: (
      db: Pool,
      accountId: string,
    ) => Promise<{ status: 200 | 201; scan: unknown } | { status: 400 | 404 | 409 | 503 }>,
  ) =>
    withAuthenticatedAccount(request, reply, pool, 'Scan operation failed', async (db, id) => {
      const started = performance.now();
      const result = await run(db, id);
      request.log.info(
        {
          event: 'scan.request.completed',
          operation: request.method,
          route: request.routeOptions.url,
          status: result.status,
          durationMs: Math.round(performance.now() - started),
        },
        'Scan request resolved',
      );
      return 'scan' in result
        ? reply.code(result.status).send(result.scan)
        : sendApiError(reply, result.status);
    });

  server.post<{ Body: { mediaId: string } }>(
    '/v1/scans/label-analysis',
    {
      bodyLimit: 512,
      schema: {
        operationId: 'analyzeLabelPhoto',
        summary: 'Baca label pangan dari foto draf privat dengan vision',
        security: bearerSecurity,
        body: {
          type: 'object',
          additionalProperties: false,
          required: ['mediaId'],
          properties: { mediaId: { type: 'string', format: 'uuid' } },
        },
        response: { 200: labelAnalysisSchema, ...scanErrorResponses },
      },
    },
    (request, reply) =>
      handle(request, reply, async (db, accountId) => {
        if (!labelVision || !storage) {
          request.log.warn(
            {
              event: 'scan.label_vision.unavailable',
              visionConfigured: Boolean(labelVision),
              storageConfigured: Boolean(storage),
            },
            'Label vision dependency unavailable',
          );
          return { status: 503 };
        }
        const image = await loadDraftMediaImage(db, accountId, request.body.mediaId, storage);
        if (!image?.imageBase64 || !image.imageContentType) {
          request.log.info(
            { event: 'scan.label_vision.draft_unavailable' },
            'Label draft unavailable',
          );
          return { status: 404 };
        }
        const scan = await labelVision({
          imageBase64: image.imageBase64,
          imageContentType: image.imageContentType,
          report: (event) => request.log.info(event, 'Label vision stage'),
        });
        if (!scan) return { status: 503 };
        reply.header('cache-control', 'no-store');
        return { status: 200, scan };
      }),
  );

  server.post<{ Body: CreateBody }>(
    '/v1/scans',
    {
      bodyLimit: 16_384,
      schema: {
        operationId: 'createScan',
        summary: 'Buat draf pemindaian label gizi atau kandidat analisis hidangan',
        security: bearerSecurity,
        body: {
          oneOf: [
            {
              type: 'object',
              additionalProperties: false,
              required: ['kind', 'label'],
              properties: { kind: { type: 'string', enum: ['label'] }, label: labelSchema },
            },
            {
              type: 'object',
              additionalProperties: false,
              required: ['kind', 'meal'],
              properties: { kind: { type: 'string', enum: ['meal'] }, meal: mealDraftSchema },
            },
          ],
        },
        response: { 201: scanSchema, ...scanErrorResponses },
      },
    },
    (request, reply) =>
      handle(request, reply, (db, accountId) =>
        request.body.kind === 'label'
          ? createLabelScan(db, accountId, request.body.label)
          : createMealScan(db, accountId, request.body.meal, visionProvider, storage, (event) =>
              request.log.info(event, 'Meal vision stage'),
            ),
      ),
  );

  server.get<{ Params: { id: string }; Querystring: { revision?: string } }>(
    '/v1/scans/:id',
    {
      schema: {
        operationId: 'getScan',
        summary: 'Lihat revisi aktif atau revisi historis pemindaian milik akun',
        security: bearerSecurity,
        params: scanParamsSchema,
        querystring: {
          type: 'object',
          additionalProperties: false,
          properties: { revision: { type: 'string', pattern: '^[1-9][0-9]{0,9}$' } },
        },
        response: { 200: scanSchema, ...scanErrorResponses },
      },
    },
    (request, reply) =>
      handle(request, reply, async (db, accountId) => {
        const rev = request.query.revision ? Number(request.query.revision) : undefined;
        const label = await getLabelScan(db, accountId, request.params.id, rev);
        if (label) return { status: 200, scan: label };
        const meal = await getMealScan(db, accountId, request.params.id, rev);
        return meal ? { status: 200, scan: meal } : { status: 404 };
      }),
  );

  server.post<{ Params: { id: string }; Body: ConfirmBody }>(
    '/v1/scans/:id/confirmations',
    {
      bodyLimit: 16_384,
      schema: {
        operationId: 'confirmScan',
        summary: 'Konfirmasi label atau hidangan lalu hitung revisi gizi secara deterministik',
        security: bearerSecurity,
        params: scanParamsSchema,
        body: {
          oneOf: [
            {
              type: 'object',
              additionalProperties: false,
              required: ['expectedRevision', 'label'],
              properties: {
                expectedRevision: { type: 'integer', minimum: 1, maximum: 2_147_483_646 },
                kind: { type: 'string', enum: ['label'] },
                label: labelSchema,
              },
            },
            {
              type: 'object',
              additionalProperties: false,
              required: ['expectedRevision', 'kind', 'meal'],
              properties: {
                expectedRevision: { type: 'integer', minimum: 1, maximum: 2_147_483_646 },
                kind: { type: 'string', enum: ['meal'] },
                meal: mealConfirmSchema,
              },
            },
          ],
        },
        response: { 201: scanSchema, ...scanErrorResponses },
      },
    },
    (request, reply) =>
      handle(request, reply, (db, accountId) =>
        'label' in request.body
          ? confirmLabelScan(
              db,
              accountId,
              request.params.id,
              request.body.expectedRevision,
              request.body.label,
            )
          : confirmMealScan(
              db,
              accountId,
              request.params.id,
              request.body.expectedRevision,
              request.body.meal,
            ),
      ),
  );
}
