# Implementation standards

These standards apply to every implementation slice. Use English for technical docs and code identifiers. Write human-authored code comments in natural Bahasa Indonesia. Preserve tool directives, license notices, and generated comments in their required form. Use natural Indonesian for UI, emails, public validation messages, and notifications. Read the [locale policy](../product/language-and-locale-policy.md) for formatting and terminology.

## Before editing

1. Complete [required agent startup](development-workflow.md#agent-tooling) from the active worktree. Read the applicable OpenSpec requirements and the modules and callers the slice touches.
2. Choose from the [skill inventory](skill-inventory.md) and read the applicable individual skills and supporting references. Use the repository-owned [backend skill](../../.agents/skills/seporsee-backend/SKILL.md) for backend work. Use the official Dart and Flutter skills plus the pinned Flutter plugin for affected Android flows. Consult the review, clean-code, CI, and security skills for the boundaries the slice changes.
3. Review version-specific API behavior in primary documentation. Prefer the current implementation and approved stack when applying generic guidance. Propose a dependency only when the slice needs it and existing facilities are insufficient. Use pnpm from the workspace root for Node.js. Use Pub in `app/` for Dart.

## TypeScript, Fastify, and code structure

- Keep strict TypeScript, including existing unchecked-index and exact-optional-property checks. Use `unknown` at untrusted boundaries, narrow through runtime validation, and use descriptive domain types. Keep shared pnpm workspace installation and package ownership.
- Use Fastify request and response JSON Schemas for validation, serialization, and OpenAPI. Treat sessions, DB queries, external I/O, and ownership checks as async application work after shape validation. Keep a centralized error mapper with stable codes and Indonesian public messages. Pass type checking and avoid unhandled promises or discarded failures.
- Organize around domain modules. Separate route/controller, schema, service, and repository/adapter where the responsibilities justify it. Use a route as the HTTP controller unless an extra layer has its own responsibility. Keep one implementation of business rules. Share a module only when multiple callers have the same semantics.
- Keep functions focused, use guard clauses where clearer, and name important limits and units. Apply SOLID, DRY and KISS to actual responsibilities and reuse. Document public API contracts, domain constraints, and the reason for a non-obvious decision. Remove dead code, unused imports, diagnostic output, redundant wrappers, and speculative abstractions.
- Use structured logging with request correlation and explicit redaction. Bound request and provider timeouts. Verify graceful shutdown of HTTP, background work, and shared connections. See the [backend architecture](backend/architecture.md) and the official [Fastify](https://fastify.dev/docs/latest/) and [TypeScript](https://www.typescriptlang.org/docs/) references.

## PostgreSQL, Cloudflare, and uploads

- Parameterize SQL, apply migrations, enforce referential integrity and uniqueness, and verify indexes for real queries. Test transaction and idempotency behavior over concurrent requests. Separate runtime and migration privileges. Authorize every user-owned lookup. If a Supabase Data API is exposed, verify RLS for each exposed relation and test its least-privileged roles. Keep app tables private to backend PostgreSQL by default.
- Validate upload size, extension, declared MIME type, actual content, and decoded limits. Choose server-generated keys. Store keys and metadata in PostgreSQL and keep object bytes in private S3-compatible storage. Use narrowly scoped Cloudflare R2 credentials. Enable CORS only for a specific browser need and verified origins. For signed URLs, enforce method, account ownership and expiry, and verify uploaded content before committing it. Test interrupted uploads, access denial, and orphan cleanup. See the [media policy](backend/storage.md), [Cloudflare skills](https://developers.cloudflare.com/agents/skills/), and [Supabase skills](https://supabase.com/docs/guides/ai-tools/ai-skills).

## Auth, OTP, and email

- Use cryptographically secure code/token generation and protected server-side digests for verification and reset. Enforce purpose, expiry, attempt limit, resend cooldown, and single-use consumption. Keep responses neutral where account enumeration is possible. Verify concurrency, retry, missed delivery, and duplicate sends.
- Keep authentication and resource authorization separate. Verify Google identity server-side before issuing seporsee sessions. Keep client secrets out of Flutter, enforce least privilege, and use secure session handling. Use signed webhooks only if a flow needs them and verify their provider signature, freshness, and replay behavior before applying side effects.
- Use synthetic accounts in CI and verify real delivery on staging. Document SPF, DKIM, and DMARC settings, verification evidence, and quota monitoring. Follow the [authentication guide](backend/auth.md).

## Flutter and UI

- Follow the existing architecture, design system, and approved state management. Extract widgets around responsibilities and measured rebuild problems. Dispose controllers and subscriptions. Check widget lifecycle after async completion and handle stale or duplicate actions.
- Exercise loading, empty, success, error, disabled, and recovery states. Validate fields in the client for usability and validate again on the server. Check responsive layouts, fit and text scaling, focus, accessibility semantics, and keyboard behavior. Use tooltips only when they supply useful secondary guidance. See the [interaction guidelines](ui-interaction-guidelines.md).
- Connect every visible feature to real behavior with a verification path. Use approved copy and purposeful UI elements. Avoid inactive controls presented as working, duplicate components, filler copy, arbitrary styling, and unrelated layout changes.

## Testing and defensive review

- Cover domain rules with unit tests and verify API behavior with contract and integration tests. Test migrations, database constraints, transaction conflicts, malformed and boundary inputs, authentication and resource authorization, rate limits, OTP/reset expiry and replay, and upload access/cleanup. Add regression coverage for a bug fix. Use widget tests for affected states and Android integration tests for critical user flows.
- Document automatic and manual verification for each API operation, including HTTP status, side effects and expected recovery. Protect staging and production Swagger appropriately. Separate fixture, local-integration, real-device, and provider results. See the [API testing contract](backend/api-testing.md).
- Threat-model sensitive slices. Review broken access control, injection and unsafe serialization, SSRF through external fetches, cookie-bound CSRF where applicable, XSS in browser surfaces, token handling, secret exposure, and vulnerable dependencies. Use synthetic data, local and authorized staging, and defensive analysis. Keep stack traces and private data out of responses and operational logs. See the [security baseline](security-baseline.md) and [OWASP ASVS](https://cheatsheetseries.owasp.org/IndexASVS).

## Definition of done

- [ ] Read the applicable skill instructions and linked references. Verify that the implementation meets the agreed behavior and preserves caller compatibility where required.
- [ ] Run the applicable formatter, lint, TypeScript type check or Dart analysis, unit tests, integration tests, and manual cases. Use the [project quality gates](quality-gates.md). Preserve test assertions and thresholds.
- [ ] Review defensive security and clean code. Confirm the build excludes secrets, dead code, diagnostic output, and redundant comments.
- [ ] Update the English living documentation, OpenAPI, migrations and OpenSpec checklist as applicable. Record actual commands, results, and unresolved issues. Track pending runtime and provider checks explicitly.
- [ ] Inspect staged changes and commit each verified slice separately. Close with a clean worktree and the resulting commit SHA.
