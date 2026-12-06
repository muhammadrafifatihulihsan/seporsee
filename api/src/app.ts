import { createHash, randomUUID, timingSafeEqual } from 'node:crypto';

import swagger from '@fastify/swagger';
import swaggerUi from '@fastify/swagger-ui';
import Fastify, { type FastifyInstance, LogController } from 'fastify';

import type { ApiConfig } from './config/env.ts';
import { installCors } from './http/cors.ts';
import { installHttpErrors, sendApiError } from './http/errors.ts';
import { registerStatusRoutes } from './http/status-routes.ts';
import { registerAssistantRoutes } from './modules/assistant/assistant-routes.ts';
import {
  type AssistantProvider,
  createDeepSeekAssistantProvider,
  runGroundedLocalAssistant,
} from './modules/assistant/provider.ts';
import { createEmailReplacement } from './modules/auth/email-replacement.ts';
import { createAuthEmailSender } from './modules/auth/email-transport.ts';
import { createEmailVerification } from './modules/auth/email-verification.ts';
import {
  createGoogleIdTokenVerifier,
  type GoogleTokenVerifier,
} from './modules/auth/google-auth.ts';
import { registerGoogleAuthRoutes } from './modules/auth/google-routes.ts';
import { registerPasswordLoginRoute } from './modules/auth/password-login-route.ts';
import { registerPasswordRecoveryRoutes } from './modules/auth/password-recovery-routes.ts';
import { createEmailRegistration } from './modules/auth/registration.ts';
import { registerEmailRoutes } from './modules/auth/registration-routes.ts';
import { registerSessionRoutes } from './modules/auth/session-routes.ts';
import { registerCatalogRoutes } from './modules/food-catalog/catalog-routes.ts';
import { registerJournalRoutes } from './modules/journal/journal-routes.ts';
import { registerKnowledgeRoutes } from './modules/knowledge/knowledge-routes.ts';
import { registerLegalRoutes } from './modules/legal/routes.ts';
import { registerMediaRoutes } from './modules/media/media-routes.ts';
import { registerProfileRoutes } from './modules/profiles/profile-routes.ts';
import { registerScanRoutes } from './modules/scans/scan-routes.ts';
import {
  createDeepSeekVisionProvider,
  proposeLocalMealCandidates,
  type VisionProvider,
} from './modules/scans/vision-provider.ts';
import { createS3Storage, type ObjectStorage } from './plugins/s3-storage.ts';
import { createDatabasePool, isDatabaseReady } from './postgres/pool.ts';

export interface ApiOverrides {
  readonly storage?: ObjectStorage;
  readonly googleVerifier?: GoogleTokenVerifier;
  readonly visionProvider?: VisionProvider;
  readonly assistantProvider?: AssistantProvider;
}

const docsClientAddresses = new Set(['127.0.0.1', '::1', '::ffff:127.0.0.1']);
const docsHostnames = new Set(['localhost', '127.0.0.1', '[::1]']);

function matchesToken(provided: string | undefined, expected: string | undefined): boolean {
  if (!provided || !expected) return false;
  return timingSafeEqual(
    createHash('sha256').update(provided).digest(),
    createHash('sha256').update(expected).digest(),
  );
}

/** Membuat layanan HTTP tanpa membuka port. */
export function createApiServer(
  config: ApiConfig,
  checkDatabase?: () => Promise<boolean>,
  overrides?: ApiOverrides,
): FastifyInstance {
  const trustProxy =
    typeof config.trustProxy === 'number'
      ? (_address: string, hop: number) => hop <= (config.trustProxy as number)
      : config.trustProxy;
  const server = Fastify({
    logger: config.logEnabled,
    logController: new LogController({ disableRequestLogging: true }),
    trustProxy,
    requestIdHeader: false,
    genReqId: () => randomUUID(),
    requestTimeout: 10_000,
    exposeHeadRoutes: false,
    ajv: { customOptions: { coerceTypes: false, removeAdditional: false } },
    frameworkErrors: (error, _request, reply) => {
      sendApiError(reply, error.statusCode === 400 ? 400 : 500);
    },
  });

  server.addHook('onRequest', async (request, reply) => {
    reply.header('x-request-id', request.id);
    reply.header('x-content-type-options', 'nosniff');
  });
  installCors(server, config.corsAllowedOrigins);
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
      components: { securitySchemes: { bearerAuth: { type: 'http', scheme: 'bearer' } } },
    },
  });
  if (config.docsEnabled) {
    server.register(swaggerUi, {
      routePrefix: '/docs',
      staticCSP: true,
      uiHooks: {
        onRequest: async (request, reply) => {
          const isLocalLoopback =
            config.mode !== 'production' &&
            docsClientAddresses.has(request.ip) &&
            docsHostnames.has(request.hostname.toLowerCase());
          const tokenHeader = request.headers['x-docs-token'];
          const hasOperatorToken =
            typeof tokenHeader === 'string' && matchesToken(tokenHeader, config.docsToken);
          if (!isLocalLoopback && !hasOperatorToken) return sendApiError(reply, 404);
          reply.header('cache-control', 'no-store');
        },
      },
      uiConfig: { persistAuthorization: false },
    });
  }

  const pool = !checkDatabase && config.database ? createDatabasePool(config.database) : undefined;
  if (pool) {
    pool.on('error', () => server.log.warn('Idle PostgreSQL connection failed'));
    server.addHook('onClose', () => pool.end());
  }

  const storage =
    overrides?.storage ??
    (config.s3 ? createS3Storage(config.s3, config.s3.mediaBucket) : undefined);
  const googleVerifier =
    overrides?.googleVerifier ??
    (config.googleServerClientId
      ? createGoogleIdTokenVerifier(config.googleServerClientId)
      : undefined);
  const visionProvider =
    overrides?.visionProvider ??
    (config.deepSeek ? createDeepSeekVisionProvider(config.deepSeek) : proposeLocalMealCandidates);
  const assistantProvider =
    overrides?.assistantProvider ??
    (config.deepSeek
      ? createDeepSeekAssistantProvider(config.deepSeek)
      : runGroundedLocalAssistant);

  server.register(async (routes) => {
    registerStatusRoutes(routes, config.timeZone, checkDatabase ?? (() => isDatabaseReady(pool)));
    registerLegalRoutes(routes, pool, config.timeZone);
    const key = config.registrationOtpKey;
    const otpSender = createAuthEmailSender(config.email, 'registration');
    const emailAuth =
      pool && key
        ? {
            register: createEmailRegistration(pool, key, config.timeZone, otpSender),
            verify: createEmailVerification(pool, key),
            replace: createEmailReplacement(pool, key, otpSender),
          }
        : undefined;
    registerEmailRoutes(routes, emailAuth?.register, emailAuth?.verify, emailAuth?.replace);
    registerGoogleAuthRoutes(routes, pool, config.timeZone, googleVerifier);
    registerSessionRoutes(routes, pool);
    registerPasswordLoginRoute(routes, pool, config.authRateLimitKey);
    registerPasswordRecoveryRoutes(routes, pool, key);
    registerProfileRoutes(routes, pool);
    registerCatalogRoutes(routes, pool);
    registerScanRoutes(routes, pool, visionProvider, storage);
    registerJournalRoutes(routes, pool, config.timeZone, storage);
    registerMediaRoutes(routes, pool, storage);
    registerKnowledgeRoutes(routes, pool, config.operatorApiKey);
    registerAssistantRoutes(routes, pool, assistantProvider);
  });

  return server;
}
