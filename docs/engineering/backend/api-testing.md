# Swagger and verification for every API operation

This contract applies from the first Fastify slice. The service foundation provides `GET /`, `GET /health`, `GET /ready`, and loopback Swagger. Product operations and UAT are tracked in the [OpenSpec tasks](../../../openspec/changes/plan-android-backend-prototype/tasks.md).

## Required API documentation

1. Use Fastify-compatible versions of `@fastify/swagger` and `@fastify/swagger-ui`. Register the dynamic generator before routes. Use the same developer-authored JSON Schemas for validation, response serialization and OpenAPI. Set a unique stable `operationId` per method/path, auth requirements, expected success and failure status, and synthetic examples.
2. Serve local and staging Swagger UI at `/docs` and the OpenAPI document at `/docs/json`. Direct **Try it out** to the documented test environment. Restrict staging as required. Disable production docs by default or authorize operators for UI, assets and all document exports. Disable persistent authorization for shared Swagger UI. Use obvious placeholder credentials in example data.
3. Generate the document and validate it in CI. Reconcile registered methods/paths, documented business operations, and test mappings by `operationId`. Maintain an internal inventory and coverage for operator-only or scheduled operations. Review breaking contract changes with the Flutter callers.

[Fastify OpenAPI generator](https://github.com/fastify/fastify-swagger) · [Fastify Swagger UI](https://github.com/fastify/fastify-swagger-ui) · [Fastify testing](https://fastify.dev/docs/latest/Guides/Testing/)

## Required evidence per operation

| Evidence | Minimum |
| --- | --- |
| Contract | Method/path or internal name, purpose, actor, ownership checks, request and status-specific response schemas, status codes, and example data |
| Automatic | At least one success and each meaningful invalid input or boundary. Assert response shape and persisted effects. Exercise retry, duplicates, transaction conflicts and partial failures when applicable. |
| Defensive | Verify missing/invalid auth, role and cross-account denial, data exposure, rates, log redaction and unsafe content according to risk. Use isolated synthetic accounts and scoped provider credentials. |
| Manual | Record environment and commit/build, fixture preconditions, action steps, expected HTTP and visible/storage effects, actual result, evidence and fixture cleanup. |

Use `node:test` and `fastify.inject()` for HTTP. Run real PostgreSQL, SeaweedFS and Mailpit for local integration. Run authorized Resend, R2, Google and DeepSeek verification in isolated staging. Restrict production smoke checks to approved safe operations.

Use the following record fields when implementing an operation. Each distinct method/path and scheduled action needs its own record.

```text
operationId / internal job ID:
Method and path / job command:
Scope and authorized actor:
Environment and commit or build:
Prerequisites, synthetic fixtures, and test clock:
Swagger or Android reproduction steps:
Expected status, response and persisted/user-visible effect:
Actual result, timestamp and evidence:
Fixture cleanup and reviewer:
```

## Foundation verification

On 2026-12-06, the task 1.1 build was verified on Windows with Node.js 26.13.0, pnpm 12.16.1, and a temporary native PostgreSQL 18.1 cluster on loopback. The fixture used a new empty database, temporary credentials, and separate migration and runtime roles. The regular PostgreSQL service on port 5432 was outside the fixture.

| Operation | Actor and check | Observed result |
| --- | --- | --- |
| `getRoot` · `GET /` | Anonymous request against the compiled listener. Compare the JSON and cache header with the original API. | 200, original payload with `Asia/Jakarta`, and `Cache-Control: no-store`. |
| `getHealth` · `GET /health` | Anonymous request before and during a database outage. | 200 in both states. The original payload was also asserted with `fastify.inject()`. |
| `getReadiness` · `GET /ready` | Anonymous request before migration, after runtime access, and during a controlled native PostgreSQL stop and restart. Send an unsupported query field to test the boundary. | 503 before migration, then 200 → 503 → 200 through stop and restart. Unsupported query returned 400 with an Indonesian error and request ID. The 503 response contained no database details. |
| `showSwagger` · `GET /docs` | Loopback operator loads the UI and its assets. Inject requests for UI and assets under production and a non-loopback bind. | 200 UI and JavaScript on live HTTP, with a content security policy. Both protected configurations returned 404. |
| `getOpenApi` · `GET /docs/json` | Loopback operator reads the contract and checks the readiness operation. Inject access to JSON and YAML under production and a non-loopback bind. | 200 with the three expected operation IDs and readiness response schemas. Both protected configurations returned 404 for JSON and YAML. |
| `applyPostgresMigrations` · `pnpm api:migrate` | Dedicated migration role applies SQL to the empty database. Repeat with the compiled migration entry point. Check runtime privileges independently. | One migration applied, then zero on retry. The runtime role reached readiness with schema usage, without schema creation or access to migration history. |

The compiled Fastify listener closed cleanly after the live checks. The compiled startup entry point also returned readiness 200 and closed its listener after a SIGINT event. The temporary PostgreSQL fixture was stopped after verification. Its data directory remains outside the workspace. Hosted ingress and live PostgreSQL TLS are release-environment checks.

The bootstrap command verified 1,111 tracked skill and plugin files and 81 pinned bundles. Consulted the documentation index, skill inventory, backend handoff, stack ADR, architecture, deployment, security and verification guides, and the prototype OpenSpec artifacts. Applied the backend, OpenSpec apply, Fastify/API design, PostgreSQL best-practices and TDD guidance.

The frozen install, typecheck, build, nine HTTP/configuration tests, and one live PostgreSQL integration test passed. `pnpm audit --prod` reported no known vulnerabilities. The [local setup guide](../../../api/README.md) lists the reproducible commands and fixture prerequisites.

## Foundation hardening verification

The follow-up on 2026-12-06 used the same Windows toolchain and isolated PostgreSQL 18.1 service, with a disposable TLS certificate and a fresh test database. Bootstrap verified 1,111 tracked files and 81 pinned bundles. Consulted the backend index, stack ADR, security baseline, security-and-hardening, code-review-and-quality, and comment guidance.

| Order | Boundary and verification | Observed result |
| --- | --- | --- |
| 1 | Swagger UI, JSON, YAML and assets. Exercise direct loopback access, a non-loopback peer, a forwarded public host, a public bind, and production. | Local IPv4 and IPv6 requests succeeded. Nonlocal requests returned 404 even with loopback forwarding headers. The UI returned `no-store` and `nosniff`. |
| 2 | Environment and PostgreSQL configuration. Run the new configuration tests and compare the keys in the template and ignored local environment. | All seven keys matched. Unknown runtime modes, invalid ports and time zones, invalid URL encoding, and attempts to bypass required TLS were rejected. The developer instance's database URLs remained blank. |
| 3 | Native PostgreSQL TLS. Check a self-signed certificate without a configured CA, a trusted certificate with a name mismatch, and a certificate matching the loopback address. | The client rejected the first two connections. A trusted, matching connection succeeded, and PostgreSQL reported TLS on the actual session. |
| 4 | Migration and runtime authorization. Run the compiled migration with a fresh database, retry using `pnpm api:migrate`, and run `pnpm api:test:postgres` over verified TLS. | One migration applied to the fresh database and zero on retry. Runtime readiness passed with schema usage and without schema creation or migration history privileges. |
| 5 | Log handling. Run the HTTP suite with a subprocess that emits actual Fastify logs. | Logs retained request ID, route template, and status. Synthetic URL, query, bearer token, and cookie values were absent. |

`pnpm api:typecheck`, `pnpm api:build`, all 14 HTTP/configuration tests, the PostgreSQL integration test, and strict OpenSpec validation passed. `pnpm audit --prod` reported no known vulnerabilities. The isolated PostgreSQL service was stopped. The developer database and hosted ingress are separate checks.

## Developer PostgreSQL verification

On 2026-12-06, bootstrap verified 1,111 tracked files and 81 pinned bundles. The backend handoff, database architecture, deployment guide, and PostgreSQL 18 documentation informed the setup. The existing Windows PostgreSQL service on port 5432 required credentials. The workspace now uses a dedicated native cluster on `127.0.0.1:55432`, with separate development and test databases and a scoped migration login. Both runtime users authenticate with SCRAM. The ignored `.env` has the same keys as the template and three locally generated connection URLs. The temporary initialization password file was removed.

| Order | Verification | Observed result |
| --- | --- | --- |
| 1 | Apply `pnpm api:migrate` to the development database and apply the compiled migration command to the test database. | One migration applied to each empty database. |
| 2 | Grant only application schema usage to each runtime user and run `pnpm api:test:postgres` using the configured environment. | Test passed. The runtime has no schema creation privilege or migration history access. |
| 3 | Start the compiled listener using `.env` on an ephemeral loopback port. | `GET /ready` and `GET /docs` returned 200 over HTTP. |
| 4 | Try a fixture password and target the test database with the development runtime login. | PostgreSQL rejected incorrect authentication and denied the cross-database connection. |

The project cluster remains running for local development. The existing Windows service on port 5432 remains running.

## Legal document verification

On 2026-12-06, used the provisioned native PostgreSQL databases and the compiled Fastify listener. Consulted the backend skill, OpenSpec apply workflow and account/profile contract, database architecture, and API testing requirements.

| Operation | Actor and check | Observed result |
| --- | --- | --- |
| `getLegalVersions` · `GET /v1/legal/current` | Use an anonymous request to fetch current terms and privacy. The test database contains past, current, and future terms, plus current privacy. | 200 with the expected current pair, date, title and body. Superseded and future versions were absent. The response was marked `no-store`. |
| `getLegalVersions` · controlled failures | On an empty development document table, request the same endpoint. Pass an unsupported version query in both environments. Check PostgreSQL privileges. | 503 with a request ID while documents were missing, and 400 for the unsupported query. The runtime could read documents and had no INSERT, UPDATE, or DELETE privilege. |
| `applyPostgresMigrations` · migration 002 | Apply to development and test databases before granting table SELECT. Seed the test database with synthetic content. | One migration applied in each environment. The development document table was left empty pending approved copy. |

Typecheck, build, 16 HTTP/configuration tests, two PostgreSQL integration tests, dependency audit and strict OpenSpec validation passed. Live HTTP returned 200 for readiness in both databases. Registration consent capture remains open in [task 1.2](../../../openspec/changes/plan-android-backend-prototype/tasks.md#1-foundation-and-accounts).

## Email registration request verification

On 2026-12-06, verified migration 003, the local registration endpoint, Mailpit v1.34.1, and native PostgreSQL 18 using synthetic recipients and the existing legal fixtures. Consulted the backend auth contract, OpenSpec, Nodemailer SMTP guidance, and OWASP password storage guidance.

| Operation | Actor and check | Observed result |
| --- | --- | --- |
| `registerEmail` · `POST /v1/auth/register` | Submit the active terms and privacy versions as a guest. Send the same registration twice concurrently and inspect Mailpit and the test database. | One request returned 202 and the other 429. One email reached the exact submitted address. The response contained the challenge ID and deadline. The pending row retained the selected versions, an Argon2id hash, the bound OTP digest, and the sent timestamp. |
| `registerEmail` · defensive cases | Submit the old legal version, missing consent, an invalid password, and more requests than the per-origin budget. Simulate a failing SMTP provider. | Stale versions returned 409, invalid input returned 400, and the request over budget returned 429. The failed delivery had no sent timestamp. Configuration tests confirmed the local adapter stays disabled on staging, production, and public binds. |
| `applyPostgresMigrations` · migration 003 | Migrate separate development and test databases. Keep the test fixture local. | One migration applied to each database. The local ignored OTP key was generated and the template retained an empty placeholder. |

## Email activation verification

On 2026-12-06, a compiled HTTP listener used the native PostgreSQL test database and Mailpit with synthetic data. Migration 004 applied successfully to development and test databases.

| Operation | Actor and check | Observed result |
| --- | --- | --- |
| `verifyEmail` · `POST /v1/auth/email/verify` | Register a fixture via SMTP, submit the exact challenge ID and OTP, and repeat the verification. | Registration returned 202, activation returned 200 with session tokens, and replay returned 400. The two accepted legal versions and session digests were present in PostgreSQL. |
| `verifyEmail` · controlled failures | Verify the same challenge concurrently. Try expired and unsent codes, five wrong codes, then the correct code. | One concurrent request activated the account. The competing request and each invalid state returned 400. Five mistakes locked the challenge. |
| `registerEmail` · existing address | Submit the email again after activation. Inspect the pending table and Mailpit. | The response used the same public 202 shape. No additional pending registration or email was created. |

The first reviewed legal release remains open. See the later [session lifecycle verification](#session-lifecycle-verification).

The final local check passed formatting/lint, typecheck, build, 25 HTTP/configuration cases, four Mailpit/authentication cases, two PostgreSQL cases, one S3 case, Actionlint, the dependency audit, strict OpenSpec validation, and redacted Gitleaks scans. Hosted GitHub execution and provider staging remain pending.

## Email replacement verification

On 2026-12-07, the local HTTP listener used native PostgreSQL and Mailpit with isolated synthetic recipients. Migration 005 applied to both local databases. The runtime roles received SELECT, INSERT, and UPDATE on the replacement table. Agent bootstrap passed with 1,111 files checked across 81 bundles. This slice consulted the backend and OpenSpec apply skills, the backend auth contract, and the account and profile spec.

| Operation | Actor and check | Observed result |
| --- | --- | --- |
| `resendEmailCode` · `POST /v1/auth/email/resend` | Request a resend before cooldown. Expire the original code, submit two different operation IDs concurrently, and replay the accepted operation. | Cooldown returned 429. One operation returned 202, Mailpit captured one new code, and replay returned the same receipt. The previous challenge returned 400. |
| `changePendingEmail` · `PATCH /v1/auth/email/address` | Reuse the resend ID with a different payload, then submit a fresh operation with a new exact address. Verify each challenge. | The reused ID returned 409. The new operation returned 202 and exactly one message reached the new address. The replaced challenge returned 400. The new code activated the account at the new address and retained the original consent timestamp. |
| Replacement with SMTP failure | Hold delivery open. Replay the same ID, compete with a new ID, and try fresh registration at both addresses. Fail delivery and verify the predecessor code. | In-flight replay returned 503. Competing requests returned 429. The failed operation stayed at 503 without a second send, and the predecessor still activated the account. |

OpenAPI and injected HTTP checks cover both operations and reject invalid replacement requests. Lint, typecheck, build, 26 HTTP and configuration cases, six Mailpit and authentication cases, two PostgreSQL cases, one S3 case, the dependency audit, Actionlint, and strict OpenSpec validation passed locally. Staging provider evidence is pending.

## Registration cleanup verification

On 2026-12-07, migration 006 applied to the native development and isolated test databases. Agent bootstrap verified 1,111 tracked files and 81 bundles. This slice consulted the backend, PostgreSQL locking and indexing, security hardening, and OpenSpec guidance.

| Entry point | Actor and check | Observed result |
| --- | --- | --- |
| `cleanupRegistrationBatch` | Run `pnpm api:test:postgres` against synthetic PostgreSQL fixtures. Seed expired and active state and hold a row lock from a separate connection. | The job removed expired receipts and old hourly budgets, preserved active and renewable OTPs and current hourly budgets, and skipped the locked row. After the lock was released, overlapping invocations removed the remaining expired row. |

Both `pnpm api:cleanup:registration` and the built job exited successfully against the isolated database after the test. They reported zero remaining expired rows. Typecheck, build, lint, strict OpenSpec validation, and Actionlint passed locally. Hosted scheduling is a deployment checkpoint.

## Registration password verification

On 2026-12-07, `pnpm api:test` verified the 15–128 code-point boundaries, an invalid Unicode surrogate, and the OpenAPI request contract. `pnpm api:test:mailpit` ran with isolated native PostgreSQL and Mailpit. This slice used the backend and security hardening guidance and the NIST password policy reference.

| Operation | Actor and check | Observed result |
| --- | --- | --- |
| `registerEmail` · `POST /v1/auth/register` | Submit a synthetic candidate known to match the bundled digest set. Inspect the response, pending registrations and Mailpit. | 400 with `WEAK_PASSWORD` and `Cache-Control: no-store`. The response omitted the input. No pending row or OTP email was created. |
| `registerEmail` · Unicode passphrase | Submit a synthetic passphrase with spaces at both ends, an accented character and an emoji. Verify the resulting Argon2id hash with the exact input. | The registration returned 202 and dispatched an OTP. Verification against the stored hash accepted the unmodified passphrase. |

The screen 03 [design preview](../../../assets/ui-design/preview/03-daftar-akun.png) was rendered from its SVG with Chromium at 2× scale. The comparison with a baseline render placed all changed pixels inside the password hint. Native form and TalkBack verification remain part of the Android implementation.

## Session lifecycle verification

On 2026-12-07, migration 007 applied to the native development and isolated test databases. Bootstrap verified 1,111 tracked files and 81 bundles. The backend, TDD, OpenSpec apply, PostgreSQL and security guidance informed this slice. The OpenAPI case first failed for the three missing operations and passed after registration.

| Operation | Local check | Observed result |
| --- | --- | --- |
| `getCurrentAccount` · `GET /v1/me` | Request with an access token in a loopback listener. Supply a second account's ID, a refresh token, and an expired access token. | The owner read returned 200 with safe fields. The extra account selector returned 400. Refresh or expired access credentials returned 401. |
| `refreshSession` · `POST /v1/auth/refresh` | Exchange an active refresh token, replay the predecessor, race two requests, and try an expired refresh token. | Rotation returned 200 with new tokens and the same deadline. Reuse returned 401 and revoked the rotated session. Concurrent calls returned 200 and 401 and the resulting session was revoked. An expired refresh token returned 401. |
| `logout` · `POST /v1/auth/logout` | Use the access token on a loopback listener and retry reads and refresh after logout. Check an independent session. | Logout returned 204. The revoked session's access and refresh tokens returned 401. An independent session still read its account. |

## Password login verification

On 2026-12-07, migration 008 applied to both native databases. `pnpm api:test:postgres` verified `POST /v1/auth/login` with a mixed-case email and an exact synthetic Unicode passphrase, then used the returned access token on `GET /v1/me`. Responses for an unknown email and a wrong password shared the same 401 code and message. Address case variants shared the same budget and the seventh attempt returned 429. Rotating through distinct addresses hit the origin limit of thirty. A local cleanup fixture verified that expired login budget rows are eligible for pruning.

## Profile and onboarding verification

On 2026-12-07, migration 009 applied to both native local databases. `pnpm api:test:postgres` exercised the profile operations with two synthetic accounts and preserved the existing login and session tests.

| Operation | Local check | Observed result |
| --- | --- | --- |
| `getCurrentAccount` | Read the profile before and after edits and from a second account. | The response showed saved choices only for the authenticated account. A fresh account showed unanswered allergies and a hidden home summary. |
| `updateProfile` | Update a nickname with whitespace, then submit an owner ID or email in the patch. | The nickname was trimmed. The extra fields returned 400 and the other account was unchanged. |
| `updatePreferences` | Race unrelated patches, save standard and custom allergies, submit duplicates and switch to explicit none. Complete onboarding, send an older step and repeat a patch after logout. | Both unrelated patches persisted. Mixed allergy states and duplicates returned 400. Explicit none was distinct from unanswered. The earlier step did not regress completion and the revoked session returned 401. |

## Label scan verification

On 2026-12-07, migration 010 added scan and immutable revision tables to both native databases. `POST /v1/scans` takes `kind: label` and structured data from the client. Each decimal is transmitted as a string with a dot and up to three decimal places. The payload specifies label basis, serving amount and unit, consumption in servings, and the nutrients present. Package serving count is optional. Nutrient keys carry their units, including distinct sodium in mg and salt in g. Results round half up at three decimal places from the original label basis.

| Operation | Local check | Observed result |
| --- | --- | --- |
| `createScan` | Submit an invalid decimal, incompatible basis and a valid structured label. | Both invalid inputs returned 400. The valid scan returned 201 with draft revision 1 and no confirmed result. |
| `getScan` | Read a scan as its owner and as a separate account. | The owner received the current revision. The separate account received 404. |
| `confirmScan` | Race two confirmations, recalculate consumption at half a serving, and attempt confirmation from the second account. | Concurrent requests returned 201 and 409. One 140 kcal serving from four was distinguished from 560 kcal per package. Half a serving returned 70 kcal. The separate account received 404. |

The calculator unit tests cover unknown package counts, zero versus missing values, and basis conversion without intermediate rounding. Android OCR, the meal-vision path and the composition catalog remain separate checkpoints.

## Journal and home verification

On 2026-12-07, migration 011 applied to the native development and test databases. A journal save references a confirmed scan revision, its consumption amount, the meal category, consumption instant and original save instant. The endpoint caps future times at first receipt. A stable save ID binds the full submitted intent to its account. An unchanged retry returns the same entry; a different intent under the same ID returns 409. The photo deadline stores 240 hours from the original save instant for later media support.

| Operation | Local check | Observed result |
| --- | --- | --- |
| `addJournalEntry` | Try a draft, a different account's confirmed scan, then two concurrent explicit saves of one confirmed revision. | Draft and foreign reference returned 404. The first save returned 201 and the same save ID returned 200 with identical fields and deadline. A changed retry returned 409. |
| `listJournalEntries` | Save entries at different instants and use the first page's cursor. | Pages returned the owned entries once each, latest first. |
| `getJournalEntry` | Read the entry after correcting the underlying scan and try the same read as another account. | The saved entry retained its original 140 kcal result. The second account received 404. |
| `getHome` | Open without opting in, then enable summaries and save entries on either side of Jakarta midnight. | The hidden view omitted summary and trend. The seven-day series assigned 140 kcal to the preceding day, preserved a measured zero on the current day, and used null on a day without records. Confirmation alone created no journal entry. |
| `updateJournalEntry` | Update the meal and select a confirmed revision of the same scan, then repeat an edit with the old entry version. | The edited entry changed the aggregate and kept the original photo deadline. The stale edit returned 409. |
| `removeJournalEntry` | Try as a second account, remove as the owner, then replay the original save. | The second account received 404. The removed entry left history and totals. The save retry returned the removed entry without restoring it. |
| `restoreJournalEntry` | Race two restorations within five minutes, then attempt a later restore after the window. | Concurrent calls returned 200 and 409 and counted the entry once. An expired undo returned 409. |

Migration 013 adds an entry version and a removal timestamp. Edits, removal and restoration require `expectedVersion`. A successful mutation advances the version by one. Removed entries remain addressable to the owner as tombstones and are excluded from lists and home totals. The local undo window is five minutes. Home includes a contributing-entry count per returned nutrient, which distinguishes missing or partial data from measured zero. Photo delivery, permanent deletion and cross-device sync remain separate checkpoints.

## Password recovery verification

On 2026-12-07, migration 012 applied to the native development and test databases. `pnpm api:test:mailpit` exercised synthetic password-reset requests, two concurrent native Mailpit workers, one-time consumption and subsequent password login. `pnpm api:test:postgres` verified cleanup of expired resets, sessions and consumed token digests.

| Operation | Local check | Observed result |
| --- | --- | --- |
| `requestPasswordReset` | Submit known and unknown addresses, then repeat using different casing. Run two delivery batches. | Every request returned the same 202 body. Mailpit captured one message for the known address and none for the other. |
| `confirmPasswordReset` | Try a compromised password, race confirmations with an allowed password, and reuse the previous access/refresh tokens and password. | The compromised password returned 400. Concurrent confirmations returned 204 and 400. Existing tokens and the old password returned 401; the new password logged in. |
| `deliverPasswordResetBatch` | Inject a synthetic SMTP failure, confirm with an unsent token, retry delivery, then expire the token. | The failed send was not recorded as delivered. The worker retried and both unsent and expired tokens returned 400. |

## Prototype manual coverage

The implementation slice expands each group into its actual operations and fills status codes and results after execution.

| Operation group | Success path | Failure or recovery |
| --- | --- | --- |
| Root, liveness, readiness, Swagger | Verify service and core dependencies, then open Swagger UI/JSON and invoke a fixture request. | Take one core dependency offline in test. Check readiness and unauthorized production-style documentation access. |
| Legal, registration, OTP, address change, resend | View current legal versions, register, read Mailpit or staging inbox, verify the code and the accepted versions. | Invalid, expired, already-used and replaced challenge, send failure and cooldown. |
| Google, password login, reset, refresh, logout | Use the release APK account picker, reset password, refresh and log out. | Cancel picker, wrong audience, account collision, neutral reset response, parallel refresh and revoked session. |
| Profile, onboarding, allergies, preferences | Change profile and preferences, resume onboarding and toggle summary visibility. | Invalid input, skipped optional fields, exclusive no-allergies choice, another account's resources. |
| Meal scan and confirmation | Capture or select an eligible photo, analyze, correct candidates or portion and inspect source-based values. | Food gate prevents upload, retake, provider timeout or unavailable source, stale response after edit. |
| Nutrition-label OCR | Read label, correct fields, confirm basis and calculate per serving and package when supported. | Unreadable photo, ambiguous units, missing servings count and invalid OCR numbers. |
| Journal create/read/edit/remove/undo/delete | Save explicitly, open and edit, remove, undo and confirm deletion when requested. | Retry same save, sync after disconnect, cross-account access and correct aggregate after a change. |
| Media and cleanup | View authorized photos before expiry. Advance a test clock to the 10-day boundary and verify original, derivatives, local fallback and placeholder. | Other-account media, unsupported or oversized file, delayed offline save, explicit deletion and orphan cleanup after failure. |
| Home | Check daily summary, seven-day trend, recent entries and visibility preference. | Missing versus zero values, Asia/Jakarta day rollover, retry/deduplication. |
| Assistant and sources | Consult, compare and follow up from a saved result. Verify citations and results that remain after server media expiry. | Sparse evidence, wrong-owner reference, provider error, unsupported claims and untrusted document instructions. |
| PDF import and account deletion | Import, review, publish and verify page references. Confirm account deletion and inspect cleanup status. | Non-operator import, corrupt PDF, deletion cancellation, retry pending deletion, and revoked sessions. |

## Candidate operation inventory

Use this as the initial implementation and coverage register. Paths and status codes marked by this section are proposed until they are defined in Fastify schemas. The same save ID or idempotency key must not create duplicate state. Where existence is sensitive, use the same public response for unavailable and non-owned resources. Swagger declares the response body, authentication and precise errors when each row is implemented.

| Planned operation ID | Method and path or job | Expected success and manual check |
| --- | --- | --- |
| `getRoot` | `GET /` | 200, preserve the bootstrap health payload. |
| `getHealth` | `GET /health` | 200 with `status`, `service`, `timeZone` and Indonesian `message`. |
| `getReadiness` | `GET /ready` | 200 with healthy core dependencies, 503 during a controlled PostgreSQL outage. |
| `showSwagger`, `getOpenApi` | `GET /docs`, `GET /docs/json` | 200 for authorized local/staging access. Verify production policy for both endpoints and all served assets. |
| `getLegalVersions` | `GET /v1/legal/current` | 200 before sign-in, with terms and privacy versions and effective dates. |
| `registerEmail` | `POST /v1/auth/register` | 202, create a pending challenge and receive one message at the submitted inbox. |
| `verifyEmail` | `POST /v1/auth/email/verify` | 200, activate and issue a session after consuming the OTP exactly once. |
| `resendEmailCode` | `POST /v1/auth/email/resend` | 202 after the cooldown, with retry timing and an invalidated predecessor. |
| `changePendingEmail` | `PATCH /v1/auth/email/address` | 202, send to the replacement address and disable verification with the old code. |
| `createGoogleChallenge` | `POST /v1/auth/google/challenges` | 201 with a short-lived sign-in challenge. Verify the nonce is consumed on successful exchange. |
| `signInGoogle` | `POST /v1/auth/google` | 200 from the verified native picker, with legal acceptance or a required account-linking confirmation before activation. |
| `linkGoogleIdentity` | `POST /v1/auth/google/links` | 200 from an existing verified account plus a validated Google challenge. Verify the link survives logout and cannot be claimed by a second account. |
| `signInPassword` | `POST /v1/auth/login` | 200 for verified credentials. Test a generic invalid-credentials response. |
| `requestPasswordReset` | `POST /v1/auth/password/reset-requests` | 202 with a neutral response. Delivery happens only for an eligible account. |
| `confirmPasswordReset` | `POST /v1/auth/password/resets` | 204 after consuming the reset challenge and revoking affected sessions. |
| `refreshSession` | `POST /v1/auth/refresh` | 200 with a rotated token set. Reusing the predecessor follows the session security policy. |
| `logout` | `POST /v1/auth/logout` | 204 and the old session no longer authorizes reads. |
| `getCurrentAccount` | `GET /v1/me` | 200 with owner preferences and onboarding state. |
| `updateProfile` | `PATCH /v1/me/profile` | 200 with updated identity. Verify allowed fields only. |
| `updatePreferences` | `PATCH /v1/me/preferences` | 200 with resulting progress, allergy and summary state. |
| `requestAccountDeletion` | `DELETE /v1/me` | 202 after re-verification and final confirmation. Check session revocation and eventual cleanup. |
| `getAccountDeletionStatus` | `GET /v1/account-deletions/{id}` | 200 using a short-lived, single-purpose deletion receipt sent in an authorization header. Verify receipt expiry and report only pending/completed state. |
| `createScan` | `POST /v1/scans` | 201 or 202 as defined by scan type. Observe bounded meal upload or structured label intake and the corresponding draft. |
| `analyzeLabelPhoto` | `POST /v1/scans/label-analysis` | Upload a synthetic package with `purpose=scan_draft`. Send its ID as its owner and as a separate account. Expect 200 with visible ingredients and nutrient values for the owner and 404 for the other account. Delete the draft and verify it returns 404 for the owner. |
| `getScan` | `GET /v1/scans/{id}` | 200 for the owner, with actual revision and state. |
| `confirmScan` | `POST /v1/scans/{id}/confirmations` | 201 with a new confirmed revision and source-backed calculation. Test a stale correction and a portion-only edit. |
| `addJournalEntry` | `POST /v1/journal-entries` | 201 on first save and the same entry on idempotent retry. Verify original deadline. |
| `putJournalPhoto` | `PUT /v1/journal-entries/{id}/photo` | 200 or 201 after bounded upload for the owner. The original deadline applies, including an upload racing cleanup. |
| `listJournalEntries` | `GET /v1/journal-entries` | 200 with an owner-scoped page, stable cursor and any deletion markers needed for sync. |
| `getJournalEntry` | `GET /v1/journal-entries/{id}` | 200 with result and media status after photo expiration. |
| `updateJournalEntry` | `PATCH /v1/journal-entries/{id}` | 200 for a valid revision update. Verify summary recomputation and unchanged photo deadline. |
| `removeJournalEntry` | `POST /v1/journal-entries/{id}/removals` | 200 with recoverable removal state and the deadline for undo. |
| `restoreJournalEntry` | `POST /v1/journal-entries/{id}/restorations` | 200 once restored. Retry and verify the summary counts once. |
| `deleteSavedResult` | `DELETE /v1/results/{id}` | 202 after confirmation, removing in-scope entries and media and applying sync markers. |
| `getMedia` | `GET /v1/media/{id}` | Active owner media streams or receives a deadline-bound signed redirect. Compare owner vs other-account, expired and explicitly deleted requests. |
| `deleteMedia` | `DELETE /v1/media/{id}` | 202 when deletion is scheduled, with immediate loss of new access and local sync deletion. |
| `getHome` | `GET /v1/home` | 200 with Jakarta business date, daily summary, seven-day trend and latest entries. |
| `createConversation` | `POST /v1/conversations` | 201 with an owner conversation and validated optional reference. |
| `sendConversationMessage` | `POST /v1/conversations/{id}/messages` | Document 200/202 according to response mode. View the validated answer, citations or recoverable outcome. |
| `importKnowledgeDocument` | Operator intake | Record an authorized synthetic PDF, checksum and review state. Reject excessive limits and inaccessible files. |
| `publishKnowledgeVersion` | Operator review/publish/revoke | Show valid page references only after publish, and prove rollback and historical provenance. |
| `cleanupMediaBatch` | Scheduled job | At an injected deadline, deny expired reads, delete objects and derivatives, and verify retry/resume after transient storage failure. |
| `cleanupAccountBatch` | Background job | Revoke access before deleting account data. Verify progress and resume with the same deletion record. |

## Full Android Prototype Backend Verification (2026-12-07)

All **51 registered HTTP operations** (3 system + 48 product/operator operations covering Screens `00`–`17` button-by-button, including real-time SSE streaming) were verified locally on `rafi` across migrations `001`–`019` with **76/76 automated tests passing** (45 unit/contract/security + 20 PostgreSQL + 9 Mailpit + 2 SeaweedFS S3), default port **`8888`** aligned with Cloudflare Tunnel (`api.rafitesting.cloud` → `http://localhost:8888`):

- **Permanent journal delete, sync tombstones & account deletion (`014`)**: Verified `DELETE /v1/journal-entries/{id}?expectedVersion`, `GET /v1/journal-entries/sync`, tombstone `409` blocking old-client re-save, `GET /v1/me/data-summary`, `POST /v1/me/deletions`, and header-only `GET /v1/me/deletions/status`.
- **Private media, profile media controls & 10-day retention (`015`)**: Verified JPEG/PNG EXIF stripping, `POST /v1/media/uploads`, owner-only `GET /v1/media/{id}/content` (`404` foreign, `410` expired/deleted), early single-entry deletion (`DELETE /v1/journal-entries/{id}/media`), profile-level listing and bulk purge (`GET /v1/me/media`, `DELETE /v1/me/media` preserving journal nutrition), injected-clock `cleanupMediaBatch`, and live SigV4 PUT/GET/DELETE against native SeaweedFS (`127.0.0.1:8333` / `28333`, dev filer moved to `18889`).
- **Google identity, origin throttling & Resend transport (`016`)**: Verified RS256 Google JWT checks, single-use nonce (`POST /v1/auth/google/challenges` with 30/15 min per-origin throttling returning `429`), signup without email OTP (`POST /v1/auth/google`), email collision (`409 ACCOUNT_LINK_REQUIRED`), authenticated linking (`POST /v1/auth/google/link`), and Resend HTTPS adapter (`Idempotency-Key`, redacted errors).
- **Reviewed food catalog, meal scans & historical revisions (`017`)**: Verified published-only `GET /v1/catalog/foods`, meal candidate creation (`POST /v1/scans` with `kind: 'meal'`), deterministic confirmation and portion-only recalculation without re-calling vision, immutable historical revision read (`GET /v1/scans/{id}?revision=N`), and unified label+meal projection in Journal and Home.
- **Knowledge PDF RAG & HTTP routes (`018`)**: Verified synthetic PDFs (including partial unreadable pages), the staged 8-page local Peraturan BGN Nomor 5 Tahun 2026 (`SHA-256 2f16492a...`), and HTTP endpoints (`GET /v1/knowledge/documents`, `GET /v1/knowledge/search`, operator-gated `POST /v1/internal/knowledge/versions/{id}/publish` & `/revoke`): excluded while `in_review`, page-cited retrieval on pages 3 & 5 once `published`, immediate exclusion on `revoke` / `rollback`, and safe handling of SQLi/`tsquery`/XSS/path-traversal payloads.
- **Nutrition assistant, real-time SSE & demo seed (`019`)**: Verified `POST/GET /v1/conversations`, `GET/DELETE /v1/conversations/{id}`, `POST /v1/conversations/{id}/messages`, `POST /v1/conversations/{id}/messages/stream` (SSE `status` / `delta` / `done` frames with `X-Accel-Buffering: no`), and `POST /v1/conversations/{id}/preference-proposals/{proposalId}/resolve`, plus idempotent non-production demo account seeding (`demo@seporsee.local`) verified via live password login and skipped in `production`.
- **HTTP, Docker & config security hardening**: Verified `x-frame-options: DENY`, `referrer-policy: no-referrer`, `permissions-policy`, non-`/docs` `content-security-policy: default-src 'none'; frame-ancestors 'none'`, `DOCS_TOKEN` production Swagger gate, `CORS_ALLOWED_ORIGINS`, `TRUST_PROXY`, outbound URL anti-SSRF validation (`RESEND_ENDPOINT`, `DEEPSEEK_BASE_URL`), `SMTP_HOST` hygiene, `staging`/`production` startup fail-fast, and production container packaging ([api/Dockerfile](../../../api/Dockerfile), [compose.yaml](../../../compose.yaml)).

## Shared capture and assistant verification (2026-12-11)

- Bootstrap verified 1,111 tracked tooling files and 81 pinned bundles. The implementation used the project backend skill, the Fastify and API interface guides, Flutter Media, and the approved OpenSpec update.
- `pnpm api:lint`, `pnpm api:typecheck`, `pnpm api:build`, and `pnpm api:test` passed. The 49 tests cover the public query allowlist, web source validation, vision request shape and the legacy model mapping.
- `pnpm api:db:setup`, `pnpm api:db:seed`, and `pnpm api:test:postgres` passed on an isolated loopback PostgreSQL 18 instance with synthetic fixtures. In the 22-test run, `uploadMedia` created private scan drafts. `streamAssistantMessage` rejected a mixed pair, a duplicate media ID and a second account's photo before calling inference. A valid pair produced a `done` frame with the comparison. This test uses an in-memory S3 adapter and simulated vision output.
- Flutter format, `flutter analyze --fatal-infos`, all 110 Flutter tests, the debug APK build, and strict OpenSpec validation passed. Android hardware capture, native gallery permission and live DeepSeek latency stay open in OpenSpec.

## Photo recognition and conversation continuity (2026-12-12)

- Bootstrap verified 1,111 tracked tooling files and 81 pinned bundles. The work used the diagnosing-bugs, Flutter Media, and seporsee backend guidance, plus the ML Kit and DeepSeek documentation.
- Two user-supplied photos were checked locally on a Samsung SM A366B with Android 16. The meal passed Object Detection before and after the changes. The package image originally yielded energy, sodium, and serving count while omitting protein and carbohydrates. After row alignment and a second read at larger scale, it yielded 25 kcal, 270 mg sodium, 0 g protein, 5 g carbohydrates and 28 servings. The probe used the files as image input. The original shutter event remained unobserved.
- The DeepSeek fixture tests reproduce an output length limit and malformed JSON. A retry preserves the opening and recent content, punctuation, paragraph breaks and formatting. A failed retry surfaces a recoverable error. The PostgreSQL 18 fixture verified chronological ordering for old user/assistant pairs with identical timestamps and bounded history selection.
- The widget test verifies recovery of the latest conversation, a follow-up sent in that room, and display of bold text, paragraph breaks and emoji. The input photo files are excluded from the test fixtures in Git.

### Scan file decoding follow-up

- Bootstrap verified 1,111 tracked tooling files and 81 pinned bundles. Review used diagnosing-bugs, Flutter Media (capture and verification), Flutter Platform Integration, the seporsee backend guidance, and the platform documentation for [Android ImageDecoder](https://developer.android.com/reference/android/graphics/ImageDecoder), [Flutter image codecs](https://api.flutter.dev/flutter/dart-ui/instantiateImageCodec.html), and [ML Kit Latin text recognition](https://developers.google.com/ml-kit/vision/text-recognition/v2/android).
- A probe on Samsung SM A366B (Android 16) compared the two implementations with files verified by SHA-256. A 50 MP JPEG of 44,111,800 bytes reproduced the legacy invalid-photo error before either model ran. The new path classified the same bytes as a meal and produced a 141,878-byte JPEG. The latest supplied 960 × 1280 JPEG passed in both builds. The original incident was not observed, so the large-file reproduction establishes one cause of the shared dialog.
- The corrected probe classified JPEG with restart markers and rotation metadata, PNG, WebP, and HEIC conversions of the meal as food and recognized the packaged label from JPEG and HEIC. A blank PNG produced no attachment. A corrupt file failed during decoding. The fixture tests also reproduce an exception in one local check and verify that valid OCR evidence still produces a product attachment and the temporary copy is removed.
- The probe used an isolated application ID and local files only. It stopped at upload preparation and used neither the production APK's account nor remote vision. The probe did not exercise the hardware shutter or the Android Photo Picker interaction.
- Flutter formatting and analysis, all 119 Flutter tests, and strict OpenSpec validation passed. The widget suite checks the distinct recovery dialogs for unreadable files, unavailable checks, and missing evidence. The Android release build passed and `apksigner` verified that its certificate matched the installed seporsee package.

### Release ML Kit initialization and automatic scan routing

- Verified the 1,111 tracked tooling files and 81 pinned bundles. Consulted diagnosing-bugs, Flutter Media and Flutter Build and Release, [Android keep-rule guidance](https://developer.android.com/topic/performance/app-optimization/keep-rule-examples), and [the Android issue on ML Kit registrar constructors](https://issuetracker.google.com/issues/574078150).
- On the affected Samsung release, `adb logcat` showed `NoSuchMethodException` for the public no-argument constructors of the object detection, image labeling, Latin text recognition and shared ML Kit component registrars. Earlier debug probes used a different optimization path. Reference repository `nutrisee-firetech-hackthon` at `168c403` uses the same three ML Kit plugins for local classification and explicitly disables release minification.
- seporsee preserves the ML Kit registrar names and constructors used by manifest-driven component discovery while keeping R8 enabled. `apkanalyzer dex code --class` found the public constructor in each of the common, default object, bundled label and Latin text registrars in the fixed signed APK. The installed APK matched the local build by SHA-256. A fresh app startup logged no missing ML Kit registrar constructors.
- Home exposes a single automatic scan with camera and gallery entry points. Sufficient OCR evidence takes priority over a food classification when both match. The selected review screen remains specific to the detected content.
- The user selected the reported meal photo through the Android gallery on the installed Samsung release. The local process ran the bundled object detector, showed the meal review with **Analisis dengan AI**, and logged zero ML Kit registrar or channel failures. Verification stopped before uploading the photo. Formatting, static analysis, 120 Flutter tests and strict OpenSpec validation passed. The packaged-label route and hardware shutter were not exercised on this release.

### Home trend, saved estimates, meal references and dictation

- The client plots only days with a known journal energy value. The API supplies ascending Asia/Jakarta dates and nutrient contributor counts. A gap in the chart represents a missing value. A measured zero remains a point.
- Recent entries and the History action open the estimation screen in read-only mode. Meal details request the saved revision with `GET /v1/scans/:id?revision=…`. The journal payload supplies known values when revision details are unavailable. Calculation version 2 marks all nutrients affected by unmatched components and omits the whole-meal energy range if energy data is incomplete. The UI labels partial totals and missing amounts separately.
- The nutrisee reference at `168c403` sends the image, description and retrieved context to vision. seporsee retrieves up to three published passages for a description, uses vision for component proposals and uses its versioned catalog for calculation. `020_stage_local_meal_reference.sql` stages three authored portion examples based on the seporsee catalog and [TKPI dataset provenance](https://repository.kemkes.go.id/book/668). The production RAG operator can publish version `31000000-0000-4000-8000-000000000020` after reviewing the component assumptions. Normal user data, model guesses and journal activity never publish source records automatically.
- Fastify emits `home.trend.loaded`, `scan.request.completed`, `scan.vision.completed`, `scan.vision.fallback` and `scan.vision.retrieval_failed` with request correlation. Vision failure reasons include timeout, transport, HTTP error and incomplete or invalid output. Android logcat can filter `[scan.meal]`, `[scan.history]`, and `[scan.dictation]` for request failure types, stage, revision, result availability and elapsed milliseconds. These events omit images, raw descriptions, transcripts, credentials and direct account identifiers.
- The speech plugin uses the Android recognition service and `id_ID` dictation. The widget test sends partial and final callbacks through the plugin channel, stops recognition and confirms replacement of the partial phrase while retaining the typed prefix. Native recognition availability, permission and recognition accuracy require a device check.
- Bootstrap verified 1,111 tracked tooling files and 81 pinned bundles. Consulted diagnosing-bugs, seporsee-backend, Flutter Media, observability-and-instrumentation, the TKPI source record and the resolved speech-to-text documentation. Flutter analysis and 122 tests passed. API lint, typecheck, build and 56 unit or injected tests passed. All 24 PostgreSQL tests passed with a separate restricted runtime role in a loopback PostgreSQL 18 cluster. This included staging, publishing, retrieving and revoking the recipe version in that cluster.
- The Android release APK built successfully. Its signature and merged `RECORD_AUDIO` and `android.speech.RecognitionService` manifest entries were verified. Flutter reported a forward-compatibility warning for the speech package's Kotlin Gradle Plugin. This release was not exercised on the phone.

#### Design 14 readout

- The estimation view uses the original radial gauge, macro dot matrices, fibre and sodium cards, and calculation note card. The gauge normalizes the estimate over its recorded energy interval. The dots use each macro's share of the total grams of the three macros. The fibre and sodium bars use display scales ending at 6 g and 600 mg. The indicators require the data needed for their scale. Saved amounts remain visible when an indicator cannot be calculated.
- Bootstrap verified 1,111 tooling files and 81 pinned bundles. The review followed diagnosing-bugs, the UI interaction guidelines and the meal-scan OpenSpec. The widget regression reproduced the missing dot matrices and now checks the restored matrices, calculated fill, saved numbers and missing values at 360 dp. `dart analyze --fatal-infos`, all 122 Flutter tests and the signed APK build passed.

### Label vision and journal revision cache

- Bootstrap verified 1,111 tracked tooling files and 81 pinned bundles. The work used the backend skill, the Flutter persistence guidance and its caching policy, the UI interaction guidelines, the label scan OpenSpec, and the DeepSeek vision and ML Kit text-recognition documentation.
- `pnpm api:lint`, `pnpm api:typecheck`, `pnpm api:build`, and 58 unit or injected API tests passed. `pnpm api:db:setup`, `pnpm api:db:seed`, and 25 PostgreSQL integration tests passed in a loopback PostgreSQL 18 cluster with a restricted runtime role. The new HTTP fixture exercised owner, unauthenticated, foreign and deleted-draft requests with an in-memory S3 adapter and injected vision response. The adapter test asserted real image request formatting with synthetic bytes and verified that an explicit zero survived the read.
- `dart analyze --fatal-infos`, 125 Flutter tests, and strict OpenSpec validation passed. The Flutter checks cover label consent, retry using the same upload, composition-only results, confirmation with millilitres and explicit zero, labeled estimation indicators, and journal reads for cache hits, revision changes and session clearing. The Android release APK built successfully and `apksigner` verified its v2 signature. No relevant Flutter debug app was connected to DTD. Android device interaction, TalkBack and configured DeepSeek inference remain live acceptance checks.
- For diagnosis, correlate Fastify request IDs with `scan.label_vision.*` and Flutter's `[scan.label]`. The logs record stage, outcome, duration and extracted field count. `[scan.history]` reports `source=local` or `source=api`. Photos, extracted text and credentials are excluded from these events.

### Result cards, daily advice and journal completion

- Bootstrap verified 1,111 tracked tooling files and 81 pinned bundles. The work used seporsee-backend, Flutter UI Patterns and the UI interaction guidelines. The reference review covered the nutrisee result at `168c403`, the DeepSeek Search endpoint, and Appendix III of BPOM Regulation 10/2026.
- API lint, typecheck, build, 59 unit or injected tests, and 25 PostgreSQL integration tests passed. The search stub verified the public query and the accepted and rejected food matches. The loopback PostgreSQL fixture verified same-day guidance totals, privacy opt-out, omission of a missing nutrient, preservation of a measured zero, and journal projection of package details. Fastify `scan.vision.completed` records the number of searches and corroborated matches.
- Flutter static analysis, 127 Flutter tests, and strict OpenSpec validation passed. The Flutter checks cover three cards in order, numeric nutrient tiles, journal advice at the Jakarta date boundary, exact retry of a journal save request, and the label flow from portion and category review to History. The Android release built and its v2 signature verified. DTD had no connected Flutter app.
- A live, public food-term probe through the configured DeepSeek Search adapter returned HTTP 200 and three parsed results in 690 ms. The parser accepts the documented `summary` property and the older gateway `snippet` form. End-to-end phone interaction with hosted analysis remains a separate acceptance check.

### Home data after a cold start

- Bootstrap verified 1,111 tracked tooling files and 81 pinned bundles. The work used diagnosing-bugs, the journal and Home OpenSpec, Flutter device testing, and the Riverpod guidance on refresh states.
- The restart regression used a valid, unexpired saved session with an injected HTTP client. Before the fix, startup requested `GET /v1/me` and Home skipped `GET /v1/home`. After the fix, both requests run and the fixture's journal entry and trend render. Home's missing-session and refresh error paths never substitute demo meals or totals.
- At 360 dp, widget tests verify the empty, populated, and refresh-failure states. They also cover positive energy from an older payload without a contributor count, a measured zero, and a day with unknown energy. The line and fill stop at each gap. Card, navigation, and chart layout are preserved.
- Dart static analysis, 132 Flutter tests and strict OpenSpec validation passed. DTD had no connected app. The `[home]` load logs include entry count, usable energy days, duration, and a request ID when available. They omit journal contents and credentials.
- The signed Android release built and passed APK v2 signature verification. ADB installed package `id.seporsee.app` in the primary profile of the connected Samsung SM A366B running Android 16. The installed APK matched the release SHA-256. The cold launch reached Getting Started without a fatal exception. The primary profile had no previous installation and the smoke check ended before sign-in. Hosted API readiness returned HTTP 200.

### Android ARM64 prerelease

- Bootstrap verified 1,111 tracked tooling files and 81 pinned bundles. The release work used Flutter Build and Release, Git Workflow and Versioning, the team Git guide, and the Flutter and GitHub release documentation.
- `flutter analyze --fatal-infos`, 132 Flutter tests, API lint, typecheck and build, 59 API tests, and strict OpenSpec validation passed. Three screenshots were rendered from the current Flutter widgets with synthetic inputs.
- The split release contains only `arm64-v8a`. It reports `id.seporsee.app`, version name `1.0.0`, version code `2002`, and minimum SDK 24. The APK passed v2 signature verification and uses the same signing certificate as the previously installed release. Its SHA-256 is `630ab963d9b482acd1837371ead96046a86eadba7a661426571cd6b35fb58cd9`.
- Hosted API readiness returned HTTP 200. An unauthenticated label-analysis request returned HTTP 401. The Samsung disconnected before the split APK could be installed during this release run.

### Password reset delivery in CI

- Bootstrap verified 1,111 tracked files and 81 pinned bundles. This fix used `gh-fix-ci`, `seporsee-backend`, the CI/CD automation guidance, and the backend auth and testing guides.
- An isolated PostgreSQL 18 and Mailpit 1.34.1 instance reproduced the missing reset token in four consecutive runs before the fix. The HTTP route could claim the queued email before the test worker injected its SMTP failure. The two reset tests now control delivery explicitly and check that parallel workers send once, a failed delivery leaves the reset unusable, and a retry sends the original token to the same recipient.
- `pnpm api:lint`, `pnpm api:typecheck`, `pnpm api:build`, all 59 API tests, and all 25 local PostgreSQL integration tests passed. The Mailpit suite passed all nine tests in three consecutive runs with a restricted PostgreSQL runtime role.

### Google registration routing and Android 1.0.1

- Bootstrap verified 1,111 tracked tooling files and 81 pinned bundles. The review used the backend, Flutter Authentication, Flutter Build and Release, and Flutter Device Testing guidance alongside the account OpenSpec and app–API integration plan.
- Dart formatting, `dart analyze --fatal-infos`, all 137 Flutter tests, and strict OpenSpec validation passed. The registration tests exercise the saved onboarding step, a temporary profile failure, consent, cancellation, and opening Home for an account that completed onboarding. Both Google registration entry points use the same route selection.
- The signed ARM64 and combined APK builds both report version name `1.0.1` and Android version code `2003`. `apksigner` verified both with the existing release certificate. The APKs contain the production API URL and the configured Google client ID. The combined APK contains `armeabi-v7a`, `arm64-v8a`, and `x86_64` binaries.
- ADB installed the ARM64 APK on a Samsung Galaxy A36 running Android 16. The installed SHA-256 matched the local artifact. The app opened without a fatal exception and hosted `/ready` returned HTTP 200. Google account selection and the post-sign-in destination with a real account were outside this device smoke test.

#### Additional standalone APKs

- Built the `armeabi-v7a` and `x86_64` splits with Flutter's `force-version-code-ignoring-abi` Gradle option. `aapt` and `apksigner` verified all four distribution files use version name `1.0.1`, Android version code `2003`, minimum SDK 24, and the same release certificate. Each split contains the native libraries for its architecture from the combined APK. The production API URL and Google client ID were confirmed in each architecture's application binary.
- The Galaxy A36 still reports version `1.0.1` and hosted `/ready` returned HTTP 200. All 39 authentication tests and strict OpenSpec validation passed. The new ARM 32-bit and x86-64 APKs were verified as artifacts. They were not installed on separate devices.
