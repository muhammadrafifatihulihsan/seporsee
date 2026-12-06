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
  return {
    port,
    logEnabled: mode !== 'test',
    docsEnabled: mode !== 'production' && loopback,
    database: loadDatabaseConnection('DATABASE_URL', env),
    s3: loadS3Config(env),
    authRateLimitKey: authRateLimitKey ? Buffer.from(authRateLimitKey, 'hex') : undefined,
    host,
    timeZone,
    registrationOtpKey:
      registrationKey && loopback && (mode === 'development' || mode === 'test')
        ? Buffer.from(registrationKey, 'hex')
        : undefined,
  };
}
