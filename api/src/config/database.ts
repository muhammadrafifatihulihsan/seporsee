import { loadRuntimeMode } from './runtime-mode.ts';

export interface DatabaseConnection {
  readonly host: string;
  readonly port: number;
  readonly user: string;
  readonly password: string;
  readonly database: string;
  readonly ssl: false | { readonly rejectUnauthorized: true };
}

/** Mengubah URL menjadi opsi driver agar parameter URL tidak bisa mengganti kebijakan TLS. */
export function loadDatabaseConnection(
  variable: 'DATABASE_URL' | 'MIGRATION_DATABASE_URL',
  env: NodeJS.ProcessEnv,
): DatabaseConnection | undefined {
  const runtimeMode = loadRuntimeMode(env);
  const connectionString = env[variable]?.trim();
  if (!connectionString) return undefined;

  const url = URL.parse(connectionString);
  if (
    !url ||
    !['postgres:', 'postgresql:'].includes(url.protocol) ||
    !url.hostname ||
    url.hostname.includes('%') ||
    !url.username ||
    url.pathname.length < 2 ||
    url.port === '0' ||
    url.hash ||
    [...url.searchParams].some(([name]) => name !== 'sslmode') ||
    url.searchParams.getAll('sslmode').length > 1
  ) {
    throw new Error(`${variable} must be a PostgreSQL URL with user, host and database`);
  }

  const host = url.hostname.replace(/^\[(.+)\]$/u, '$1').toLowerCase();
  const mode = url.searchParams.get('sslmode');
  const loopback = ['localhost', '127.0.0.1', '::1'].includes(host);
  const hosted = runtimeMode === 'production' || runtimeMode === 'staging';
  if (mode !== 'verify-full' && (hosted || !loopback || (mode !== null && mode !== 'disable'))) {
    throw new Error(`${variable} requires sslmode=verify-full outside local loopback development`);
  }

  let user: string;
  let password: string;
  let database: string;
  try {
    user = decodeURIComponent(url.username);
    password = decodeURIComponent(url.password);
    database = decodeURIComponent(url.pathname.slice(1));
  } catch {
    throw new Error(`${variable} contains invalid PostgreSQL URL components`);
  }
  if ([user, password, database].some((value) => value.includes('\0'))) {
    throw new Error(`${variable} contains invalid PostgreSQL URL components`);
  }

  return {
    host,
    port: url.port ? Number(url.port) : 5432,
    user,
    password,
    database,
    ssl: mode === 'verify-full' ? { rejectUnauthorized: true } : false,
  };
}
