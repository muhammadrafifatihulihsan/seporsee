import type { EmailTransportConfig } from '../modules/auth/email-transport.ts';
import type { DeepSeekConfig } from '../modules/scans/vision-provider.ts';

export type TrustProxyConfig = boolean | number | string;

/** Memuat pengaturan `TRUST_PROXY` (`false`, `loopback`, atau 1–5 hop di belakang Cloudflare Tunnel). */
export function loadTrustProxy(env: NodeJS.ProcessEnv): TrustProxyConfig {
  const raw = env.TRUST_PROXY?.trim().toLowerCase();
  if (!raw || raw === 'false' || raw === '0') return false;
  if (raw === 'loopback') return 'loopback';
  if (/^[1-5]$/u.test(raw)) return Number(raw);
  throw new Error('TRUST_PROXY must be false, loopback, or an integer hop count from 1 to 5');
}

/** Memvalidasi daftar origin `CORS_ALLOWED_ORIGINS` (hanya origin http/https bersih tanpa path). */
export function loadCorsOrigins(env: NodeJS.ProcessEnv): readonly string[] {
  const raw = env.CORS_ALLOWED_ORIGINS?.trim();
  if (!raw) return [];
  return raw
    .split(',')
    .map((entry) => entry.trim())
    .filter(Boolean)
    .map((origin) => {
      const parsed = URL.parse(origin);
      if (!parsed || !['http:', 'https:'].includes(parsed.protocol) || parsed.pathname !== '/') {
        throw new Error('CORS_ALLOWED_ORIGINS must contain comma-separated http(s) origins');
      }
      return parsed.origin;
    });
}

const loopbackHosts = new Set(['127.0.0.1', 'localhost', '[::1]']);

function parseOutboundUrl(name: 'RESEND_ENDPOINT' | 'DEEPSEEK_BASE_URL', raw: string): string {
  const parsed = URL.parse(raw);
  if (!parsed || parsed.username || parsed.password || parsed.search || parsed.hash) {
    throw new Error(`${name} must be a clean https URL without credentials or query parameters`);
  }
  const isLoopbackHttp =
    parsed.protocol === 'http:' && loopbackHosts.has(parsed.hostname.toLowerCase());
  if (parsed.protocol !== 'https:' && !isLoopbackHttp) {
    throw new Error(`${name} must use https (http is allowed only on loopback)`);
  }
  return `${parsed.origin}${parsed.pathname.replace(/\/+$/u, '')}`;
}

/**
 * Memuat konfigurasi pengiriman email OTP & pemulihan sandi (`smtp` untuk Mailpit lokal, `resend` untuk staging/produksi).
 * Menolak host SMTP cacat dan endpoint non-HTTPS di luar loopback untuk mencegah SSRF.
 */
export function loadEmailTransportConfig(env: NodeJS.ProcessEnv): EmailTransportConfig {
  const rawTransport = (env.EMAIL_TRANSPORT?.trim() || 'smtp').toLowerCase();
  if (rawTransport === 'smtp') {
    const smtpHost = env.SMTP_HOST?.trim() || '127.0.0.1';
    if (!/^[a-zA-Z0-9.:[\]-]+$/u.test(smtpHost)) {
      throw new Error('SMTP_HOST must be a valid hostname or IP address');
    }
    const rawSmtpPort = env.SMTP_PORT?.trim() || '1025';
    const smtpPort = Number(rawSmtpPort);
    if (!/^[0-9]+$/u.test(rawSmtpPort) || smtpPort < 1 || smtpPort > 65535) {
      throw new RangeError('SMTP_PORT must be a decimal integer from 1 to 65535');
    }
    return { transport: 'smtp', smtpHost, smtpPort };
  }
  if (rawTransport === 'resend') {
    const apiKey = env.RESEND_API_KEY?.trim() ?? '';
    const from = env.EMAIL_FROM?.trim() ?? '';
    const endpoint = parseOutboundUrl(
      'RESEND_ENDPOINT',
      env.RESEND_ENDPOINT?.trim() || 'https://api.resend.com',
    );
    if (!apiKey || !from) {
      throw new Error('RESEND_API_KEY and EMAIL_FROM are required when EMAIL_TRANSPORT=resend');
    }
    return { transport: 'resend', apiKey, from, endpoint };
  }
  throw new Error('EMAIL_TRANSPORT must be smtp or resend');
}

/** Memuat kredensial & model DeepSeek sisi server; mengembalikan `undefined` bila kunci kosong agar mode lokal aktif. */
export function loadDeepSeekConfig(env: NodeJS.ProcessEnv): DeepSeekConfig | undefined {
  const apiKey = env.DEEPSEEK_API_KEY?.trim() || undefined;
  if (!apiKey) return undefined;
  const baseUrl = parseOutboundUrl(
    'DEEPSEEK_BASE_URL',
    env.DEEPSEEK_BASE_URL?.trim() || 'https://api.deepseek.com',
  );
  const isOfficial = new URL(baseUrl).hostname === 'api.deepseek.com';
  const model = (value: string | undefined) => {
    const configured = value?.trim();
    return !configured || (isOfficial && configured === 'deepseek-chat')
      ? 'deepseek-flash'
      : configured;
  };
  return {
    apiKey,
    baseUrl,
    visionModel: model(env.DEEPSEEK_VISION_MODEL),
    chatModel: model(env.DEEPSEEK_CHAT_MODEL),
  };
}

/** Memvalidasi token operator (`DOCS_TOKEN` / `OPERATOR_API_KEY`) dengan panjang minimal 32 karakter. */
export function loadOperatorSecret(
  name: 'DOCS_TOKEN' | 'OPERATOR_API_KEY',
  env: NodeJS.ProcessEnv,
): string | undefined {
  const value = env[name]?.trim();
  if (!value) return undefined;
  if (value.length < 32) throw new Error(`${name} must be at least 32 characters long`);
  return value;
}
