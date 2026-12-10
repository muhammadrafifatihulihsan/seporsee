# Android backend implementation handoff

The Fastify and PostgreSQL foundation is implemented in [OpenSpec task 1.1](../../../openspec/changes/plan-android-backend-prototype/tasks.md#1-foundation-and-accounts). See the [foundation verification](api-testing.md#foundation-verification) and [local setup](../../../api/README.md). The legal read operation, registration via Mailpit, and consent recording during email activation are verified with synthetic documents. The first reviewed publication remains open in task 1.2.

## Decisions from the conversation

| Topic | Agreed behavior |
| --- | --- |
| Scope | Cover every Android SVG and PNG design screen 00–17, including components with local-only behavior. Web learning, CMS, monitoring UI, barcode catalog, and full voice mode are separate follow-up work. |
| Authentication | Android Google Credential Manager opens the native account picker. Fastify validates the Google ID token and issues seporsee sessions. Email registration verifies the exact address with a code sent to it. Password login and single-use password reset are separate paths. |
| Password hint | Plan for at least 15 characters for password-only sign-in, with passphrase support. Update the Indonesian hint in screen 03 during implementation to match backend validation. |
| Scan gate | Ready-to-eat food and packaged foods or beverages with a readable nutrition label are supported. ML Kit is an on-device food gate. Send eligible food photos to DeepSeek only when the user asks for analysis. Resize, compress and strip location metadata first. A label uses local Latin OCR and nutrition-table evidence across multiple markers, numeric rows and units. Request a retake if the required data stays unreadable after safe preprocessing. |
| Result | DeepSeek proposes identity/components. The user confirms or corrects the result and portion before using the deterministic nutrition calculation. Store source, basis, version, completeness and any justified uncertainty. Recalculate portion-only edits without calling vision again. |
| Journal | The **Tambahkan ke Jurnal** action is the boundary for durable entries, timeline visibility and personal journal summaries. A scan or consultation alone does not create an entry. Create one stable save ID, save data and the photo locally, and synchronize with retry. |
| Photo lifetime | The 10-day clock starts with the save action, including offline saves. Server access ends at the original deadline and cleanup deletes the server photograph, thumbnail and derivatives. Journal data remains. The client renders its private local copy, then active server media, then a bundled placeholder. Explicit user deletion is a separate synchronized action. |
| AI consultation | Begin with reviewed sources, confirmed results, explicit preferences/allergies and relevant journal summaries. An evidence-backed recent preference for sweet food can inform suggestions that still respect nutrition and allergies. Ask for confirmation before retaining a preference inferred from chat across sessions. Keep short-term conversational context within its intended scope. |
| Improvement from usage | Keep model suggestions, user corrections, verified source facts and evaluation data distinguishable. Measure real outcomes before changing model routing. Collect only purpose-scoped, minimized and reviewed signals with an approved basis. Use reviewed examples for retrieval, evaluation and tuning experiments, with a separate fixed evaluation set. Persisting records does not itself change model weights. |
| PDF and provider handoff | The team will supply authorized nutrition PDFs and can supply a server-side DeepSeek key for staging. Provide a private internal intake, extraction, review and publication flow. Structured nutrition tables and page-cited RAG passages have separate uses. Start with suitable synthetic fixtures while those inputs are pending. |
| Performance | Start with DeepSeek Flash for workload and measure quality, latency, token/cache use, server transfer and calls per successful outcome. Evaluate Pro on difficult text, ASR on Indonesian dictation and Tool Search when justified by available tools. The team emphasizes efficiency rather than a fixed inference budget. Full TTS is deferred. |
| Infrastructure | Use local PostgreSQL, SeaweedFS, and Mailpit. Host PostgreSQL through standard connections. Supabase is the first managed candidate. Production uses private Cloudflare R2 and Resend HTTPS. `api.rafitesting.cloud` is the intended API hostname. The owner referenced `rafi-local-server`; verify routing, origin and TLS during authorized staging/cutover. |
| Testing | Require Swagger UI and OpenAPI from the first Fastify slice. Each API operation needs automatic, defensive security and manual acceptance checks with evidence. Test cross-feature flows on Android and verify actual providers, restore and expiry cleanup in staging before production approval. |

## Preparation checkpoints

- [x] Read the product PRD, both design exports, and the corresponding OpenSpec design and acceptance scenarios. Map every screen and identify client-owned actions alongside backend responsibilities.
- [x] Record the stack, data boundaries, account flow, lifecycle, provider selection, portable configuration, test strategy, and release guards in the living docs.
- [x] Audit requested skill sources and verify installed entry points and supporting files against pinned snapshots. Record the scope and every exclusion in the [inventory](../skill-inventory.md).
- [x] Register skill routing and project standards in [AGENTS.md](../../../AGENTS.md). Provide a local provisioning and integrity check to reproduce workspace-only skills.
- [ ] Execute product implementation checkpoints and attach the evidence using the [OpenSpec tasks](../../../openspec/changes/plan-android-backend-prototype/tasks.md) and [API testing contract](api-testing.md).
- [ ] Pass staging and release gates with approved test accounts, authorized sources and public-domain/DNS configuration. Record actual outcomes in the release evidence.

## Preparation verification

| Check | Result on 2026-12-06 |
| --- | --- |
| `python -B .agents/verify-skills.py --install-local` and offline verification | Verified the preparation snapshot and tested reference integrity, path containment and checkout line endings. Consult the [current inventory](../skill-inventory.md) for retained bundles after deduplication. |
| Backend skill validator | `python -B .agents/skills/skill-creator/scripts/quick_validate.py .agents/skills/seporsee-backend` passed. |
| `openspec validate plan-android-backend-prototype --strict` | Valid. The design cross-references all 18 SVG masters and PNG previews. The specs retain 44 scenarios and the plan has 30 open implementation tasks. |
| `pnpm api:typecheck`, `pnpm api:build`, `pnpm api:test` | Typecheck and build passed. Two bootstrap HTTP tests passed. |
| Documentation | Verified repository-relative links and Markdown anchors for the backend, OpenSpec, agent and engineering entry points. Read the SVG component text, inspected PNG previews, and checked that all 18 image pairs match the design map. |
| Product and release evidence | Open. Product integration, real Android flows, provider credentials, domain cutover, UAT and restore belong to the implementation or release gates below. |

## Implementation checkpoints

The [OpenSpec task list](../../../openspec/changes/plan-android-backend-prototype/tasks.md) tracks individual features. Use this checklist to see what is verified and what unlocks the next slice.

- [x] **Foundation (1.1).** Preserve the root and liveness responses in Fastify. Apply the initial PostgreSQL migration and verify readiness through database loss and recovery. Exercise Swagger and its OpenAPI export. [Foundation verification](api-testing.md#foundation-verification)
- [x] **Foundation hardening.** Prove Swagger access is limited to loopback outside production, PostgreSQL verifies TLS where required, logs omit sensitive inputs, and the ignored local environment has the same settings as the template. [Hardening verification](api-testing.md#foundation-hardening-verification)
- [x] **Developer PostgreSQL.** Provision a native project cluster on loopback with an ignored, populated `.env` and distinct development and test databases. Apply the migration and verify readiness, credential enforcement, and runtime permissions. [Local setup](../../../api/README.md#provisioned-windows-workspace) · [Verification](api-testing.md#developer-postgresql-verification)
- [x] **Legal document read operation (part of 1.2).** Verify guest access to the effective terms and privacy versions using isolated PostgreSQL fixtures. [Acceptance evidence](api-testing.md#legal-document-verification)
- [x] **First legal publication (remaining 1.2).** Published UU PDP-aligned Terms (`1.0.0`) and Privacy (`1.0.0`) effective `2026-12-01` plus 34 curated TKPI food catalog items to live Supabase via `pnpm api:db:publish-baseline` (verified `GET https://api.rafitesting.cloud/v1/legal/current` → `200`).
- [x] **Local Mailpit (part of 1.7).** Verify native loopback SMTP delivery and UI host restrictions with a synthetic message. [Verification and startup](deployment.md#native-mailpit-on-windows)
- [x] **Local OTP mail adapter (part of 1.3).** Verify one exact recipient, a six-digit code with a leading zero, rejection of header injection, and redacted SMTP failures. [Auth guide](auth.md#email-registration-password-and-recovery)
- [x] **Local registration request (part of 1.3).** Validate the current legal pair, protect passwords and OTPs, throttle by origin and address, and verify one delivery from concurrent requests. [Acceptance evidence](api-testing.md#email-registration-request-verification)
- [x] **Local email activation (parts of 1.2–1.3).** Consume an OTP once and atomically persist the account, accepted legal versions, and the session digests. [Acceptance evidence](api-testing.md#email-activation-verification)
- [x] **Local registration recovery (part of 1.3).** Verify idempotent resend, exact-address replacement, cooldown, SMTP failure recovery, and preservation of the original legal consent. [Acceptance evidence](api-testing.md#email-replacement-verification)
- [x] **Registration cleanup job (part of 1.3).** Verify that a bounded batch removes expired registration state, keeps recoverable and active challenges, and skips locked rows. [Acceptance evidence](api-testing.md#registration-cleanup-verification)
- [x] **Local registration password screening (part of 1.3).** Reject matches in a pinned common-breach snapshot before persisting registration or sending an OTP. [Acceptance evidence](api-testing.md#registration-password-verification)
- [x] **Android registration design (part of 1.3).** Align the password hint in the screen 03 master and preview with the API limits. [Screen 03](../../../assets/ui-design/svg/03-daftar-akun.svg)
- [ ] **Android email registration (remaining 1.3).** Connect forms for registration and OTP to the API and present the server-aligned password hint and error.
- [x] **Session lifecycle (part of 1.5–1.6).** Read the authenticated account, rotate tokens and revoke the affected device session after logout or refresh-token reuse. [Acceptance evidence](api-testing.md#session-lifecycle-verification)
- [x] **Password sign-in (part of 1.5).** Verify password login and persistent throttling with synthetic PostgreSQL accounts. [Acceptance evidence](api-testing.md#password-login-verification)
- [x] **Local password recovery (completes the backend service for 1.5).** Queue neutral password-reset requests, dispatch through Mailpit, and revoke old sessions on token consumption. [Acceptance evidence](api-testing.md#password-recovery-verification)
- [x] **Profile and preference API (part of 1.6).** Read and edit the authenticated account, save multiple focuses and manage allergies, explanation style, summary visibility and onboarding progress. [Acceptance evidence](api-testing.md#profile-and-onboarding-verification)
- [ ] **Google, session lifecycle, and onboarding (1.4–1.6).** Verify native Google sign-in, password login and recovery, refresh and revocation, onboarding, and profile. [Auth contract](auth.md)
- [x] **Local SeaweedFS (completes 1.7).** Verify separate development and test volumes and credentials, private buckets, and PUT, HEAD, GET, and DELETE. [Verification and startup](deployment.md#native-seaweedfs-on-windows)
- [x] **Backend CI definition (1.8).** Check OpenAPI coverage, native PostgreSQL migrations, and registration recovery against a pinned Mailpit service on pull requests. Record the first hosted run separately. [CI evidence](quality.md#pull-request-quality-gate)
- [x] **Structured label API (parts of 2.5 and 2.8).** Create owned drafts, confirm revisions and calculate serving, package and consumed quantities independently. [Acceptance evidence](api-testing.md#label-scan-verification)
- [x] **Journal save, reads and home summary (parts of 3.1, 3.3 and 3.5).** Save an explicit confirmed revision once, list and read owned entries, and aggregate by Jakarta business day. [Acceptance evidence](api-testing.md#journal-and-home-verification)
- [x] **Journal versioned edits and undo (part of 3.4).** Update an owned entry, remove it from history and summaries, and restore once within the local prototype's five-minute window. [Acceptance evidence](api-testing.md#journal-and-home-verification)
- [x] **Journal permanent delete, sync tombstones and account deletion (backend for 3.4 & 3.6).** Delete entries permanently with tombstones, serve sequence-ordered sync cursors, summarize stored account data, revoke sessions and issue header-only deletion receipts.
- [x] **Private media uploads, EXIF stripping and 10-day cleanup (backend for 2.3 & 3.2).** Validate JPEG/PNG bytes and dimensions, strip EXIF metadata, store privately via S3 SigV4 (SeaweedFS/R2), enforce 10-day access cutoffs (`410`) and run bounded cleanup batches with injected-clock verification.
- [x] **Google ID token verification, account linking and Resend transport (backend for 1.4).** Verify RS256 Google tokens with single-use nonces, enforce `ACCOUNT_LINK_REQUIRED` on email collisions, support authenticated linking and send OTP/reset mail via SMTP or Resend HTTPS (`Idempotency-Key`).
- [x] **Reviewed food catalog and deterministic meal scans (backend for 2.1, 2.4 & 2.5).** Search published catalog items, propose meal candidates via DeepSeek or local catalog matching, confirm/recalculate portions without re-calling vision and integrate meal entries into Journal and Home.
- [x] **Knowledge PDF intake, full-text RAG and nutrition assistant (backend for 4.1–4.4).** Ingest PDFs (`pdfjs-dist`) into `in_review` with page provenance, expose HTTP RAG search/documents and operator publish/revoke routes (plus CLI `--allow-partial-pages` for official PDFs with artwork pages and Indonesian stopword filtering), verify retrieval on synthetic PDFs and both local official PDFs (`Peraturan BGN Nomor 5 Tahun 2026` 8/8 pages & `Permenkes Nomor 41 Tahun 2014` 93/96 pages), and serve consultation/comparison conversations (including owner delete & SSE streaming) with validated citations, allergy notices and confirmation-gated preference proposals.
- [x] **Unified local/prod setup, 18-screen completeness and security hardening.** Canonical `api:db:setup`, `api:db:seed`, `api:doctor`, and `api:worker` workflows; 100% logic files `<= 200` lines; historical scan revision reads (`?revision=`), profile media list/bulk-delete (`GET/DELETE /v1/me/media`), hardened security response headers & Swagger server metadata, outbound anti-SSRF URL validation, Google challenge origin throttling, hosted-aware PostgreSQL pool timeouts, `hasPassword`/`googleLinked` on `/v1/me`, resilient DeepSeek fallback on both chat and vision, and 51/51 OpenAPI operation coverage verified with 76 automated backend tests (46 unit/contract/security + 21 Postgres + 9 Mailpit). Live Supabase (19 migrations + 2 published RAG PDFs), R2 (`media` + `knowledge`), Resend, DeepSeek, and Google JWKS connectivity verified on 2026-12-10.
- [x] **Android client integration (1.3–4.4).** Flutter screens `01`–`17` wired to all 51 backend APIs, `google_sign_in` 7.2.0 (Android Credential Manager), `google_mlkit_image_labeling` food gate, `google_mlkit_text_recognition` Latin nutrition-label OCR parser, and Android release keystore signing (`key.properties` Git-ignored); verified with 96 Flutter tests, `flutter analyze --fatal-infos`, and signed Release APK build.
- [ ] **Cross-flow and release (5).** Run real-device Android E2E testing on the signed APK (register/Google/scan/journal/assistant), complete Google OAuth publishing + release SHA-1 registration, and record backup/restore & load evidence before public launch. [Release checklist](quality.md#release-evidence)

### Order of work for each slice

1. Verify the branch and workspace. Read the contract, identify callers and data boundaries, and establish the actor, authorization rules, and permitted response fields.
2. Define the operation schema and failure cases. Write regression tests for the security boundary and the intended behavior. Confirm that the new tests detect the gap before implementing the change.
3. Implement the smallest complete operation with its migration or adapter. Keep secrets outside Git and omit sensitive request data from logs. Add any new environment key to the template and preserve existing local values.
4. Run the relevant HTTP, integration, and dependency checks. Exercise the compiled service against the applicable native or isolated dependencies, then record actual results and environment limits per operation.
5. Review the staged files, update the contract and checkpoint evidence, and make a focused local commit. Check the worktree before moving to the next operation.

## Inputs needed at their respective gates

| Gate | Required input or evidence |
| --- | --- |
| Foundation and local features | Repository toolchain, a native PostgreSQL instance or compatible local service host, scoped database roles, and synthetic fixtures. |
| Google release smoke | OAuth project, Android package and signing fingerprints for the selected distributions, Web audience ID, configured test users, release-signed APK and a supported Android device. |
| Email and media staging | Resend sender domain verification and key, isolated R2 bucket and scoped credentials, PostgreSQL project, synthetic test accounts and inboxes. |
| Nutrition and AI validation | Team-approved PDF sources, licenses and fixture expectations, server-side DeepSeek credentials, supported model capabilities, representative Indonesian food and label samples, and privacy review before using personal data. |
| Production approval | Named host and operator, signed Android build, hostname and origin verification, secret configuration, backup/restore targets, independent cleanup, alert ownership, observed cost/latency and a tested rollback. |
