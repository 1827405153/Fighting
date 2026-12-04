# 009 技术方案 / Technical Plan

> 规格 / Spec: [spec.md](../009-thunder-mobile/spec.md)

## 1. 方案 / Approach

**中文**：**不动玩法内核，只替换"输入层"和"布局层"**。

```
输入层（新）：键盘  ─┐
              触屏  ─┴→ 统一的 move_axis / focus_pressed / ui_action
                              ↓
                       game.gd 状态机（只加分支，不改规则）
                              ↓
                       world.gd 用 move_axis 移动（去掉 is_key_pressed）
```

关键步骤：

1. `world.gd` 的移动改为读一个 `Vector2` 输入向量 + `focus` 布尔；键盘和触屏都只是给这个向量赋值
2. `game.gd` 的 UI 坐标从 `const W/H` 改为按 `vp` 计算（与 21 点 008 同一套做法）
3. 新增触屏层：`InputEventScreenTouch/ScreenDrag` → 相对拖动 → 目标点 → 平滑
4. PWA：把 21 点的 `build_pwa.py` 泛化（参数化游戏名、图标、manifest 方向），两边共用

**English**: Keep the gameplay core; introduce a single input vector/focus flag fed by either keyboard or touch, convert UI coordinates to viewport-relative, and generalise the PWA packager.

## 2. 技术选型 / Tech Choices

| 决策 | 选择 | 理由 | 放弃 |
|---|---|---|---|
| 拉伸 | `canvas_items` + `expand` | 竖屏游戏宽度固定、高度随屏幕长高 | `keep`（黑边） |
| 移动输入 | 相对拖动 + 目标点平滑 | 拇指不遮飞船，弹幕游戏标准 | 虚拟摇杆（遮视野）、点哪飞哪（跳跃） |
| 聚焦 | **手机端不做**，桌面保留 SHIFT | 少一个按钮，拇指不挪位 | 触屏聚焦按钮（占屏、易误触） |
| 名字 | 一键 RANDOM（+可选键盘） | 手机打字成本高 | 强制输入名字 |
| PWA 封装 | 复用 21 点的 `build_pwa.py`（参数化） | 一套脚本两个游戏 | 各写一份（重复） |
| 触摸事件 | `InputEventScreenTouch/Drag` | 原生、可区分多指 | `Input.is_mouse_button_pressed`（无拖动语义） |
| 桌面兼容 | 键盘路径完全保留 | AC-10 | 只留触屏（破坏桌面） |

## 3. 测试策略 / Test Strategy

| AC | 测试 / Test |
|---|---|
| AC-1 | `dev/shot.gd` 多分辨率截图；冒烟断言 `vp` 与内容矩形 |
| AC-2 | 冒烟：`InputEventScreenTouch` + 3 次 `ScreenDrag`，断言位移误差 ≤ 2 逻辑单位 |
| AC-3 | 冒烟：手机模式无 FOCUS 控件、系数恒 1.0；桌面 SHIFT 仍 0.4 |
| AC-4 | 冒烟：暂停后 `state == PAUSED`，世界节点 `process_mode == DISABLED` |
| AC-5 | 单测：`sanitize_name` 边界；冒烟：选名字后存档条目合法 |
| AC-6 | 冒烟：四角元素矩形在安全区内 |
| AC-7 | `build_pwa.py` 产出 + `check_assets.py`（零素材）+ manifest 断言 |
| AC-8 | 手工（iPhone）：最高密度 60 秒帧率 |
| AC-9 | 冒烟：按钮尺寸 ≥ 60 逻辑单位、文字不裁切、按下高亮 |
| AC-10 | 桌面：`dev/tests/run_tests.gd` + `dev/smoke_test.gd` 全绿；截图对比 |

```powershell
# 桌面回归
& $g --headless --path . --script "res://dev/tests/run_tests.gd"
& $g --path . --script "res://dev/smoke_test.gd" --quit-after 6000

# 触屏布局（模拟）
$env:BJ_MOBILE = "1"   # 沿用 21 点的调试开关名
& $g --path . --script "res://dev/smoke_test.gd" --resolution 393x852 --quit-after 6000
```

## 4. 风险 / Risks

**中文**：

| 风险 | 兜底 |
|---|---|
| `world.gd` 779 行里散落 `Input.is_key_pressed`，替换不彻底 | 先 grep 出全部调用点，改为读输入向量；冒烟覆盖四方向 |
| 触屏与键盘同时存在时输入打架 | 以"最后一次输入来源"为准；桌面不接触屏事件 |
| `expand` 后旧视觉（星空、滚动背景）出现接缝 | 背景按 `vp` 平铺，不依赖 960 常量 |
| PWA 脚本泛化后 21 点回归 | 泛化时保持默认参数等于 21 点现状，并重跑它的构建 |
| iOS 上 `ScreenDrag` 在边缘被系统手势抢占 | 底部按钮留安全区；拖动不要求按在特定区域 |
