# 001 落地规格驱动开发 / Adopt Spec-Driven Development

> 状态 / Status: Implemented
> 负责人 / Owner: @1827405153
> 关联 / Links: PR #2（本 PR）
> 分支 / Branch: `chore/sdd-workflow`

## 1. 背景 / Context

**中文**：仓库已经有 README、AGENTS.md、CI 与单元测试，但「为什么做、做到什么程度算完成」仍散落在对话记录和提交信息里。AI agent 在没有明确验收标准时容易自行发挥，导致返工和隐性假设。

**English**: The repository already has a README, AGENTS.md, CI and unit tests, but intent and acceptance criteria still live in chat logs and commit messages. Without explicit specs, AI agents improvise and produce rework.

## 2. 目标 / Goals

**中文**：把「先规格、后实现」固化成仓库流程——每个改动都有 `spec / plan / tasks` 三件套，验收标准可测，PR 必须链接规格，CI 自动校验，人只审意图。

**English**: Make "spec first, code second" an enforced workflow: every change carries spec/plan/tasks, acceptance criteria are testable, PRs link the spec, CI validates the structure, and humans review intent instead of code.

## 3. 非目标 / Non-goals

- 不引入 GitHub Spec Kit CLI 或其他外部工具链 / No external SDD toolchain or CLI.
- 不做改动分级，所有改动同一标准 / No tiering: one process for every change.
- 不做代码自动生成（spec-as-source）/ No code generation from specs.
- 不改动游戏运行时代码 / No changes to runtime game code in this spec.

## 4. 验收标准 / Acceptance Criteria

- **AC-1**：仓库根目录存在 `constitution.md`，包含 6 个双语章节，且写明「无规格不实现」。
- **AC-2**：`specs/` 下有 `README.md` 与 `templates/{spec,plan,tasks}.md` 三份模板。
- **AC-3**：CI 新增 `规格检查` 任务，校验三件套、章节、AC、任务与 PR 引用。
- **AC-4**：PR 模板要求填写 spec 链接与验收标准确认。
- **AC-5**：`AGENTS.md` 新增 SDD 章节，明确「无 spec 不实现」与提交/PR 要求。
- **AC-6**：`docs/ADDING-A-PROJECT.md` 要求新增作品先建 spec 目录。
- **AC-7**：本地与 CI 都能运行 `python3 .github/scripts/check_specs.py`，且通过。
- **AC-8**：每个规格目录包含 `design.md`（详细设计），CI 校验其二级章节数量并引用 `AC-N`。
- **AC-9**：PR 标题遵循 `[项目名][类型] 描述`；公共改动用 `[Shared]` 或 `[Repo]` 前缀。

## 5. 影响面 / Impact

- 影响所有后续 PR 与贡献者流程。
- 不改变任何游戏行为，不影响现有测试。
- 新增一个 CI required check，需要在分支保护里勾选。

## 6. 开放问题 / Open Questions

- [x] Q-1：是否引入 Spec Kit CLI？→ 否，自建轻量模板，保持零依赖。
- [x] Q-2：是否按改动大小分级？→ 否，统一标准；极简 spec 允许只有 4 行。
- [x] Q-3：目录用 `specs/` 还是 `docs/specs/`？→ `specs/`，作为顶层事实源。
- [x] Q-4：PR 形态？→ 一个 PR 内先 spec 提交、再实现提交；大改动可拆两个 PR。
