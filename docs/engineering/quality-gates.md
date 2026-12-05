# Quality gates

Apply the checks relevant to the change and record the commands and outcomes in its review evidence.

- Verify acceptance criteria and cover validation failures, authorization boundaries, and recovery behavior.
- Run formatting, static analysis, and applicable unit, integration, widget, and end-to-end tests.
- Check keyboard access, semantics, responsive layouts, and Indonesian locale formatting for affected interfaces.
- For UI changes, record applicable [interaction checks](ui-interaction-guidelines.md#bukti-review) for labels, contextual help, confirmation, cancellation, and recovery.
- Review security boundaries and dependencies. Measure performance for changes that affect latency, throughput, or resource use.
- Verify the build and review deployment or migration rollback where applicable.

Coverage, performance budgets, and service objectives are TBD - owner decision required.

For Fastify changes, use the [backend verification matrix](backend/quality.md) and [per-operation API checks](backend/api-testing.md) to record the checks that ran, which dependencies were real, and what still needs staging evidence.
