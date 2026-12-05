import http, { type IncomingMessage, type ServerResponse } from 'node:http';

import type { ApiConfig } from './config/env.ts';

/**
 * Standard JSON payload returned by the backend service health endpoint.
 */
export interface HealthPayload {
  /** Readiness status indicator. */
  readonly status: 'ok';
  /** Canonical service identifier. */
  readonly service: 'seporsee-api';
  /** Active business time zone for date formatting. */
  readonly timeZone: string;
  /** Human-readable Indonesian status message. */
  readonly message: string;
}

function sendJson(res: ServerResponse, statusCode: number, body: unknown): void {
  const payload = JSON.stringify(body);
  res.writeHead(statusCode, {
    'content-type': 'application/json; charset=utf-8',
    'cache-control': 'no-store',
  });
  res.end(payload);
}

/**
 * Creates the minimal HTTP request handler for the backend marker service.
 *
 * Exposes `GET /` and `GET /health` for workspace connectivity checks and
 * returns a structured 404 JSON response for unimplemented routes.
 */
export function createApiServer(config: ApiConfig): http.Server {
  return http.createServer((req: IncomingMessage, res: ServerResponse) => {
    const method = req.method ?? 'GET';
    const requestUrl = new URL(req.url ?? '/', 'http://localhost');

    if (method === 'GET' && (requestUrl.pathname === '/' || requestUrl.pathname === '/health')) {
      const health: HealthPayload = {
        status: 'ok',
        service: 'seporsee-api',
        timeZone: config.timeZone,
        message: 'Layanan dasar backend seporsee siap dikembangkan.',
      };
      sendJson(res, 200, health);
      return;
    }

    sendJson(res, 404, {
      error: 'NOT_FOUND',
      message: `Rute ${method} ${requestUrl.pathname} belum tersedia pada fase setup awal.`,
    });
  });
}
