# Environments, hosting, and deployment

| Environment | PostgreSQL | Media/PDF | OTP email | Ingress |
| --- | --- | --- | --- | --- |
| Local development and CI | Local PostgreSQL with isolated test DB | SeaweedFS S3, development volume `api/.local/uploads/` | Mailpit or controlled test fake | Local HTTP. Bind to loopback when other devices are unnecessary. |
| Staging | Separate project. Supabase Free is a candidate. | Dedicated private R2 buckets | Resend HTTPS, verified test sender | Team-only ingress with synthetic data |
| Production | Managed PostgreSQL. Supabase is the initial candidate after restore and capacity tests. | Private Cloudflare R2, scoped production credentials | Resend HTTPS, verified sender | `api.rafitesting.cloud` via Cloudflare and a verified Fastify origin |

Use per-environment Android OAuth settings and the correct signing certificate. The example sender subdomain is `mail.rafitesting.cloud`. Verify it with Resend before sending to users. API routing and email DNS are separate configurations. [Resend sender verification](https://resend.com/docs/dashboard/domains/introduction)

## Hostname and tunnel

The owner reports that `rafitesting.cloud` uses Cloudflare and identifies `rafi-local-server` for tunnel routing. DNS returned an A record for `api.rafitesting.cloud` on 2026-12-06. Published Application routing, origin connectivity, end-to-end TLS and API readiness remain staging or cutover checks.

When provisioning is authorized, map the Published Application to the intended origin. Use loopback if Fastify and `cloudflared` share a host, or a private service network if they run in separate containers. Trust only known ingress hops and authenticate business routes at Fastify. Limit Swagger assets and export to authorized production operators if enabled. Keep PostgreSQL, Mailpit, SeaweedFS management and internal jobs on private networks. [Cloudflare tunnel routing](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/routing-to-tunnel/) · [Swagger verification](api-testing.md)

## Provider plans

The public limits were checked on **2026-12-06**. Verify account activation, billing conditions, DNS and actual email delivery on staging.

| Provider | Published free allowance | Decision |
| --- | --- | --- |
| Supabase PostgreSQL | Free lists a 500 MB database, possible pause after a week of low activity, and no automatic backups or PITR. | Suitable for staging or demo subject to limits. Choose production by availability, backup/restore and capacity evidence. A different compliant PostgreSQL host uses the same migrations. [Pricing](https://supabase.com/pricing) · [Free project pausing](https://supabase.com/docs/guides/platform/free-project-pausing) |
| Cloudflare R2 Standard | 10 GB-month storage, one million Class A and ten million Class B operations monthly. Usage beyond allowances follows billing. | Owner-selected production storage. Use S3 compatibility, region `auto` and bucket-scoped credentials. [R2 pricing](https://developers.cloudflare.com/r2/pricing/) · [S3 compatibility](https://developers.cloudflare.com/r2/api/s3/api/) |
| Resend Free | $0/month, 3,000 emails/month, 100/day, three domains, three inboxes, ticket support, 10,000 automation runs and 30-day plan data retention. The published Free Tier terms do not require billing information. | Use Resend HTTPS for OTP and account recovery. Verify a sender domain for recipients beyond the account's test address. Verify actual enablement in the team's account. [Resend pricing](https://resend.com/pricing) · [Free Tier terms](https://resend.com/legal/terms-of-service#6-free-tier-and-free-trial) · [Test sender limits](https://resend.com/docs/knowledge-base/403-error-resend-dev-domain) |

Fastify owns credentials and sends via its own adapter. Supabase Auth's default email-rate limit applies to Supabase Auth sends. Android Google sign-in uses [Credential Manager](auth.md#native-google-sign-in-on-android). [Supabase Auth rate limits](https://supabase.com/docs/guides/auth/rate-limits)

At 100 saved entries/day, 10 active days and 300 KB for the photo plus thumbnail, steady-state storage is approximately 300 MB before draft/PDF storage and cleanup lag. Monitor storage, DB size, startup latency, cleanup age, and email quota. Prefer the local photo to reduce repeat downloads.

## Local to staging

1. Connect to a [native PostgreSQL service](../../../api/README.md#connect-local-postgresql) or isolate PostgreSQL in the integration environment. Start SeaweedFS S3 and Mailpit when testing uploads and email. Pin any images used and mount SeaweedFS data at `api/.local/uploads/`. Mailpit commonly receives SMTP on 1025 and serves the UI on 8025. Verify local S3 put/get/head/delete. [SeaweedFS](https://github.com/seaweedfs/seaweedfs) · [Mailpit installation](https://mailpit.axllent.org/docs/install/)
2. Run migrations at the workspace root against the local DB. Use synthetic fixtures and provider fakes for fast tests, plus real PostgreSQL, local S3 and Mailpit integration tests. Run the same S3 contract against R2 staging, then real Resend and Android Google smoke tests.
3. On Supabase, use direct PostgreSQL where supported and the session pooler when required for IPv4. Use tested direct or session connectivity for migrations with TLS and server identity verification. Separate runtime, migration and backup roles. [Supabase pooling](https://supabase.com/docs/guides/database/connecting-to-postgres/pooling-and-limits) · [SSL](https://supabase.com/docs/guides/platform/ssl-enforcement)
4. Use separate private R2 buckets and credentials for staging and production. Keep the S3 endpoint distinct from the public API hostname. Verify cleanup and access expiry. [R2 presigned URLs](https://developers.cloudflare.com/r2/api/s3/presigned-urls/)

## Planned configuration

| Boundary | Server settings |
| --- | --- |
| HTTP | `HOST`, `PORT`, `APP_TIMEZONE`, public URL, trusted proxies, timeouts, body/stream limits, Swagger access |
| PostgreSQL | `DATABASE_URL` and `MIGRATION_DATABASE_URL`, verified TLS in hosted environments, `NODE_EXTRA_CA_CERTS` for a private CA. |
| S3 | Endpoint, region, path-style mode if required, scoped credentials, media and knowledge buckets |
| Email | `EMAIL_TRANSPORT=smtp` or `EMAIL_TRANSPORT=resend`, `EMAIL_FROM`, local `SMTP_HOST`/`SMTP_PORT` or server `RESEND_API_KEY` |
| Google and sessions | `GOOGLE_SERVER_CLIENT_ID`, independent session and OTP digest secrets, token validity, attempt limits. The Android app only needs the public OAuth client configuration. |
| DeepSeek and jobs | `DEEPSEEK_API_KEY`, model selection, timeout, cleanup interval and internal scheduler credential if needed |

Validate configuration at startup and fail clearly when production-required controls are absent. Keep local configuration ignored by Git and secrets in managed storage for staging/production. Document environment fields as code accepts them.

## Native Mailpit on Windows

The verified workspace binary is `api/.local/mailpit/mailpit.exe` from the official Mailpit v1.34.1 Windows amd64 release. Bind SMTP and the UI to loopback when testing. The capture inbox uses temporary storage and accepts synthetic recipients for local delivery tests.

```powershell
& api/.local/mailpit/mailpit.exe --listen 127.0.0.1:8025 --smtp 127.0.0.1:1025 --allowed-hosts localhost:8025,127.0.0.1:8025 --disable-version-check --max-age 1d
```

The bootstrap verified the release archive SHA-256 `6a562cb4d37d5806fa024e0614de7513e0b132934d47bd9b249bed1ff31eced3`. A synthetic SMTP message was captured at the expected address, the UI API returned it, and a nonlocal HTTP Host header was rejected with 403. SMTP and HTTP both listened only on `127.0.0.1`. [Mailpit runtime options](https://mailpit.axllent.org/docs/configuration/runtime-options/)

## Deploy, migrate, and roll back

1. Build a traceable Node/container artifact from the commit and lockfile. Run as a non-root process. Bind to the platform's host/port convention, typically `0.0.0.0` and `PORT` in a container. Keep server, migration and single cleanup-batch commands available from the same artifact.
2. Prepare PostgreSQL, R2, Google, Resend and secrets. Apply migrations as a dedicated job, then verify readiness, ingress, Swagger protection and provider operations. Schedule cleanup independently of incoming traffic, for example as a host cron or provider job. Verify it can operate during quiet periods and recover after API or storage outages.
3. For provider migration, first run the same image against target configuration and validate backup/restore. Copy active objects with a manifest of keys, size, checksum when available and original expiry. Freeze writes during cutover if necessary. Verify counts, account access, OTP, Google and cleanup after routing traffic. Exclude expired photos from restore.
4. Use migrations compatible across the deploy and rollback window. Keep a signed-off previous artifact and test routing back after verifying data consistency. Record recovery time and data loss targets from a real isolated restore exercise. [Release evidence](quality.md#release-evidence)
