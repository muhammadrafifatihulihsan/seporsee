import { createHash, timingSafeEqual } from 'node:crypto';
import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';

import type { ApiConfig } from '../config/env.ts';
import { sendApiError } from './errors.ts';

const docsClientAddresses = new Set(['127.0.0.1', '::1', '::ffff:127.0.0.1']);
const docsHostnames = new Set(['localhost', '127.0.0.1', '[::1]']);

function matchesToken(provided: string | undefined, expected: string | undefined): boolean {
  if (!provided || !expected) return false;
  return timingSafeEqual(
    createHash('sha256').update(provided).digest(),
    createHash('sha256').update(expected).digest(),
  );
}

/** Memasang header keamanan HTTP pada setiap respons API tanpa menimpa CSP Swagger UI. */
export function installSecurityHeaders(server: FastifyInstance): void {
  server.addHook('onRequest', async (request, reply) => {
    reply.header('x-request-id', request.id);
    reply.header('x-content-type-options', 'nosniff');
    reply.header('x-frame-options', 'DENY');
    reply.header('referrer-policy', 'no-referrer');
    reply.header('permissions-policy', 'camera=(), microphone=(), geolocation=()');
    const path = request.url.split('?', 1)[0] ?? '';
    if (path !== '/docs' && !path.startsWith('/docs/')) {
      reply.header('content-security-policy', "default-src 'none'; frame-ancestors 'none'");
    }
  });
}

/** Membatasi akses Swagger UI ke loopback lokal atau token operator DOCS_TOKEN. */
export async function guardDocsRequest(
  config: ApiConfig,
  request: FastifyRequest,
  reply: FastifyReply,
) {
  const isLocalLoopback =
    config.mode !== 'production' &&
    docsClientAddresses.has(request.ip) &&
    docsHostnames.has(request.hostname.toLowerCase());
  const tokenHeader = request.headers['x-docs-token'];
  const hasOperatorToken =
    typeof tokenHeader === 'string' && matchesToken(tokenHeader, config.docsToken);
  if (!isLocalLoopback && !hasOperatorToken) return sendApiError(reply, 404);
  reply.header('cache-control', 'no-store');
}
