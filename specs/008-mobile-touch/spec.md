# 008 触屏与自适应布局 / Touch & Responsive Layout

> 状态 / Status: Approved
> 负责人 / Owner: @1827405153
> 关联 / Links: 基于 001~007
> 分支 / Branch: `feat/mobile-touch`

## 1. 背景 / Context

**中文**：游戏已经能用 PWA 装到 iPhone 上，但布局是按 1280×720 桌面写的：非 16:9 屏幕露出大片灰底，按钮在手机上只有约 33pt 高（低于 Apple 建议的 44pt），竖屏几乎不可用。

**English**: The game installs as a PWA but the layout is desktop-fixed: gray bars on non-16:9 screens, ~33pt buttons (below Apple's 44pt), and an unusable portrait mode.

## 2. 目标 / Goals

**中文**：在 iPhone 上打开即是满屏无灰边，横屏时所有按钮都能稳稳点中并有按下反馈，竖屏时明确提示转屏。

**English**: Full-bleed on any aspect ratio, comfortably tappable controls in landscape with pressed feedback, and a clear rotate prompt in portrait.

## 3. 非目标 / Non-goals

**中文**：不做竖屏牌局布局（只提示转屏）、不做手势操作、不做手机端 UI 皮肤、不改规则与数值。

**English**: No portrait gameplay layout (prompt only), no gestures, no separate mobile skin, no rule changes.

## 4. 验收标准 / Acceptance Criteria

- **AC-1** 满屏：任意宽高比下，桌面/绒布/桌沿铺满整个可视区域，**不出现灰色未绘制区域**；内容在水平方向居中。
- **AC-2** 移动布局：触屏设备（或 `BJ_MOBILE=1` 调试开关）启用大控件布局——动作按钮高 ≥ 90 逻辑单位（约 ≥ 48pt）、筹码按钮高 ≥ 60、按钮字号 ≥ 20。
- **AC-3** 竖屏提示：可视区纵长于横时，只显示 `ROTATE TO LANDSCAPE` 遮罩，不渲染牌桌、不接受牌局输入。
- **AC-4** 安全区：移动布局底部预留 ≥ 20 逻辑单位给 Home 指示条，按钮与页脚不被遮挡。
- **AC-5** 方向声明：PWA manifest 声明 `orientation: landscape`；README/PWA 文档注明 iOS 需手动转屏。
- **AC-6** 按下反馈：任意按钮按下时，该按钮出现可见高亮（≥120ms），并在桌面端鼠标悬停时给出可点击提示。
- **AC-7** 桌面不回归：1280×720 下布局与既有截图一致，222 条单测与 30 项冒烟全部通过。

## 5. 影响面 / Impact

**中文**：改 `table_view.gd` 的布局与绘制（常量改为运行期计算的变量）、`dev/smoke_test.gd`（断言改读变量）、`dev/build_pwa.py`（manifest 方向）、文档。规则内核不动。

**English**: Touches table_view layout/drawing, the smoke assertions, the PWA manifest and docs. The rules core is untouched.

## 6. 开放问题 / Open Questions

- [x] Q-1 竖屏：**只提示转屏**，不做竖屏牌桌（成本与收益不匹配）。
- [x] Q-2 移动端筹码按钮：保留 6 个面额，缩排成一行（宽屏够放）。
- [x] Q-3 触屏检测：`DisplayServer.is_touchscreen_available()`，并提供 `BJ_MOBILE=1` 环境变量用于本机截图验证。
