# Development workflow

Complete [required agent startup](#agent-tooling) first. Use the [team Git workflow](team-git.md) for branch ownership, small commits and review.

1. Reconcile the requirement with the PRD and settle decisions that materially affect correctness.
2. Use OpenSpec for significant behavior or architecture changes. Review proposal, specifications, design and tasks before implementation.
3. Split work into independently verifiable slices. Apply the [implementation standards](implementation-standards.md), use test-driven development for behavior changes, and update affected docs in each slice.
4. Run applicable unit, integration and end-to-end tests. Check security, accessibility and performance where relevant.
5. Review the results against acceptance criteria. Record actual verification and rollback evidence.
6. Sync and archive completed OpenSpec changes after verification.

Use `pnpm dlx @playwright/cli` from the terminal when the Playwright skill applies. It runs from pnpm's temporary tool cache.

<a id="alat-agen"></a>

## Agent tooling

1. Read the root [AGENTS.md](../../AGENTS.md), check branch and worktree, and run `python -B .agents/verify-skills.py --bootstrap` before substantive work. Use Python 3.9+ and Git. Repeat on each new session or worktree and after tooling changes. If startup fails, diagnose and recover the tooling first.
2. Git supplies the standalone skills and plugin package files. Bootstrap materializes missing sparse-checkout files from the Git index, checks tracked package files for readability, and installs missing workspace-only skill files from integrity-checked revisions. It preserves existing edits. If an ordinary tracked file is absent or a digest check fails, inspect the checkout and recover the approved copy while preserving the user's work. Use a clean task worktree when a deliberate edit conflicts with setup. Rerun bootstrap before proceeding.
3. Open the [documentation index](../README.md), [skill inventory](skill-inventory.md), [bootstrap audit](bootstrap-audit.md), and the docs/specs for the task. Read the applicable `SKILL.md` files and supporting references in `.agents/skills/<name>/`, `.agents/plugins/packages/<package>/skills/<name>/`, and `.agents/plugins/local/`. Read these files directly when the client omits them from its skill list. Apply official Flutter and Dart guidance to SDK work and the pinned Flutter plugin to specialized workflows. [Codex skill documentation](https://learn.chatgpt.com/docs/build-skills)
4. When the task requires MCP or another native plugin capability, use the client to enable and verify it, for example through **SEPORSEE Project** in Codex. Bootstrap handles repository files. Plugin activation, integration credentials, and hook trust remain client-managed. Keep local client configuration and instruction bridges pointing to `AGENTS.md` under existing ignore rules. [Codex marketplace documentation](https://developers.openai.com/plugins/build/plugins#enable-or-disable-a-plugin-for-a-repo)

Record the bootstrap result and the docs and skill files consulted in the task evidence. Keep the [bootstrap audit](bootstrap-audit.md) current when the tooling changes.
