import type { EmailTransportConfig } from '../modules/auth/email-transport.ts';
import type { DeepSeekConfig } from '../modules/scans/vision-provider.ts';
import { type DatabaseConnection, loadDatabaseConnection } from './database.ts';
import { loadRuntimeMode } from './runtime-mode.ts';
import { loadS3Config, type S3Config } from './s3.ts';

export interface ApiConfig {
  /** Port 0 meminta sistem operasi memilih port bebas. */
  readonly port: number;
  readonly host: string;
  /** Zona waktu bisnis yang ditampilkan di endpoint status. */
  readonly timeZone: string;
  readonly logEnabled: boolean;
  readonly docsEnabled: boolean;
  readonly database: DatabaseConnection | undefined;
  readonly registrationOtpKey: Buffer | undefined;
  readonly authRateLimitKey: Buffer | undefined;
  readonly s3: S3Config | undefined;
  readonly email: EmailTransportConfig;
  readonly googleServerClientId: string | undefined;
  readonly deepSeek: DeepSeekConfig | undefined;
}

const DEFAULT_PORT = 3000;
const DEFAULT_HOST = '127.0.0.1';
const DEFAULT_TIMEZONE = 'Asia/Jakarta';

/** Memvalidasi konfigurasi sebelum server membuka port. */
export function loadApiConfig(env: NodeJS.ProcessEnv = process.env): ApiConfig {
  const mode = loadRuntimeMode(env);
  const rawPort = env.PORT?.trim() || String(DEFAULT_PORT);
  const port = Number(rawPort);
  if (!/^[0-9]+$/u.test(rawPort) || port > 65535) {
    throw new RangeError('PORT must be a decimal integer from 0 to 65535');
  }
  const timeZone = env.APP_TIMEZONE?.trim() || DEFAULT_TIMEZONE;
  try {
    new Intl.DateTimeFormat('id-ID', { timeZone });
  } catch {
    throw new RangeError('APP_TIMEZONE must be a supported time zone');
  }

  const host = env.HOST?.trim() || DEFAULT_HOST;
  const loopback = host === '127.0.0.1' || host === '::1';
  const registrationKey = env.REGISTRATION_OTP_KEY?.trim();
  if (registrationKey && !/^[a-f0-9]{64}$/iu.test(registrationKey)) {
    throw new Error('REGISTRATION_OTP_KEY must be a 32-byte hex key');
  }
  const authRateLimitKey = env.AUTH_RATE_LIMIT_KEY?.trim();
  if (authRateLimitKey && !/^[a-f0-9]{64}$/iu.test(authRateLimitKey)) {
    throw new Error('AUTH_RATE_LIMIT_KEY must be a 32-byte hex key');
  }

  const rawTransport = (env.EMAIL_TRANSPORT?.trim() || 'smtp').toLowerCase();
  let email: EmailTransportConfig;
  if (rawTransport === 'smtp') {
    const rawSmtpPort = env.SMTP_PORT?.trim() || '1025';
    const smtpPort = Number(rawSmtpPort);
    if (!/^[0-9]+$/u.test(rawSmtpPort) || smtpPort < 1 || smtpPort > 65535) {
      throw new RangeError('SMTP_PORT must be a decimal integer from 1 to 65535');
    }
    email = { transport: 'smtp', smtpPort };
  } else if (rawTransport === 'resend') {
    const apiKey = env.RESEND_API_KEY?.trim() ?? '';
    const from = env.EMAIL_FROM?.trim() ?? '';
    const endpoint = env.RESEND_ENDPOINT?.trim() || 'https://api.resend.com';
    if (!apiKey || !from) {
      throw new Error('RESEND_API_KEY and EMAIL_FROM are required when EMAIL_TRANSPORT=resend');
    }
    email = { transport: 'resend', apiKey, from, endpoint };
  } else {
    throw new Error('EMAIL_TRANSPORT must be smtp or resend');
  }

  const otpMailAllowed =
    email.transport === 'resend' || (loopback && (mode === 'development' || mode === 'test'));
  const googleServerClientId = env.GOOGLE_SERVER_CLIENT_ID?.trim() || undefined;
  const deepSeekApiKey = env.DEEPSEEK_API_KEY?.trim() || undefined;
  const deepSeek: DeepSeekConfig | undefined = deepSeekApiKey
    ? {
        apiKey: deepSeekApiKey,
        baseUrl: env.DEEPSEEK_BASE_URL?.trim() || 'https://api.deepseek.com',
        visionModel: env.DEEPSEEK_VISION_MODEL?.trim() || 'deepseek-chat',
        chatModel: env.DEEPSEEK_CHAT_MODEL?.trim() || 'deepseek-chat',
      }
    : undefined;

  return {
    port,
    logEnabled: mode !== 'test',
    docsEnabled: mode !== 'production' && loopback,
    database: loadDatabaseConnection('DATABASE_URL', env),
    s3: loadS3Config(env),
    email,
    googleServerClientId,
    deepSeek,
    authRateLimitKey: authRateLimitKey ? Buffer.from(authRateLimitKey, 'hex') : undefined,
    host,
    timeZone,
    registrationOtpKey:
      registrationKey && otpMailAllowed ? Buffer.from(registrationKey, 'hex') : undefined,
  };
}
