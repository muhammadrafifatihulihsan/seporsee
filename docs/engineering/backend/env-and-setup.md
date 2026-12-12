# Environment Variables, Credentials, SSE Streaming, and Docker Setup

This guide is the single step-by-step reference for configuring `.env`, obtaining provider credentials, logging in with the demo seed account, consuming real-time assistant chat (SSE), and deploying `seporsee` API in production with Docker behind Cloudflare Tunnel (`api.rafitesting.cloud` → `http://localhost:8888`).

---

## 1. Complete `.env` Reference (100% Parity with `.env.example`)

Copy `.env.example` to `.env` at the repository root and run `pnpm api:doctor` at any time to verify parity and connectivity without printing secrets.

### Server & Network

| Variable | Local Default | Production Value | Notes |
| --- | --- | --- | --- |
| `NODE_ENV` | `development` | `production` | Controls fail-fast checks, Swagger visibility, TLS enforcement, and demo seed guard. |
| `PORT` | `8888` | `8888` | Aligned with Cloudflare Tunnel `api.rafitesting.cloud` → `http://localhost:8888`. |
| `HOST` | `127.0.0.1` | `0.0.0.0` (in Docker) | Loopback on native host; `0.0.0.0` inside Docker container mapped to `127.0.0.1:8888`. |
| `APP_TIMEZONE` | `Asia/Jakarta` | `Asia/Jakarta` | Default business day boundary for Home summaries and 7-day trends. |
| `TRUST_PROXY` | `false` | `1` (or `loopback`) | Set `1` behind Cloudflare Tunnel (`cloudflared`) so `request.ip` reflects the real client IP for rate limiting. |
| `CORS_ALLOWED_ORIGINS` | *(empty)* | *(empty or comma list)* | Leave empty for Android-only native clients; set exact `https://...` origins if browser clients call the API. |
| `ENABLE_IN_PROCESS_JOBS` | `false` | `false` | Set `true` only for single-process deploys. Docker `compose.yaml` runs a dedicated `worker` service instead. |

### PostgreSQL Database

| Variable | Local / Dev | Production | Notes |
| --- | --- | --- | --- |
| `DATABASE_URL` | Runtime role URL (`seporsee_runtime`) | Runtime role URL + `?sslmode=verify-full` | Least-privileged role granted by `pnpm api:db:setup` (`api/src/postgres/grants.sql`). Required in staging/prod. |
| `MIGRATION_DATABASE_URL` | Migrator role URL (`seporsee_migrator`) | Migrator role URL + `?sslmode=verify-full` | Used only by `pnpm api:db:setup`, `pnpm api:migrate`, and `pnpm api:db:seed`. |
| `TEST_DATABASE_URL` | Isolated test DB (`seporsee_test`) | *(leave empty)* | Used exclusively by `pnpm api:test:postgres` and `pnpm api:test:mailpit`. |

> **Supabase TLS & Session Pooler notes:** Download Supabase's root CA (`prod-ca-2021.crt`) from *Project Settings → Database → SSL Configuration*, store it outside Git (e.g. `api/.local/prod-ca-2021.crt`), and export `NODE_EXTRA_CA_CERTS=<path-to-prod-ca-2021.crt>` before running Node commands with `sslmode=verify-full`. When connecting via Supabase Session Pooler (username `<role>.<project-ref>`), also set `RUNTIME_DB_ROLE=<role>` (e.g. `seporsee_runtime` or `postgres`) during `pnpm api:db:setup`.

### Security & Operator Secrets

Generate cryptographically random secrets locally using Node.js:

```powershell
# 64-character hex key (32 bytes) for REGISTRATION_OTP_KEY and AUTH_RATE_LIMIT_KEY
node -e "console.log(require('node:crypto').randomBytes(32).toString('hex'))"

# 48-character hex token (>=32 chars) for OPERATOR_API_KEY and DOCS_TOKEN
node -e "console.log(require('node:crypto').randomBytes(24).toString('hex'))"
```

| Variable | Required In | Format | Purpose |
| --- | --- | --- | --- |
| `REGISTRATION_OTP_KEY` | Local OTP & Prod | 64 hex chars (32 bytes) | HMAC key for email OTP digests. |
| `AUTH_RATE_LIMIT_KEY` | **Required** in staging/prod | 64 hex chars (32 bytes) | HMAC key for password login & Google challenge origin throttling. |
| `OPERATOR_API_KEY` | Staging/prod RAG ops | ≥ 32 chars | Sent via `x-operator-token` header to `POST /v1/internal/knowledge/versions/{id}/publish` and `/revoke`. |
| `DOCS_TOKEN` | Optional in staging/prod | ≥ 32 chars | Sent via `x-docs-token` header to inspect `/docs` or `/docs/json` when `NODE_ENV=production`. |

### Private Object Storage (SeaweedFS Local / Cloudflare R2 Production)

| Variable | Local SeaweedFS | Production Cloudflare R2 |
| --- | --- | --- |
| `S3_ENDPOINT` | `http://127.0.0.1:8333` | `https://<account-id>.r2.cloudflarestorage.com` |
| `S3_REGION` | `us-east-1` | `auto` |
| `S3_BUCKET_MEDIA` | `seporsee-media-dev` | Private media bucket name (10-day retention) |
| `S3_BUCKET_KNOWLEDGE` | `seporsee-knowledge-dev` | Private reviewed PDF bucket name |
| `S3_ACCESS_KEY_ID` | From `api/.local/seaweedfs/s3-dev.json` | R2 bucket-scoped Access Key ID |
| `S3_SECRET_ACCESS_KEY` | From `api/.local/seaweedfs/s3-dev.json` | R2 bucket-scoped Secret Access Key |

### Email Transport (Mailpit Local / Resend Production)

| Variable | Local Mailpit | Production Resend |
| --- | --- | --- |
| `EMAIL_TRANSPORT` | `smtp` | `resend` |
| `SMTP_HOST` / `SMTP_PORT` | `127.0.0.1` / `1025` | *(unused when `resend`)* |
| `EMAIL_FROM` | *(unused when `smtp`)* | Verified sender, e.g. `seporsee <noreply@mail.rafitesting.cloud>` |
| `RESEND_API_KEY` | *(unused when `smtp`)* | `re_...` API key from Resend dashboard |

### Google Sign-In & DeepSeek AI

| Variable | Value & How to Obtain |
| --- | --- |
| `GOOGLE_SERVER_CLIENT_ID` | Web Application OAuth 2.0 Client ID from Google Cloud Console (used as JWT `aud` when verifying Android Credential Manager ID tokens). |
| `DEEPSEEK_API_KEY` | Server-side API key from DeepSeek Platform. When empty, the API automatically falls back to deterministic local catalog matching and grounded local RAG responses. |
| `DEEPSEEK_BASE_URL` | Default `https://api.deepseek.com` (must be `https:` outside loopback). |
| `DEEPSEEK_VISION_MODEL` / `DEEPSEEK_CHAT_MODEL` | Default `deepseek-flash`. The official DeepSeek endpoint also maps the retired `deepseek-chat` override to Flash. Set the vision model to an image-capable model when using a custom gateway. |

---

## 2. Step-by-Step Setup (Local & Teammates)

### One-Command Runner (`scripts/`)

All cross-platform helper scripts live in [scripts/](../../../scripts/README.md):

```bash
# Linux / macOS / WSL / Git Bash
./scripts/seporsee.sh setup      # pnpm install + .env + db:setup + db:seed + doctor
./scripts/seporsee.sh dev        # doctor + start dev API on port 8888
./scripts/seporsee.sh test-all   # skills + lint + typecheck + build + audit + all 74 backend tests
./scripts/seporsee.sh docker-up  # Docker build + migrations + API & worker (add --with-db for Postgres)
```

```powershell
# Windows PowerShell 5.1 / 7+
.\scripts\seporsee.ps1 setup
.\scripts\seporsee.ps1 dev
.\scripts\seporsee.ps1 test-all
.\scripts\seporsee.ps1 docker-up # add -WithDb for Docker Postgres
```

### Equivalent Manual Steps

1. **Install dependencies**: `pnpm install --frozen-lockfile`
2. **Create `.env`**: `Copy-Item .env.example .env` and fill at minimum `DATABASE_URL`, `MIGRATION_DATABASE_URL`, `REGISTRATION_OTP_KEY`, and `AUTH_RATE_LIMIT_KEY`.
3. **Run migrations, least-privilege grants, and seed data**:
   ```powershell
   pnpm api:db:setup
   pnpm api:db:seed
   ```
4. **Verify health of every dependency**:
   ```powershell
   pnpm api:doctor
   ```
5. **Start the API on port `8888`**:
   ```powershell
   pnpm api:dev
   # Open Swagger UI at http://127.0.0.1:8888/docs
   ```

### Demo Seed Accounts (Non-Production Only)

Running `pnpm api:db:seed` in `development` or `test` idempotently creates baseline synthetic legal/catalog/RAG rows and **5 verified demo accounts** sharing one memorable password (**`seporsee-demo-2026`**). When `NODE_ENV=production`, `pnpm api:db:seed` is a **complete no-op** (skips all synthetic fixtures and demo accounts so synthetic data never leaks into production). Publish real reviewed legal documents, food catalog rows, and RAG PDFs explicitly in production.

| Email | Nickname | Onboarding | Allergies | Home Summary | Sample Data / Purpose |
| --- | --- | --- | --- | --- | --- |
| `demo@seporsee.local` | Rafi Demo | Completed (`4`) | None | Shown | 1 confirmed scan, 1 journal entry, 1 assistant chat |
| `melia@seporsee.local` | Melia | Completed (`4`) | Peanut, soy, sesame | Shown | Allergy warning tests in assistant & comparison |
| `hasan@seporsee.local` | Hasan | Completed (`4`) | Shellfish, milk | Hidden | Hidden Home summary state (`summary: null`) |
| `budi@seporsee.local` | Budi Baru | Fresh (`1`) | Unanswered | Hidden | Full onboarding flow (`05`–`08`) |
| `siti@seporsee.local` | Siti | Completed (`4`) | None | Shown | Cross-account isolation tests (`404`) |

---

## 3. Real-Time Assistant Chat Streaming (SSE)

The Nutrition Assistant supports both standard JSON (`POST /v1/conversations/{id}/messages`) and **real-time Server-Sent Events (SSE)** streaming (`POST /v1/conversations/{id}/messages/stream`).

**Why SSE instead of WebSockets for AI chat:**
- AI consultations follow a unidirectional request → token-stream response pattern.
- SSE uses standard `Authorization: Bearer <token>` HTTP headers (avoiding token leaks in WebSocket URL query strings).
- Works natively behind Cloudflare Tunnel (`api.rafitesting.cloud`) with `X-Accel-Buffering: no` and `Cache-Control: no-cache, no-transform`, and consumes cleanly in Flutter (`http.Client().send()` or `dio` `ResponseType.stream`).
- Ownership and input validation execute before opening the stream (`400`/`401`/`404` return normal JSON `ApiError`).

**Stream event contract:**
- `event: status` → `{"stage":"retrieving"|"streaming","message":"..."}`
- `event: delta` → `{"index":0,"text":"..."}` (one validated text payload for existing consumers)
- `event: done` → `{"userMessage":{...},"assistantMessage":{...}}` (final persisted message with `comparisonTable`, `allergyNotice`, `citations`, `preferenceProposal`, `educationNotice`)
- `event: error` → `{"error":"...","message":"..."}`

---

The SSE request also accepts an optional `photos` array in comparison mode. Supply exactly two distinct `{ mediaId, kind }` items of the same kind (`meal` or `product`), using active private `scan_draft` uploads. The server verifies ownership and expiry before a vision call. For eligible recipe or menu consultations the backend can call DeepSeek `/v1/tools/search` with a generic food query and a three-second deadline. Source cards identify the public results separately from curated documents.

## 4. Production Deployment with Docker & Cloudflare Tunnel

`api/Dockerfile` (multi-stage `node:22-slim`, non-root `node` user, built-in `/health` check) and `compose.yaml` are pre-configured for `api.rafitesting.cloud` → `http://localhost:8888`:

```bash
# 1. Prepare production .env (NODE_ENV=production, PORT=8888, TRUST_PROXY=1, verified TLS DB URLs, Resend, R2, DeepSeek, Google)
cp .env.example .env

# 2. Build the production image
docker compose build

# 3. Apply SQL migrations and least-privilege grants
docker compose run --rm api node api/dist/postgres/setup.js

# 4. Publish official UU PDP legal documents and curated TKPI food catalog (idempotent)
pnpm api:db:publish-baseline
#    Note: seed.js is a complete no-op when NODE_ENV=production.
#    For non-production staging with synthetic fixtures only:
docker compose run --rm -e NODE_ENV=development api node api/dist/postgres/seed.js

# 5. Start API (bound to 127.0.0.1:8888) and background worker
docker compose up -d

# Optional: local/dev self-hosted PostgreSQL 18 in Docker (uses POSTGRES_PASSWORD, default seporsee_local_pg;
# note: this bundled container does not provision TLS certificates required by sslmode=verify-full in NODE_ENV=production)
docker compose --profile with-db up -d

# 6. Verify readiness through localhost and Cloudflare Tunnel
curl -sS http://127.0.0.1:8888/ready
curl -sS https://api.rafitesting.cloud/ready
```

### Ingesting & Publishing Real Nutrition PDFs (RAG)

```bash
# Native host:
pnpm api:intake:pdf -- --file path/to/regulasi.pdf --slug bgn-mbg-2026 --title "Peraturan BGN No. 5/2026" --publisher "Badan Gizi Nasional RI" --version 2026.1
pnpm api:intake:pdf -- --publish <versionId> --notes "Reviewed and verified"
# For official PDFs containing illustration-only pages (e.g. Permenkes 41/2014, 93/96 text pages):
pnpm api:intake:pdf -- --publish <versionId> --allow-partial-pages --notes "Verified text pages; remaining pages are illustrations"

# Or publish via operator HTTP endpoint:
curl -X POST https://api.rafitesting.cloud/v1/internal/knowledge/versions/<versionId>/publish \
  -H "x-operator-token: $OPERATOR_API_KEY" \
  -H "content-type: application/json" \
  -d '{"reviewNotes":"Verified by nutrition team"}'
```
