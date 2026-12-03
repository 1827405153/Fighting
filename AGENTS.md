# AGENTS.md —— AI 协作与仓库治理规范

> 本文件约束所有在本仓库里工作的 AI Agent（以及愿意遵守的人类协作者）。
> **优先级：本文件 > 个人习惯。** 规则与平台限制冲突时，以平台为准。
>
> 适用对象：任何能读写本仓库的自动化代理，包括但不限于 DSH、Cursor、Copilot、Claude Code、Codex。
> 最后更新：2026-12-03

---

## 0. 两条铁律

1. **永远不要直接 push 到 `main`。**
2. **不确定的时候停下来问，不要猜。**

违反第 1 条会把仓库历史弄脏，也会绕过 review；违反第 2 条会产出没人要的代码。

---

## 1. 分支策略 · Branch Policy

### 1.1 从最新的 `origin/main` 切分支

```bash
git fetch origin
git switch -c <type>/<scope> origin/main
```

- 不要从本地 `main` 切（本地可能落后）。
- 切之前确认工作区干净：`git status` 无未提交改动。

### 1.2 分支命名

| 前缀 | 用途 | 示例 |
|---|---|---|
| `feat/` | 新功能、新作品 | `feat/thunder-weapons` |
| `fix/` | 修 bug | `fix/bomb-despawn` |
| `docs/` | 文档 | `docs/agents-md` |
| `chore/` | 工程杂务、依赖、配置 | `chore/gitattributes` |
| `refactor/` | 不改变行为的重构 | `refactor/player-input` |
| `release/` | 发布准备 | `release/v0.2.0` |

- 全小写 + kebab-case，不带日期、不带人名。
- 一个分支只做一件事。多个不相关改动 → 拆成多个分支。

### 1.3 什么时候复用分支

**同一件尚未合并的工作**可以继续在原分支追加提交，不必每推一次就开新分支。

判断标准：这次改动是不是在完成同一个目标？是 → 复用；不是 → 新分支。

### 1.4 合并方式

- 通过 Pull Request 合并，标题遵循 PR 标题规范（见 §2.1）。
- 合并采用 **squash merge**，合并后删除分支。
- 禁止 force push 到共享分支；只允许在自己的分支上使用 `--force-with-lease`。

---

## 2. 提交规范 · Commit Convention

采用 Conventional Commits：

```text
<type>(<scope>): <subject>

<可选正文：为什么改，改了什么影响面>
```

- `type`：`feat` `fix` `docs` `style` `refactor` `perf` `test` `build` `ci` `chore` `revert`
- `scope`：作品名或模块名，如 `thunder-fighter`；全局改动可省略
- `subject`：动词开头，不超过 50 个字符，中英文均可，句尾不加句号
- 一个提交只做一件事；一次提交里混入无关格式化会被要求重做
- 提交前必须跑过测试（见第 6 节）

示例：

```text
feat(thunder-fighter): 增加连击倍率
fix(thunder-fighter): 修复炸弹贴边后不消失
docs: 补充新增作品指南
chore: 忽略编辑器缓存目录
```

### 2.1 PR 标题 / PR Title

标题统一使用：

```text
[项目名][类型] 描述
```

- **项目名**：作品名，英文，如 `Thunder Fighter`
- **类型**：`feat` `fix` `docs` `chore` `refactor` `test` `perf` `build` `ci` `release`
- **描述**：动词开头，一句话说清改了什么，不超过 50 字

示例：

```text
[Thunder Fighter][fix] 修复 Boss 血量与弹幕方向
[Thunder Fighter][feat] 增加武器等级与侧翼弹
[Shared][chore] 排行榜数据库改用原子写入
[Repo][ci] 增加 shared 模块同步检查
```

**公共改动用别的格式**：

| 场景 | 前缀 |
|---|---|
| 共享模块（`shared/`）、跨游戏改动 | `[Shared]` |
| 仓库级配置、CI、根目录文档、模板、tools | `[Repo]` |

- 只涉及单个游戏的代码 / 规格 / 文档 → 用该游戏项目名。
- 一次改动既碰游戏又碰共享模块 → 用 `[Shared]`，并在描述里点名受影响的游戏。
- **Agent 交付代码时，必须同时给出**：符合本节格式的 PR 标题 + 可直接粘贴的 PR 描述（含 `Specs:` 行、改了什么、为什么、怎么验证、检查清单）。

---

## 3. 目录与命名 · Layout

```text
games/<kebab-case>/     # 每个游戏一个目录
tools/<kebab-case>/     # 每个工具一个目录
docs/                   # 跨作品的规范文档
```

- 游戏内部构建/测试脚本统一放 `dev/`，并在 `export_presets.cfg` 中用
  `exclude_filter="dev/*"` 排除，不得打进发行包。
- 新增作品必须同步更新索引：`games/README.md` 或 `tools/README.md`。
- **平台默认**：新游戏先做 Windows 单文件 EXE；Web / 移动端按需单独立项，不与首版混做。
- **排行榜**：带排行榜的游戏必须复用 `shared/leaderboard_db.gd`（原子写 + .bak + 损坏回退）；
  改完运行 `tools/sync_shared.cmd` 同步到 `games/<game>/scripts/shared/`，CI 会校验副本一致。
- 命名规范详见 [docs/ADDING-A-PROJECT.md](docs/ADDING-A-PROJECT.md)。

---

## 4. 文档要求 · Docs

- 每件作品的 README 必须覆盖七项：一句话说明、操作/用法、环境依赖、快速开始、构建方式、目录结构、已知限制。
- 行为变化必须同步更新对应 README；**规则变化必须同步更新本文件**。
- 不写死本机绝对路径、用户名、盘符；用环境变量或相对路径表达。

---

## 5. 编码与格式 · Style

- 文件编码统一 **UTF-8**；`.ps1` 脚本必须保存为 **UTF-8 with BOM**（Windows PowerShell 5.1 需要）。
- 缩进与换行遵循 [.editorconfig](.editorconfig)：GDScript 用 Tab，其余 4 空格，Markdown 保留行尾空格。
- 优先使用引擎与语言原生能力，**不引入新依赖**；确需引入时在 README 说明理由与替代方案。
- 注释解释「为什么」，不复述「是什么」；中文注释可以，但要保持术语一致。

---

## 6. 构建与测试 · Build & Test

- 改动游戏逻辑后必须跑单元测试，通过后才能提交：

  ```powershell
  # 在 games/thunder-fighter 目录下
  & "$env:GODOT_BIN" --headless --path . --script "res://dev/tests/run_tests.gd"
  ```

  全部通过时输出 `===== ALL CHECKS PASSED =====`，当前 24 条用例约 105 ms。

- **单元测试必须快**：用例采用「纯逻辑 + 直接调用」，不依赖真实帧循环、不等待计时器。
  单次全量运行必须控制在 **5 秒以内**，超过就说明测试设计有问题，应拆分或改写。
- 涉及帧循环、输入、引擎生命周期的验证，放到 `dev/smoke_test.gd`（场景冒烟测试），与单元测试分开执行。
- 新增作品应提供等价的自动化测试；确实无法自动化的，在 README「已知限制」中说明手工验证步骤。
- 测试失败不得提交。确需提交中间状态时，必须在提交信息里写明失败原因。
- `build/`、`.godot/` 等产物与缓存一律不入库。

---

## 7. 安全与隐私 · Security

- 禁止提交 token、私钥、`.env`、`.godot-path`、证书、内网地址。
- 推送前用 `git diff --cached` 自查一遍，确认没有敏感内容。
- 公开仓库里的示例数据必须是虚构的。
- 发现已泄露的凭据：立即撤销/轮换，再清理历史，并在 PR 中说明。

---

## 8. Agent 标准工作流 · Workflow

每次任务按顺序执行，不要跳步：

```bash
# 1. 确认状态
git status

# 2. 同步远端
git fetch origin

# 3. 从最新 main 开分支
git switch -c <type>/<scope> origin/main

# 4. 改动并自测
#    - 遵守第 4、5 节
#    - 跑第 6 节的测试

# 5. 提交（一个提交一件事）
git add -A
git commit -m "<type>(<scope>): <subject>"

# 6. 推送分支（不要推 main）
git push -u origin <type>/<scope>
```

7. 开 Pull Request，正文至少写清：**改了什么 / 为什么 / 怎么验证的**。
8. 等待 review。**Agent 不得自行合并 PR**，除非维护者明确指示。

---

## 9. 例外与豁免

- 仅限维护者本人的、无风险的文档微调（错别字、链接修正）可以直接提交到 `main`。
- **AI Agent 不享受任何豁免**，任何改动都必须走分支与 PR。
- 紧急修复也走分支（`fix/`），只是加快 review，而不是跳过。

---

## 10. 违规处理

- 发现已直接推到 `main`：立即 revert，把改动迁移到新分支重新走流程，并在 issue 中记录原因。
- 发现强推共享分支：回滚并通过 PR 恢复，禁止再次发生。
- 重复违规的 Agent 应在维护者确认后移出协作范围。

---

## 11. 分支保护与提交签名 · GitHub Enforcement

`main` 已启用分支保护（Ruleset `protect-main`）。以下操作会被 GitHub 服务端拒绝，**这是预期行为，不是环境故障，禁止尝试绕过**：

- 直接 `git push origin main` → `GH006: Protected branch update failed`
- 对 `main` 做 force push 或删除
- 跳过 PR 直接合并

遇到 GH006 时的正确动作：

1. 不要重试、不要改 remote 地址、不要临时关闭保护
2. 把提交推到自己的分支：`git push -u origin <branch>`
3. 开 PR 并说明情况

### 提交签名

维护者启用 `Require signed commits` 后，所有提交必须签名：

```bash
git config --global gpg.format ssh
git config --global user.signingkey ~/.ssh/id_ed25519.pub
git config --global commit.gpgsign true
```

- 公钥需在 GitHub 以 **Signing Key** 类型登记（与 Authentication Key 是两条独立记录）
- 环境不支持签名时（例如沙箱无法访问密钥），应停止并告知维护者，由维护者代为提交或临时豁免
- **不得伪造签名，也不得关闭校验后推送**

### CI

`main` 的 PR 必须通过 CI（工作流 `.github/workflows/ci.yml`）：

- `仓库规范检查`：Issue 模板 YAML、`.ps1` BOM、禁止入库文件、Markdown 链接
- `游戏单元测试`：单元测试与场景冒烟测试（Godot 4.7.2，引擎带缓存）
- `规格检查`：`specs/` 结构与 PR 引用（见第 12 节）

本地可先跑：`python3 .github/scripts/check_links.py`。
CI 失败先修，**不得用 `[skip ci]` 或改工作流来逃避**。

---

## 12. 规格驱动开发 · Spec-Driven Development

本仓库采用 SDD：**先规格，后实现**。规格（`specs/`）是唯一事实源，代码必须向规格对齐。

### 12.1 硬规则

1. **无规格不实现**：没有 `specs/<NNN>-<slug>/` 的改动不得合入；每个 PR 描述必须包含 `Specs: specs/<NNN>-<slug>`。
2. **四件套齐全**：`spec.md`、`design.md`、`plan.md`、`tasks.md`，章节严格遵循 `specs/templates/`。
3. **无设计不开工**：新项目、新功能必须先有 `design.md`（详细设计：体验目标、核心循环、操作手感、系统、数值、UI、美术、音效），评审通过后才能写代码。
4. **中英双语**：所有规格文档必须双语；代码注释以中文为主。
5. **AC 可测**：每条验收标准（`AC-N`）必须能映射到至少一个测试；写不出测试的标准视为未定义。
6. **任务闭环**：实现完成前勾选 `tasks.md`；若实现与规格不一致，合并前更新规格（Converge）。
7. **职责分离**：`spec.md` 只写做什么、为什么、怎样算完成；详细设计写 `design.md`；技术方案写 `plan.md`。

### 12.2 Agent 工作流

1. 先读 `constitution.md` 与 `specs/README.md`。
2. 新建 `specs/<NNN>-<slug>/`（编号 = 当前最大值 + 1），从模板复制四件套。
3. 写 spec 与验收标准；把歧义写进 Open Questions，向维护者提问，**不要自行拍板**。
4. 写 `design.md`：越详细越好，覆盖玩法、手感、系统、数值、UI、美术、音效、性能、可访问性。
5. 写 plan（方案、选型、测试策略、风险）与 tasks（`T-NN`，一条任务一次提交）。
6. 维护者评审通过后才开始实现；实现时代码与测试同步；提交信息引用 spec 编号，例如 `feat(002-thunder-fighter): ...`。
7. 勾选任务、回填规格，跑单元测试与 `python3 .github/scripts/check_specs.py`。
8. 开 PR，描述以 `Specs: specs/<NNN>-<slug>` 开头，并勾选验收标准。

### 12.3 CI 强制

`规格检查` 校验规格结构、双语章节、`AC-N`、任务与 PR 引用；失败即不可合并。
本地预检：`python3 .github/scripts/check_specs.py`。**不得删除或弱化该校验来绕过流程。**

---

## 附：仓库速览

| 位置 | 内容 |
|---|---|
| `games/thunder-fighter/` | 雷霆战机 · Godot 4.7.2（Windows） |
| `tools/` | 小工具（施工中） |
| `docs/ADDING-A-PROJECT.md` | 新增作品的标准与检查清单 |
| `.editorconfig` | 缩进、换行、编码约定 |

常用命令：

```bash
# 运行游戏（Windows 包装脚本）
games\thunder-fighter\dev\run_game.cmd

# 导出 Windows 单文件 EXE
games\thunder-fighter\dev\build_all.cmd

# 单元测试（在 games/thunder-fighter 下）
& "$env:GODOT_BIN" --headless --path . --script "res://dev/tests/run_tests.gd"
```
