# Starfall Catch — Godot 4.7.2 起步工程

> 工程位置：`E:\DSH\DSH Working\SourceCode\starfall-catch`（源码目录）；Godot 引擎在 `E:\DSH\DSH Working\Godot_v4.7.2-stable_win64.exe`。

一个可直接跑通的 2D 小游戏骨架：**一套代码同时导出 Windows exe 和网页版**。
玩法：左右移动飞船接星星（+10 分），躲炸弹（-1 命，3 命）；难度随时间上升。

- 分辨率：960×540，`canvas_items` 拉伸，自适应窗口
- 渲染后端：**GL Compatibility**（Web 导出必须用这个，Forward+ 不支持 WebGL）
- 全部图形用 `_draw()` 程序化绘制，**没有任何图片资源依赖**

---

## 目录结构

```
starfall-catch/
├── project.godot          # 工程配置（主场景、窗口、渲染后端）
├── main.tscn              # 主场景：背景 + 玩家 + HUD
├── icon.svg               # 工程图标
├── export_presets.cfg     # 已配好 Windows Desktop / Web 两个预设
├── scripts/
│   ├── main.gd            # 主控：生成、判定、计分、扣命、结束重开
│   ├── player.gd          # 玩家移动与绘制
│   └── item.gd            # 星星/炸弹的掉落与绘制
└── tools/
    ├── open_editor.ps1    # 打开编辑器
    ├── run_game.ps1       # 直接运行游戏
    ├── build_all.ps1      # 一键导出 exe + 网页
    ├── serve_web.js       # 本地预览网页版（带正确 wasm MIME）
    └── smoke_test.gd      # 无头功能测试
```

---

## 导出模板：已安装 ✅

模板已装好，**只装了 Windows + Web 需要的 5 个文件，占 222 MB**（全平台要 1.5 GB）。
位置（E 盘，不在 C 盘）：

```
E:\DSH\DSH Working\Godot_v4.7.2-stable_win64.exe\editor_data\export_templates\4.7.2.stable\
├── windows_debug_x86_64.exe      windows_release_x86_64.exe
├── web_nothreads_debug.zip       web_nothreads_release.zip
└── version.txt
```

> 为什么不装 C 盘：Godot 目录下有个 0 字节的 `_sc_` 文件，启用了**自包含模式**，
> 编辑器所有数据和模板都写到 exe 旁的 `editor_data\`。**别删 `_sc_`**，
> 删了模板就会重新回落到 `C:\Users\<你>\AppData\Roaming\Godot\`。

以后换 Godot 版本、或要导出安卓/Linux 时，重新下载 `.tpz` 然后：

```
E:\DSH\DSH Working\install_templates.cmd "路径\Godot_vX.Y.Z-stable_export_templates.tpz"
```

加 `-All` 参数则解全部平台（占 1.5 GB），默认只解 Windows + Web。

---

## 日常开发

用 `.cmd` 包装器（本机执行策略是 Restricted，`.ps1` 不能直接跑）：

```
tools\open_editor.cmd     # 打开编辑器（改场景、调参数）
tools\run_game.cmd        # 不打开编辑器，直接玩
```

编辑器里按 **F5** 运行，**F6** 运行当前场景。

---

## 导出两个版本

```
tools\build_all.cmd
```

产物：

| 平台 | 路径 | 实测大小 | 说明 |
|---|---|---|---|
| Windows | `build\windows\StarfallCatch.exe` | **104.1 MB** | 单文件（PCK 已内嵌），双击即玩，玩家无需装任何东西 |
| Web | `build\web\` | **约 40 MB** | 主要是 `index.wasm` 39.5 MB；整个目录一起上传即可 |

网页版预览（必须走 http，不能直接双击 html）：

```
node tools\serve_web.js
# 打开 http://localhost:8080
```

> Web 预设里 `variant/thread_support=false`，所以**不需要** COOP/COEP 响应头，
> 可以直接扔 GitHub Pages / 任意静态托管 / 自己电脑上跑。

---

## 改游戏：常见入口

| 想改什么 | 改哪里 |
|---|---|
| 移动速度 | `scripts/player.gd` 的 `SPEED` |
| 初始命数、每颗星分数 | `scripts/main.gd` 的 `START_LIVES` / `STAR_SCORE` |
| 难度曲线（生成间隔、下落速度） | `scripts/main.gd` 的 `BASE_INTERVAL` / `MIN_INTERVAL` / `BASE_FALL` / `MAX_FALL` |
| 炸弹出现概率 | `main.gd` → `_spawn_item()` 里的 `bomb_chance` |
| 判定范围 | `main.gd` 的 `CATCH_RADIUS` |
| 配色 | `item.gd` / `player.gd` 顶部的颜色常量 |
| 窗口尺寸 | `project.godot` 的 `viewport_width` / `viewport_height` |

---

## 回归测试（改完逻辑跑一下）

```powershell
& "E:\DSH\DSH Working\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" `
  --headless --path . --script "res://tools/smoke_test.gd"
```

覆盖：场景实例化、初始状态、吃星加分、撞弹扣命、生命归零触发 GAME OVER。

---

## 两个坑（已经帮你避开了，别踩回去）

1. **渲染后端别改成 Forward+**，否则 Web 导出直接黑屏跑不起来。保持 `gl_compatibility`。
2. **UI 文字目前是英文**。Godot 默认字体不含中文字形，直接写中文会变方框。
   要中文界面：把 `NotoSansSC-Regular.ttf` 之类的字体放进工程，
   在 Label 上用 `theme_override_fonts/font` 指定，并在
   Project Settings → GUI → Theme → Default Font 里设为全局默认字体。

---

## 下一步可以加什么

- 音效（AudioStreamPlayer + 免费音效素材）
- 连击/倍率、最高分存档（`user://save.cfg`，桌面和网页都可用）
- 手机触屏控制（Web 版在手机上可玩，加 `TouchScreenButton`）
- 粒子特效（CPUParticles2D，兼容模式下可用）
