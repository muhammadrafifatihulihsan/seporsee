import { randomUUID } from 'node:crypto';

import swagger from '@fastify/swagger';
import swaggerUi from '@fastify/swagger-ui';
import Fastify, { LogController, type FastifyInstance } from 'fastify';

import type { ApiConfig } from './config/env.ts';
import { installHttpErrors, sendApiError } from './http/errors.ts';
import { registerStatusRoutes } from './http/status-routes.ts';
import { createDatabasePool, isDatabaseReady } from './postgres/pool.ts';

/** Builds the HTTP service without opening a listener. */
export function createApiServer(
  config: ApiConfig,
  checkDatabase?: () => Promise<boolean>,
): FastifyInstance {
  const server = Fastify({
    logger: config.logEnabled,
    logController: new LogController({ disableRequestLogging: true }),
    requestIdHeader: false,
    genReqId: () => randomUUID(),
    requestTimeout: 10_000,
    exposeHeadRoutes: false,
    ajv: { customOptions: { removeAdditional: false } },
    frameworkErrors: (error, _request, reply) => {
      sendApiError(reply, error.statusCode === 400 ? 400 : 500);
    },
  });

  server.addHook('onRequest', async (request, reply) => {
    reply.header('x-request-id', request.id);
  });
  server.addHook('onResponse', async (request, reply) => {
    request.log.info(
      {
        method: request.method,
        route: request.routeOptions.url,
        statusCode: reply.statusCode,
        durationMs: reply.elapsedTime,
      },
      'Request completed',
    );
  });
  installHttpErrors(server);

  server.register(swagger, {
    openapi: {
      info: { title: 'seporsee API', version: '0.1.0' },
    },
  });
  if (config.docsEnabled) {
    server.register(swaggerUi, {
      routePrefix: '/docs',
      staticCSP: true,
      uiConfig: { persistAuthorization: false },
    });
  }

  const pool = !checkDatabase && config.database ? createDatabasePool(config.database) : undefined;
  if (pool) {
    pool.on('error', () => server.log.warn('Idle PostgreSQL connection failed'));
    server.addHook('onClose', () => pool.end());
  }

  server.register(async (routes) => {
    registerStatusRoutes(routes, config.timeZone, checkDatabase ?? (() => isDatabaseReady(pool)));
  });

  return server;
}
