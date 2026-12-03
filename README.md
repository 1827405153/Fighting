<div align="center">

# ⚔️ Fighting

**小游戏与小工具的自留地**

*A curated collection of small games and sharp tools — built to be played, used, and read.*

[![Godot](https://img.shields.io/badge/Godot-4.7.2-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![Platform](https://img.shields.io/badge/Platform-Windows-4cc9f0)]()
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
| 01 | [**Thunder Fighter**](games/thunder-fighter) · 雷霆战机 | 竖屏弹幕 / 街机 | Godot 4.7.2 · GDScript | ✅ 可玩 |
| 02 | *下一个作品* | — | — | 🚧 筹备中 |

**Thunder Fighter** —— 像素风竖屏弹幕射击：在弹幕缝隙里穿行，攒连击，冲本地排行榜。
一套代码打包成 **Windows 单文件 EXE**，双击即玩。

---

## 仓库结构 · Structure

```text
Fighting/
├── constitution.md           # 📜 项目宪法（原则与红线）
├── specs/                    # 📐 规格（唯一事实源）
│   ├── README.md             #    编号、生命周期、校验
│   ├── templates/            #    spec / design / plan / tasks 模板
│   └── 002-thunder-fighter/  #    雷霆战机的规格与详细设计
├── games/                    # 🎮 游戏
│   ├── README.md             #    索引与收录规范
│   └── thunder-fighter/      #    雷霆战机 · Godot 4.7.2
├── tools/                    # 🧰 小工具
│   └── README.md             #    索引（施工中）
├── docs/
│   └── ADDING-A-PROJECT.md   # 如何往这里加一个新作品
├── LICENSE                   # MIT
└── README.md
```

---

## 快速开始 · Quick Start

```bash
git clone https://github.com/1827405153/Fighting.git
cd Fighting/games/thunder-fighter
```

三种启动方式，任选其一：

```bash
# 1) 编辑器：用 Godot 4.7.2 打开 project.godot，按 F5
# 2) 命令行
godot --path .
# 3) Windows 包装脚本（自动处理执行策略）
dev\run_game.cmd
```

改完跑单元测试（约 20 毫秒）：

```powershell
cd games/thunder-fighter
& "$env:GODOT_BIN" --headless --path . --script "res://dev/tests/run_tests.gd"
```

---

## 规格先行 · Spec-Driven

每个改动都从 `specs/` 里的一份规格开始：**背景 → 可测的验收标准 → 详细设计 → 技术方案 → 任务清单**。
没有规格的 PR 不会合并——CI 的 `规格检查` 会拦下它。

| 文件 | 作用 |
|---|---|
| [constitution.md](constitution.md) | 项目原则、技术约束、质量红线 |
| [specs/README.md](specs/README.md) | 编号规则、生命周期、校验方式 |
| [specs/002-thunder-fighter/](specs/002-thunder-fighter/spec.md) | 雷霆战机：规格与详细设计 |

---

## 设计原则 · Principles

| | 原则 | 落地方式 |
|:-:|---|---|
| 🧩 | **自包含** | 每个作品独立目录，可单独打包拿走 |
| 🪶 | **轻依赖** | 优先引擎与语言原生能力，能不加库就不加库 |
| 📖 | **可读** | README + 目录结构 + 可复现的构建步骤 |
| 🔁 | **可验证** | 关键逻辑配无头测试，改完能一键回归 |

---

## 环境 · Environment

| 用途 | 要求 |
|---|---|
| 运行 Godot 作品 | [Godot 4.7.2](https://godotengine.org/download)（GL Compatibility） |
| 构建 / 运行脚本 | PowerShell 5.1+（`.cmd` 包装器已处理执行策略） |
| 目标平台 | Windows 桌面（单文件 EXE）；Web 等平台按需单独立项 |

---

## 路线图 · Roadmap

- [x] **Thunder Fighter** —— 玩法闭环、像素美术、程序化音效、排行榜、Windows EXE
- [ ] 更多敌机编队与 Boss 弹幕模式
- [ ] 本地最高分回放 / 成就
- [ ] 第二个游戏、第一批小工具
- [ ] Web 版（需要时再单独立项）

---

## 贡献 · Contributing

欢迎 issue、PR，以及「这个游戏该怎么玩」的吐槽。

提交前请确认：

- [ ] 先在 `specs/` 写规格（验收标准必须可测），PR 描述写 `Specs: specs/NNN-slug`
- [ ] 新作品放在 `games/` 或 `tools/` 下，名字用小写 kebab-case
- [ ] 自带 README，且在干净环境里跑得起来
- [ ] 没有把 `build/`、`.godot/`、密钥之类的东西提交上来

细节见 [新增作品指南](docs/ADDING-A-PROJECT.md)；完整流程（分支、提交、PR）见 [CONTRIBUTING.md](CONTRIBUTING.md)；项目原则见 [constitution.md](constitution.md)。

> 如果你也是 AI Agent 或自动化助手，动手前请先读 [AGENTS.md](AGENTS.md) —— 分支、提交、测试与设计文档规则都写在那里。

---

## 许可 · License

本项目采用 [MIT License](LICENSE) —— 随便用，署名即可。

<div align="center">

**⭐ 如果这里有你喜欢的东西，点个 Star 就是最好的鼓励。**

</div>
