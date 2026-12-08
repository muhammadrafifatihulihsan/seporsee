---
name: seporsee-backend
description: Plan, implement, review, or verify the seporsee Android backend, including Fastify routes, PostgreSQL, native Google sign-in, email OTP, media retention, DeepSeek orchestration, and deployment.
---

# seporsee backend

Read [AGENTS.md](../../../AGENTS.md), the [backend handoff](../../../docs/engineering/backend/handoff.md), and the applicable OpenSpec requirements. Check code and actual verification evidence before describing an operation or provider integration as available.

## Skills by boundary

| Slice | Read before editing |
| --- | --- |
| Fastify, TypeScript, OpenAPI | [Backend architecture](../../../docs/engineering/backend/architecture.md), [TypeScript Fastify](../typescript-fastify/SKILL.md), [TypeScript API Design](../typescript-api-design/SKILL.md), and [API and Interface Design](../../plugins/packages/agent-skills/skills/api-and-interface-design/SKILL.md). Use [TypeScript Build Tools](../typescript-build-tools/SKILL.md) for the pnpm/toolchain slice. **Keep plain Fastify JSON Schemas (AJV) and `node:test`; do not install TypeBox or Vitest.** |
| Auth, OTP, sessions | [Authentication](../../../docs/engineering/backend/auth.md), [Security and Hardening](../../plugins/packages/agent-skills/skills/security-and-hardening/SKILL.md), [Sharp Edges](../../plugins/packages/sharp-edges/skills/sharp-edges/SKILL.md), [Resend](../resend/SKILL.md) and [Email Best Practices](../email-best-practices/SKILL.md). For Android, read [Flutter Authentication](../../plugins/packages/flutter-skills/skills/flutter-authentication/SKILL.md). |
| Queries, migrations and hosting | [PostgreSQL rules](../../../docs/engineering/backend/architecture.md#postgresql), [Supabase PostgreSQL Best Practices](../supabase-postgres-best-practices/SKILL.md), and [Supabase](../supabase/SKILL.md) when the managed provider is involved. |
| Media, PDFs and the tunnel | [Storage guide](../../../docs/engineering/backend/storage.md), [Cloudflare](../cloudflare/SKILL.md), [Cloudflare One](../cloudflare-one/SKILL.md) for ingress, [PDF](../pdf/SKILL.md) for preparing or checking PDF fixtures, [Security Threat Model](../security-threat-model/SKILL.md), and [Supply Chain Risk Auditor](../../plugins/packages/supply-chain-risk-auditor/skills/supply-chain-risk-auditor/SKILL.md) before adding dependencies. Review configuration defensively. |
| Clean code, QA and CI | [Implementation standards](../../../docs/engineering/implementation-standards.md), [Clean Code](../clean-code/SKILL.md), [TypeScript Testing](../typescript-testing/SKILL.md), [Property-Based Testing](../../plugins/packages/property-based-testing/skills/property-based-testing/SKILL.md), [Spec-to-Code Compliance](../../plugins/packages/spec-to-code-compliance/skills/spec-to-code-compliance/SKILL.md), and [Code Review and Quality](../../plugins/packages/agent-skills/skills/code-review-and-quality/SKILL.md). For workflow changes, read [CI/CD and Automation](../../plugins/packages/agent-skills/skills/ci-cd-and-automation/SKILL.md). Use the workspace-only review and convention skills at their [inventory paths](../../../docs/engineering/skill-inventory.md) for relevant work. |
| Android networking, storage or AI | Use the official Flutter SDK guidance first and select [Flutter OpenAPI Client](../../plugins/packages/flutter-skills/skills/flutter-openapi-client/SKILL.md), [Flutter Persistence](../../plugins/packages/flutter-skills/skills/flutter-persistence/SKILL.md), [Flutter Media](../../plugins/packages/flutter-skills/skills/flutter-media/SKILL.md), or [Flutter AI Integration](../../plugins/packages/flutter-skills/skills/flutter-ai-integration/SKILL.md) as applicable. |

Read linked supporting references for the chosen skill. Use official framework/provider APIs and the project architecture when general guidance suggests a different stack. Review third-party commands before running them. Installations and hooks require their own task scope.

## Implementation flow

1. Trace the affected entry points, HTTP contract, migration, background job, Swagger UI and Flutter callers. Enforce domain and trust-boundary rules in Fastify and PostgreSQL.
2. Preserve the scan sequence and storage invariant. ML Kit gates eligible food on-device. DeepSeek proposes candidates. Corrections precede deterministic calculation. Journal save is explicit. Expire server photos after ten days while retaining entry data and the app-private photo.
3. Tie each operation to schema, authorization, automatic tests and [manual acceptance](../../../docs/engineering/backend/api-testing.md). Use `fastify.inject()` for HTTP and PostgreSQL/SeaweedFS/Mailpit for local integration. Verify Google, Resend and R2 in authorized staging and report their results separately.
4. Run the applicable gates, inspect staged changes, and commit each verified slice. Keep product implementation tasks and production evidence open until their checks pass.
