import { createApiServer } from './app.ts';
import { loadApiConfig } from './config/env.ts';

const config = loadApiConfig();
const server = createApiServer(config);

for (const signal of ['SIGINT', 'SIGTERM'] as const) {
  process.once(signal, () => {
    const deadline = setTimeout(() => process.exit(1), 10_000);
    void server
      .close()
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
  await server.close();
  process.exitCode = 1;
}
