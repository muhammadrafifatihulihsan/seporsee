# Bootstrap audit

**PARTIAL** · Backend skill inventory rechecked 2026-12-06 WIB

17 of 18 original bootstrap sources were verified. The initial baseline contained 164 upstream skill files, with 41 standalone skills and 123 skills in 13 native plugin packages. The repository also has a project-authored backend skill.

The [backend readiness inventory](skill-inventory.md) records a separate review of 13 sources and verifies 81 bundles: 41 in the pinned Flutter plugin, 26 additional tracked standalone skills, and 14 workspace-only skills. An inventory cleanup retired 67 overlapping Flutter variants and kept the official skills and pinned Flutter plugin as the primary sources. Cloudflare Security Audit remains excluded for its exploit reproduction workflow. Use the defensive review guidance in the inventory.

Every agent session starts with `python -B .agents/verify-skills.py --bootstrap` from the active worktree. In the current checkout it checks 1,111 tracked skill and plugin files, then verifies the 81 pinned bundles. In a clean checkout, it installed 14 workspace-only skills, restored a missing skill file, and preserved an intentional local edit. See the [required agent startup workflow](development-workflow.md#agent-tooling).

During the initial audit, Git 2.56.0.windows.2 reported `main` with no commits and no remotes. The owner approved local Git initialization and confirmed the PRD as the product reference.

| Environment | Verified value |
|---|---|
| OS and shell | Windows 10.0.22631 · Windows PowerShell 5.1.22621.2506 |
| Codex | 0.170.0 during initial audit |
| Node.js and pnpm | v26.13.0 · 12.16.1 |
| Skills CLI | 1.10.0 via `pnpm dlx skills` |
| Flutter SDK | 3.47.9 · framework `c197ca5199` · `user-branch` |
| Dart SDK and MCP | 3.13.7 · MCP 1.2.2 |
| OpenSpec | 1.16.1 · `codex` target · `core` profile |

Git initially returned exit 128 because the directory was not yet a repository. `git init`, `git rev-parse --show-toplevel`, and `git status --short --branch` subsequently returned 0 from this root.

## Required sources

The initial setup requirements are preserved in the [original bootstrap prompt](archive/bootstrap-prompt.zh-CN.md). Use the current inventory below for installed packages and the [development workflow](development-workflow.md) for setup conventions.

| # | Source | Status | Where to find it | Verification |
|---|---|---|---|---|
| 1 | OpenSpec | PASS | CLI and project `.agents/skills/` | OpenSpec 1.16.1, six generated skills, and a read-only routing test |
| 2 | Superpowers | PASS | Repo plugin `superpowers@seporsee` | 7.0.1, 15 skills |
| 3 | Addy Osmani | PASS | Repo plugin `agent-skills@seporsee` | 0.6.19, all 26 skills including the required accessibility, TDD, review, security, and governance skills |
| 4 | Matt Pocock | PASS | Project `.agents/skills/` | `diagnosing-bugs`, `grill-with-docs`, and `tdd`. The conditional `writing-great-skills` was absent upstream |
| 5 | Caveman | PASS | Project `.agents/skills/caveman/` | `caveman` skill-only installation |
| 6 | Ponytail | PASS | Repo plugin `ponytail@seporsee` | 5.3.3, six skills, three hooks with verified `untrusted` status |
| 7 | Anthropic Frontend Design | PASS | Project `.agents/skills/frontend-design/` | Source compared and skill discovered |
| 8 | Vercel Web Design Guidelines | PASS | Project `.agents/skills/web-design-guidelines/` | Source compared and skill discovered |
| 9 | OpenAI Playwright | PASS | Project `.agents/skills/playwright/` | Curated skill discovered and `pnpm dlx @playwright/cli --help` passed |
| 10 | Cloudflare Security Audit | BLOCKED | Uninstalled | The complete workflow includes automated penetration testing and vulnerability reproduction |
| 11 | Trail of Bits | PASS | Eight repo `@seporsee` bundles from Trail of Bits | Ten bundled skills |
| 12 | Shawnchee Preflight | PASS | Project `.agents/skills/production-checklist/` | Publisher skill `production-checklist` |
| 13 | Anthropic Skill Creator | PASS | Project `.agents/skills/skill-creator/` | Anthropic copy and support files verified |
| 14 | Karpathy Guidelines | PASS | Project `.agents/skills/karpathy-guidelines/` | `karpathy-guidelines` from the original community repository |
| 15 | Official Dart and Flutter plugin | PASS | Repo plugin `dart-flutter@seporsee` | 1.0.8, 25 skills, Dart MCP handshake and 14 tools |
| 16 | Official Flutter standalone pack | PASS | Project `.agents/skills/` | All 10 Flutter skills from `flutter/agent-plugins`, the current destination of `flutter/skills` |
| 17 | Official Dart standalone pack | PASS | Project `.agents/skills/` | All 15 upstream Dart skills |
| 18 | thienqo Flutter Skills | PASS | Repo plugin `flutter-skills@seporsee` | 0.16.0, all 41 skills |

Cloudflare source checked at commit `c1c8a8c1471069fb0e188eeaff69b8e8db6564a8`. [Official source](https://github.com/cloudflare/security-audit-skill).

## Standalone skill inventory

For project sources, each name resolves to `.agents/skills/<name>/SKILL.md`. OpenAI Playwright is installed in `.agents/skills/playwright/` with the curated installer and a project destination. The project copies match the inspected upstream content, including published references, scripts, examples, assets, and agent metadata where present.

| Source | Inspected revision | Skills discovered by Codex |
|---|---|---|
| [Fission-AI/OpenSpec](https://github.com/Fission-AI/OpenSpec) | `OpenSpec 1.16.1` | `openspec-apply-change`, `openspec-archive-change`, `openspec-explore`, `openspec-propose`, `openspec-sync-specs`, `openspec-update-change` |
| [mattpocock/skills](https://github.com/mattpocock/skills) | `58af1d77d729302e277e034758973e42561a63f8` | `diagnosing-bugs`, `grill-with-docs`, `tdd` |
| [JuliusBrussee/caveman](https://github.com/JuliusBrussee/caveman) | `41d4d9afb04a62a4ced3285326998b44895493b1` | `caveman` |
| [anthropics/skills](https://github.com/anthropics/skills) | `6e83444ffacecd38b93d1be8381967de84a427f6` | `frontend-design`, `skill-creator` |
| [vercel-labs/agent-skills](https://github.com/vercel-labs/agent-skills) | `5a37a6329fbad3666c3207392a6a7c0110e92efb` | `web-design-guidelines` |
| [Shawnchee/preflight-skill](https://github.com/Shawnchee/preflight-skill) | `33d8096eea645e3b6b0214562e7e6a5f945b0e51` | `production-checklist` |
| [multica-ai/andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills) | `2c606141936f1eeef17fa3043a72095b4765b9c2` | `karpathy-guidelines` |
| [flutter/agent-plugins](https://github.com/flutter/agent-plugins) | `ff6d472ee66dbed566c4500edee460c94fde0a02` | `flutter-add-integration-test`, `flutter-add-widget-preview`, `flutter-add-widget-test`, `flutter-apply-architecture-best-practices`, `flutter-build-responsive-layout`, `flutter-fix-layout-issues`, `flutter-implement-json-serialization`, `flutter-setup-declarative-routing`, `flutter-setup-localization`, `flutter-use-http-package` |
| [dart-lang/skills](https://github.com/dart-lang/skills) | `20cd17cd8ffb1e4502dbc9facd5bc91f5800aac4` | `dart-add-unit-test`, `dart-build-cli-app`, `dart-collect-coverage`, `dart-fix-runtime-errors`, `dart-generate-test-mocks`, `dart-migrate-to-checks-package`, `dart-resolve-package-conflicts`, `dart-run-static-analysis`, `dart-setup-ffi-assets`, `dart-use-doc-examples`, `dart-use-ffigen`, `dart-use-path-package`, `dart-use-pattern-matching`, `dart-use-primary-constructors`, `dart-write-documentation` |
| [openai/skills](https://github.com/openai/skills) | `49f948faa9258a0c61caceaf225e179651397431` | `playwright` |
| seporsee project | 2026-12-06 WIB | [`seporsee-backend`](../../.agents/skills/seporsee-backend/SKILL.md). Validated as a local skill and referenced by AGENTS.md. |

The backend skill routes to API design, testing, and delivery skills. RanahRasa's engineering skill was inspected for the Flutter–Fastify handoff. The bikinportofoliomu SaaS workspace was inspected for database and verification skills. The [official Supabase PostgreSQL skill](../../.agents/skills/supabase-postgres-best-practices/SKILL.md) is installed and pinned with its supporting references. The previous CLI lock still records the earlier imports.

The [backend skill](../../.agents/skills/seporsee-backend/SKILL.md) and [AGENTS.md](../../AGENTS.md) route endpoint work through Swagger/OpenAPI, automated security and contract checks, and [manual acceptance per operation](backend/api-testing.md).

## Codex plugin inventory

The [repository marketplace](../../.agents/plugins/marketplace.json) exposes 13 local packages under `@seporsee`. Each package contains its skill tree and native runtime files. Developers can read skills directly from the repo or activate plugins in their own Codex profile. Activation, hook permissions, and MCP connections depend on that profile. [Codex repo marketplace documentation](https://developers.openai.com/plugins/build/plugins#enable-or-disable-a-plugin-for-a-repo)

In the Plugins Directory, select **SEPORSEE Project**. For Ponytail's files, open [the local package](../../.agents/plugins/packages/ponytail/skills/). Its catalog name remains, for example, `ponytail:ponytail-help`. Append `skills/<unqualified-name>/SKILL.md` to each package root below for an individual file.

| Plugin and marketplace | Version | Installed root | Discovered skills |
|---|---|---|---|
| `agent-skills@seporsee` · [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) | 0.6.19 | `.agents/plugins/packages/agent-skills` | `agent-skills:accessibility-engineering`, `agent-skills:api-and-interface-design`, `agent-skills:browser-testing-with-devtools`, `agent-skills:ci-cd-and-automation`, `agent-skills:code-review-and-quality`, `agent-skills:code-simplification`, `agent-skills:constraint-driven-development`, `agent-skills:context-engineering`, `agent-skills:debugging-and-error-recovery`, `agent-skills:deprecation-and-migration`, `agent-skills:documentation-and-adrs`, `agent-skills:doubt-driven-development`, `agent-skills:frontend-ui-engineering`, `agent-skills:git-workflow-and-versioning`, `agent-skills:idea-refine`, `agent-skills:incremental-implementation`, `agent-skills:interview-me`, `agent-skills:observability-and-instrumentation`, `agent-skills:performance-optimization`, `agent-skills:planning-and-task-breakdown`, `agent-skills:security-and-hardening`, `agent-skills:shipping-and-launch`, `agent-skills:source-driven-development`, `agent-skills:spec-driven-development`, `agent-skills:test-driven-development`, `agent-skills:using-agent-skills` |
| `dart-flutter@seporsee` · [flutter/agent-plugins](https://github.com/flutter/agent-plugins) | 1.0.8 | `.agents/plugins/packages/dart-flutter` | `dart-flutter:dart-add-unit-test`, `dart-flutter:dart-build-cli-app`, `dart-flutter:dart-collect-coverage`, `dart-flutter:dart-fix-runtime-errors`, `dart-flutter:dart-generate-test-mocks`, `dart-flutter:dart-migrate-to-checks-package`, `dart-flutter:dart-resolve-package-conflicts`, `dart-flutter:dart-run-static-analysis`, `dart-flutter:dart-setup-ffi-assets`, `dart-flutter:dart-use-doc-examples`, `dart-flutter:dart-use-ffigen`, `dart-flutter:dart-use-path-package`, `dart-flutter:dart-use-pattern-matching`, `dart-flutter:dart-use-primary-constructors`, `dart-flutter:dart-write-documentation`, `dart-flutter:flutter-add-integration-test`, `dart-flutter:flutter-add-widget-preview`, `dart-flutter:flutter-add-widget-test`, `dart-flutter:flutter-apply-architecture-best-practices`, `dart-flutter:flutter-build-responsive-layout`, `dart-flutter:flutter-fix-layout-issues`, `dart-flutter:flutter-implement-json-serialization`, `dart-flutter:flutter-setup-declarative-routing`, `dart-flutter:flutter-setup-localization`, `dart-flutter:flutter-use-http-package` |
| `flutter-skills@seporsee` · [thienqo/flutter-skills](https://github.com/thienqo/flutter-skills) | 0.16.0 | `.agents/plugins/packages/flutter-skills` | `flutter-skills:dart-concurrency`, `flutter-skills:dart-language`, `flutter-skills:flutter-accessibility`, `flutter-skills:flutter-ai-integration`, `flutter-skills:flutter-animation`, `flutter-skills:flutter-app-workflow`, `flutter-skills:flutter-architecture`, `flutter-skills:flutter-authentication`, `flutter-skills:flutter-background-execution`, `flutter-skills:flutter-build-release`, `flutter-skills:flutter-ci-cd`, `flutter-skills:flutter-code-review`, `flutter-skills:flutter-dependency-upgrades`, `flutter-skills:flutter-device-testing`, `flutter-skills:flutter-figma-workflow`, `flutter-skills:flutter-in-app-purchases`, `flutter-skills:flutter-localization`, `flutter-skills:flutter-location-maps`, `flutter-skills:flutter-media`, `flutter-skills:flutter-navigation`, `flutter-skills:flutter-networking`, `flutter-skills:flutter-notifications`, `flutter-skills:flutter-observability`, `flutter-skills:flutter-openapi-client`, `flutter-skills:flutter-package-development`, `flutter-skills:flutter-payments-checkout`, `flutter-skills:flutter-performance`, `flutter-skills:flutter-persistence`, `flutter-skills:flutter-platform-integration`, `flutter-skills:flutter-product-analytics`, `flutter-skills:flutter-remote-config`, `flutter-skills:flutter-responsive-layout`, `flutter-skills:flutter-runtime-debugging`, `flutter-skills:flutter-security`, `flutter-skills:flutter-state-management`, `flutter-skills:flutter-testing`, `flutter-skills:flutter-text-rendering`, `flutter-skills:flutter-ui-design`, `flutter-skills:flutter-ui-patterns`, `flutter-skills:flutter-visual-effects`, `flutter-skills:flutter-webview` |
| `ponytail@seporsee` · [DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail) | 5.3.3 | `.agents/plugins/packages/ponytail` | `ponytail:ponytail`, `ponytail:ponytail-audit`, `ponytail:ponytail-debt`, `ponytail:ponytail-gain`, `ponytail:ponytail-help`, `ponytail:ponytail-review` |
| `audit-context-building@seporsee` · [trailofbits/skills](https://github.com/trailofbits/skills) | 2.0.2 | `.agents/plugins/packages/audit-context-building` | `audit-context-building:audit-context-building` |
| `differential-review@seporsee` · [trailofbits/skills](https://github.com/trailofbits/skills) | 1.1.4 | `.agents/plugins/packages/differential-review` | `differential-review:differential-review` |
| `property-based-testing@seporsee` · [trailofbits/skills](https://github.com/trailofbits/skills) | 1.2.3 | `.agents/plugins/packages/property-based-testing` | `property-based-testing:property-based-testing` |
| `semgrep-rule-creator@seporsee` · [trailofbits/skills](https://github.com/trailofbits/skills) | 1.2.6 | `.agents/plugins/packages/semgrep-rule-creator` | `semgrep-rule-creator:semgrep-rule-creator` |
| `sharp-edges@seporsee` · [trailofbits/skills](https://github.com/trailofbits/skills) | 1.1.3 | `.agents/plugins/packages/sharp-edges` | `sharp-edges:sharp-edges` |
| `static-analysis@seporsee` · [trailofbits/skills](https://github.com/trailofbits/skills) | 1.5.1 | `.agents/plugins/packages/static-analysis` | `static-analysis:codeql`, `static-analysis:sarif-parsing`, `static-analysis:semgrep` |
| `spec-to-code-compliance@seporsee` · [trailofbits/skills](https://github.com/trailofbits/skills) | 2.0.2 | `.agents/plugins/packages/spec-to-code-compliance` | `spec-to-code-compliance:spec-to-code-compliance` |
| `supply-chain-risk-auditor@seporsee` · [trailofbits/skills](https://github.com/trailofbits/skills) | 2.0.4 | `.agents/plugins/packages/supply-chain-risk-auditor` | `supply-chain-risk-auditor:supply-chain-risk-auditor` |
| `superpowers@seporsee` · [obra/superpowers](https://github.com/obra/superpowers) | 7.0.1 | `.agents/plugins/packages/superpowers` | `superpowers:brainstorming`, `superpowers:diagnosing-superpowers`, `superpowers:dispatching-parallel-agents`, `superpowers:executing-plans`, `superpowers:finishing-a-development-branch`, `superpowers:receiving-code-review`, `superpowers:requesting-code-review`, `superpowers:subagent-driven-development`, `superpowers:systematic-debugging`, `superpowers:test-driven-development`, `superpowers:using-git-worktrees`, `superpowers:using-superpowers`, `superpowers:verification-before-completion`, `superpowers:writing-plans`, `superpowers:writing-skills` |

The project packages were copied from validated publisher releases. The original marketplace clone revisions matched the inspected publisher versions.
- `agent-skills` · `57d90c8b288b6d87787e6451f24af6e095ef4488`
- `dart-flutter` · `ff6d472ee66dbed566c4500edee460c94fde0a02`
- `flutter-skills` · `af9552b4f24d52c171eac6287b31500965a5b008`
- `ponytail` · `ebd8654c2c627f721eb8f9c0d1bd4090a29f9e10`
- `trailofbits` · `149d7b21f4067765b82e67029730b42d228ef4b4`

The project Superpowers package retains the version supplied by the official marketplace. The publisher checkout was 7.0.2 at inspection time. The installed 7.0.1 package was verified by its manifest, project files, and local Codex plugin and skill discovery.

### Trail of Bits marketplace decisions

Reviewed all 47 manifest entries. The installed defensive plugins appear in the inventory above. Marketplace entries outside that group are listed below.

- **Scope or stack-specific**. `building-secure-contracts`, `burpsuite-project-parser`, `c-review`, `chrome-mcp-troubleshooting`, `code-improver`, `constant-time-analysis`, `culture-index`, `cvss-scoring`, `devcontainer-setup`, `dimensional-analysis`, `dwarf-expert`, `entry-point-analyzer`, `firebase-apk-scanner`, `fp-check`, `gh-cli`, `git-cleanup`, `github-triage`, `goal-prompt`, `let-fate-decide`, `modern-cpp`, `modern-python`, `mutation-testing`, `open-sourcing`, `review-walkthrough`, `rust-review`, `second-opinion`, `trailmark`, `writing-lean-proofs`, `yara-authoring`, `zeroize-audit`.
- **Offensive or vulnerability reproduction capabilities, or broad audit packs containing them**. `agentic-actions-auditor`, `patching-bugs`, `post-patch-validation`, `regression-hunt`, `semgrep-rule-variant-creator`, `testing-handbook-skills`, `variant-analysis`, `vulnerability-triage-brocards`.
- **No Codex-discoverable skill in inspected version**. `insecure-defaults`.

`insecure-defaults` installed successfully during compatibility testing but exposed no Codex skill in version 2.0.3. The test installation was removed and verified absent in the final list.

## Duplicate names and source routing

- The former Flutter skills repository and the official plugin now share the same upstream. The 10 standalone Flutter entries plus 15 standalone Dart entries cover all 25 names in the official plugin. Only the canonical Dart repository supplies the standalone Dart copies. The native plugin preserves the Flutter publisher snapshot under the `dart-flutter:` namespace.
- The 15 shared Dart names are `dart-add-unit-test`, `dart-build-cli-app`, `dart-collect-coverage`, `dart-fix-runtime-errors`, `dart-generate-test-mocks`, `dart-migrate-to-checks-package`, `dart-resolve-package-conflicts`, `dart-run-static-analysis`, `dart-setup-ffi-assets`, `dart-use-doc-examples`, `dart-use-ffigen`, `dart-use-path-package`, `dart-use-pattern-matching`, `dart-use-primary-constructors`, `dart-write-documentation`.
- Anthropic `skill-creator` is present at `.agents/skills/skill-creator/SKILL.md` alongside the built-in Codex skill at `PROFILE/skills/.system/skill-creator/SKILL.md`. Select the project path explicitly when Anthropic is intended.
- For delivery lifecycle workflows, use Addy Osmani as the default and select the Matt Pocock or Superpowers workflow when the task calls for it. Use the OpenAI skill for browser automation. Prefer official Flutter and Dart guidance for SDK-specific work. The thienqo plugin and individual project skills use separate source paths.

## MCP, hooks, and OpenSpec

- The installed Flutter plugin manifest starts `dart mcp-server` with `AGENT_PLUGIN=codex`. Direct JSON-RPC `initialize` and `tools/list` succeeded, and Codex independently reported 14 tools through `mcpServerStatus/list`. MCP does not require an additional login for this local process.
- Ponytail registers three Node.js handlers. `SessionStart` delegates to `ponytail-activate.js`, `SubagentStart` to `ponytail-subagent.js`, and `UserPromptSubmit` to `ponytail-mode-tracker.js`. The manifest and scripts were inspected. Codex `hooks/list` reported all three as `untrusted`. The routing test disabled hooks for its process.
- OpenSpec used the `codex` target from `openspec init --help`. No legacy project OpenSpec files or profile `opsx-*.md` prompts were found. Generated paths include `openspec/config.yaml`, `openspec/specs/.gitkeep`, `openspec/changes/archive/.gitkeep`, `.agents/skills/.openspec-target`, and the six listed OpenSpec skills.
- A read-only ephemeral Codex request selected `$openspec-explore` for a hypothetical state-refactor crash and identified `openspec list --json` as the first step. The request returned exit 0. It produced no project files.
- The Flutter hot reload rule now lives in the root [AGENTS.md](../../AGENTS.md). It retains the `lib/` scope, excluded edits, live-app discovery, and reload versus restart criteria. The initial setup used Flutter's separate rule file layout. The project now uses one persistent instruction file for Codex. [Official Flutter rule](https://github.com/flutter/agent-plugins/blob/main/rules/flutter-hot-reload.md) · [Codex project instructions](https://learn.chatgpt.com/docs/agent-configuration/agents-md).

## Recheck

Run the applicable commands from the Git root. If using Codex native plugins, open **SEPORSEE Project** in the Plugins Directory to verify the local installation. Compare the package list to the marketplace manifest. To recheck OpenSpec without a PowerShell script policy change on Windows, use `openspec.cmd`.

```powershell
git status --short --branch
codex --version
node --version
pnpm --version
flutter --version
dart --version
pnpm dlx skills list --agent codex --json
pnpm dlx @playwright/cli --help
openspec --version
openspec init --help
openspec list --json
dart mcp-server --version
```

The initial Codex audit used the repo-aware app-server `plugin/list`, `skills/list` with `forceReload: true`, `hooks/list`, and Dart MCP tool discovery. It found all 13 `@seporsee` plugins enabled in the tested profile, with 123 bundled skills and 41 standalone skills. Dart MCP reported 14 tools. Ponytail's three hooks reported `untrusted` in that profile. Check runtime state separately for each installation.

## Project files and scope

The shared entry point is `AGENTS.md`. Agent assets live in `.agents/` with the repository marketplace. Client-specific configuration stays local under the patterns in `.gitignore`. The Flutter hot reload rule lives in `AGENTS.md`. `skills-lock.json` records Skills CLI installations, and `openspec/` holds the specification setup.

## Collaboration setup

The [team Git workflow](team-git.md) documents the shared instruction entry point, local commit checkpoints, and branch protections. GitHub Actions checks PR routing from event metadata. CODEOWNERS assigns the repository owner for review. The [documentation index](../README.md) links to current entry points and verification guidance.

Task closure now requires a successful, empty `git status --porcelain=v1 --untracked-files=all` in the task worktree after the last local commit. The [team workflow](team-git.md#cek-worktree-sebelum-menutup-tugas) describes how to preserve edits that belong to other work.

An active repository ruleset reserves merges into `development` for the repository owner through PRs. `main` uses the same access model. The required route check and conversation resolution remain enforced, and CODEOWNERS requests maintainer review. The minimum formal approvals is zero so the maintainer can merge their own PR.

The shared agent policy now calls for on-demand setup of missing, required skills from approved sources. Existing repo skills are used directly. See the [agent setup workflow](development-workflow.md#alat-agen) and [co-author guidance](team-git.md#atribusi-commit).

UI work now follows the [interaction guidelines](ui-interaction-guidelines.md) for contextual help, confirmations, and verification. The guide maps these checks to the existing Flutter and web skills.

Git checkout keeps LF line endings for tracked shell scripts through `.gitattributes`. The seporsee Playwright skill explicitly directs readers to the pnpm command from the repository root.

The client-neutral layout check verified eight representative paths with `git check-ignore --no-index`, including local Codex, Claude, Gemini, Cursor, and Copilot configuration. The workflow's Bash policy passed 12 route cases, including both the accepted and rejected `rafi` author cases. A local Markdown link check resolved 57 paths, and `openspec.cmd list --json` returned an empty change list.

The owner authorized rewriting the initial bootstrap commit into 21 reviewable commits. Their author dates were assigned evenly across 2–4 December 2026 WIB for the reorganized history. The committer dates record when the commits were rewritten.
