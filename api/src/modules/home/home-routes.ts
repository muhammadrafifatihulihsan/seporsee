import type { FastifyInstance } from 'fastify';
import type { Pool } from 'pg';

import { bearerSecurity, withAuthenticatedAccount } from '../../http/auth-guard.ts';
import { sendApiError } from '../../http/errors.ts';
import { entriesSchema, journalErrors } from '../journal/journal-schemas.ts';
import { readHome } from './home-summary.ts';

const dayProperties = {
  date: { type: 'string', format: 'date' },
  entryCount: { type: 'integer' },
  energyEntryCount: { type: 'integer' },
  proteinEntryCount: { type: 'integer' },
  carbohydrateEntryCount: { type: 'integer' },
  fatEntryCount: { type: 'integer' },
  energyKcal: { type: 'string', nullable: true },
  carbohydrateG: { type: 'string', nullable: true },
  fatG: { type: 'string', nullable: true },
  proteinG: { type: 'string', nullable: true },
};

const daySchema = {
  type: 'object',
  additionalProperties: false,
  required: Object.keys(dayProperties),
  properties: dayProperties,
};

/** Mendaftarkan `GET /v1/home` untuk menyajikan ringkasan harian `Asia/Jakarta`, tren 7 hari, dan entri terbaru. */
export function registerHomeRoutes(
  server: FastifyInstance,
  pool: Pool | undefined,
  timeZone: string,
): void {
  server.get(
    '/v1/home',
    {
      schema: {
        operationId: 'getHome',
        summary: 'Lihat ringkasan harian dan tren jurnal',
        security: bearerSecurity,
        querystring: { type: 'object', properties: {}, additionalProperties: false },
        response: {
          ...journalErrors,
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['date', 'summary', 'trend', 'latestEntries'],
            properties: {
              date: dayProperties.date,
              summary: { ...daySchema, nullable: true },
              trend: { type: 'array', items: daySchema },
              latestEntries: entriesSchema,
              guidanceTotals: {
                type: 'object',
                nullable: true,
                additionalProperties: { type: 'string' },
              },
            },
          },
        },
      },
    },
    (request, reply) =>
      withAuthenticatedAccount(request, reply, pool, 'Home read failed', async (db, accountId) => {
        const started = performance.now();
        const home = await readHome(db, accountId, timeZone);
        if (home) {
          request.log.info(
            {
              event: 'home.trend.loaded',
              timeZone,
              dayCount: home.trend.length,
              daysWithEnergy: home.trend.filter((day) => day.energyEntryCount > 0).length,
              durationMs: Math.round(performance.now() - started),
            },
            'Home summary loaded',
          );
        }
        return home ? reply.send(home) : sendApiError(reply, 401);
      }),
  );
}
