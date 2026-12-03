# 001 流程设计 / Process Design

> 规格 / Spec: [spec.md](spec.md)
> 状态 / Status: Implemented
> 说明：本文件是「规格驱动开发流程」本身的设计，不是游戏设计。
> This is the design of the SDD process itself, not a game design.

## 1. 设计目标 / Design Goals

**中文**：让 AI agent 在写第一行代码之前，先把「做什么、做成什么样、怎么验收」写清楚，并让人只审意图、不审实现。

**English**: Make the agent write down intent, experience and acceptance before any code, so humans review intent rather than implementation.

- 目标 1：消除隐性假设（歧义进 Open Questions）
- 目标 2：验收标准可测（AC 能映射到测试）
- 目标 3：流程轻量（Markdown + Python 校验，无外部工具链）

## 2. 工件 / Artifacts

| 工件 | 作用 | 读者 |
|---|---|---|
| `constitution.md` | 长期原则与红线 | 所有人 |
| `spec.md` | 做什么、为什么、AC | 维护者 |
| `design.md` | 做成什么样（体验/系统/美术/音效） | 维护者、实现者 |
| `plan.md` | 技术方案与风险 | 实现者 |
| `tasks.md` | 可执行清单 | 实现者 |

**中文**：四件套中 `design.md` 是「新项目/新功能」的必填项，先于代码存在。
**English**: `design.md` is mandatory for every new project or feature, and precedes code.

## 3. 工作流 / Workflow

```text
spec（含 AC） → design（详细设计） → plan（技术方案） → tasks → 实现 → Converge
```

- 每一步都有 review gate：AC 可测、设计可读、方案可行、任务可执行
- 实现阶段一个任务一次提交，提交信息带 spec 编号
- PR 标题使用 `[项目名][类型] 描述`；公共改动用 `[Shared]` / `[Repo]` 前缀

## 4. 校验 / Validation

**中文**：`check_specs.py` 校验四件套存在、章节结构、AC 与任务；PR 描述必须引用规格。校验本身用正反例自测，避免永远通过。

**English**: `check_specs.py` validates the four artifacts, sections, ACs and tasks; PRs must reference a spec. The validator is tested against broken fixtures.

## 5. 边界与豁免 / Boundaries

- 不分级：所有改动同一标准
- 不引入外部 CLI
- 规格保持一页以内，设计文档不设硬上限但必须可读

## 6. 与 AC 的映射 / AC Mapping

| AC | 落地 |
|---|---|
| AC-1 | 根目录 `constitution.md` |
| AC-2 | `specs/` 目录与模板 |
| AC-3 | `check_specs.py` 与 CI job |
| AC-4 | PR 模板 |
| AC-5 | `AGENTS.md` 第 12 节 |
| AC-6 | `docs/ADDING-A-PROJECT.md` |
| AC-7 | 本地与 CI 校验脚本 |

**新增（v1.1）**：`design.md` 成为四件套之一，本文件即是 001 的设计文档。
**Added in v1.1**: `design.md` joins the artifact set; this file is the design for 001.
