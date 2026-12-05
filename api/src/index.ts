import { createApiServer } from './app.ts';
import { loadApiConfig } from './config/env.ts';

const config = loadApiConfig();
const server = createApiServer(config);

server.listen(config.port, config.host, () => {
  // Structured startup log to help local developers verify port & timezone binding.
  console.info(
    `[seporsee-api] Mendengarkan di http://${config.host}:${config.port} (${config.timeZone})`,
  );
});
