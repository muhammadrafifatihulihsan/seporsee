# Backend architecture and module structure

The stack is defined in [ADR 0001](../../decisions/0001-backend-stack.md). This layout is a target. Add files and dependencies when their first implementation slice needs them.

```text
api/
  src/
    app.ts                 # App factory, plugin and route registration
    index.ts               # Configuration, production fail-fast, listen, graceful shutdown
    config/                # Startup validation (env, database, http/CORS/SSRF, s3, runtime-mode)
    http/                  # Security headers, CORS, error mapper, auth guard, status routes
    postgres/              # Pool, transaction helper, canonical grants.sql, db:setup & db:seed
    plugins/               # S3 SigV4 storage adapter
    modules/
      auth/                # Identity, Google OIDC + throttling, OTP, Resend/SMTP, sessions, recovery
      legal/               # Effective terms and privacy document versions
      profiles/            # Preferences, allergies, data summary and account deletion
      food-catalog/        # Reviewed catalog search and deterministic meal nutrition
      scans/               # Label OCR and meal candidate/confirmation + historical revisions
      journal/             # Entries, sync tombstones, edits, undo and permanent delete
      home/                # Jakarta-day nutrition summary and 7-day trend
      media/               # Private image validation/EXIF strip, account media controls, 10-day cleanup
      assistant/           # Conversations, read-only tools, response validator and provider
      knowledge/           # PDF intake, page provenance, full-text RAG search and HTTP routes
    jobs/                  # Unified worker, doctor, cleanup, password-reset and PDF intake CLIs
  migrations/              # Versioned SQL owned by the application (001–019)
  tests/                   # Unit, 51-op OpenAPI contract, security, Postgres, Mailpit and S3 suites
```

## Fastify and module boundaries

- Separate the app factory from `listen()`. Register domain route plugins and generate OpenAPI from request and response JSON Schemas. Preserve `GET /` and `GET /health`. Add `GET /ready` for core dependencies. Keep readiness independent of DeepSeek inference and email sends.
- Routes translate HTTP and validate input. Authenticate callers at the HTTP boundary and enforce domain authorization in use cases or scoped queries. Services own business rules, transactions and recovery. Repositories own persistent queries and adapters own provider I/O. Separate files when responsibilities change independently. A route can act as the HTTP controller. Avoid otherwise empty controller and repository wrappers and giant cross-domain services.
- Use developer-owned schemas and synchronous shape checks. Perform session verification, ownership, and DB lookups after schema validation. Define response schemas that expose approved fields. Map errors centrally to a stable machine code, Indonesian public message, request ID, and safe retry or validation hints where applicable. Keep raw provider errors and stack traces in redacted operational diagnostics.
- Bound body/stream size, processing time, concurrent model calls, and retry behavior. Use structured Fastify logging, bounded request IDs and explicit redaction. Trust only configured proxy hops. On shutdown stop accepting work, drain HTTP and jobs within a deadline, and close the pool and clients.

[Fastify validation and serialization](https://fastify.dev/docs/latest/Reference/Validation-and-Serialization/) · [Fastify recommendations](https://fastify.dev/docs/latest/Guides/Recommendations/) · [Fastify LTS](https://fastify.dev/docs/latest/Reference/LTS/) · [TypeScript strict settings](https://www.typescriptlang.org/tsconfig/#strict)

## API contract and Swagger

Register `@fastify/swagger` before business routes and expose `@fastify/swagger-ui` according to environment. Give each operation a stable OpenAPI `operationId`, the relevant authorization and error schema, and automatic plus manual coverage. Document separately authorized internal operations for operators. [API testing contract](api-testing.md)

## PostgreSQL

The [scan routes module](../../../api/src/modules/scans/scan-routes.ts) implements draft creation, active/historical revision reads (`?revision=N`), and deterministic confirmation for both `label` and `meal` scans (including optional `mediaId` attachment). Confirmations append immutable revisions with their calculation version. The owning account and expected revision constrain each new confirmation. [API verification](api-testing.md#label-scan-verification)

- Use a standard parameterized driver and one pool per process. Size the total pool against the host limit and replica count. Run versioned migrations from a separate role. Limit runtime and backup roles to their duties.
- Store instants as `timestamptz`. Group business days in `Asia/Jakarta` by default. Store nutrition units and source basis with numeric values. Use foreign keys and unique constraints for provider identity and journal save identifiers per account. Index owner/timeline and cursor reads and the expiry queue. Inspect representative query plans.
- Scope every account-owned operation to the principal from the session. Use short transactions for atomic changes. Perform network calls outside DB transactions. Use stable operation IDs and atomic batch claims for retries and scheduled jobs. Verify both outcomes under concurrent execution.
- Use private schemas or restrict managed Data API exposure. If intentionally exposed, enforce and verify RLS with least-privileged test roles. Keep runtime and migration connections explicit. Start retrieval with PostgreSQL text search and source filters. Evaluate provider-specific extensions when evidence warrants.

[PostgreSQL documentation](https://www.postgresql.org/docs/current/) · [Supabase pooling](https://supabase.com/docs/guides/database/connecting-to-postgres/pooling-and-limits)

## Integration boundaries

| Boundary | Invariant |
| --- | --- |
| Android → Fastify | ML Kit gates food before upload. Compress accepted photos on-device. Fastify validates all external inputs independently. |
| Fastify → DeepSeek | Flash proposes candidates. Fastify validates them and computes nutrition from confirmed portions and sources. Tools are read-only and scoped to the caller. |
| Fastify → S3, email, Google | Provider configuration and credentials enter through composition. SeaweedFS and R2 share an S3 contract. Mailpit captures local mail and Resend sends staging/production mail. Google supplies identity and Fastify owns sessions. |
| PDF → catalog/RAG | Admit only reviewed, versioned sources into retrieval. Treat PDF, OCR and model output as untrusted input. |

[Feature requirements and coverage](../../../openspec/changes/plan-android-backend-prototype/design.md)
