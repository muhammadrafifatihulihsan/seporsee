import type { FastifyInstance } from 'fastify';

/** Menangani CORS secara eksplisit hanya untuk origin terverifikasi di `CORS_ALLOWED_ORIGINS`. */
export function installCors(server: FastifyInstance, origins: readonly string[]): void {
  if (origins.length === 0) return;
  const allowed = new Set(origins);

  server.addHook('onRequest', async (request, reply) => {
    const origin = request.headers.origin;
    if (!origin || !allowed.has(origin)) return;
    reply.header('access-control-allow-origin', origin);
    reply.header('vary', 'Origin');
    reply.header('access-control-allow-methods', 'GET, POST, PATCH, DELETE, OPTIONS');
    reply.header(
      'access-control-allow-headers',
      'authorization, content-type, x-deletion-receipt, x-docs-token, x-operator-token',
    );
    if (request.method === 'OPTIONS') {
      return reply.code(204).send();
    }
  });
}
