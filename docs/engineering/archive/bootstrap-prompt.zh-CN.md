# 印度尼西亚初创项目工程环境初始化
## Codex 主执行提示词（简体中文）

**文档用途：** 在正式开发应用功能之前，为一个全新的印度尼西亚初创项目安装并验证完整的基础 Agent Skills、Codex 插件和工程工作流。

**目标 Agent：** 具备终端访问能力的 OpenAI Codex CLI 或 Codex App。

**项目状态：** Greenfield（全新项目）。仓库可能为空。不得假设已经存在应用源代码、产品需求、基础设施或业务规则。

**语言规则：**
- 本提示词和工程指令使用简体中文。
- 产品面向印度尼西亚用户。
- 所有面向用户的产品内容默认必须使用印度尼西亚语（Bahasa Indonesia），除非项目负责人明确要求其他语言。
- 技术标识符、代码符号、包名、API 字段名、提交信息和源代码注释可以使用英文。
- 内部工程文档默认可以使用英文；产品需求和业务文档应保留准确的印度尼西亚业务术语。

**不可妥协的要求：** 本文档第 3 部分明确列出的每一个必需 Skill 和插件都必须安装并验证。不得让用户从中任选，不得将必需项标记为可选，也不得以“暂时用不到”为理由跳过。Conditional（条件性）Skill 不属于本次强制基础清单，单独列在文档末尾。如果某项因真实的平台限制而无法安装，必须标记为 `BLOCKED`，说明准确原因，不得谎称安装成功。

---

# 第 1 部分 - 执行约定

你现在担任初创公司的高级工程效能与开发环境负责人。当前任务是搭建开发工作流基础设施，而不是开发产品功能。

## 1.1 当前目标

严格按顺序完成：

1. 检查操作系统、Shell、仓库根目录、Git 状态、Codex 版本、Node.js 版本、pnpm 版本、Flutter/Dart 是否可用，以及当前项目文件。
2. 确认当前目录确实是目标项目根目录。如果无法明确确认，停止并询问正确目录。
3. 安装第 3 部分列出的全部必需 Skill 包和 Codex 插件。
4. 使用第 4 部分的流程逐项验证安装。
5. 阅读已安装 Skill 的说明，并记录 Skill 名称、路径，以及可获取的版本或 Git commit。
6. 根据第 6 部分创建或更新项目根目录的 `AGENTS.md`。保留用户已有规则，合并内容，不得直接覆盖。
7. 检查旧版 OpenSpec 文件后，为 Codex 初始化 OpenSpec。
8. 创建第 7 部分规定的初始化审计报告。
9. 完成后停止。不得开发产品功能，不得创建正式生产后端或前端，不得安装应用运行时依赖。

## 1.2 禁止虚报完成状态

只允许使用以下状态：

- `PASS`：命令已执行，且独立验证成功。
- `FAIL`：安装或验证已经执行，但失败。
- `BLOCKED`：外部前置条件、权限、不支持的平台或 Codex 能力限制导致无法完成。
- `NOT STARTED`：尚未尝试。
- `NOT APPLICABLE`：仅用于确实不相关的条件性项目，绝不能用于必需基础项目。

以下情况不得标记为 PASS：

- 只是打印了安装命令。
- 只克隆了仓库，但 Skill 没有注册。
- 只添加了 Marketplace，但插件没有安装。
- 插件已安装，但 Codex 中查不到。
- Skill 目录存在，但缺少 `SKILL.md` 或文件不可读。
- 命令返回成功，但 Agent 无法发现该 Skill。
- 只在 `AGENTS.md` 中提到工具，却没有真正安装。

如果安装失败，必须尝试该项目官方文档提供的恢复方式。不得悄悄用无关 Skill 替代。

## 1.3 安全执行规则

- 不得删除、覆盖或重置用户文件。
- 不得执行破坏性清理命令。
- 不得删除已有的 `node_modules`、锁文件、`.git` 或项目文件。
- 不得自动修改用户的全局 Shell 配置或 PATH。
- 除非官方安装流程确实要求且用户已授权，否则不得安装全局包。
- 执行可能删除或重写 OpenSpec 文件的初始化命令之前，必须先检查受影响路径。若涉及用户数据或旧文件，先列出准确变更并请求批准。
- 不得在日志或报告中泄露 Secret、Token、`.env` 内容、私钥或凭据。
- 不得将源代码或 Secret 上传到外部服务。
- 当前阶段不得安装应用依赖。Skill 工具本身可以按本文规定使用 `pnpm dlx` 和 Codex 插件安装机制。

---

# 第 2 部分 - 项目背景与不可妥协的架构约束

## 2.1 初创项目背景

这是一个印度尼西亚初创项目。最终产品必须适合印度尼西亚用户、当地业务流程和印度尼西亚商业术语。

除非项目负责人另有要求，默认遵守：

- 产品主要语言：Bahasa Indonesia。
- Locale：`id-ID`。
- 显示金额时使用印度尼西亚卢比（IDR / `Rp`）。
- 默认业务时区：`Asia/Jakarta`。如果产品支持不同地区或用户时区，不得将所有时间逻辑硬编码为该时区。
- 页面标题、导航、表单、验证提示、空状态、通知、错误信息、引导流程和确认对话框均使用自然、准确的印度尼西亚语。
- 避免生硬的机器翻译。
- 适当考虑移动优先体验、印度尼西亚常见设备和网络条件。
- 设计低带宽场景下的加载、重试和故障恢复体验。
- 不得自行假设法律、税务、支付、隐私或监管要求。实现受监管业务前，必须研究并记录适用的印度尼西亚法规。

## 2.2 Monorepo 与 Node.js 统一依赖目录：必须使用 pnpm

项目负责人明确要求：Web 前端和 Node.js 后端共用一个 JavaScript/TypeScript 依赖安装环境，并且 Node.js 项目始终使用 **pnpm**。

这是强制架构约束：

- JavaScript/TypeScript 项目必须使用 pnpm，不得改用 npm、Yarn 或 Bun。
- 仓库根目录必须有一个统一的 `package.json`。
- 使用 pnpm Workspaces 管理 Web 前端、Node.js 后端和共享 TypeScript 包。
- 仓库根目录必须有一个 `pnpm-workspace.yaml`。
- 只保留一个根锁文件：`pnpm-lock.yaml`。
- 依赖安装必须从仓库根目录执行。
- 统一使用根目录的 `node_modules/` 作为共享依赖解析入口。
- 不得在 `apps/web`、`apps/api` 或 `packages/*` 中单独执行依赖安装。
- 不得为前端、后端或共享 TypeScript 包建立独立的依赖安装树。
- 内部包通过 Workspace 协议互相引用。
- 共享 TypeScript 类型、工具、验证 Schema、API 契约和配置应放在明确的 Workspace 包中，但只有确实有复用价值时才创建。
- 不得为同一 JavaScript/TypeScript Workspace 创建多个锁文件。
- 所有 Node.js 依赖管理、脚本和安装说明都必须使用 pnpm。

推荐的未来目录结构，最终仍须根据产品需求确认：

```text
repository/
  AGENTS.md
  package.json
  pnpm-workspace.yaml
  pnpm-lock.yaml
  .npmrc
  node_modules/
  apps/
    web/                 # React + TypeScript（如果需要 Web 前端）
    api/                 # Node.js + TypeScript（如果需要 API 服务）
  packages/
    shared/              # 共享类型和工具，仅在确有必要时创建
    config/              # 共享 TypeScript/Lint 配置，仅在确有必要时创建
  mobile/
    flutter_app/         # Flutter/Dart 应用（如果产品需要移动端）
  docs/
  openspec/
```

为了让 pnpm 使用扁平、统一的 Node.js 依赖目录，应在确认当前 pnpm 版本支持后配置根目录 `.npmrc`：

```ini
node-linker=hoisted
```

如果当前 pnpm 版本的行为与此配置不同，必须先阅读 pnpm 官方文档并通过实际安装验证。不得声称实现了单一根目录结构，却没有检查文件系统。

重要技术区别：

- 一个共享根 `node_modules/` 适用于 JavaScript/TypeScript Workspace。
- Flutter/Dart 使用 Dart Pub 和 Pub Cache，不属于 `node_modules/`。
- Flutter 项目使用 `pubspec.yaml` 和 `pubspec.lock`。
- Flutter 可以与 Node.js 项目放在同一个 Monorepo 中，但不得把 Flutter 依赖安装进 Node.js 依赖树。
- 不得因为已经安装 Flutter Skills，就擅自认定产品一定需要 Flutter 客户端。

创建正式 Monorepo 前，必须检查 pnpm 官方 Workspace 和 `node-linker=hoisted` 文档，并在仓库根目录验证。目标是 Node.js/TypeScript 使用一个共享根依赖目录，不允许前后端分别安装依赖。

**Node.js 包管理器永久规则：只使用 pnpm。**
- 安装：`pnpm install`
- 添加依赖：`pnpm add <package>`
- 添加开发依赖：`pnpm add -D <package>`
- 执行脚本：`pnpm <script>`
- 临时 CLI：优先使用 `pnpm dlx <package> ...`
- 不得使用 `npm install`、`npm i`、`npx`、`yarn` 或 `bun`。
- 不得为了方便而临时切换包管理器。

## 2.3 当前初始化阶段不决定最终技术栈

在没有产品需求和书面决策之前，不得擅自决定最终数据库、ORM、云服务商、认证服务、支付服务、部署平台或后端框架。

当前已经确定的技术约束只有：
- Node.js/TypeScript 使用 pnpm Workspaces。
- Web 与 API 共用一个根依赖目录。
- Flutter Skills 和 Dart Skills 现在必须安装，但是否开发 Flutter 客户端仍由产品需求决定。

如果负责人确认需要 Web/API，React + TypeScript 和 Node.js + TypeScript 可以作为候选方向，但当前初始化阶段不得擅自创建应用。

---

# 第 3 部分 - 必须安装的 Skill 与插件清单

本部分的每个项目都必须安装并验证。安装前先阅读对应官方仓库当前的说明，因为命令和仓库结构可能发生变化。

## 3.1 核心工作流与规格驱动开发

### A. OpenSpec

- 仓库：https://github.com/Fission-AI/OpenSpec
- 文档：https://openspec.dev/
- 安装说明：https://github.com/Fission-AI/OpenSpec/blob/main/docs/installation.md
- 用途：规格驱动开发。通过可审查的 Specification、Change Proposal、Tasks、Verification 和 Archive 工作流，在实现之前明确需求与变更。
- 必须状态：CLI 已安装、项目已为 Codex 初始化、版本已验证。

Windows PowerShell 安装：

```powershell
irm https://openspec.dev/cli/install.ps1 | iex
```

验证：

```powershell
openspec --version
openspec init --help
```

必须从当前 CLI 的 `openspec init --help` 中读取准确的 Codex 工具标识，不得猜测。初始化前检查旧版文件。如果初始化会删除或覆盖用户数据，先请求批准。

### B. Superpowers

- 仓库：https://github.com/obra/superpowers
- 用途：结构化工程工作流，包括头脑风暴、计划、TDD、调试、代码审查和有纪律的实现。
- 必须状态：Codex 插件已安装并可发现。

Codex CLI：

1. 打开 `/plugins`。
2. 搜索 `Superpowers`。
3. 安装官方 Superpowers 插件。
4. 如有需要，重启或重新加载 Codex。
5. 验证插件和 Skills 均可被发现。

不得使用第三方 Fork 替代官方插件。

### C. Addy Osmani Agent Skills - 完整包

- 仓库：https://github.com/addyosmani/agent-skills
- 文档：https://github.com/addyosmani/agent-skills#readme
- Codex 配置：https://github.com/addyosmani/agent-skills/blob/main/docs/codex-setup.md
- 用途：覆盖软件交付生命周期，包括需求、规划、实现、测试、调试、审查、安全、性能、可访问性、CI/CD、文档、可观测性和发布。
- 必须状态：当前仓库版本中的全部 Skill 均已安装并可发现。

优先使用原生 Codex 插件安装方式（需要兼容版本的 Codex CLI）：

```powershell
codex plugin marketplace add addyosmani/agent-skills
codex plugin add agent-skills@agent-skills
codex plugin list
```

验证插件出现在 `codex plugin list` 中。随后检查仓库当前 README 和插件 Manifest，确认完整 Skill 数量与目录。不得依赖旧版本数量。

当前文档中的 Skill 名称包括以下项目。必须与当前仓库核对；如果仓库中还有其他 Skill，也必须安装，不得只安装下面的子集。

| Skill | 用途 |
|---|---|
| `using-agent-skills` | 将任务路由到正确 Skill，并建立统一的使用规则。 |
| `interview-me` | 一次一个问题地进行结构化需求访谈。 |
| `idea-refine` | 将早期想法整理为完整方案。 |
| `spec-driven-development` | 在实现前建立产品和工程规格。 |
| `constraint-driven-development` | 定义质量约束并将其变成可执行检查。 |
| `planning-and-task-breakdown` | 将规格拆分为有顺序、可验证的任务。 |
| `incremental-implementation` | 通过小型纵向切片逐步实现。 |
| `test-driven-development` | 使用 Red-Green-Refactor 测试驱动流程。 |
| `context-engineering` | 组织 Agent 指令、上下文和辅助工具。 |
| `source-driven-development` | 依据权威文档决定框架和库的使用方式。 |
| `doubt-driven-development` | 通过对抗性审查挑战高影响决策。 |
| `frontend-ui-engineering` | 设计组件架构、Design System、响应式界面和可访问性。 |
| `api-and-interface-design` | 设计稳定 API 契约和模块边界。 |
| `browser-testing-with-devtools` | 使用浏览器 Console、Network 和 Performance 证据进行诊断。 |
| `debugging-and-error-recovery` | 复现、定位、修复错误并防止回归。 |
| `code-review-and-quality` | 对正确性、可维护性、安全性和测试质量进行结构化审查。 |
| `code-simplification` | 在保持行为不变的前提下降低复杂度。 |
| `security-and-hardening` | 应用安全、Secret 管理、输入验证和 OWASP 控制。 |
| `performance-optimization` | 测量并改善运行时和前端性能。 |
| `accessibility-engineering` | 按 WCAG 标准检查并改善可访问性。 |
| `git-workflow-and-versioning` | 建立安全分支、提交和版本管理流程。 |
| `ci-cd-and-automation` | 建立可重复的质量检查与交付流水线。 |
| `deprecation-and-migration` | 安全规划迁移和旧行为移除。 |
| `documentation-and-adrs` | 维护架构决策记录和技术文档。 |
| `observability-and-instrumentation` | 添加结构化日志、指标、追踪和运维信号。 |
| `shipping-and-launch` | 准备发布、分阶段上线、回滚和上线检查。 |

如果当前目录还有其他 Skill，必须一并安装。

### D. Matt Pocock Skills

- 仓库：https://github.com/mattpocock/skills
- 用途：需求澄清、调试、测试驱动开发和 Skill 编写指导。
- 本次必需 Skill：
  - `grill-with-docs`
  - `diagnosing-bugs`
  - `tdd`
- 另外检查当前仓库是否存在 `writing-great-skills`。如果存在且兼容 Codex，则安装；如果不存在，标记为 `NOT FOUND`，并使用下文 Anthropic 官方 `skill-creator` 提供 Skill 编写能力。

先检查当前目录：

```powershell
pnpm dlx skills add mattpocock/skills --list
```

仅在仓库确认存在准确名称后，逐项安装：

```powershell
pnpm dlx skills add mattpocock/skills --skill grill-with-docs -a codex
pnpm dlx skills add mattpocock/skills --skill diagnosing-bugs -a codex
pnpm dlx skills add mattpocock/skills --skill tdd -a codex
```

不得在当前仓库没有对应 Skill 时猜测名称。验证 Codex 项目 Skill 目录中的每个 `SKILL.md`。

### E. Caveman

- 仓库：https://github.com/JuliusBrussee/caveman
- 安装说明：https://github.com/JuliusBrussee/caveman/blob/main/INSTALL.md
- 用途：加强 Coding Agent 的工程纪律，减少不必要的复杂度，并保持实现行为一致。
- 必须状态：作为 Codex 项目 Skill 安装。

```powershell
pnpm dlx skills add JuliusBrussee/caveman -a codex --copy
```

验证 `.agents/skills/` 中存在对应目录，且包含可读取的 `SKILL.md`。

### F. Ponytail

- 仓库：https://github.com/DietrichGebert/ponytail
- 用途：Agent 工作流和质量 Hooks。Hooks 可能自动执行命令，因此启用前必须检查。
- 必须状态：Marketplace 已注册、插件已安装、Hooks 已检查，且信任状态有记录。

```powershell
codex plugin marketplace add DietrichGebert/ponytail
codex plugin add ponytail@ponytail
codex plugin list
```

在信任或启用之前，检查所有已安装 Hooks 及其命令。不得仅因为某个 Hook 随插件提供，就自动执行不熟悉的命令。

## 3.2 前端工程与设计 Skills

### G. Anthropic Frontend Design

- 仓库：https://github.com/anthropics/skills
- Skill 路径：`skills/frontend-design/`
- 用途：构建有辨识度、高质量的前端设计，避免千篇一律的模板效果，并改善视觉层级、字体、布局和交互。
- 必须状态：已安装并验证。

```powershell
pnpm dlx skills add anthropics/skills --skill frontend-design -a codex
```

### H. Vercel Web Design Guidelines

- 仓库：https://github.com/vercel-labs/agent-skills
- Skill：`web-design-guidelines`
- 用途：Web 界面质量、可访问性、性能、响应式行为和 UX 检查。
- 必须状态：已安装并验证。

```powershell
pnpm dlx skills add vercel-labs/agent-skills --skill web-design-guidelines -a codex
```

### I. Accessibility Engineering

- 来源：Addy Osmani Agent Skills 完整包。
- Skill：`accessibility-engineering`
- 用途：基于 WCAG 的可访问性审计和修复。
- 必须状态：由 Addy Osmani 完整包提供，并验证已存在。

### J. Accessibility Engineering Reference

- 来源：https://github.com/addyosmani/agent-skills
- 用途：通过完整包保留可访问性检查清单和参考资料。
- 必须状态：如果安装方式要求额外参考文件，必须验证这些文件存在。

## 3.3 测试与浏览器自动化 Skills

### K. OpenAI Playwright Skill

- 仓库：https://github.com/openai/skills
- Skill 路径：`skills/.curated/playwright`
- 用途：通过 `playwright-cli` 进行浏览器自动化，包括导航、Snapshot、交互、截图和浏览器工作流调试。
- 必须状态：通过 Codex 支持的方式安装，并验证 Skill 可发现。

OpenAI Skills 仓库将 `$skill-installer` 作为精选 Skill 的 Codex 安装方式。仓库 README 也提示其旧插件示例已弃用，因此在未确认兼容性前，不得直接对该仓库使用通用 Skills CLI 命令。

在 Codex 中执行内置安装器：

```text
$skill-installer playwright
```

如果已经安装，则检查并验证现有 `SKILL.md`，不要重复安装。必要时重启 Codex，然后确认 `playwright` 可被发现。

注意：
- 这是通过 `playwright-cli` 执行浏览器自动化的 Agent Skill。
- 它不等于未来项目中的 `@playwright/test` 依赖。
- 当前不得执行 `npm init`、安装 Playwright 应用依赖或创建应用 package Manifest。
- 另一个 `playwright-interactive` Skill 依赖 `js_repl`，且有额外运行时要求，不能替代本次必需的 `playwright` Skill。

### L. Test-Driven Development

- 来源：Addy Osmani Agent Skills 完整包。
- Skill：`test-driven-development`
- 用途：Red-Green-Refactor 和防止回归。
- 必须状态：由 Addy Osmani 完整包提供并验证。

### M. Code Review and Quality

- 来源：Addy Osmani Agent Skills 完整包。
- Skill：`code-review-and-quality`
- 用途：对正确性、可维护性、安全性和测试质量进行结构化审查。
- 必须状态：由 Addy Osmani 完整包提供并验证。

### N. Code Simplification

- 来源：Addy Osmani Agent Skills 完整包。
- Skill：`code-simplification`
- 用途：保持行为不变，同时减少不必要的复杂度。
- 必须状态：由 Addy Osmani 完整包提供并验证。

## 3.4 安全 Skills

### O. Cloudflare Security Audit

- 仓库：https://github.com/cloudflare/security-audit-skill
- Skill：`security-audit`
- 用途：结构化源码安全审计，包括侦察、覆盖率导向的漏洞查找、候选问题验证和基于证据的报告。
- 必须状态：已安装并验证。

使用当前发布方仓库安装：

```powershell
pnpm dlx skills add https://github.com/cloudflare/security-audit-skill --skill security-audit -a codex
```

验证 Skill 已安装，并在使用前检查其安全边界。完整审计工作流仅适用于获得授权的系统。安装 Skill 不代表获得测试第三方系统的授权。

### P. Trail of Bits Security Skills and Plugins

- 仓库：https://github.com/trailofbits/skills
- 用途：安全研究、漏洞检测、审计工作流和安全工具。
- 必须状态：Marketplace 已注册；检查当前 Marketplace 中面向通用软件工程且兼容 Codex 的安全/审计插件，并安装适用项目。

```powershell
codex plugin marketplace add trailofbits/skills
codex plugin list
```

检查 Marketplace 目录和插件 Manifest。根据当前准确标识安装：

```powershell
codex plugin add <exact-plugin-name>@trailofbits
```

不得编造插件名称。记录发现、安装、因与项目无关而排除或因平台兼容性受阻的每个插件。不得安装攻击性工具，也不得对第三方系统执行安全测试。安全工作只能针对本初创公司拥有或明确获准测试的系统。

### Q. Security and Hardening

- 来源：Addy Osmani Agent Skills 完整包。
- Skill：`security-and-hardening`
- 用途：OWASP 应用加固、Secret 管理、身份验证和输入验证。
- 必须状态：由 Addy Osmani 完整包提供并验证。

### R. Preflight Skill

- 仓库：https://github.com/shawnchee/preflight-skill
- 用途：发布前检查和工程就绪度检查。
- 必须状态：已安装并验证。

先检查当前仓库说明，再使用其当前兼容 Codex 的安装命令。若 Skills CLI 方式仍受支持：

```powershell
pnpm dlx skills add shawnchee/preflight-skill -a codex
```

验证仓库中存在有效 Skill，且 Codex 可以发现。

## 3.5 文档与工程治理 Skills

### S. Anthropic Skill Creator

- 仓库：https://github.com/anthropics/skills
- Skill 路径：`skills/skill-creator/`
- 用途：创建、验证和改进可复用 Agent Skills。
- 必须状态：已安装并验证。

```powershell
pnpm dlx skills add anthropics/skills --skill skill-creator -a codex
```

### T. Documentation and ADRs

- 来源：Addy Osmani Agent Skills 完整包。
- Skill：`documentation-and-adrs`
- 用途：架构决策记录（ADR）和技术文档。
- 必须状态：由 Addy Osmani 完整包提供并验证。

### U. Git Workflow and Versioning

- 来源：Addy Osmani Agent Skills 完整包。
- Skill：`git-workflow-and-versioning`
- 用途：安全分支、原子提交和版本历史。
- 必须状态：由 Addy Osmani 完整包提供并验证。

### V. CI/CD and Automation

- 来源：Addy Osmani Agent Skills 完整包。
- Skill：`ci-cd-and-automation`
- 用途：可重复的质量检查、CI 工作流和部署自动化。
- 必须状态：由 Addy Osmani 完整包提供并验证。

### W. Karpathy Guidelines

- 原始社区仓库：https://github.com/multica-ai/andrej-karpathy-skills
- 面向 Codex 的维护版本：https://github.com/duolahypercho/andrej-karpathy-skills
- 用途：编码前先思考、优先简单方案、精确修改、目标导向验证。
- 必须状态：安装 Karpathy 指南 Skill，并验证准确名称和路径。

使用原始社区仓库当前文档中的 Skills CLI 安装方式：

```powershell
pnpm dlx skills add multica-ai/andrej-karpathy-skills --skill karpathy-guidelines -a codex
```

如果仓库迁移或 Skill 标识改变，检查当前 README，并使用维护中的 Codex 版本。除非在线仓库确实存在，否则不得使用旧资料中流传的 `forrestchang/andrej-karpathy-skills` 路径。

## 3.6 Flutter 与 Dart Skills - 必须额外安装

即使第一版产品暂时不包含 Flutter 客户端，本次也必须安装 Flutter 和 Dart Skills，为后续开发做好准备。

### X. 官方 Flutter and Dart Codex Plugin

- 官方文档：https://docs.flutter.dev/ai/get-started
- AI 工具总览：https://docs.flutter.dev/ai/tools
- Marketplace 仓库：https://github.com/flutter/agent-plugins
- 插件：`dart-flutter`
- 发布方：Flutter / Google
- 用途：
  - 官方 Flutter 和 Dart Agent Skills。
  - Dart 和 Flutter MCP Server。
  - SDK 感知型开发辅助。
  - Flutter/Dart 诊断与工作流支持。
- 必须状态：Marketplace 已注册、插件已安装、Codex 可列出插件，MCP Server 健康状态已检查。

```powershell
codex plugin marketplace add flutter/agent-plugins
codex plugin add dart-flutter@dart-flutter
codex plugin list
```

该插件的 MCP Server 使用 Dart 可执行文件。验证：

```powershell
flutter --version
dart --version
dart mcp-server --help
```

如果 MCP Server 不支持 `--help`，检查官方插件 Manifest，并执行文档规定的健康检查。仅仅存在 Dart 可执行文件，不能证明 MCP Server 正常。

官方插件会安装 Skills 和 MCP Server。但它不会自动安装 Flutter 文档中单独提供的项目规则。必须按第 6 部分配置官方 Flutter 规则。

### Y. Official Flutter Agent Skills - 完整包

- 仓库：https://github.com/flutter/skills
- 发布方：Flutter 团队
- 用途：Flutter 开发任务工作流，包括 UI、自适应布局、应用架构、测试及其他 Flutter 工程任务。
- 必须状态：安装当前官方 Flutter Skills 仓库中的全部 Skill，供 Agent 通用使用。

```powershell
pnpm dlx skills add flutter/skills --skill '*' --agent universal --yes
```

验证：
- 命令执行成功。
- `.agents/skills/` 中存在 Flutter Skill 目录。
- 每个已安装 Flutter Skill 都有可读取的 `SKILL.md`。
- 记录当前安装的完整 Skill 名称。
- 不得假设 Skill 目录永久不变，必须以实际安装文件为准。

### Z. Official Dart Agent Skills - 完整包

- 仓库：https://github.com/dart-lang/skills
- 发布方：Dart 团队
- 用途：Dart 专项工作流，例如单元测试、覆盖率、运行时调试、依赖冲突处理、静态分析、代码生成、Pattern Matching 和 FFI。
- 必须状态：安装官方 Dart Skills 仓库中的全部 Skill，供 Agent 通用使用。

```powershell
pnpm dlx skills add dart-lang/skills --skill '*' --agent universal --yes
```

当前文档中的 Skill 包括：

| Skill | 用途 |
|---|---|
| `dart-add-unit-test` | 编写和组织 Dart 单元测试。 |
| `dart-build-cli-app` | 构建 Dart 命令行应用结构。 |
| `dart-collect-coverage` | 收集并报告测试覆盖率。 |
| `dart-setup-ffi-assets` | 配置原生资源和 FFI Build Hooks。 |
| `dart-fix-runtime-errors` | 诊断并修复 Dart 运行时错误。 |
| `dart-generate-test-mocks` | 为依赖生成测试 Mock。 |
| `dart-migrate-to-checks-package` | 将 Matcher 断言迁移到 checks 包。 |
| `dart-resolve-package-conflicts` | 解决 Dart 包依赖冲突。 |
| `dart-run-static-analysis` | 运行静态分析并执行安全的机械修复。 |
| `dart-use-ffigen` | 生成 FFI 绑定。 |
| `dart-use-pattern-matching` | 使用 Dart Pattern Matching 和 Switch Expression。 |

必须根据当前安装目录核对实际 Skill，不得把此表当成永远不变的目录。

### AA. thienqo Flutter Skills - 完整插件

- 仓库：https://github.com/thienqo/flutter-skills
- 用途：广泛的 Flutter/Dart 实践工作流，涵盖应用开发、架构、UI、API、测试、调试、构建和发布等任务。
- 当前仓库介绍称有 41 个 Skill。数量可能变化，必须核对实时目录。
- 必须状态：完整 Codex 插件已安装，并验证插件及全部 Skill。

```powershell
codex plugin marketplace add thienqo/flutter-skills
codex plugin add flutter-skills@flutter-skills
codex plugin list
```

安装后：
- 检查仓库 README 和插件 Manifest。
- 记录当前目录中的全部 Skill 名称。
- 验证 Codex Skill Router 可以发现它们。
- 如果插件已经注册某个 Skill，不要再手动复制一份。
- 官方 Flutter/Dart Skill 源和该额外 Flutter 包是不同来源，必须同时保留，不得互相替代。

## 3.7 必需安装源总表

必需基础来源如下：

1. OpenSpec。
2. Superpowers。
3. Addy Osmani Agent Skills 完整包。
4. Matt Pocock：`grill-with-docs`、`diagnosing-bugs`、`tdd`；仅当实时仓库存在时额外安装 `writing-great-skills`。
5. Caveman。
6. Ponytail。
7. Anthropic `frontend-design`。
8. Vercel `web-design-guidelines`。
9. OpenAI `playwright`。
10. Cloudflare `security-audit`。
11. Trail of Bits 安全/审计 Marketplace 插件。
12. Shawnchee `preflight-skill`。
13. Anthropic `skill-creator`。
14. Karpathy Coding Guidelines 仓库。
15. 官方 Flutter/Dart Codex 插件。
16. 官方 Flutter 完整 Skill 包。
17. 官方 Dart 完整 Skill 包。
18. thienqo Flutter 完整插件。

每个来源都必须在报告中有安装结果和验证证据。如果已经安装，验证后记录 `PASS - already installed`，不必无意义地重复安装。

---

# 第 4 部分 - 安装与验证协议

## 4.1 首先检查环境

安装任何内容之前，先执行只读检查：

```powershell
Get-Location
Get-ChildItem -Force
git status --short --branch
git rev-parse --show-toplevel
codex --version
node --version
pnpm --version
flutter --version
dart --version
where.exe codex
where.exe node
where.exe pnpm
where.exe flutter
where.exe dart
```

某些命令可能不存在。可选可执行文件缺失，不代表整个初始化必须停止。记录结果，并继续不依赖它的安装项目。未经明确授权，不得安装新的 Node.js、Flutter SDK 或 Dart SDK。

每条命令都必须：
- 记录退出码。
- 记录简洁输出。
- 对 Secret 进行脱敏。
- 记录时间和工作目录。
- 有版本时记录版本。

## 4.2 Skills CLI

多个 Skill 来源会使用 Vercel Skills CLI。

- 仓库：https://github.com/vercel-labs/skills
- 命令参考：https://github.com/vercel-labs/skills/blob/main/docs/commands.md

检查：

```powershell
pnpm dlx skills --help
```

必须按照已安装 CLI 版本的官方语法执行。Codex 专用 Skill 优先使用明确的 Codex Target（`-a codex`）；官方 Flutter/Dart Skill 按维护者要求使用 Universal Target（`--agent universal`）。

不得假设 `-a codex` 与 `--agent universal` 完全相同。必须遵循对应源仓库说明。

## 4.3 插件验证

每安装一个 Codex 插件后执行：

```powershell
codex plugin list
```

然后通过当前 Codex CLI 命令或 Codex 插件界面检查插件详情。验证：
- Marketplace 来源。
- 插件标识。
- 安装状态。
- Skill 目录或插件 Manifest。
- 如有 MCP Server，检查配置。
- 是否需要重启或重新加载。
- Agent 是否能够发现 Skill。

仅注册 Marketplace 不代表插件已安装。

## 4.4 Skill 文件验证

对通过 Skills CLI 安装的每个 Skill：

- 确认预期目录存在。
- 确认 `SKILL.md` 存在。
- 读取 YAML Frontmatter。
- 确认存在 `name` 和 `description`。
- 确认文件非空且可读。
- 如果 Skill 依赖 `references/`、`scripts/` 或 `examples/`，检查对应目录。
- 确认 Codex 配置的 Skill 目录包含该 Skill。
- 记录重复名称并明确处理冲突，不得静默覆盖来源。

项目级 Codex Skill 通常检查 `.agents/skills/`。插件提供的 Skill 则检查插件安装信息和 Codex 插件列表。除非发布方明确要求，不得把插件文件复制到 `.agents/skills/`。

## 4.5 重复 Skill 处理

不同来源可能包含名称或用途相近的 Skill，这是正常情况。

规则：
- 保留每个发布方的原始来源。
- 不得让一个 Skill 覆盖另一个 Skill。
- Flutter/Dart 专项任务优先采用官方 Flutter 和 Dart Skill 包。
- 软件交付生命周期工作流优先采用 Addy Osmani 完整包。
- 浏览器自动化优先使用 OpenAI Playwright Skill。
- 发布方明确支持 Codex 时，优先使用其原生插件版本。
- 如果 Codex 对同名 Skill 的解析存在歧义，记录冲突，并在项目级路由规则中明确使用方式。不得修改上游 Skill 内容。

## 4.6 重新加载与最终验证

安装后：
- 如果插件系统要求，重启或重新加载 Codex。
- 再次执行 `codex plugin list`。
- 再次检查所有项目 Skill 路径。
- 让 Codex 列出它实际能够发现的 Skills。
- 使用无副作用的请求测试 Skill 调用，例如让 Agent 解释一个假设 Bug 应该采用哪种工作流。此测试不得修改应用源代码。

---

# 第 5 部分 - 初始化 OpenSpec

必须在仓库根目录为 Codex 初始化 OpenSpec。

执行初始化前：

1. 确认 Git 仓库根目录。
2. 检查是否已经存在 `openspec/`。
3. 检查旧版 OpenSpec 文件，包括旧命令目录、生成标记区块，以及 Codex Home 目录中的 `opsx-*.md` 提示文件。
4. 阅读当前 `openspec init --help`。
5. 从 CLI 帮助中确定准确的 Codex 工具标识。
6. 如果初始化可能删除或重写任何用户数据，列出准确文件并先请求批准。
7. 不得在 Home 目录、临时目录或无关父目录中初始化 OpenSpec。

使用当前文档支持的命令，并替换为已验证的 Codex 标识，例如：

```powershell
openspec init --tools <verified-codex-tool-id>
```

不得原样执行占位符。只能使用安装后 CLI 帮助实际返回的标识。

验证：

```powershell
openspec --version
Get-ChildItem -Force openspec
```

记录生成的目录、安装的 Skills、配置变化和初始化说明。不得猜测初始化器实际创建了什么。

---

# 第 6 部分 - 项目级 Agent 规则

在仓库根目录创建或合并以下规则到 `AGENTS.md`。如果已经存在 `AGENTS.md`，必须保留已有指令并整合，不得删除用户内容。

## 6.1 Agent 工作规则

- 修改前先理解任务。
- 提出变更前先检查相关文件和现有约定。
- 非简单任务必须使用相关已安装 Skill。
- 对重要功能、架构或行为变更使用 OpenSpec。
- 框架和包的决策必须依据官方文档。
- 不得编造 API、配置键、包选项或命令参数。
- 缺少的产品决策会实质影响正确性时，提出一个聚焦的澄清问题。
- 优先采用小型、可回滚、可测试的变更。
- 测试、构建、审计或部署没有实际执行并通过时，不得声称通过。
- 不得通过削弱测试、删除断言、屏蔽警告或无理由修改阈值来隐藏失败。
- 不得提交 Secret、凭据、私钥、Token 或真实客户数据。
- 未经明确批准，不得执行破坏性操作。

## 6.2 印度尼西亚产品语言

- 所有面向用户的产品内容默认使用自然的 Bahasa Indonesia。
- 包括页面标题、导航、表单、字段标签、帮助文本、验证信息、空状态、通知、引导、邮件和交易消息。
- 如果翻译技术术语会降低清晰度，可以保留常见技术词。
- Web、移动端和后端生成的用户消息必须保持术语一致。
- 适用时使用 `id-ID` Locale 格式化。
- 金额 UI 使用 `Rp` 和符合印度尼西亚习惯的数字格式。
- 明确时间策略。`Asia/Jakarta` 是默认业务时区，不代表所有用户都必须使用该时区。
- 不得为了印尼化而翻译代码标识符、API Key、数据库列名、包名或协议字段。
- 产品术语确定后，在 `docs/product/glossary.md` 维护批准过的术语表。

## 6.3 Node.js/TypeScript Monorepo 依赖规则

这是未来 JavaScript/TypeScript 项目初始化的强制规则：

- 一个根 `package.json`。
- 一个根 `pnpm-workspace.yaml`。
- 一个根 `pnpm-lock.yaml`。
- 一个共享根 `node_modules/`。
- 默认使用 pnpm Workspaces。
- 所有 Web、API 和共享 TypeScript 包都必须声明为 Workspace。
- 所有依赖安装命令必须从仓库根目录执行。
- 永远不要在 `apps/web`、`apps/api` 或 `packages/*` 内单独安装依赖。
- 不得创建独立安装的嵌套 Node.js 依赖树。
- 内部共享包使用 Workspace 依赖。
- TypeScript、ESLint、Prettier、测试工具和其他共享开发工具在适当情况下放在根目录。
- 各 Workspace 可以声明自己的 scripts，但依赖安装必须遵守统一根 Workspace 规则。
- Flutter/Dart 依赖不得放入 pnpm Manifest，Flutter 使用 Pub。
- 安装应用依赖前，记录 Workspace 结构，并使用 `pnpm ls -r` 和文件系统检查验证。
- 如果某个依赖确实要求隔离，必须解释原因，并在违反单根依赖规则前获得批准。

## 6.4 架构与代码质量

- 使用清晰的模块边界。
- 在可行时让领域逻辑独立于 UI 框架。
- 在系统边界验证不可信输入。
- 定义明确的 API 契约。
- 避免前端与后端之间的隐式耦合。
- 只有在确实有价值时才创建共享契约包。
- 避免过早抽象和不必要的微服务。
- 依赖注入只有在改善可测试性时才使用，不要为了形式而使用。
- 配置外置，Secret 不进入源码。
- 行为发生变化时添加测试。
- 面向用户的流程必须包含失败状态和加载状态。
- 以可维护和增量交付为目标。

## 6.5 安全基线

- 遵循最小权限原则。
- 将所有外部输入视为不可信。
- 在服务端验证和规范化数据。
- 数据库访问使用参数化方式。
- 如果实现密码认证，使用当前可靠、专门设计的密码哈希算法。
- 不得明文保存密码。
- 根据架构采用安全的 Session/Token 处理。
- 使用环境变量或 Secret Manager 管理 Secret。
- 不得将含真实 Secret 的 `.env` 提交到版本库。
- 严格配置 CORS；携带凭据时不得使用通配符 Origin。
- 对敏感或容易遭受滥用的 Endpoint 实施 Rate Limit。
- 不向客户端泄露 Stack Trace、Secret 或内部基础设施信息。
- 在适当情况下为敏感操作添加审计日志。
- 生产发布前进行依赖和许可证检查。
- 对身份验证、授权、文件上传、支付、个人数据和管理功能进行威胁建模。

## 6.6 测试基线

- 对领域逻辑和工具函数进行 Unit Test。
- 对 API 和持久化边界进行 Integration Test。
- 对关键用户流程进行 End-to-End Test。
- 测试验证失败和授权边界。
- 测试影响产品行为的印度尼西亚 Locale 格式化。
- Web 界面测试响应式布局和可访问性。
- Flutter 在适当边界使用 Widget Test、Unit Test 和 Integration Test。
- 保持测试可重复、确定。
- 普通测试不得依赖线上生产服务。
- 记录准确的测试命令和结果。

## 6.7 Git 与交付

- 使用小型、描述清晰、原子化的提交。
- 未经明确批准，不得重写共享历史。
- 除非明确需要，不得提交生成文件或 Secret。
- 提交前运行相关检查。
- 行为或架构变化时同步更新文档。
- 团队协作使用 Pull Request 和 Code Review。
- 始终考虑回滚和数据库迁移安全。

---

# 第 7 部分 - 必须生成的初始化交付物

完成所有必需安装和检查后，如果文件不存在，则创建以下文件。保留已有内容，不得覆盖用户编写的文档。

```text
docs/
  engineering/
    bootstrap-audit.md
    development-workflow.md
    quality-gates.md
    security-baseline.md
    monorepo-dependency-policy.md
  product/
    language-and-locale-policy.md
```

文档必须简洁、可执行，并与真实环境一致。

## 7.1 `bootstrap-audit.md`

必须包含：

- 日期和时间。
- 仓库根目录。
- 操作系统和 Shell。
- Git 状态。
- Codex 版本。
- Node.js/pnpm 版本。
- Flutter/Dart 版本（如果可用）。
- 每个必需 Skill 来源。
- 准确的已安装插件标识。
- 实际发现的 Skill 名称。
- Skill 路径。
- 验证命令。
- PASS/FAIL/BLOCKED 状态。
- 错误输出（已脱敏）。
- 需要人工执行的操作。
- 重复 Skill 名称及处理方式。
- 版本或兼容性注意事项。

## 7.2 `development-workflow.md`

记录实际安装的工作流：

1. 理解并澄清需求。
2. 对重要变更使用 OpenSpec 提案。
3. 拆分可验证任务。
4. 增量实现。
5. 对行为变更使用 TDD。
6. 根据任务执行 Unit、Integration 和 End-to-End Test。
7. 在相关情况下执行安全、可访问性和性能检查。
8. 审查变更。
9. 更新文档和 ADR。
10. 提交代码并准备发布证据。

只有在验证当前 Codex 版本和 Skill Router 后，才能记录准确的 Skill 调用语法。不得猜测使用 `$`、`@` 或其他符号。

## 7.3 `quality-gates.md`

定义未来应用代码必须通过的检查。需求尚未明确之前，不得编造覆盖率百分比、性能预算或 SLO。未经批准的阈值标记为 `TBD - owner decision required`。

## 7.4 `security-baseline.md`

记录第 6.5 节的安全基线，并列出尚未决定的安全事项。

## 7.5 `monorepo-dependency-policy.md`

记录：
- Node.js 统一根依赖目录。
- 默认 pnpm Workspaces。
- 根 `package.json`。
- 根 `pnpm-workspace.yaml`。
- 根 `pnpm-lock.yaml`。
- 不允许独立安装的嵌套 `node_modules`。
- Flutter 使用独立 Pub 依赖系统。

## 7.6 `language-and-locale-policy.md`

记录 Bahasa Indonesia 产品默认语言、`id-ID` Locale、Rupiah 格式、时区策略和术语治理。

---

# 第 8 部分 - 执行顺序与停止条件

必须严格按以下顺序执行。

## 阶段 0 - 环境与仓库检查

- 检查环境。
- 确认仓库根目录。
- 检查已有文件和项目约定。
- 检查已安装 Skills 和插件，避免无意义地重复安装。
- 生成简短初始清单。

**停止条件：** 如果当前目录无法明确确认是目标项目根目录，询问正确路径。

## 阶段 1 - 安装全部必需 Skill 来源

安装第 3 部分列出的每个来源。不得开始应用开发。

推荐分组：

1. OpenSpec。
2. Superpowers。
3. Addy Osmani 完整包。
4. Matt Pocock 已验证 Skills。
5. Caveman。
6. Ponytail。
7. Anthropic frontend-design 和 skill-creator。
8. Vercel web-design-guidelines。
9. OpenAI Playwright。
10. Cloudflare security-audit。
11. Trail of Bits 安全插件。
12. Shawnchee preflight-skill。
13. Karpathy Guidelines。
14. 官方 Flutter/Dart Codex 插件。
15. 官方 Flutter 完整 Skill 包。
16. 官方 Dart 完整 Skill 包。
17. thienqo Flutter 完整插件。

**停止条件：** 任何必需项目尚未验证时，都不得声称安装完成。某一项失败时，可以继续安装其他独立项目，最后准确报告阻塞项。

## 阶段 2 - Skill 验证

- 验证每个插件。
- 验证每个 Skill 文件。
- 验证 Skill 是否可发现。
- 检查重复项。
- 适用时检查 MCP 启动。
- 重新加载 Codex 并再次检查。

**停止条件：** Marketplace 仅注册但插件未安装，不得标记为 PASS。

## 阶段 3 - OpenSpec 配置

- 检查旧版文件。
- 处理初始化的破坏性风险。
- 在仓库根目录为 Codex 初始化。
- 验证生成文件和 Skill 调用。

**停止条件：** 删除或重写任何旧用户数据前，必须先请求批准。

## 阶段 4 - 项目规则和初始化文档

- 合并根 `AGENTS.md`。
- 创建第 7 部分的六份文档。
- 只记录真实信息。
- 未确认的产品决策保留为 TBD。

## 阶段 5 - 最终报告与交接

提供：
- 已完成安装的摘要。
- 完整 Skill 清单。
- 插件清单。
- 验证证据。
- 失败或阻塞项目。
- 必须由用户手动完成的操作。
- 创建或更新的文件。
- 再次验证环境的准确命令。
- 明确确认本次没有创建应用功能代码，也没有安装应用运行时依赖。

完成后停止，等待项目负责人提供产品说明或下一步指令。

---

# 第 9 部分 - 本次初始化排除的条件性 Skills

除非负责人确认对应技术或需求，否则本次初始化不得安装以下项目：

- PostgreSQL、MySQL、MongoDB、Redis 或特定 ORM 的数据库专项 Skills。
- AWS、Azure、GCP、Cloudflare Deployment 或 Firebase Deployment 的云服务专项 Skills；本文已列出的通用安全 Skill 除外。
- Midtrans、Xendit、Stripe 或其他支付网关专项 Skills。
- Clerk、Auth0、Supabase Auth 等身份认证服务专项 Skills。
- Terraform、Pulumi、Kubernetes 或 Helm 的 IaC 专项 Skills。
- NestJS、Fastify、Express、Hono 等特定后端框架 Skills，直到框架确定。
- 特定前端框架专项 Skills，直到 Web 框架确定；本文已列出的通用前端 Skills 除外。
- Analytics、Marketing Automation、CRM 或 Customer Support 平台专项 Skills，直到平台确定。
- AI/ML 模型训练、向量数据库、RAG 和 LLM Provider 专项 Skills，直到 AI 产品需求明确。

这些排除项不得减少第 3 部分的强制基础清单。

---

# 第 10 部分 - 最终报告格式

完成后，使用简体中文按以下结构报告：

```text
# 初创项目工程环境初始化报告

## 1. 总体状态
PASS / PARTIAL / BLOCKED

## 2. 环境
- 操作系统：
- Shell：
- 仓库根目录：
- Codex：
- Node.js：
- pnpm：
- Flutter：
- Dart：

## 3. 必需安装结果
| 来源 | 是否安装 | 是否验证 | 证据 |
|---|---|---|---|

## 4. 完整 Skill 清单
列出每个已安装 Skill、来源和路径。

## 5. Codex 插件清单
列出每个插件和 Marketplace。

## 6. MCP 验证
列出每个 MCP Server 的真实状态。

## 7. OpenSpec
- CLI 版本：
- Codex 工具标识：
- 是否初始化：
- 生成文件：

## 8. 项目规则和文档
列出所有创建或更新的文件。

## 9. 失败和阻塞
解释每个未解决项目及下一步准确操作。

## 10. 最终确认
确认：
- 所有必需 Skill 来源都已尝试安装。
- 每个成功安装的项目都经过独立验证。
- 没有静默跳过必需项目。
- 已记录 pnpm 单根 Node.js 依赖规则。
- 已记录印度尼西亚语产品语言规则。
- 没有创建应用功能代码或安装应用运行时依赖。
```

只要有任何必需安装仍为 `FAIL`、`BLOCKED` 或未验证，就不得报告 `PASS`。存在未完成的必需项目时，使用 `PARTIAL`。

---

# 官方来源登记表

执行时必须重新检查以下官方来源的最新说明。

## 核心与工作流

- OpenSpec：https://github.com/Fission-AI/OpenSpec
- OpenSpec 安装说明：https://github.com/Fission-AI/OpenSpec/blob/main/docs/installation.md
- Superpowers：https://github.com/obra/superpowers
- Addy Osmani Agent Skills：https://github.com/addyosmani/agent-skills
- Addy Osmani Codex 配置：https://github.com/addyosmani/agent-skills/blob/main/docs/codex-setup.md
- Matt Pocock Skills：https://github.com/mattpocock/skills
- Caveman：https://github.com/JuliusBrussee/caveman
- Caveman 安装说明：https://github.com/JuliusBrussee/caveman/blob/main/INSTALL.md
- Ponytail：https://github.com/DietrichGebert/ponytail

## 前端、测试、安全与文档

- Anthropic Skills：https://github.com/anthropics/skills
- Vercel Agent Skills：https://github.com/vercel-labs/agent-skills
- Vercel Skills CLI：https://github.com/vercel-labs/skills
- OpenAI Skills：https://github.com/openai/skills
- OpenAI Playwright Skill：https://github.com/openai/skills/tree/main/skills/.curated/playwright
- Cloudflare Security Audit：https://github.com/cloudflare/security-audit-skill
- Trail of Bits Skills：https://github.com/trailofbits/skills
- Preflight Skill：https://github.com/shawnchee/preflight-skill
- Karpathy Guidelines：https://github.com/multica-ai/andrej-karpathy-skills

## Flutter 与 Dart

- Flutter AI 总览：https://docs.flutter.dev/ai
- Flutter AI 工具：https://docs.flutter.dev/ai/tools
- Flutter AI 配置：https://docs.flutter.dev/ai/get-started
- 官方 Flutter Agent Plugins：https://github.com/flutter/agent-plugins
- 官方 Flutter Skills：https://github.com/flutter/skills
- 官方 Dart Skills：https://github.com/dart-lang/skills
- 额外 Flutter Skills：https://github.com/thienqo/flutter-skills

## 标准与包管理

- Agent Skills 标准：https://agentskills.io/
- pnpm Workspaces：https://pnpm.io/workspaces
- pnpm Settings / `node-linker`：https://pnpm.io/settings#node-linker
- Flutter 文档：https://docs.flutter.dev/
- Dart 文档：https://dart.dev/

---

# 主执行命令

现在将本文档作为实际操作清单执行，而不是仅仅解释配置方法。

从阶段 0 开始。安装第 3 部分的全部必需 Skill 来源。逐项验证每个安装结果。创建并合并项目规则和初始化文档。安全地初始化 OpenSpec。不得省略必需项目来节省时间。没有命令输出和验证证据，不得声称成功。

如果某个必需来源发生变化，先检查其官方最新文档，再调整命令，同时保留安装完整目标 Skill 包的要求。如果来源不可用，记录阻塞原因并继续其他独立项目。绝不伪造 Skill 名称、插件标识、安装结果或验证结果。

**最终强制规则：只要涉及 Node.js、JavaScript 或 TypeScript 的依赖管理，一律使用 pnpm。不得使用 npm、npx、Yarn 或 Bun。所有 Node.js/TypeScript Workspace 必须遵守统一根依赖目录要求。**
