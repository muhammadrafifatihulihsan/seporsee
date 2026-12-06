# Android backend implementation handoff

The Fastify and PostgreSQL foundation is implemented in [OpenSpec task 1.1](../../../openspec/changes/plan-android-backend-prototype/tasks.md#1-foundation-and-accounts). See the [foundation verification](api-testing.md#foundation-verification) and [local setup](../../../api/README.md). The next product checkpoint is versioned legal documents and consent. Account routes, provider integrations, scheduled jobs, and Android flows are open.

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

## First implementation checkpoints

1. Complete [required agent startup](../development-workflow.md#agent-tooling). Read the backend skill, architecture and task references. Preserve the root and health contract while introducing the Fastify app factory, error handling, request IDs, graceful close, and injectable tests.
2. Add OpenAPI and Swagger UI with environment-specific access, PostgreSQL migration and readiness, and deterministic test setup in small commits. Run foundation tasks 1.1, 1.7 and 1.8 in dependency order as each integration becomes necessary. Keep any new configuration documented beside its implementation.
3. Add versions of legal documents, email/OTP, Google, sessions, reset, onboarding, and profile. Implement one end-to-end operation at a time and include the schema, migrations, logs/redaction checks, relevant negative cases, Swagger, and manual test record in the same slice.
4. Implement scan and label, journal/media and summaries, then knowledge/assistant and personalization. Use the OpenSpec scenario tables for acceptance. Keep known fixture values and design examples distinct.
5. Verify cross-account boundaries, parallel and offline requests, simultaneous retry/cleanup, and the 10-day deadline with an injected clock. Record performance and provider results separately from fixture results. Keep the [release checklist](quality.md#release-evidence) open until the provider, deployment and restore evidence is available.

## Inputs needed at their respective gates

| Gate | Required input or evidence |
| --- | --- |
| Foundation and local features | Repository toolchain, Docker or compatible local service host, synthetic fixtures. Production credentials are unnecessary. |
| Google release smoke | OAuth project, Android package and signing fingerprints for the selected distributions, Web audience ID, configured test users, release-signed APK and a supported Android device. |
| Email and media staging | Resend sender domain verification and key, isolated R2 bucket and scoped credentials, PostgreSQL project, synthetic test accounts and inboxes. |
| Nutrition and AI validation | Team-approved PDF sources, licenses and fixture expectations, server-side DeepSeek credentials, supported model capabilities, representative Indonesian food and label samples, and privacy review before using personal data. |
| Production approval | Named host and operator, signed Android build, hostname and origin verification, secret configuration, backup/restore targets, independent cleanup, alert ownership, observed cost/latency and a tested rollback. |
