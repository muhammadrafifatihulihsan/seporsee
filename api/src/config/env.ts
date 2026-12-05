/**
 * Runtime configuration for the seporsee backend service marker.
 */
export interface ApiConfig {
  /** TCP port where the HTTP server listens. */
  readonly port: number;
  /** Network interface host bound by the HTTP server. */
  readonly host: string;
  /** Default business time zone mandated by project rules. */
  readonly timeZone: string;
}

const DEFAULT_PORT = 3000;
const DEFAULT_HOST = '127.0.0.1';
const DEFAULT_TIMEZONE = 'Asia/Jakarta';

/**
 * Loads validated runtime settings from [env].
 *
 * Falls back to safe local defaults when optional variables are omitted and
 * throws an [RangeError] if [PORT] is outside valid TCP port bounds.
 */
export function loadApiConfig(env: NodeJS.ProcessEnv = process.env): ApiConfig {
  const rawPort = env.PORT;
  const parsedPort = rawPort === undefined || rawPort === '' ? DEFAULT_PORT : Number(rawPort);

  if (!Number.isInteger(parsedPort) || parsedPort < 0 || parsedPort > 65535) {
    throw new RangeError(`Invalid PORT value: "${rawPort ?? ''}". Expected an integer 0..65535.`);
  }

  return {
    port: parsedPort,
    host: env.HOST && env.HOST.trim().length > 0 ? env.HOST.trim() : DEFAULT_HOST,
    timeZone:
      env.APP_TIMEZONE && env.APP_TIMEZONE.trim().length > 0
        ? env.APP_TIMEZONE.trim()
        : DEFAULT_TIMEZONE,
  };
}
