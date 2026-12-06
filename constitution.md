# Fighting 宪法 / Constitution

> 本文件定义仓库的长期原则与不可协商的约束。
> This file defines the long-term principles and non-negotiable constraints of this repository.
>
> 修改需通过 PR 并由维护者批准。/ Changes require a pull request approved by the maintainer.
>
> 版本 / Version: 1.0 · 2026-12-03

---

## 1. 使命 / Mission

**中文**：Fighting 是一个小游戏与小工具的收藏仓库。每个作品独立可运行、独立可理解——clone 即跑，读 README 即懂。

**English**: Fighting is a curated repository of small games and tools. Every piece is self-contained: clone it, run it, read its README, and understand it.

---

## 2. 原则 / Principles

| # | 中文 | English |
|---|---|---|
| 1 | 小即是好，能拆就拆 | Small is beautiful; split before you grow |
| 2 | 零依赖优先，能不加库就不加 | Zero dependencies first |
| 3 | 可读优于聪明 | Readable over clever |
| 4 | 可验证优于可演示 | Verifiable over demoable |
| 5 | 规格先行，代码随后 | Spec first, code second |

---

## 3. 技术约束 / Technical constraints

- **引擎 / Engine**：Godot 4.7.2；渲染后端必须是 `gl_compatibility`。
- **平台 / Platforms**：新游戏默认先交付 **Windows 单文件 EXE**；Web / 移动端按需单独立项，
  立项后同一套代码双端发布（现状：雷霆战机、21 点均已发布 PWA，见 [docs/pwa-deployment.md](docs/pwa-deployment.md)）。
- **测试 / Tests**：单元测试全量运行 < 5 秒；验收标准必须映射到测试。
- **仓库卫生 / Hygiene**：`build/`、`.godot/`、密钥与本机配置一律不入库。
- **依赖 / Dependencies**：不引入运行时依赖，仅使用引擎、语言标准库与系统自带工具。
- **语言 / Language**：所有规格文档中英双语，代码注释中文优先。

---

## 4. 质量红线 / Quality gates

1. **无规格不实现 / No spec, no implementation**：没有 `specs/<NNN>-<slug>/` 的改动不得合入。
2. **CI 全绿 / All checks green**：`仓库规范检查`、`游戏单元测试`、`规格检查` 必须通过。
3. **AC 可测 / Testable acceptance**：每条验收标准至少对应一个测试；写不出测试的标准视为未定义。
4. **不直推 main / No direct push**：所有改动走分支 + PR，squash 合并。
5. **可追溯 / Traceable**：提交信息引用 spec 编号，PR 描述链接 spec。

---

## 5. 规格边界 / Scope of the spec

- `spec.md`：做什么、为什么、验收标准、非目标。**不写**技术方案。
- `design.md`：做成什么样——体验目标、操作手感、系统、数值、UI、美术、音效。**新项目/新功能必填**，先于代码存在。
- `plan.md`：怎么做、技术选型、测试策略、风险。
- `tasks.md`：可执行清单（`T-NN`），一条任务一次提交。

- `spec.md` describes **what** and **why**, with testable acceptance criteria. No technical design.
- `design.md` describes **what the experience is** — feel, systems, balance, UI, art, audio. Mandatory for every new project or feature, before any code.
- `plan.md` describes **how**: approach, choices, test strategy, risks.
- `tasks.md` is an executable checklist. One task, one commit.

---

## 6. 演进 / Evolution

- 规格随行为演进：行为变化必须在同一个 PR 内更新规格（Converge）。
- 宪法变化需要单独的 PR，并写明理由与影响面。
- 规则冲突时以本文件为准；与平台限制冲突时以平台为准。

- Specs evolve with behavior; update the spec in the same PR that changes behavior.
- Constitution changes require a dedicated PR with rationale and impact.
- In case of conflict, this document wins; platform limits win over everything.
