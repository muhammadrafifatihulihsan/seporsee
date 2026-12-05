# seporsee

This file is the shared instruction source for agents working on seporsee. Use the [product blueprint and PRD v1.1](docs/product/seporsee-prd-v1.1.md) for product context. Confirm unresolved product decisions that materially affect correctness before implementing them. Setup work covers agent tooling and specifications. Product implementation starts under a separate request.

## Agent tools

- Start from the repository root and read this file. If your client does not discover these instructions automatically, direct it to the root `AGENTS.md`.
- Use standalone skill instructions in `.agents/skills/<name>/SKILL.md`. For a skill bundled with a plugin, locate it in `.agents/plugins/packages/<plugin>/skills/<name>/SKILL.md`. Read the relevant skill and any referenced files its workflow requires.
- Use the [pinned skill inventory](docs/engineering/skill-inventory.md) for TypeScript, Fastify, providers, review, and Flutter variants. Run `python -B .agents/verify-skills.py --install-local` from the root to provision workspace-only skills and verify the pinned bundles. Read applicable variants and workspace-only skills directly at their inventory paths.
- Before substantive work, identify the required skills and check whether the repository already provides them. Automatically set up a missing required skill from a verified, approved source when the environment permits it. Prefer project-level installation under `.agents/`. Use local client activation when a required skill relies on a native integration. Verify that the skill is discoverable or readable before use. See the [agent setup workflow](docs/engineering/development-workflow.md#agent-tooling).
- Keep shared project instructions here and reusable agent tooling in `.agents/`. Read the relevant skill directly when the client does not discover it. If a client needs its own configuration or an instruction bridge, keep it local and add its path to `.gitignore` before creating it if the path is not already covered. Never duplicate project rules in client-specific files.
- Prefer official Flutter and Dart skills for SDK work, Addy Osmani skills for general delivery workflows, and the project copy of OpenAI Playwright for browser automation. See the [bootstrap audit](docs/engineering/bootstrap-audit.md) for the inventory.

## Engineering workflow

- Write the product name as `seporsee` in user-facing copy. Use the [documentation index](docs/README.md) to locate specifications, verification commands, and module entry points.
- Write technical documentation in English. Apply the [implementation standards](docs/engineering/implementation-standards.md) to each slice and preserve Indonesian product language.
- Check `git status --short --branch` and the assigned branch before editing. Rafi, Melia, and Hasan push to `rafi`, `melia`, and `hasan` respectively, then open PRs into `development`. The maintainer reviews contributor PRs and is the only person authorized to merge into `development` or `main`. Only the maintainer opens promotion PRs from `development` into `main`. After bootstrap, both integration branches accept changes through PRs.
- After each verified logical unit, stage only the task's files, inspect the staged diff, and commit locally before continuing. Local commits are part of authorized implementation work. Keep unrelated edits and incomplete work out of each commit. Push or open PRs only when authorized. Commit under the human contributor's Git identity. Never add an AI co-author. Add Rafi as a co-author to individual commits he substantively co-wrote. Use the [GitHub trailer in the team guide](docs/engineering/team-git.md#atribusi-commit).
- At task start and before closing each task, run `git status --porcelain=v1 --untracked-files=all` in the task worktree. Close a task as complete only after verification, the local commit, and a status command that exits successfully with no output. Report the final commit SHA and worktree status. If pre-existing edits prevent a clean result, preserve them and use a separate clean worktree when possible, or report the task as blocked. Never discard, stash, ignore, or commit unrelated edits to make the status pass. See the [worktree check](docs/engineering/team-git.md#cek-worktree-sebelum-menutup-tugas).
- Document public interfaces, domain invariants, units, and non-obvious constraints close to the code. Use descriptive identifiers and update the documentation index when adding or moving an entry point.
- Inspect the relevant files and conventions before proposing changes. Use relevant verified skills for substantive work and OpenSpec for significant features, architecture changes, and behavior changes.
- Consult primary documentation for frameworks, packages, and commands. Keep changes small, reversible, and verifiable. Record commands and actual results. Preserve assertions, warnings, and quality thresholds when fixing failures.
- Update the relevant documentation in the same change. Keep the bootstrap audit current when agent rules, skills, plugins, hooks, or MCP configuration change. Update the matching spec, workflow, or product documentation when a change affects behavior, setup, or verification.
- Keep module boundaries and API contracts explicit. Isolate domain logic from UI where practical. Share packages and introduce abstractions when there is concrete reuse. Cover loading, failure, and recovery in user flows.
- For UI work, follow the [interaction guidelines](docs/engineering/ui-interaction-guidelines.md). Use accessible labels, reserve tooltips for secondary help, and choose undo or confirmation according to the action's impact. Record applicable accessibility and recovery checks in the PR.
- Preserve user files and get explicit approval before destructive actions. Keep credentials, private keys, tokens, and real customer data out of version control.

## Language and locale

Use natural Bahasa Indonesia for product UI, onboarding, validation, notifications, emails, and backend-generated user messages. Use `id-ID` and `Rp` where applicable. Use `Asia/Jakarta` as the default business time zone and preserve the user's time zone where relevant. Keep code and API identifiers stable. Maintain approved terminology in `docs/product/glossary.md` once terms are agreed. See the [language and locale policy](docs/product/language-and-locale-policy.md).

## Node.js, TypeScript, Flutter, and Dart

- Use pnpm exclusively for Node.js and TypeScript. Use one root `package.json`, `pnpm-workspace.yaml`, `pnpm-lock.yaml`, and shared dependency installation. Run installs from the root. Declare JS and TS apps and libraries as workspace members and use the workspace protocol for internal dependencies.
- Keep Flutter and Dart dependency management in Pub and its own manifests. Review the [monorepo dependency policy](docs/engineering/monorepo-dependency-policy.md) before creating the workspace.
- After editing implementation code in a Dart file under `lib/`, find the relevant running app with Dart MCP using `dtd`, `list_running_apps`, or `vm_service`. Use `hot_reload` for UI and simple method changes. Use `hot_restart` for changes to core logic, state initialization, global or static state, or `main()`. Skip this check for files outside `lib/`, edits limited to comments, documentation, or whitespace, and when no relevant app is running. [Official Flutter rule](https://github.com/flutter/agent-plugins/blob/main/rules/flutter-hot-reload.md)

## Backend seporsee

- For work under `api/` or Android integrations that depend on the backend, read the [backend index](docs/engineering/backend/README.md) and the [seporsee-backend skill](.agents/skills/seporsee-backend/SKILL.md). Use the accepted [stack ADR](docs/decisions/0001-backend-stack.md) and the OpenSpec contract for the affected behavior.
- Keep TypeScript/Fastify contracts and domain logic independent of hosting configuration. Validate at the HTTP boundary, authorize ownership on the server, and keep provider credentials in the server environment. Test PostgreSQL and S3 interoperability before switching a provider.
- Require OpenAPI and Swagger UI, automated tests and applicable security checks, and a manual acceptance record for each API operation. Protect operator docs on hosted environments. Follow the [API testing contract](docs/engineering/backend/api-testing.md).
- Split growing features by responsibility within the owning domain. Keep HTTP routes, business operations, database access, and provider adapters independently reviewable. Follow the [module layout](docs/engineering/backend/architecture.md#fastify-and-module-boundaries) when a slice adds them.
- Follow the [auth](docs/engineering/backend/auth.md), [media](docs/engineering/backend/storage.md), and [backend verification](docs/engineering/backend/quality.md) guides for affected work. Record results separately for injected tests, local integrations, and live staging checks. Use [deployment evidence](docs/engineering/backend/deployment.md) before claiming production readiness.

## Security, testing, and delivery

- Follow the [security baseline](docs/engineering/security-baseline.md). Validate external inputs server side, enforce least privilege, and threat-model sensitive features.
- Add tests at the right boundaries for behavior changes. Cover unit, integration, and critical end-to-end flows, including validation failures, authorization, locale formatting, accessibility, and responsive behavior where applicable. Use Flutter widget tests when appropriate. Keep tests deterministic and independent of production services.
- Use descriptive, atomic commits and pull requests with review. Run applicable [quality gates](docs/engineering/quality-gates.md) before delivery. Update documentation for behavior or architecture changes and plan rollback and migration safety. Get explicit approval before rewriting shared history.
