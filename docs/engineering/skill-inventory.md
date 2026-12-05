# Agent skill inventory

The setup audit inspected each repository's tracked catalog, available README and AGENTS files, installation instructions, and license. Selected bundles include the individual `SKILL.md` and their supporting files, pinned by upstream Git revision and content digest in the [verification manifest](../../.agents/skill-inventory.lock.json). Catalog totals count folders containing `SKILL.md` at the audited revision. Package code, hooks, client integrations, and credentials were outside the installation.

Standalone skills live in `.agents/skills/` and packaged skills live in `.agents/plugins/`. The license links below identify the copy bundled with each source. If distributing a standalone skill separately, include its source license with it. [Agent Skills directory format](https://agentskills.io/specification#directory-structure)

Run `python -B .agents/verify-skills.py --bootstrap` before work in each session or worktree. It verifies all Git-tracked standalone and plugin files, installs missing workspace-only files from the approved pinned archives, and verifies every bundle in this inventory. Workspace-only sources live in the ignored `.agents/plugins/local/` directory. Read the applicable bundles directly from the paths below. For a pinned-only integrity check, run `python -B .agents/verify-skills.py`. See [required agent startup](development-workflow.md#agent-tooling).

Run `python -B .agents/test_verify_skills.py` when changing the verifier. It checks reference integrity, checkout line endings, rejected path forms, workspace-only repair, and sparse-checkout materialization.

| Source | Selected / catalog | Scope and selection boundary | License handling |
| --- | ---: | --- | --- |
| [martinffx/typescript-skills](https://github.com/martinffx/typescript-skills/tree/f7f537994e36b54de699c6009b2ed5ad22bd0001) | 5 / 8 | TypeScript APIs, Fastify, builds and tests. React, Drizzle and other unselected stacks. | [MIT](../../.agents/skills/typescript-fastify/LICENSE) |
| [alexanderguy/skills](https://github.com/alexanderguy/skills/tree/2e2c1f57a6072a9124e50f89a3a8c1f9b276ff92) | 5 / 16 | TypeScript conventions, triage and review. Stack-specific and unrelated product or operational playbooks. | MIT stated in README; workspace-only distribution |
| [btseee/clean-code-skills](https://github.com/btseee/clean-code-skills/tree/49b1354be3ec9d0158c99b1c1c9bc1f833133640) | 1 / 1 | Clean code and focused refactoring. All selected. | [MIT](../../.agents/skills/clean-code/LICENSE) |
| [agentpatterns-ai/skills](https://github.com/agentpatterns-ai/skills/tree/912fce0b07a2aea69bf958dcde3e9bea4e6b4acb) | 9 / 24 | Defensive code, CI, skill and verification review. Source-control mutations and unrelated agent infrastructure. | Copy/install documented; no redistribution license found |
| [supabase/agent-skills](https://github.com/supabase/agent-skills/tree/c9be0e931b7930f7d02126d04774d904c381e7d7) | 2 / 2 | PostgreSQL design and Supabase deployment. All selected. | [MIT](../../.agents/skills/supabase/LICENSE) |
| [cloudflare/skills](https://github.com/cloudflare/skills/tree/47dfc2ce969bf62acf8bc231198ade4bb02712e0) | 3 / 24 | R2, Cloudflare CLI and private access operations. Workers, Next.js, Durable Objects, Cloudflare AI, and migration stacks outside the Fastify origin. | [Apache-2.0](../../.agents/skills/cloudflare/LICENSE) |
| [resend/resend-skills](https://github.com/resend/resend-skills/tree/7135798c12daeed1ac05b0f3be6377188b2f24bd) | 3 / 5 | Transactional email, deliverability and Resend. Inbound email operations outside current scope. | [MIT](../../.agents/skills/resend/LICENSE) |
| [zakariaf/Flutter-Skills](https://github.com/zakariaf/Flutter-Skills/tree/e073e5ea10c963d2c52ab1e423bd314c28a56154) | 0 / 40 | Reviewed. Project coverage comes from official Dart/Flutter and the pinned Flutter plugin. | MIT upstream |
| [thienqo/flutter-skills](https://github.com/thienqo/flutter-skills/tree/a696db8a7768d37c47a3f7d63d8dbf083ddc8b47) | 41 / 41 | Pinned Flutter platform and engineering references. Full existing v0.16.0 plugin verified against its upstream tag. | [Plugin license](../../.agents/plugins/packages/flutter-skills/LICENSE) |
| [laith-alskaf/awesome-flutter-ai-skills](https://github.com/laith-alskaf/awesome-flutter-ai-skills/tree/7f2d1f41435ba1df2a0847b1665137a580e504f9) | 0 / 55 | Reviewed. Project coverage comes from official Dart/Flutter and the pinned Flutter plugin. | MIT upstream |
| [miqdadbadjuber/anti-slop](https://github.com/miqdadbadjuber/anti-slop/tree/80ff9f6b59470c45bc1766d00e32c941449c97b8) | 6 / 7 | Focused review of code, Indonesian copy and Android UI. Standalone web asset generation is outside this scope. | [MIT](../../.agents/skills/antislop/LICENSE) |
| [openai/skills](https://github.com/openai/skills/tree/49f948faa9258a0c61caceaf225e179651397431) | 6 / 44 | Defensive security, PR review, CI and PDF fixtures. Unrelated provider, output format and application tooling. | Per-skill licenses |
| [cloudflare/security-audit-skill](https://github.com/cloudflare/security-audit-skill/tree/c1c8a8c1471069fb0e188eeaff69b8e8db6564a8) | 0 / 1 | Excluded because the workflow directs exploit validation and reproduction. | Not installed |

## Routing

Read the central [AGENTS.md](../../AGENTS.md) and the repository-owned [backend skill](../../.agents/skills/seporsee-backend/SKILL.md) first for backend work. Use the [implementation standards](implementation-standards.md) to select additional skills for each slice. Official framework and provider documentation governs API behavior. Project rules govern stack, file layout, dependency choices, security boundaries, verification, and commit workflow if a source suggests a different approach.

Use official Dart/Flutter guidance for SDK work and the pinned thienqo plugin for specialized workflows. The 67 Zakaria and Laith bundles were removed after consolidating overlapping guidance. Their reviewed revisions remain in the source table.

| Flutter task | Preferred project guidance |
| --- | --- |
| Dart language, docs, lint and test basics | Official Dart skills in `.agents/skills/`, with the plugin's `dart-language` and `dart-concurrency` for cross-feature work. |
| Architecture, UI state, layout and accessibility | Official Flutter SDK skills plus `flutter-architecture`, `flutter-state-management`, `flutter-ui-patterns`, `flutter-responsive-layout`, and `flutter-accessibility` in the pinned plugin. |
| Auth, HTTP/OpenAPI, persistence, camera and AI | `flutter-authentication`, `flutter-networking`, `flutter-openapi-client`, `flutter-persistence`, `flutter-media`, and `flutter-ai-integration` in the pinned plugin. |
| QA, performance and delivery | Official Dart and Flutter testing skills plus `flutter-testing`, `flutter-device-testing`, `flutter-performance`, `flutter-ci-cd`, and `flutter-build-release` in the pinned plugin. |

Use TypeScript and clean-code guidance to complement Fastify's documented plugins and lifecycle. Use the individual Supabase, Resend, and Cloudflare skills for the approved provider boundaries. Read CI and GitHub review skills in review mode unless the task separately authorizes remote changes.

Cloudflare umbrella references to Gateway Workers, Next.js, and Workers profiling lead to the pinned upstream catalog. Those stacks are outside the Android backend plan. For defensive Cloudflare review, use provider guidance plus the verified threat-model, security best-practices, and repository hardening instructions.

## Verified installation paths

Status applies to every listed bundle at the pinned revision, including its supporting files. Locations end at the folder containing `SKILL.md`.

### martinffx/typescript-skills

Project skill, verified. Base path `.agents/skills/`.

`typescript-api-design`, `typescript-build-tools`, `typescript-fastify`, `typescript-functional-patterns`, `typescript-testing`.

### alexanderguy/skills

Workspace-only and verified. Base path `.agents/plugins/local/alexanderguy--skills/`.

`bug-triage`, `code-review`, `philosophy`, `style`, `typescript`.

### btseee/clean-code-skills

Project skill, verified. Base path `.agents/skills/`.

`clean-code`.

### agentpatterns-ai/skills

Workspace-only and verified. Base path `.agents/plugins/local/agentpatterns-ai--skills/`.

`audit-github-actions-security`, `audit-instruction-file`, `audit-memory-retrieval-integrity`, `audit-secret-exposure`, `audit-skill-quality`, `audit-verification-gates`, `conflicting-instruction-detector`, `review-code`, `write-tests`.

### supabase/agent-skills

Project skill, verified. Base path `.agents/skills/`.

`supabase`, `supabase-postgres-best-practices`.

### cloudflare/skills

Project skill, verified. Base path `.agents/skills/`.

`cf-cli`, `cloudflare`, `cloudflare-one`.

### resend/resend-skills

Project skill, verified. Base path `.agents/skills/`.

`email-best-practices`, `resend`, `resend-cli`.

### thienqo/flutter-skills

Existing plugin, verified against tag v0.16.0. Base path `.agents/plugins/packages/flutter-skills/skills/`.

`dart-concurrency`, `dart-language`, `flutter-accessibility`, `flutter-ai-integration`, `flutter-animation`, `flutter-app-workflow`, `flutter-architecture`, `flutter-authentication`, `flutter-background-execution`, `flutter-build-release`, `flutter-ci-cd`, `flutter-code-review`, `flutter-dependency-upgrades`, `flutter-device-testing`, `flutter-figma-workflow`, `flutter-in-app-purchases`, `flutter-localization`, `flutter-location-maps`, `flutter-media`, `flutter-navigation`, `flutter-networking`, `flutter-notifications`, `flutter-observability`, `flutter-openapi-client`, `flutter-package-development`, `flutter-payments-checkout`, `flutter-performance`, `flutter-persistence`, `flutter-platform-integration`, `flutter-product-analytics`, `flutter-remote-config`, `flutter-responsive-layout`, `flutter-runtime-debugging`, `flutter-security`, `flutter-state-management`, `flutter-testing`, `flutter-text-rendering`, `flutter-ui-design`, `flutter-ui-patterns`, `flutter-visual-effects`, `flutter-webview`.

### miqdadbadjuber/anti-slop

Project skill, verified. Base path `.agents/skills/`.

`antislop`, `antislop-code`, `antislop-copywriting`, `antislop-layoutmobile`, `antislop-pixel`, `antislop-ui`.

### openai/skills

Project skill, verified. Base path `.agents/skills/`.

`gh-address-comments`, `gh-fix-ci`, `pdf`, `security-best-practices`, `security-ownership-map`, `security-threat-model`.
