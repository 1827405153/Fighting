<div align="center">

# ⚔️ Fighting

**小游戏与小工具的自留地**

*A curated collection of small games and sharp tools — built to be played, used, and read.*

[![Godot](https://img.shields.io/badge/Godot-4.7.2-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20Web-4cc9f0)](games/starfall-catch)
[![License](https://img.shields.io/badge/License-MIT-1f6feb)](LICENSE)
[![CI](https://github.com/1827405153/Fighting/actions/workflows/ci.yml/badge.svg)](https://github.com/1827405153/Fighting/actions/workflows/ci.yml)
[![PRs](https://img.shields.io/badge/PRs-Welcome-brightgreen)](docs/ADDING-A-PROJECT.md)

</div>

---

## 关于这个仓库 · About

Fighting 是一个持续生长的作品集仓库。

这里的每一件作品都遵守同一条底线：**clone 下来就能跑，读 README 就能懂**。

没有庞大的框架，没有层层封装，没有「先看两百页文档」的门槛。一个游戏是一个文件夹，一个工具是一个文件夹，拿走即用，互不牵连。

> *Keep it small. Keep it sharp. Keep fighting.*

---

## 作品 · Showcase

| # | 作品 | 类型 | 技术栈 | 状态 |
|:-:|---|---|---|---|
| 01 | [**Starfall Catch**](games/starfall-catch) · 接星星 | 街机 / 反应 | Godot 4.7.2 · GDScript | ✅ 可玩 |
| 02 | *下一个作品* | — | — | 🚧 筹备中 |

**Starfall Catch** —— 一艘小飞船，一场流星雨。接住星星，躲开炸弹，看你能撑多久。
一套代码同时导出 **Windows 单文件 exe** 与 **网页版**。

---

## 仓库结构 · Structure

```text
Fighting/
├── constitution.md           # 📜 项目宪法（原则与红线）
├── specs/                    # 📐 规格（唯一事实源）
│   ├── README.md             #    编号、生命周期、校验
│   ├── templates/            #    spec / plan / tasks 模板
│   └── 001-sdd-workflow/     #    落地 SDD 的规格
├── games/                    # 🎮 游戏
│   ├── README.md             #    索引与收录规范
│   └── starfall-catch/       #    接星星 · Godot 4.7.2
├── tools/                    # 🧰 小工具
│   └── README.md             #    索引（施工中）
├── docs/
│   └── ADDING-A-PROJECT.md   # 如何往这里加一个新作品
├── LICENSE                   # MIT
└── README.md
```

---

## 快速开始 · Quick Start

### 玩一玩

```bash
git clone https://github.com/1827405153/Fighting.git
cd Fighting/games/starfall-catch
```

- **Windows**：双击 `dev\run_game.cmd`
- **编辑器**：用 Godot 4.7.2 打开 `project.godot`，按 `F5`
- **网页版**：`node dev/serve_web.js` → <http://localhost:8080>

### 改一改

每件作品都自带 README，写明了入口、参数和构建方式：

- [games/starfall-catch →](games/starfall-catch)

改完跑一遍单元测试（约 20 ms）：

```bash
cd games/starfall-catch
godot --headless --path . --script res://dev/tests/run_tests.gd
```

### 加一件新作品

见 [docs/ADDING-A-PROJECT.md](docs/ADDING-A-PROJECT.md)。

---

## 设计原则 · Principles

| | 原则 | 落地方式 |
|:-:|---|---|
| 🧩 | **自包含** | 每个作品独立目录，可单独打包拿走 |
| 🪶 | **轻依赖** | 优先引擎与语言原生能力，能不加库就不加库 |
| 📖 | **可读** | README + 目录结构 + 可复现的构建步骤 |
| 🔁 | **可验证** | 关键逻辑配无头测试，改完能一键回归 |

---

## 规格先行 · Spec-Driven

每个改动都从 `specs/` 里的一份规格开始：**背景 → 可测的验收标准 → 技术方案 → 任务清单**。
没有规格的 PR 不会合并——CI 的 `规格检查` 会拦下它。

| 文件 | 作用 |
|---|---|
| [constitution.md](constitution.md) | 项目原则、技术约束、质量红线 |
| [specs/README.md](specs/README.md) | 编号规则、生命周期、校验方式 |
| [specs/001-sdd-workflow/](specs/001-sdd-workflow/spec.md) | 第一份规格：SDD 如何落地 |

---

## 环境 · Environment

| 用途 | 要求 |
|---|---|
| 运行 Godot 作品 | [Godot 4.7.2](https://godotengine.org/download)（GL Compatibility） |
| 本地预览网页版 | Node.js 18+ |
| 构建 / 运行脚本 | PowerShell 5.1+（`.cmd` 包装器已处理执行策略） |

---

## 路线图 · Roadmap

- [x] **Starfall Catch** —— 玩法闭环、双平台导出、冒烟测试
- [ ] 音效、连击倍率与本地最高分
- [ ] 网页版部署到 GitHub Pages，点开即玩
- [ ] 第二个游戏、第一批小工具
- [ ] 统一的在线作品索引页

---

## 贡献 · Contributing

欢迎 issue、PR，以及「这个游戏该怎么玩」的吐槽。

提交前请确认：

- [ ] 先在 `specs/` 写规格（验收标准必须可测），PR 描述写 `Specs: specs/NNN-slug`
- [ ] 新作品放在 `games/` 或 `tools/` 下，名字用小写 kebab-case
- [ ] 自带 README，且在干净环境里跑得起来
- [ ] 没有把 `build/`、`.godot/`、密钥之类的东西提交上来

细节见 [新增作品指南](docs/ADDING-A-PROJECT.md)；完整流程（分支、提交、PR）见 [CONTRIBUTING.md](CONTRIBUTING.md)；项目原则见 [constitution.md](constitution.md)。

> 如果你也是 AI Agent 或自动化助手，动手前请先读 [AGENTS.md](AGENTS.md) —— 分支、提交、测试规则都写在那里。

---

## 许可 · License

本项目采用 [MIT License](LICENSE) —— 随便用，署名即可。

<div align="center">

**⭐ 如果这里有你喜欢的东西，点个 Star 就是最好的鼓励。**

</div>
