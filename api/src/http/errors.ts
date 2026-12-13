import type { FastifyInstance, FastifyReply } from 'fastify';

const publicErrors = {
  400: { error: 'INVALID_REQUEST', message: 'Permintaan tidak valid.' },
  401: { error: 'UNAUTHORIZED', message: 'Sesi tidak valid. Masuk kembali untuk melanjutkan.' },
  404: { error: 'NOT_FOUND', message: 'Rute tidak ditemukan.' },
  409: { error: 'CONFLICT', message: 'Informasi telah berubah. Muat ulang lalu coba lagi.' },
  410: { error: 'MEDIA_EXPIRED', message: 'Foto di server sudah kedaluwarsa atau dihapus.' },
  413: { error: 'PAYLOAD_TOO_LARGE', message: 'Ukuran permintaan melebihi batas.' },
  415: { error: 'UNSUPPORTED_MEDIA_TYPE', message: 'Format permintaan tidak didukung.' },
  429: { error: 'RATE_LIMITED', message: 'Terlalu banyak percobaan. Coba lagi nanti.' },
  500: { error: 'INTERNAL_ERROR', message: 'Terjadi kesalahan pada layanan.' },
  503: { error: 'SERVICE_UNAVAILABLE', message: 'Layanan belum siap. Coba lagi nanti.' },
  INVALID_CREDENTIALS: {
    error: 'INVALID_CREDENTIALS',
    message: 'Email atau kata sandi tidak sesuai.',
  },
  WEAK_PASSWORD: {
    error: 'WEAK_PASSWORD',
    message: 'Kata sandi ini pernah bocor. Pilih kata sandi lain yang unik.',
  },
  ACCOUNT_LINK_REQUIRED: {
    error: 'ACCOUNT_LINK_REQUIRED',
    message:
      'Email ini sudah terdaftar. Masuk terlebih dahulu lalu tautkan akun Google dari profil.',
  },
} as const;

/** Skema OpenAPI standar untuk setiap respons galat terstruktur dengan kode mesin, pesan Indonesia, dan `requestId`. */
export const errorResponseSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['error', 'message', 'requestId'],
  properties: {
    error: { type: 'string' },
    message: { type: 'string' },
    requestId: { type: 'string', format: 'uuid' },
  },
};

/**
 * Mengirim respons galat JSON yang aman bagi klien tanpa membocorkan detail internal/penyedia.
 * Selalu memasang `cache-control: no-store` dan header `www-authenticate: Bearer` pada status 401.
 */
export function sendApiError(reply: FastifyReply, code: keyof typeof publicErrors) {
  if (code === 401) reply.header('www-authenticate', 'Bearer');
  const status =
    typeof code === 'number'
      ? code
      : code === 'INVALID_CREDENTIALS'
        ? 401
        : code === 'ACCOUNT_LINK_REQUIRED'
          ? 409
          : 400;
  return reply
    .code(status)
    .header('x-request-id', reply.request.id)
    .header('cache-control', 'no-store')
    .send({ ...publicErrors[code], requestId: reply.request.id });
}

const safeErrorCodePattern = /^[A-Za-z0-9][A-Za-z0-9_-]{1,63}$/u;

function readNestedErrorCode(error: unknown, depth = 0): string | undefined {
  if (depth > 2 || typeof error !== 'object' || error === null) return undefined;
  if ('code' in error) {
    const code = (error as { readonly code?: unknown }).code;
    if (typeof code === 'string' && safeErrorCodePattern.test(code)) return code;
  }
  if ('errors' in error && Array.isArray((error as { readonly errors?: unknown }).errors)) {
    for (const nested of (error as { readonly errors: readonly unknown[] }).errors) {
      const nestedCode = readNestedErrorCode(nested, depth + 1);
      if (nestedCode) return nestedCode;
    }
  }
  if ('cause' in error) {
    return readNestedErrorCode((error as { readonly cause?: unknown }).cause, depth + 1);
  }
  return undefined;
}

/**
 * Mengekstrak kode galat mesin yang aman untuk log operasional tanpa membocorkan pesan mentah,
 * kredensial, URL, atau jejak tumpukan.
 */
export function extractSafeErrorCode(error: unknown): string {
  const code = readNestedErrorCode(error);
  if (code) return code;
  if (error instanceof Error) {
    if (/connection timeout|timeout exceeded|query read timeout/iu.test(error.message)) {
      return 'CONNECTION_TIMEOUT';
    }
    if (/does not support ssl/iu.test(error.message)) {
      return 'SSL_NOT_SUPPORTED';
    }
    if (/connection terminated/iu.test(error.message)) {
      return 'CONNECTION_TERMINATED';
    }
  }
  return 'UNKNOWN';
}

/** Memasang penangan terpusat untuk rute 404 dan pengecualian Fastify agar seluruh galat seragam. */
export function installHttpErrors(server: FastifyInstance): void {
  server.setNotFoundHandler((_request, reply) => sendApiError(reply, 404));
  server.setErrorHandler((error, request, reply) => {
    const statusCode =
      error instanceof Error && 'statusCode' in error ? error.statusCode : undefined;
    switch (statusCode) {
      case 400:
      case 401:
      case 404:
      case 413:
      case 415:
        return sendApiError(reply, statusCode);
      default:
        request.log.error({ errorCode: extractSafeErrorCode(error) }, 'Request failed');
        return sendApiError(reply, 500);
    }
  });
}
