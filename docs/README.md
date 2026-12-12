# seporsee documentation

| Need | Open |
| --- | --- |
| **Panduan ringkas Bahasa Indonesia (`.env`, endpoint, testing, audit & konfigurasi)** | **[Ringkasan Panduan](panduan/README.md)** · **[Audit Sinkronisasi & Checklist Konfigurasi](panduan/audit-sinkronisasi-dan-panduan-konfigurasi.md)** · [`.env` & Setup](panduan/env-dan-setup.md) · [Daftar Endpoint](panduan/daftar-endpoint.md) · [Testing & Troubleshooting](panduan/testing-dan-troubleshooting.md) |
| Product scope and user decisions | [PRD v1.1](product/seporsee-prd-v1.1.md) · [Language and locale policy](product/language-and-locale-policy.md) |
| Start Android backend implementation | [Conversation decisions and handoff](engineering/backend/handoff.md) · [Backend runbooks](engineering/backend/README.md) · [ADR 0001](decisions/0001-backend-stack.md) · [App–API integration plan](engineering/app-api-integration-plan.md) |
| Behavior requirements and design coverage | [OpenSpec proposal](../openspec/changes/plan-android-backend-prototype/proposal.md) · [Screen map and contracts](../openspec/changes/plan-android-backend-prototype/design.md#7-screen-map-and-http-contract) · [Implementation tasks](../openspec/changes/plan-android-backend-prototype/tasks.md) |
| Rules and skill setup | [AGENTS.md](../AGENTS.md) · [Pinned skill inventory](engineering/skill-inventory.md) · [Bootstrap audit](engineering/bootstrap-audit.md) · [Agent tooling](engineering/development-workflow.md#agent-tooling) |
| Engineering rules, development and release checks | [Implementation standards](engineering/implementation-standards.md) · [Development workflow](engineering/development-workflow.md) · [Quality gates](engineering/quality-gates.md) · [OpenSpec configuration](../openspec/config.yaml) |
| Branches, local commits and reviews | [Team Git workflow](engineering/team-git.md) |
| Tooltips, confirmation, dialogs and recovery | [Interaction guidelines](engineering/ui-interaction-guidelines.md) |
| Security and package management | [Security baseline](engineering/security-baseline.md) · [Monorepo policy](engineering/monorepo-dependency-policy.md) |
| Design assets and synthetic fixtures | [Android SVG and PNG assets](../assets/ui-design/README.md) · [Brand assets](../assets/brand/README.md) · [Illustrations and food fixtures](../assets/illustrations/README.md) |
| Current app, API baseline, and runner scripts | [Flutter app instructions](../app/README.md) · [API commands](../api/README.md) · [Cross-platform scripts](../scripts/README.md) |
| Android downloads and build | [Google Drive downloads](../README.md#unduh-apk-android) · [Build instructions](../app/README.md#build-apk-android-arm64) · [Current app screenshots](../README.md#antarmuka-aplikasi) · [Earlier prerelease notes](releases/v1.0.0-rc.1.md) |
| Label photo analysis and journal result caching | [App–API integration and cache policy](engineering/app-api-integration-plan.md#local-reads-for-journal-estimates) · [Label analysis verification](engineering/backend/api-testing.md#label-vision-and-journal-revision-cache) |

## Module entry points and baseline checks

| Module | Entry points and responsibilities | Contract and tests | Commands |
| --- | --- | --- | --- |
| Flutter `app/` | [main.dart](../app/lib/main.dart), [bootstrap.dart](../app/lib/app/bootstrap.dart), [app router](../app/lib/app/router/app_router.dart). Android `id.seporsee.app` and Web foundation with `core/` and feature modules. | [API endpoints](../app/lib/core/network/api_endpoints.dart), [health contract](../app/lib/features/home/domain/repositories/health_repository.dart), [widget test](../app/test/widget_test.dart) | From `app/`: `flutter gen-l10n`, `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze --fatal-infos`, `flutter test`, `flutter build web` |
| Backend `api/` | [Server startup](../api/src/index.ts), [Fastify factory](../api/src/app.ts), [PostgreSQL migrations](../api/migrations/), [Docker setup](../compose.yaml). | [API quickstart](../api/README.md), [Env & Docker guide](engineering/backend/env-and-setup.md), [verification](engineering/backend/api-testing.md#full-android-prototype-backend-verification-2026-12-07) | From root: `pnpm api:db:setup`, `pnpm api:db:seed`, `pnpm api:doctor`, `pnpm api:lint`, `pnpm api:typecheck`, `pnpm api:build`, `pnpm api:test`, `pnpm api:test:postgres`, `pnpm api:test:mailpit`, `pnpm api:test:s3` |

When adding a module, record its entry point, responsibilities, contracts, tests and verification commands.
