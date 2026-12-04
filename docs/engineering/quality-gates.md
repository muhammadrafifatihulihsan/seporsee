# Quality gates

Apply the checks relevant to the change and record the commands and outcomes in its review evidence.

- Verify acceptance criteria and cover validation failures, authorization boundaries, and recovery behavior.
- Run formatting, static analysis, and applicable unit, integration, widget, and end-to-end tests.
- Check keyboard access, semantics, responsive layouts, and Indonesian locale formatting for affected interfaces.
- For UI changes, record applicable [interaction checks](ui-interaction-guidelines.md#bukti-review) for labels, contextual help, confirmation, cancellation, and recovery.
- Review security boundaries and dependencies. Measure performance for changes that affect latency, throughput, or resource use.
- Verify the build and review deployment or migration rollback where applicable.

Coverage, performance budgets, and service objectives are TBD - owner decision required.
