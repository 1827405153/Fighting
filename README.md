<div align="center">

# ⚔️ Fighting

**小游戏与小工具的自留地**

*A curated collection of small games and sharp tools — built to be played, used, and read.*

[![Godot](https://img.shields.io/badge/Godot-4.7.2-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![Platform](https://img.shields.io/badge/Platform-Windows%20%C2%B7%20Web%20(PWA)-4cc9f0)]()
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

| # | 作品 | 类型 | 技术栈 | 平台 | 在线试玩 |
|:-:|---|---|---|---|---|
| 01 | [**Thunder Fighter**](games/thunder-fighter) · 雷霆战机 | 竖屏弹幕 / 街机 | Godot 4.7.2 · GDScript | Windows · Web | [🎮 竖屏](https://1827405153.github.io/Fighting/thunder-fighter/) |
| 02 | [**Blackjack**](games/blackjack) · 21 点 | Art Deco 卡牌 | Godot 4.7.2 · GDScript | Windows · Web | [🃏 横屏](https://1827405153.github.io/Fighting/) |

**Thunder Fighter** —— 像素风竖屏弹幕射击：在弹幕缝隙里穿行，攒连击，冲本地排行榜。
**Blackjack** —— 零素材的 Art Deco 21 点：下注、分牌、保险、排行榜，还有一串隐藏输入序列。

两套代码都能打包成 **Windows 单文件 EXE**，也都发布成 **PWA**：手机 Safari 打开
[在线地址](#在线试玩--play-online)，加到主屏幕就是全屏游戏，断网也能玩。

---

## 在线试玩 · Play Online

| 作品 | 手机 / 浏览器 | 方向 | 安装方式 |
|---|---|---|---|
| 雷霆战机 | <https://1827405153.github.io/Fighting/thunder-fighter/> | 竖屏 | Safari → 分享 → 添加到主屏幕 |
| 21 点 | <https://1827405153.github.io/Fighting/> | 横屏 | 同上 |

- **必须用 Safari**（微信 / QQ 内置浏览器没有「添加到主屏幕」）
- 第一次加载需联网 10–20 秒（约 38 MB 引擎），之后可离线
- 没声音？先看 iPhone 侧边的**静音开关**——网页音频会跟着它静音

部署与排障细节见 [docs/pwa-deployment.md](docs/pwa-deployment.md)。

---

## 仓库结构 · Structure

```text
Fighting/
├── constitution.md           # 📜 项目宪法（原则与红线）
├── specs/                    # 📐 规格（唯一事实源）
│   ├── README.md             #    编号、生命周期、校验
│   ├── templates/            #    spec / design / plan / tasks 模板
│   ├── 002-thunder-fighter/  #    雷霆战机的规格与详细设计
│   └── 009-thunder-mobile/   #    雷霆战机手机端适配
├── games/                    # 🎮 游戏
│   ├── README.md             #    索引与收录规范
│   ├── thunder-fighter/      #    雷霆战机 · Windows / Web
│   └── blackjack/            #    21 点 · Windows / Web
├── tools/                    # 🧰 小工具
│   └── README.md             #    索引（施工中）
├── docs/
│   ├── ADDING-A-PROJECT.md   # 如何往这里加一个新作品
│   └── pwa-deployment.md     # 手机端 PWA 构建、部署与排障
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
| 目标平台 | Windows 桌面（单文件 EXE）+ Web / 手机（PWA） |

---

## 路线图 · Roadmap

- [x] **Thunder Fighter** —— 玩法闭环、像素美术、程序化音效、排行榜、Windows EXE + 手机 PWA
- [ ] 更多敌机编队与 Boss 弹幕模式
- [ ] 本地最高分回放 / 成就
- [x] 第二个游戏（21 点）
- [ ] 第一批小工具
- [x] Web 版：两个作品均已发布 PWA（见[在线试玩](#在线试玩--play-online)）
- [ ] 触屏手势增强（滑动手势、震动反馈）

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
