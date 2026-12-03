<div align="center">

# ⭐ Starfall Catch

**一艘小飞船，一场流星雨。**

[![Godot](https://img.shields.io/badge/Godot-4.7.2-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20Web-4cc9f0)]()
[![License](https://img.shields.io/badge/License-MIT-1f6feb)](../../LICENSE)

</div>

一个 Godot 4.7.2 的 2D 街机小游戏，也是 [Fighting](../../README.md) 仓库的第一个作品。

接住落下的星星，躲开炸弹，看看你能撑多久。**一套代码，同时导出 Windows 单文件 exe 和网页版。**

- 分辨率 960×540，`canvas_items` 拉伸，自适应窗口
- 渲染后端 **GL Compatibility**（Web 导出的必要条件）
- 全部图形用 `_draw()` 程序化绘制，**零图片资源依赖**，仓库里没有一张贴图

---

## 玩法

| 元素 | 效果 |
|---|---|
| ⭐ 星星 | +10 分 |
| 💣 炸弹 | -1 命（初始 3 命） |
| ⏱ 难度 | 生成间隔从 0.85s 收紧到 0.32s，下落速度从 170 升到 520 px/s |
| ☠️ 生命归零 | GAME OVER，按 `空格` 或 `R` 重开 |

**操作**

| 按键 | 动作 |
|---|---|
| `←` / `→` 或 `A` / `D` | 左右移动飞船 |
| `空格` / `R`（游戏结束后） | 重新开始 |
| `F5`（编辑器中） | 运行游戏 |

---

## 快速开始

需要 [Godot 4.7.2](https://godotengine.org/download)（GL Compatibility 版）。

```bash
git clone https://github.com/1827405153/Fighting.git
cd Fighting/games/starfall-catch
```

三种启动方式，任选其一：

```bash
# 1) 编辑器：打开 project.godot，按 F5
# 2) 命令行：直接用 Godot 运行
godot --path .

# 3) Windows 包装脚本（自动绕过执行策略限制）
dev\run_game.cmd
```

> 脚本按 **`GODOT_BIN` 环境变量 → `dev/.godot-path` → `PATH`** 的顺序查找 Godot。
> 如果 Godot 不在 PATH 里，任选一种方式指定：
>
> ```powershell
> $env:GODOT_BIN = "C:\Godot\Godot_v4.7.2-stable_win64.exe"
> ```
>
> 或把路径写进 `dev/.godot-path`（本机私有文件，已被 git 忽略）。

---

## 导出两个版本

前置条件：在 Godot 编辑器里通过 **Editor → Manage Export Templates** 安装 4.7.2 导出模板。

```bash
dev\build_all.cmd
```

| 平台 | 产物 | 约大小 | 说明 |
|---|---|---|---|
| Windows | `build/windows/StarfallCatch.exe` | **104 MB** | 单文件（PCK 已内嵌），双击即玩，玩家无需安装任何东西 |
| Web | `build/web/` | **40 MB** | 主要是 `index.wasm`（39.5 MB），整个目录一起上传即可 |

网页版预览（必须走 http，不能直接双击 html）：

```bash
node dev/serve_web.js
# 打开 http://localhost:8080
```

> Web 预设里 `variant/thread_support=false`，所以**不需要** COOP/COEP 响应头，
> 可以直接扔到 GitHub Pages、任意静态托管或本地服务器上跑。

---

## 测试

两层测试，都很快：

```powershell
# 1) 单元测试：纯逻辑，12 条用例，约 20 ms
& "$env:GODOT_BIN" --headless --path . --script "res://dev/tests/run_tests.gd"

# 2) 场景冒烟测试：帧循环 + 场景生命周期
& "$env:GODOT_BIN" --headless --path . --script "res://dev/smoke_test.gd"
```

单元测试覆盖：初始状态、吃星加分、撞弹扣命、生命归零、判定距离、生成范围与类型分布。
用例直接调用 `main.gd` / `item.gd` 的内部方法，不依赖帧循环，所以毫秒级完成。

新增用例：在 `dev/tests/` 下建 `test_*.gd`，写 `test_` 开头的方法即可，runner 会自动发现。
断言用 `dev/tests/assert.gd`（`eq` / `truthy` / `near` / `between`），失败信息会带上下文。

全部通过时输出 `===== ALL CHECKS PASSED =====`。

---

## 目录结构

```text
starfall-catch/
├── project.godot          # 工程配置（主场景、窗口、渲染后端）
├── main.tscn              # 主场景：背景 + 玩家 + HUD
├── icon.svg               # 工程图标
├── export_presets.cfg     # Windows Desktop / Web 两个导出预设
├── scripts/
│   ├── main.gd            # 主控：生成、判定、计分、扣命、结束重开
│   ├── player.gd          # 玩家移动与绘制
│   └── item.gd            # 星星/炸弹的掉落与绘制
└── dev/                   # 开发脚本（不参与游戏导出）
    ├── run_game.*         # 直接运行游戏
    ├── open_editor.*      # 打开编辑器
    ├── build_all.*        # 一键导出 exe + 网页
    ├── serve_web.js       # 本地预览网页版（正确的 wasm MIME）
    ├── smoke_test.gd      # 场景冒烟测试
    ├── tests/             # 单元测试（runner + 用例 + 断言）
    └── _godot.ps1         # 解析 Godot 可执行文件路径
```

---

## 调参入口

| 想改什么 | 改哪里 |
|---|---|
| 移动速度 | `scripts/player.gd` 的 `SPEED` |
| 初始命数、每颗星分数 | `scripts/main.gd` 的 `START_LIVES` / `STAR_SCORE` |
| 难度曲线（间隔、下落速度） | `scripts/main.gd` 的 `BASE_INTERVAL` / `MIN_INTERVAL` / `BASE_FALL` / `MAX_FALL` |
| 炸弹出现概率 | `main.gd` → `_spawn_item()` 里的 `bomb_chance` |
| 判定范围 | `main.gd` 的 `CATCH_RADIUS` |
| 配色 | `item.gd` / `player.gd` 顶部的颜色常量 |
| 窗口尺寸 | `project.godot` 的 `viewport_width` / `viewport_height` |

---

## 两个坑

1. **渲染后端别改成 Forward+**，否则 Web 导出直接黑屏。保持 `gl_compatibility`。
2. **默认字体不含中文字形**，界面文字直接写中文会变方框。要中文界面：把
   `NotoSansSC-Regular.ttf` 之类的字体放进工程，在 `Label` 上通过
   `theme_override_fonts/font` 指定，并在 Project Settings → GUI → Theme →
   Default Font 里设为全局默认字体。

---

## 下一步可以加什么

- 音效（`AudioStreamPlayer` + 免费音效素材）
- 连击/倍率、最高分存档（`user://save.cfg`，桌面和网页都可用）
- 手机触屏控制（Web 版在手机上可玩，加 `TouchScreenButton`）
- 粒子特效（`CPUParticles2D`，兼容模式下可用）

---

## 许可

[MIT License](../../LICENSE) © 2026 Fighting
