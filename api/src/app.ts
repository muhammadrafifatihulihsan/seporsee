import { randomUUID } from 'node:crypto';

import swagger from '@fastify/swagger';
import swaggerUi from '@fastify/swagger-ui';
import Fastify, { type FastifyInstance, LogController } from 'fastify';

import type { ApiConfig } from './config/env.ts';
import { installCors } from './http/cors.ts';
import { extractSafeErrorCode, installHttpErrors, sendApiError } from './http/errors.ts';
import { guardDocsRequest, installSecurityHeaders } from './http/security.ts';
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
import {
  createLabelVisionProvider,
  type LabelVisionProvider,
} from './modules/scans/label-vision.ts';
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
  readonly labelVisionProvider?: LabelVisionProvider;
  readonly assistantProvider?: AssistantProvider;
  /** Lets worker integration tests control when queued reset deliveries are claimed. */
  readonly deliverPasswordResetImmediately?: false;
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
    requestTimeout: 30_000,
    exposeHeadRoutes: false,
    ajv: { customOptions: { coerceTypes: false, removeAdditional: false } },
    frameworkErrors: (error, _request, reply) => {
      sendApiError(reply, error.statusCode === 400 ? 400 : 500);
    },
  });

  installSecurityHeaders(server);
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
      info: {
        title: 'seporsee API',
        version: '0.1.0',
        description:
          'Backend API aplikasi Android seporsee (auth, pemindaian, jurnal, media privat, RAG, asisten gizi).',
      },
      servers: [
        { url: 'http://127.0.0.1:8888', description: 'Pengembangan lokal' },
        {
          url: 'https://api.rafitesting.cloud',
          description: 'Staging / produksi (Cloudflare Tunnel)',
        },
      ],
      components: {
        securitySchemes: {
          bearerAuth: { type: 'http', scheme: 'bearer' },
          operatorToken: { type: 'apiKey', in: 'header', name: 'x-operator-token' },
          docsToken: { type: 'apiKey', in: 'header', name: 'x-docs-token' },
        },
      },
    },
  });
  if (config.docsEnabled) {
    server.register(swaggerUi, {
      routePrefix: '/docs',
      staticCSP: true,
      uiHooks: {
        onRequest: (request, reply) => guardDocsRequest(config, request, reply),
      },
      uiConfig: { persistAuthorization: false },
    });
  }

  const pool = !checkDatabase && config.database ? createDatabasePool(config.database) : undefined;
  if (pool) {
    pool.on('error', (error) =>
      server.log.warn(
        { errorCode: extractSafeErrorCode(error) },
        'Idle PostgreSQL connection failed',
      ),
    );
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
    const passwordResetSender =
      overrides?.deliverPasswordResetImmediately === false
        ? undefined
        : createAuthEmailSender(config.email, 'password-reset');
    const emailAuth =
      pool && key
        ? {
            register: createEmailRegistration(pool, key, config.timeZone, otpSender),
            verify: createEmailVerification(pool, key),
            replace: createEmailReplacement(pool, key, otpSender),
          }
        : undefined;
    registerEmailRoutes(routes, emailAuth?.register, emailAuth?.verify, emailAuth?.replace);
    registerGoogleAuthRoutes(
      routes,
      pool,
      config.timeZone,
      googleVerifier,
      config.authRateLimitKey,
    );
    registerSessionRoutes(routes, pool);
    registerPasswordLoginRoute(routes, pool, config.authRateLimitKey);
    registerPasswordRecoveryRoutes(routes, pool, key, passwordResetSender);
    registerProfileRoutes(routes, pool);
    registerCatalogRoutes(routes, pool);
    registerScanRoutes(
      routes,
      pool,
      visionProvider,
      storage,
      overrides?.labelVisionProvider ??
        (config.deepSeek ? createLabelVisionProvider(config.deepSeek) : undefined),
    );
    registerJournalRoutes(routes, pool, config.timeZone, storage);
    registerMediaRoutes(routes, pool, storage);
    registerKnowledgeRoutes(routes, pool, config.operatorApiKey);
    registerAssistantRoutes(routes, pool, assistantProvider, storage);
  });

  return server;
}
