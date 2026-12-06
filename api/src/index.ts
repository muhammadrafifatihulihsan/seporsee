import { createApiServer } from './app.ts';
import { loadApiConfig } from './config/env.ts';
import { startBackgroundWorker } from './jobs/worker.ts';

const config = loadApiConfig();
const server = createApiServer(config);
const stopWorker =
  config.enableInProcessJobs && config.database ? startBackgroundWorker(config) : undefined;

for (const signal of ['SIGINT', 'SIGTERM'] as const) {
  process.once(signal, () => {
    const deadline = setTimeout(() => process.exit(1), 10_000);
    void Promise.all([server.close(), stopWorker?.()])
      .catch(() => {
        server.log.error('Shutdown failed');
        process.exitCode = 1;
      })
      .finally(() => clearTimeout(deadline));
  });
}

try {
  await server.listen({ port: config.port, host: config.host });
} catch {
  server.log.error('API startup failed');
  await Promise.allSettled([server.close(), stopWorker?.()]);
  process.exitCode = 1;
}
