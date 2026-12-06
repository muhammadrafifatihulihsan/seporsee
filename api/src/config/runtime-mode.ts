const runtimeModes = ['development', 'test', 'staging', 'production'] as const;

/** Memvalidasi `NODE_ENV` ke salah satu mode resmi (`development`, `test`, `staging`, `production`). */
export function loadRuntimeMode(env: NodeJS.ProcessEnv) {
  const configuredMode = env.NODE_ENV?.trim() || 'development';
  const mode = runtimeModes.find((candidate) => candidate === configuredMode);
  if (!mode) {
    throw new Error('NODE_ENV must be development, test, staging or production');
  }
  return mode;
}
