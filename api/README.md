# seporsee backend API

`api/` contains the Fastify service in the [pnpm monorepo](../docs/engineering/monorepo-dependency-policy.md). See the [backend handoff](../docs/engineering/backend/handoff.md) and [OpenSpec checklist](../openspec/changes/plan-android-backend-prototype/tasks.md) for the Android implementation sequence.

## Connect local PostgreSQL

### Provisioned Windows workspace

The verified seporsee workspace uses a dedicated native PostgreSQL 18 cluster at `127.0.0.1:55432`. Its ignored data directory is `api/.local/postgres/data`. The local `.env` points to `seporsee_dev` for the API and migrations and `seporsee_test` for integration tests. The local API uses `http://127.0.0.1:3001` because port 3000 was already occupied. For pgAdmin, use `seporsee_dev` as the maintenance database and the database owner from `MIGRATION_DATABASE_URL` for migration administration.

After a Windows restart, start the existing project cluster from the repo root. Adjust the PostgreSQL installation path if needed.

```powershell
& 'C:/Program Files/PostgreSQL/18/bin/pg_ctl.exe' -D api/.local/postgres/data -l api/.local/postgres/postgres.log -w start
pnpm.cmd api:dev
```

### Other native instances

1. Connect to the PostgreSQL service from pgAdmin or `psql`. Create a dedicated database named `seporsee_dev` and two login roles with local passwords. Give `seporsee_migrator` ownership of that database and give `seporsee_runtime` permission to connect. Both login roles can be ordinary users.
2. Copy [`.env.example`](../.env.example) to `.env` at the workspace root. Set the two URLs below using your local passwords and port. Percent-encode reserved characters in either credential. The runtime and migration commands load the ignored root `.env` automatically. A variable supplied by the shell takes precedence.

   ```dotenv
   DATABASE_URL=postgresql://seporsee_runtime:LOCAL_RUNTIME_PASSWORD@127.0.0.1:5432/seporsee_dev
   MIGRATION_DATABASE_URL=postgresql://seporsee_migrator:LOCAL_MIGRATION_PASSWORD@127.0.0.1:5432/seporsee_dev
   ```

3. Run `pnpm api:migrate` from the root. Then connect to `seporsee_dev` as the migration role and grant `USAGE` on schema `seporsee` and `SELECT` on `seporsee.legal_documents` to `seporsee_runtime`. Migration history lives in a separate schema owned by the migrator. Re-running the command applies only pending files.
4. Run `pnpm api:dev`. Open Swagger at `/docs` on the port set in `.env` (3000 by default). `GET /health` checks the API process. `GET /ready` returns 200 when PostgreSQL is reachable and the runtime role can use the migrated schema, or 503 while configuration, connectivity, or schema access is unavailable.

Swagger UI, its assets, and the OpenAPI exports are available outside production when both the listener and the client are on loopback and the HTTP host is `localhost`, `127.0.0.1`, or `[::1]`. Keep `/docs` and its subpaths off the public ingress, including when a reverse proxy rewrites the host. `NODE_ENV` supports `development`, `test`, `staging`, and `production`. Every non-loopback database and every staging or production connection require `?sslmode=verify-full`. In hosted environments, supply `MIGRATION_DATABASE_URL` only to the migration job. For a private CA, set `NODE_EXTRA_CA_CERTS` before launching Node.

## Commands from the monorepo root

| Task | Command |
| --- | --- |
| Install the locked dependencies | `pnpm install --frozen-lockfile` |
| Check API formatting and lint | `pnpm api:lint` |
| Check TypeScript | `pnpm api:typecheck` |
| Build JavaScript into `api/dist` | `pnpm api:build` |
| Run HTTP and configuration tests | `pnpm api:test` |
| Check an isolated migrated database with a runtime role | Set `TEST_DATABASE_URL` in `.env` or the shell, then run `pnpm api:test:postgres` |
| Process one batch of expired registration state | `pnpm api:cleanup:registration` with the intended `DATABASE_URL` and [cleanup grants](../docs/engineering/backend/deployment.md#registration-cleanup) |
| Verify private S3 buckets and credentials | Start [both local SeaweedFS instances](../docs/engineering/backend/deployment.md#native-seaweedfs-on-windows), then run `pnpm api:test:s3` |
| Verify OTP delivery and pending email registration | Start [local Mailpit](../docs/engineering/backend/deployment.md#native-mailpit-on-windows) and prepare the synthetic PostgreSQL fixtures and [registration privileges](../docs/engineering/backend/auth.md#email-registration-password-and-recovery), then run `pnpm api:test:mailpit` |
| Apply pending PostgreSQL migrations | `pnpm api:migrate` |
| Run local development | `pnpm api:dev` |
| Run compiled server | `pnpm api:start` |

In Windows PowerShell, use `pnpm.cmd` if script execution policy blocks `pnpm.ps1`. Include `api/migrations/` alongside `api/dist/` when shipping the compiled migration entry point.

## Legal documents and integration fixtures

`GET /v1/legal/current` returns the latest effective terms and privacy documents before sign-in. Each response document contains its version, effective date, title, and plain-text body. Dates follow the business time zone. The endpoint returns 503 until both document types have an effective version. The runtime role reads documents, and an operator with migration privileges inserts reviewed versions.

To run the integration suite on a fresh test database, point the migration command at that database, grant its runtime role schema usage and document table SELECT, and run [the synthetic SQL fixture](tests/fixtures/legal-documents.sql) as the migration role in the test database. Set `TEST_DATABASE_URL` to the test runtime login before running `pnpm api:test:postgres`.

## Current entry points

- [Server startup](src/index.ts)
- [Fastify factory](src/app.ts) and [status routes](src/http/status-routes.ts)
- [Legal document endpoint](src/modules/legal/routes.ts)
- [Runtime configuration](src/config/env.ts) with `Asia/Jakarta` by default
- [PostgreSQL migration runner](src/postgres/migrate.ts) and [SQL migrations](migrations/)
- [Verification evidence](../docs/engineering/backend/api-testing.md#foundation-verification)
- [Module boundaries](src/modules/README.md)
