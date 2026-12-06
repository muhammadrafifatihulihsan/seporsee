export interface DatabaseConnection {
  readonly connectionString: string;
  readonly ssl: false | { readonly rejectUnauthorized: true };
}

/** Keeps URL parameters from overriding verified TLS for hosted databases. */
export function loadDatabaseConnection(
  variable: 'DATABASE_URL' | 'MIGRATION_DATABASE_URL',
  env: NodeJS.ProcessEnv,
): DatabaseConnection | undefined {
  const connectionString = env[variable]?.trim();
  if (!connectionString) return undefined;

  const url = URL.parse(connectionString);
  if (
    !url ||
    !['postgres:', 'postgresql:'].includes(url.protocol) ||
    !url.hostname ||
    !url.username ||
    url.pathname.length < 2 ||
    url.hash ||
    [...url.searchParams].some(([name]) => name !== 'sslmode') ||
    url.searchParams.getAll('sslmode').length > 1
  ) {
    throw new Error(`${variable} must be a PostgreSQL URL with user, host and database`);
  }

  const mode = url.searchParams.get('sslmode');
  const hosted = env.NODE_ENV === 'production' || env.NODE_ENV === 'staging';
  if (mode !== 'verify-full' && (hosted || (mode !== null && mode !== 'disable'))) {
    throw new Error(`${variable} requires sslmode=verify-full for hosted or TLS connections`);
  }
  url.search = '';
  return {
    connectionString: url.href,
    ssl: mode === 'verify-full' ? { rejectUnauthorized: true } : false,
  };
}
