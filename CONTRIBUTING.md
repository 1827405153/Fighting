# 贡献指南 · Contributing

感谢你愿意花时间。这个仓库很小，规则也尽量简单：**一个分支做一件事，一个 PR 说清来龙去脉。**

---

## 你可以怎么参与

- 🐛 [报告 Bug](https://github.com/1827405153/Fighting/issues/new?template=bug_report.yml)
- ✨ [提功能建议](https://github.com/1827405153/Fighting/issues/new?template=feature_request.yml)
- 🔧 修 bug、补文档、加测试（直接提 PR）
- ⭐ 点个 Star

---

## 开始之前

1. 读 [README](README.md)，了解仓库结构和作品列表。
2. 搜一下已有的 Issue / PR，避免重复劳动。
3. **如果你是 AI Agent 或自动化助手**：先读 [AGENTS.md](AGENTS.md)，它对分支、提交、测试有更严格的约束。

---

## 规格先行 / Spec first

本仓库采用 SDD（规格驱动开发）：**没有规格的改动不会合并**。

1. 在 `specs/` 下新建 `NNN-slug/`（编号取当前最大值 +1），从 `specs/templates/` 复制四件套
2. 写 `spec.md`：背景、目标、非目标、**可测的验收标准（AC-N）**、影响面、开放问题
3. 写 `design.md`：**详细设计**——体验目标、核心循环、操作手感、系统、数值、UI 流程、美术、音效、性能、可访问性
4. 写 `plan.md`：方案、技术选型、测试策略、风险
5. 写 `tasks.md`：`T-NN` 任务清单
6. 评审通过后实现并勾选任务，PR 描述以 `Specs: specs/NNN-slug` 开头

细节见 [specs/README.md](specs/README.md) 与 [constitution.md](constitution.md)。

---

## 提交流程

### 1. Fork 并克隆

点右上角 **Fork**，然后：

```bash
git clone https://github.com/<你的用户名>/Fighting.git
cd Fighting
git remote add upstream https://github.com/1827405153/Fighting.git
```

### 2. 从最新 main 切分支

```bash
git fetch upstream
git switch -c feat/my-thing upstream/main
```

分支名前缀：

| 前缀 | 用途 | 示例 |
|---|---|---|
| `feat/` | 新功能、新作品 | `feat/thunder-weapons` |
| `fix/` | 修 bug | `fix/bomb-despawn` |
| `docs/` | 文档 | `docs/typo-fix` |
| `chore/` | 工程杂务 | `chore/gitattributes` |
| `refactor/` | 不改变行为的重构 | `refactor/player-input` |

### 3. 提交

提交信息采用 Conventional Commits：

```text
feat(thunder-fighter): 增加连击倍率
fix(thunder-fighter): 修复炸弹贴边后不消失
docs: 补充新增作品指南
chore: 忽略编辑器缓存目录
```

- 一个提交只做一件事
- 说明「为什么」，而不只是「改了什么」
- 提交前跑测试（见下）

### 4. 推送并开 PR

```bash
git push -u origin feat/my-thing
```

然后在 GitHub 上对 `1827405153/Fighting:main` 开 Pull Request，按模板填写：**改了什么 / 为什么 / 怎么验证的**。

---

## 本地开发

### 环境

| 用途 | 要求 |
|---|---|
| 运行 Godot 作品 | Godot 4.7.2（GL Compatibility） |
| 预览网页版 | Node.js 18+ |
| 运行脚本 | PowerShell 5.1+（`.cmd` 已处理执行策略） |

Godot 路径按 `GODOT_BIN` → `dev/.godot-path` → `PATH` 解析：

```powershell
$env:GODOT_BIN = "C:\Godot\Godot_v4.7.2-stable_win64.exe"
```

或写入 `games/thunder-fighter/dev/.godot-path`（已被 git 忽略）。

### 常用命令

```bash
# 运行游戏
games/thunder-fighter\dev\run_game.cmd

# 导出 Windows + Web
games/thunder-fighter\dev\build_all.cmd

# 本地预览网页版
node games/thunder-fighter/dev/serve_web.js
```

### 测试

改动游戏逻辑后，先跑单元测试（约 20 ms）：

```powershell
cd games/thunder-fighter
& "$env:GODOT_BIN" --headless --path . --script "res://dev/tests/run_tests.gd"
```

再跑场景冒烟测试（覆盖帧循环与场景生命周期）：

```powershell
& "$env:GODOT_BIN" --headless --path . --script "res://dev/smoke_test.gd"
```

两者都输出 `===== ALL CHECKS PASSED =====` 才算通过。CI 会自动执行这两步。

---

## PR 要求

- 一个 PR 只解决一件事；改了三个不相关的点，请拆成三个 PR
- **标题格式**：`[项目名][类型] 描述`，例如 `[Thunder Fighter][fix] 修复 Boss 血量`；
  公共改动用 `[Shared][类型]`（共享模块）或 `[Repo][类型]`（CI / 根文档 / 模板 / tools）
- 填完 PR 模板（自动出现在描述框里）
- UI 或玩法改动请附截图 / 录屏
- 改了行为就同步改对应的 README
- 新增作品要更新 `games/README.md` 或 `tools/README.md` 的索引
- 等 review 期间不要反复 force push；需要更新时用新提交，合并时统一 squash
- PR 会自动运行 CI（`仓库规范检查`）：模板 YAML、`.ps1` BOM、产物入库、Markdown 链接；失败先修好再请求 review

---

## 代码风格

- 遵循 [.editorconfig](.editorconfig)：GDScript 用 Tab，其余 4 空格
- 文件统一 UTF-8；`.ps1` 必须带 BOM（Windows PowerShell 5.1 需要）
- 不引入新依赖，除非在 README 说明理由与替代方案
- 注释解释「为什么」，不复述「是什么」

---

## 文档

- 作品 README 至少覆盖七项：一句话说明、操作/用法、环境依赖、快速开始、构建方式、目录结构、已知限制（详见 [新增作品指南](docs/ADDING-A-PROJECT.md)）
- 写清晰的中文或英文都可以，但同一篇里保持一致

---

## AI Agent

自动化代理在本仓库工作必须遵守 [AGENTS.md](AGENTS.md)，要点：

- 不得直接推送 `main`
- 从最新 `origin/main` 切分支
- 提交前跑测试
- 不得自行合并 PR

---

## 许可

提交即表示你同意以仓库的 [MIT License](LICENSE) 发布你的贡献。
