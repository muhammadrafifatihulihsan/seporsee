# seporsee backend

The Android backend uses strict TypeScript, Fastify, and PostgreSQL. The service foundation provides `GET /`, `GET /health`, PostgreSQL readiness at `GET /ready`, and local Swagger. [Local setup](../../../api/README.md) covers native PostgreSQL and the migration role. The OpenSpec checklist tracks product routes, integration tests, and release.

| Need | Reference |
| --- | --- |
| Step-by-step `.env`, credentials, demo account, SSE chat & Docker deploy | [Environment, credentials & Docker setup](env-and-setup.md) · [API quickstart](../../../api/README.md) |
| Check delivery progress or start the next slice | [Implementation checkpoints](handoff.md#implementation-checkpoints) · [Handoff and conversation decisions](handoff.md) |
| Backend module order, local test coverage, and staging inputs | [Implementation and test plan](implementation-and-test-plan.md) |
| Stack, service boundaries, and portability | [ADR 0001](../../decisions/0001-backend-stack.md) |
| Modules, request contracts, persistence, and AI boundaries | [Backend architecture](architecture.md) |
| Native Android Google sign-in, credentials, OTP, and sessions | [Authentication](auth.md) |
| Scan photos, private uploads, 10-day retention, and PDF intake | [Media and documents](storage.md) |
| Local services, providers, credentials, maintenance jobs, migration, and rollback | [Deployment](deployment.md) · [Registration cleanup](deployment.md#registration-cleanup) |
| CI, security, verification, and release evidence | [Quality gates](quality.md) |
| Swagger, automated coverage, and manual acceptance per operation | [API testing](api-testing.md) |
| Organization, code quality, skill selection, and definition of done | [Implementation standards](../implementation-standards.md) · [Skill inventory](../skill-inventory.md) · [Backend skill](../../../.agents/skills/seporsee-backend/SKILL.md) |
| Acceptance scenarios, 18 design screens, and implementation order | [Proposal](../../../openspec/changes/plan-android-backend-prototype/proposal.md) · [Design](../../../openspec/changes/plan-android-backend-prototype/design.md) · [Tasks](../../../openspec/changes/plan-android-backend-prototype/tasks.md) |

Record behavior in OpenSpec, architectural decisions in ADRs, operator procedures in the runbooks, and test outcomes in review evidence. Keep the OpenAPI contract, Flutter callers, and manual acceptance cases aligned within the same slice.
