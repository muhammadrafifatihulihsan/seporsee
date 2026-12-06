# Backend verification and release evidence

Use the [project quality gates](../quality-gates.md), [implementation standards](../implementation-standards.md), and [security baseline](../security-baseline.md). Record the environment and what each test actually exercised. Release approval requires evidence from a real build, integration and the selected operational environment.

## Test layers

| Layer | Evidence |
| --- | --- |
| Unit | Use the existing `node:test` baseline. Control clocks for OTP and retention. Verify nutrition calculations, OCR normalization, malformed inputs, incomplete values, units and zero versus missing data. |
| HTTP and contract | Use `fastify.inject()` for request/response schemas, authentication, ownership, errors and idempotency. Compare with OpenAPI, Swagger and Flutter callers. Confirm public messages are Indonesian and serialization excludes sensitive fields. |
| Local integration | Use PostgreSQL, S3 on SeaweedFS, and Mailpit. Verify migrations, constraints, concurrent transactions, media cleanup, refresh sessions, retry conflicts and recovery after partial failure. |
| Android end-to-end | New account → OTP or Google → scan → correction → Tambahkan ke Jurnal → Riwayat/Beranda → Tanya AI. Include cancellation, no Google account, lost network, expired image, switching devices, and isolation after logout. |
| Manual and UAT | Record each method/path and internal operation with fixtures, expected effects, actual status, build and evidence. Follow the Android view for user-facing behavior. [API testing contract](api-testing.md) |
| Real provider smoke | Use a separate staging environment. Verify inbox delivery, the release-signed Google path, R2 put/get/head/delete, and DeepSeek capabilities. Record success, retries, p50/p95 latency, tokens, cache behavior and cost per successful outcome. |

From the root, run `pnpm install --frozen-lockfile`, `pnpm api:typecheck`, `pnpm api:build`, and `pnpm api:test`. For live PostgreSQL coverage, apply `pnpm api:migrate` to an isolated database, grant the runtime role access, and run `pnpm api:test:postgres` with `TEST_DATABASE_URL`. For Flutter, run `flutter analyze --fatal-infos`, `flutter test`, and the applicable real Android tests. [Local setup](../../../api/README.md#connect-local-postgresql) · [Fastify testing](https://fastify.dev/docs/latest/Guides/Testing/)

## Security and code review

- Authorize guest, owner, other-account and operator requests according to ownership and privileges. Include old journal entries, media, assistant tools and internal actions. Test with two synthetic accounts that each own real fixture IDs. Review least-privileged database and bucket credentials.
- Test expired, used and unrelated OTPs, wrong Google audience, account linking evidence, refresh rotation, revocation, send failures and races. Test rate limits backed by shared state.
- Verify malformed files, size and format limits, rejected unsafe names, metadata stripping, access expiry, retries, and orphan cleanup. Use approved fixture data and bounded defensive verification.
- Test that untrusted OCR, PDF and model output cannot expand tool permissions or cause mutations. Validate returned references against authorized source IDs. Verify redaction of credentials, OTPs, images, transcripts, allergies and chats.
- Review module responsibility, reuse of nutrition and authorization logic, short transactions, parameterized queries, consistent names, and clean HTTP/service/adapter boundaries. Remove unused behavior and generic forwarding layers.
- CI must enforce formatting/lint, types, unit, HTTP/contract, local integration, OpenAPI validation, dependency checks and secret scanning. Review security-sensitive modules defensively and run applicable static analysis. Record reviewed exceptions with ownership and follow-up.

[OWASP ASVS](https://cheatsheetseries.owasp.org/IndexASVS) · [OWASP REST Security](https://cheatsheetseries.owasp.org/cheatsheets/REST_Security_Cheat_Sheet.html)

## Pull request quality gate

The [Backend quality workflow](../../../.github/workflows/backend-quality.yml) runs on pull requests into `development` and `main`. It uses read-only repository access and scans incoming commits with redacted Gitleaks output. It verifies the frozen workspace install, Biome formatting and lint, types, build, the HTTP/OpenAPI suite, and the dependency audit. It applies both migration entry points and runs integration tests on a fresh native PostgreSQL database with generated migration and runtime credentials.

The same check runs `pnpm api:test:mailpit` against a digest-pinned Mailpit service bound to runner loopback and the synthetic PostgreSQL fixture database. It exercises compromised-password rejection, real SMTP capture, resend, address changes, replay, throttling, and failed sends. Local development continues to use the native services. [Mailpit service documentation](https://mailpit.axllent.org/docs/install/docker/) · [GitHub service containers](https://docs.github.com/en/actions/tutorials/use-containerized-services/use-docker-service-containers)

[The operation check](../../../api/tests/contract.test.ts) validates the generated OpenAPI document, compares it with Fastify's registered methods and paths, and issues a request for each registered operation. Add an HTTP case to this check and the applicable positive, negative, security, and manual acceptance cases when adding an operation. Two regression cases prove that the check rejects an undocumented route and a documented route without an HTTP case.

On 2026-12-06, bootstrap verified 1,111 tracked files and 81 pinned bundles. The CI/CD, backend, OpenSpec, and official runner guidance informed this slice. Locally, `actionlint`, the frozen install, formatting/lint, typecheck, build, 19 HTTP/configuration tests, two PostgreSQL integration tests, dependency audit, strict OpenSpec validation, and redacted Gitleaks checks passed. Hosted execution remains a release checkpoint.

On 2026-12-07, the registry confirmed the pinned Mailpit image included Linux amd64. Actionlint and the same integration commands passed locally against native PostgreSQL and Mailpit. The first GitHub-hosted execution of the updated workflow remains open.

## Release evidence

- [ ] CI passed for the exact artifacts and migrations built from the pinned lockfile.
- [ ] Swagger UI, OpenAPI and assets are protected in production if enabled. Each operation has passing automatic checks and a completed manual test record.
- [ ] A release-signed APK completed Google authentication. Real inboxes received Resend OTP and recovery mail. Sender DNS, bounce handling, throttling and quotas were verified.
- [ ] API routing, origin and TLS passed for the intended Cloudflare hostname. Private R2, PostgreSQL and independent cleanup operated on the selected host. Media access closed at ten days, physical objects were cleaned, and another device retained entry access.
- [ ] An isolated PostgreSQL/object restore and application rollback passed. Migrations support the rollback window and restore excludes expired photos. Team recorded measured recovery time and data-loss targets.
- [ ] Team verified processing locations, purpose and basis for any user-data evaluation, provider retention settings, and user deletion behavior. Published legal documents match actual behavior.
- [ ] Load tests measured core flow latency, upload size, pool behavior, cold start, model usage and cleanup backlog. Document alert thresholds, alert ownership and the capacity trigger for replacing a free plan.

Free plans with pausing or weak backup coverage can serve demos. Production requires evidence for these gates, including cleanup independent of traffic.
