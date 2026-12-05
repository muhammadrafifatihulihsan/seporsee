# seporsee backend API

`api/` contains the TypeScript HTTP bootstrap in the [pnpm monorepo](../docs/engineering/monorepo-dependency-policy.md). Start implementation with the [backend handoff](../docs/engineering/backend/handoff.md), [OpenSpec design and screen map](../openspec/changes/plan-android-backend-prototype/design.md), and [task checklist](../openspec/changes/plan-android-backend-prototype/tasks.md).

The [backend guide](../docs/engineering/backend/README.md) covers Fastify, PostgreSQL, Google authentication, email OTP, object storage and release gates. Swagger `/docs` and `/docs/json` enter the first Fastify slice with [automatic and manual coverage](../docs/engineering/backend/api-testing.md).

## Commands from the monorepo root

| Task | Command |
| --- | --- |
| Install the locked dependencies | `pnpm install --frozen-lockfile` |
| Check TypeScript | `pnpm api:typecheck` |
| Build JavaScript into `api/dist` | `pnpm api:build` |
| Run baseline tests | `pnpm api:test` |
| Run local development | `pnpm api:dev` |
| Run compiled bootstrap server | `pnpm api:start` |

## Current entry points

- [Server startup](src/index.ts)
- [HTTP handler](src/app.ts) for `GET /` and `GET /health`
- [Runtime configuration](src/config/env.ts) with `Asia/Jakarta` by default
- [Module boundaries](src/modules/README.md)
