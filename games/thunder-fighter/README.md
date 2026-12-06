<div align="center">

# ⚡ Thunder Fighter · 雷霆战机

**像素风竖屏弹幕射击。**

[![Godot](https://img.shields.io/badge/Godot-4.7.2-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![Platform](https://img.shields.io/badge/Platform-Windows-4cc9f0)]()
[![License](https://img.shields.io/badge/License-MIT-1f6feb)](../../LICENSE)

</div>

在弹幕的缝隙里穿行，自动开火清掉敌机，用连击把分数堆上去，每 5 波迎战 Boss，阵亡后把名字写进本地排行榜。

- 视口 540×960，像素整数倍缩放，不糊
- 全部图形程序化绘制，零图片素材
- 程序化合成音效，零音频素材
- 打包为 **Windows 单文件 EXE**，双击即玩
- 界面文案使用**简单英文**（A1 水平），文档与注释中文

---

## 玩法

| 元素 | 规则 |
|---|---|
| 生命 | 3 条；受击 −1 并进入 1.5 秒无敌 |
| 武器 | L1 → L3，自动开火，射速 8 → 16 发/秒；拾取 `P` 升级 |
| 炸弹 | 初始 2 枚，`Space` 清屏 + 2 秒无敌；拾取 `B` 补充（上限 3） |
| 连击 | 2.5 秒内连续击杀累积，倍率 1–5x，受击清零 |
| 难度 | 每波 HP +8%、速度 +6%、弹速 +4%，30 波封顶 |
| Boss | 每 5 波出现，三阶段弹幕；击破 +2000 分 |
| 排行榜 | 本地 Top-10；结束后输入名字（2–20 字符） |

## 彩蛋 · 科乐美秘技

游戏中依次按 `↑ ↑ ↓ ↓ ← → ← → B A`（键盘）：

- **火力拉满**（三向弹）
- **炸弹 99 颗**
- **5 秒无敌**

每局一次，触发后 HUD 会显示 `CHEAT` 标记。仅键盘可用（手机无键盘）。
规格见 [specs/010-thunder-konami](../../specs/010-thunder-konami/spec.md)。

## 操作

| 按键 | 动作 |
|---|---|
| `←/→/↑/↓` 或 `WASD` | 移动 |
| 按住 `Shift` | 聚焦（减速 40%，显示判定点） |
| `Space` | 炸弹 |
| `Esc` | 暂停 / 继续 |
| `F11` | 全屏切换 |
| `Enter` | 确认（菜单 / 名字输入） |

---

## 手机端（PWA）

在线试玩：<https://1827405153.github.io/Fighting/thunder-fighter/>

iPhone：Safari 打开 → 分享 → 添加到主屏幕 → 竖屏从图标进入即可全屏游玩。

| 操作 | 触屏 | 键盘（桌面） |
|---|---|---|
| 移动 | 屏幕任意处按下拖动（相对位移） | 方向键 / WASD |
| 炸弹 | 屏幕上的炸弹按钮（HUD 右下） | 空格 |
| 暂停 | 右上角暂停按钮 | ESC / P |
| 确认 | 点按钮 | Enter / 空格 |

- **竖屏专用**：横屏时显示 `ROTATE TO PORTRAIT`，不做横屏玩法
- **手机端不提供慢速聚焦**（桌面保留 SHIFT）
- 名字自动随机生成，点 `RANDOM` 可换一个
- 首次加载需联网（约 38 MB），之后可离线；iOS 长期不用会清缓存
- **没有声音？** 先看 iPhone 侧边的**静音开关**——网页音频会跟着它一起静音（音量键、游戏内开关都无关）；可打开 `soundtest.html` 自检

## 快速开始

需要 [Godot 4.7.2](https://godotengine.org/download)（GL Compatibility）。

```bash
cd games/thunder-fighter
```

```bash
# 1) 编辑器：打开 project.godot，按 F5
# 2) 命令行
godot --path .
# 3) Windows 包装脚本
dev\run_game.cmd
```

> 脚本按 `GODOT_BIN` → `dev/.godot-path` → `PATH` 解析 Godot 路径。
> 本机路径写在 `dev/.godot-path`（已被 git 忽略）。

---

## 构建 Windows EXE

前置条件：Godot 编辑器里安装 4.7.2 导出模板。

```bash
dev\build_all.cmd
```

产物：`build/windows/ThunderFighter.exe`（约 104 MB，PCK 内嵌，双击即玩）。

> 首次运行可能被 SmartScreen 拦截：点「更多信息 → 仍要运行」即可。

---

## 排行榜存档

- 数据层：`shared/leaderboard_db.gd`（同步副本在 `scripts/shared/leaderboard_db.gd`）
- 文件：`%APPDATA%\Godot\app_userdata\Thunder Fighter\thunder-fighter_leaderboard.json`
- 备份：同目录 `.bak`，主档损坏时自动回退；两者都坏则空榜，不崩溃
- 原子写入：先写 `.tmp` 再替换正式档，写一半不会毁档
- 容量：Top-10；名字 2–20 字符；关闭窗口时会再保存一次

---

## 测试

```powershell
# 单元测试：19 条，约 20 ms
& "$env:GODOT_BIN" --headless --path . --script "res://dev/tests/run_tests.gd"

# 场景冒烟：开局 → 命中加分 → 阵亡 → 入榜
& "$env:GODOT_BIN" --headless --path . --script "res://dev/smoke_test.gd"

# 渲染 soak：自动跑 600 帧（需要窗口）
& "$env:GODOT_BIN" --path . --script "res://dev/soak_test.gd"
```

单元测试覆盖：计分连击、难度曲线、武器等级、排行榜（排序 / 名字 / 损坏回退）。

---

## 目录结构

```text
thunder-fighter/
├── project.godot          # 工程配置（540×960、GL Compatibility、nearest）
├── scenes/game.tscn       # 唯一场景，逻辑在 game.gd
├── scripts/
│   ├── game.gd            # 状态机、UI 绘制、输入、存档
│   ├── world.gd           # 玩法模拟：玩家、敌机、弹幕、Boss、特效
│   ├── core/              # 纯逻辑（可单测）
│   │   ├── difficulty.gd  # 难度曲线
│   │   ├── score.gd       # 计分与连击
│   │   ├── leaderboard.gd # 排行榜与名字规则
│   │   └── weapon.gd      # 武器等级配置
│   ├── systems/audio.gd   # 程序化音效合成
│   └── ui/pixel_font.gd   # 5×7 像素字体
└── dev/                   # 运行 / 构建 / 测试脚本
```

---

## 调参入口

| 想改什么 | 改哪里 |
|---|---|
| 移动加速度 / 阻尼 / 聚焦 | `world.gd` 的 `_update_player()` 常量 |
| 难度增长 / 封顶 | `core/difficulty.gd` |
| 射速 / 伤害 / 弹道 | `core/weapon.gd` |
| 连击窗口 / 倍率 / 基础分 | `core/score.gd` |
| 敌机数值 / 生成规则 | `world.gd` 的 `_spawn_enemy()` 与 `_build_wave()` |
| Boss 血量 / 弹幕 | `world.gd` 的 `_update_boss()` |
| 配色 | `world.gd` 顶部的 `C_*` 常量 |

---

## 已知限制

- 仅 Windows 桌面；Web 与移动端未适配。
- 无背景音乐，只有程序化音效。
- 排行榜为本地 Top-10，不做在线榜与防作弊。
- 界面为英文（像素字体不含中文字形）。
- 竖屏 540×960，后续如需横屏要单独调整布局。

---

## 许可

[MIT License](../../LICENSE) © 2026 Fighting
