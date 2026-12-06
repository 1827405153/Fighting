# 规格目录 / Specs

> 本目录是仓库的唯一事实源：所有功能、修复、重构，都必须先有规格。
> This directory is the single source of truth: every feature, fix and refactor starts with a spec.

---

## 结构 / Layout

```text
specs/
├── README.md            # 本文件 / this file
├── templates/           # 模板，不参与校验 / templates, excluded from checks
│   ├── spec.md
│   ├── design.md
│   ├── plan.md
│   └── tasks.md
└── 001-sdd-workflow/    # 编号 + kebab-case 短名 / number + kebab-case slug
    ├── spec.md
    ├── design.md
    ├── plan.md
    └── tasks.md
```

## 编号规则 / Numbering

- 三位数字，从 `001` 开始递增；编号一旦分配，不再复用。
- 短名 2–4 个词，小写 kebab-case，例如 `001-sdd-workflow`、`002-high-score`。
- 一个 spec 只描述一件事；范围变大就拆成两个。

- Three-digit, increasing, never reused.
- Slug is 2–4 lowercase words in kebab-case.
- One spec per concern; split when scope grows.

---

## 生命周期 / Lifecycle

| 阶段 | 中文 | English |
|---|---|---|
| 1 | 从模板复制四件套，写出 spec 与验收标准 | Copy the four templates, write spec and acceptance criteria |
| 2 | 把歧义写进 Open Questions 并解决 | Turn ambiguity into open questions and resolve them |
| 3 | 写 design：详细设计（体验、系统、数值、UI、美术、音效） | Write the detailed design |
| 4 | 写 plan：方案、选型、测试策略、风险 | Write the plan: approach, choices, tests, risks |
| 5 | 拆 tasks：可执行、可勾选 | Break down tasks: executable, tickable |
| 6 | 维护者评审通过后实现，一条任务一次提交 | Implement after review, one task per commit |
| 7 | 回填规格（Converge），勾选任务 | Reconcile the spec, tick the tasks |

状态约定 / Status values：`Draft` → `Approved` → `Implemented` → `Superseded`

---

## 校验 / Validation

CI 的 `规格检查` 会运行 `.github/scripts/check_specs.py`：

- 每个 `NNN-slug/` 目录必须包含 `spec.md`、`design.md`、`plan.md`、`tasks.md`
- `spec.md` 必须包含 6 个双语章节，且至少有一条 `AC-N`
- `design.md` 至少 6 个二级章节，并引用 `AC-N`（详细设计，新项目必填）
- `plan.md` 必须包含 4 个双语章节
- `tasks.md` 至少有一条 `- [ ] T-NN` 或 `- [x] T-NN`
- PR 描述必须包含 `specs/NNN-slug` 链接

本地可以先跑：

```bash
python3 .github/scripts/check_specs.py
```

The CI job `规格检查` runs the same script. Run it locally before pushing.

---

## 索引 / Index

| 编号 | 规格 | 状态 | 说明 |
|---|---|---|---|
| 001 | [sdd-workflow](001-sdd-workflow/spec.md) | Implemented | 落地规格驱动开发流程 / Adopt spec-driven development |
| 002 | [thunder-fighter](002-thunder-fighter/spec.md) | Implemented | 竖屏像素弹幕射击 / Vertical pixel bullet-hell shooter |
| 003 | [leaderboard-db](003-leaderboard-db/spec.md) | Implemented | 轻量排行榜数据库 / Lightweight leaderboard database |
| 004 | [blackjack](004-blackjack/spec.md) | Implemented | Art Deco 风格 21 点核心规则 / Art Deco blackjack core |
| 005 | [economy-leaderboard](005-economy-leaderboard/spec.md) | Implemented | 本金、救急金与排行榜 / Bankroll, bailout and leaderboard |
| 006 | [betting-and-table](006-betting-and-table/spec.md) | Implemented | 下注体验与牌桌美术 / Betting UX and table art |
| 007 | [seq-boost](007-secret-input/spec.md) | Implemented | 隐藏输入序列彩蛋 / InputSequence code Easter egg |
| 008 | [mobile-touch](008-mobile-touch/spec.md) | Implemented | 触屏与自适应布局 / Touch and responsive layout |
| 009 | [thunder-mobile](009-thunder-mobile/spec.md) | Implemented | 雷霆战机手机端 / Thunder Fighter mobile |
| 010 | [secret-input](010-secret-input/spec.md) | Implemented | 隐藏输入序列与资源兜底 / Hidden input sequence & resource guards |
