import type { EmailTransportConfig } from '../modules/auth/email-transport.ts';
import type { DeepSeekConfig } from '../modules/scans/vision-provider.ts';
import { type DatabaseConnection, loadDatabaseConnection } from './database.ts';
import {
  loadCorsOrigins,
  loadDeepSeekConfig,
  loadEmailTransportConfig,
  loadOperatorSecret,
  loadTrustProxy,
  type TrustProxyConfig,
} from './http.ts';
import { loadRuntimeMode } from './runtime-mode.ts';
import { loadS3Config, type S3Config } from './s3.ts';

type RuntimeMode = ReturnType<typeof loadRuntimeMode>;

export interface ApiConfig {
  readonly mode: RuntimeMode;
  /** Port 0 meminta sistem operasi memilih port bebas. */
  readonly port: number;
  readonly host: string;
  /** Zona waktu bisnis yang ditampilkan di endpoint status. */
  readonly timeZone: string;
  readonly logEnabled: boolean;
  readonly docsEnabled: boolean;
  readonly docsToken: string | undefined;
  readonly operatorApiKey: string | undefined;
  readonly trustProxy: TrustProxyConfig;
  readonly corsAllowedOrigins: readonly string[];
  readonly enableInProcessJobs: boolean;
  readonly database: DatabaseConnection | undefined;
  readonly registrationOtpKey: Buffer | undefined;
  readonly authRateLimitKey: Buffer | undefined;
  readonly s3: S3Config | undefined;
  readonly email: EmailTransportConfig;
  readonly googleServerClientId: string | undefined;
  readonly deepSeek: DeepSeekConfig | undefined;
}

const DEFAULT_PORT = 8888;
const DEFAULT_HOST = '127.0.0.1';
const DEFAULT_TIMEZONE = 'Asia/Jakarta';

/** Memvalidasi konfigurasi sebelum server membuka port. Satu kontrak untuk lokal dan produksi. */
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

  const email = loadEmailTransportConfig(env);
  const docsToken = loadOperatorSecret('DOCS_TOKEN', env);
  const operatorApiKey = loadOperatorSecret('OPERATOR_API_KEY', env);
  const otpMailAllowed =
    email.transport === 'resend' || (loopback && (mode === 'development' || mode === 'test'));
  const docsEnabled = (mode !== 'production' && loopback) || Boolean(docsToken);

  return {
    mode,
    port,
    host,
    timeZone,
    logEnabled: mode !== 'test',
    docsEnabled,
    docsToken,
    operatorApiKey,
    trustProxy: loadTrustProxy(env),
    corsAllowedOrigins: loadCorsOrigins(env),
    enableInProcessJobs: env.ENABLE_IN_PROCESS_JOBS?.trim().toLowerCase() === 'true',
    database: loadDatabaseConnection('DATABASE_URL', env),
    s3: loadS3Config(env),
    email,
    googleServerClientId: env.GOOGLE_SERVER_CLIENT_ID?.trim() || undefined,
    deepSeek: loadDeepSeekConfig(env),
    authRateLimitKey: authRateLimitKey ? Buffer.from(authRateLimitKey, 'hex') : undefined,
    registrationOtpKey:
      registrationKey && otpMailAllowed ? Buffer.from(registrationKey, 'hex') : undefined,
  };
}
