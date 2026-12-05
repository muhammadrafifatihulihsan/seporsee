# Development workflow

Start with the [team Git workflow](team-git.md) for branch ownership, small commits and review.

1. Reconcile the requirement with the PRD and settle decisions that materially affect correctness.
2. Use OpenSpec for significant behavior or architecture changes. Review proposal, specifications, design and tasks before implementation.
3. Split work into independently verifiable slices. Apply the [implementation standards](implementation-standards.md), use test-driven development for behavior changes, and update affected docs in each slice.
4. Run applicable unit, integration and end-to-end tests. Check security, accessibility and performance where relevant.
5. Review the results against acceptance criteria. Record actual verification and rollback evidence.
6. Sync and archive completed OpenSpec changes after verification.

Use `pnpm dlx @playwright/cli` from the terminal when the Playwright skill applies. It runs from pnpm's temporary tool cache.

<a id="alat-agen"></a>

## Agent tooling

1. Read the root [AGENTS.md](../../AGENTS.md). Direct clients to it if automatic discovery is unavailable. Client behavior can depend on version and settings. [Claude Code memory](https://code.claude.com/docs/en/memory#agents-md)
2. Find standalone skills in `.agents/skills/<name>/SKILL.md` and bundled skills in `.agents/plugins/packages/<package>/skills/<name>/SKILL.md`. Use official Flutter and Dart skills for SDK work and the pinned Flutter plugin for specialized workflows. Choose relevant entries from the [pinned skill inventory](skill-inventory.md) and [bootstrap audit](bootstrap-audit.md). Read required supporting references and open workspace-only skills directly under `.agents/plugins/local/`.
3. Use `python -B .agents/verify-skills.py --install-local` for the two pinned workspace-only sources. Verify new sources by revision, license and installed files. Prefer project-scoped installation from approved sources. [Codex skill documentation](https://learn.chatgpt.com/docs/build-skills)
4. Activate native plugins through client facilities when their integration is required, for example **SEPORSEE Project** in Codex. Hook and MCP privileges depend on the client. Keep local bridges and settings such as `.codex/config.toml` or `CLAUDE.md` pointing to `@AGENTS.md` under existing ignore rules. [Codex marketplace documentation](https://developers.openai.com/plugins/build/plugins#enable-or-disable-a-plugin-for-a-repo)

Record tooling changes and verification in the [bootstrap audit](bootstrap-audit.md).
