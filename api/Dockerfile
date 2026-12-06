# syntax=docker/dockerfile:1

FROM node:22-slim AS builder
WORKDIR /app
RUN corepack enable && corepack prepare pnpm@12.16.1 --activate

COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
COPY api/package.json api/tsconfig.json api/tsconfig.build.json ./api/
RUN pnpm install --frozen-lockfile

COPY api/src ./api/src
RUN pnpm api:build && pnpm prune --prod

FROM node:22-slim AS runtime
WORKDIR /app
ENV NODE_ENV=production
ENV HOST=0.0.0.0
ENV PORT=8888

COPY --from=builder --chown=node:node /app/package.json /app/pnpm-workspace.yaml ./
COPY --from=builder --chown=node:node /app/node_modules ./node_modules
COPY --from=builder --chown=node:node /app/api/package.json ./api/package.json
COPY --from=builder --chown=node:node /app/api/node_modules ./api/node_modules
COPY --from=builder --chown=node:node /app/api/dist ./api/dist
COPY --chown=node:node api/migrations ./api/migrations
COPY --chown=node:node api/src/postgres/grants.sql ./api/src/postgres/grants.sql
COPY --chown=node:node api/tests/fixtures ./api/tests/fixtures

USER node
EXPOSE 8888

HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:' + (process.env.PORT || '8888') + '/health').then((r) => process.exit(r.ok ? 0 : 1)).catch(() => process.exit(1))"

CMD ["node", "api/dist/index.js"]
