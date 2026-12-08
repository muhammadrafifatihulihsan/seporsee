import type { FastifyReply, FastifyRequest } from 'fastify';
import type { Pool } from 'pg';

import { bearerSecurity, readBearerToken, resolveAccessOwner } from '../modules/auth/sessions.ts';
import { sendApiError } from './errors.ts';

export { bearerSecurity };

/**
 * Menjalankan operasi untuk pemilik sesi aktif.
 * Token tidak valid memberi 401, ketiadaan database memberi 503, dan kegagalan tak terduga
 * dicatat tanpa data permintaan lalu dijawab 503.
 */
export async function withAuthenticatedAccount(
  request: FastifyRequest,
  reply: FastifyReply,
  pool: Pool | undefined,
  failureLabel: string,
  run: (db: Pool, accountId: string) => Promise<FastifyReply>,
): Promise<FastifyReply> {
  const token = readBearerToken(request.headers.authorization);
  if (!token) return sendApiError(reply, 401);
  if (!pool) return sendApiError(reply, 503);
  try {
    const accountId = await resolveAccessOwner(pool, token);
    if (!accountId) return sendApiError(reply, 401);
    reply.header('cache-control', 'no-store');
    return await run(pool, accountId);
  } catch {
    request.log.warn(failureLabel);
    return sendApiError(reply, 503);
  }
}
