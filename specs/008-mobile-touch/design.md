# 008 详细设计 / Detailed Design

> 规格 / Spec: [spec.md](spec.md)
> 状态 / Status: Approved

## 1. 体验目标 / Experience Goals

**中文**：在 iPhone 上横屏打开，应该像一款正常的手机牌桌游戏——满屏、按钮一指宽、按下去有反应；竖起来时明确告诉你"转回去"，而不是把整个游戏压成一条。

**English**: In landscape it should feel like a normal mobile card game — full-bleed, thumb-sized buttons, visible press feedback. In portrait it should simply ask you to rotate.

## 2. 布局模型 / Layout Model

**中文**：以 **1280×720 为逻辑基准**，纵向位置固定，横向随视口中心化。

```
vp = get_viewport_rect().size      # expand 模式下，宽会变、高恒为 720
cx = vp.x / 2
```

- **桌面**：`vp = 1280×720`，与旧版完全一致（AC-7）
- **横屏手机**：`vp` 变宽（如 1560×720），内容居中，绒布铺满多出来的宽度
- **竖屏**：`vp.y > vp.x`，进入转屏遮罩（AC-3）

**English**: A 1280×720 logical basis: vertical positions are fixed, horizontal positions are centered on the viewport. `expand` keeps height at 720 while width grows.

## 3. 两套尺寸 / Two Size Sets

| 元素 | 桌面 | 移动 |
|---|---|---|
| 卡片缩放 | 1.00（110×154） | 0.86（95×132） |
| 牌距 | 84 | 72 |
| 庄家 y | 132 | 108 |
| 注区 y / r | 296 / 44 | 262 / 38 |
| 玩家 y | 414 | 372 |
| 筹码行 y / h | 490 / 36 | 462 / 62 |
| 动作行 y / h | 552 / 50 | 540 / 92 |
| 按钮宽 | 140 | 176 |
| 字号（标签 / 按钮 / 提示） | 12 / 16 / 8 | 15 / 22 / 11 |
| 底部安全区 | 0 | 20 |

移动布局的按钮高度 92 逻辑单位，在 393pt 高的屏幕上 ≈ **50pt**，高于 Apple 的 44pt 建议（AC-2）。

**English**: The mobile set gives a 92-unit action button ≈ 50pt on a 393pt-tall screen, above Apple's 44pt guidance.

## 4. 竖屏遮罩 / Portrait Overlay

**中文**：纯黑底 + 金色 `ROTATE TO LANDSCAPE`（26px）+ 一行 `This game is played in landscape`（14px）+ 一个旋转手机的小图标（圆角矩形 + 弧线）。不响应牌局输入，只保留 `M` 静音。

**English**: Black screen, gold prompt, one explanatory line, a small rotate icon. No gameplay input.

## 5. 按下反馈 / Press Feedback

**中文**：

- 按下时把该按钮的矩形记为 `pressed_rect`，记录时间戳
- `_draw_ornate_button` 若当前矩形等于 `pressed_rect` 且距按下 < 140ms：叠加 `rgba(255,255,255,0.10)`、内缩 2px 重绘边框
- 桌面端鼠标移动时，悬停的按钮边框提到 0.95 不透明度
- 触屏抬起后 140ms 自动清除

**English**: A pressed rect + timestamp; the button draws a white overlay and inset border for 140ms. Hover brightens the border on desktop.

## 6. 适配细节 / Details

**中文**：

- 绒布：`Rect2(Vector2.ZERO, vp)` 铺满；桌沿内缩按 `vp` 计算，不随宽度拉伸变形
- 中央光：圆心 `(cx, vp.y * 0.45)`
- 所有 `draw_string` 的居中宽度改用 `vp.x`，避免文字偏左
- 卡牌节点缩放由 `card_scale` 统一控制；翻牌动画的 `scale:x` 回到 `card_scale` 而不是 1.0
- 旋转/窗口变化时调用 `_relayout()`（连 `get_viewport().size_changed`）

**English**: Felt fills the viewport; rails inset from it; the light centers on the viewport; string widths use `vp.x`; card nodes scale uniformly and the flip animation returns to `card_scale`; `_relayout()` runs on `size_changed`.

## 6.1 文字层（保证永不被遮挡）

HUD、点数与结算文字移到 **CanvasLayer(layer=2)** 的 `hud_layer.gd` 里绘制；卡牌是 layer 0 的子节点。
层号更高意味着**文字永远压在牌上面**，不依赖任何布局计算——即使牌摆到文字位置也看得见（见 `samples/hud_on_top.png`）。

代价：文字层每帧重绘（约十几次 draw_string），实测帧时间仍是 3.33 ms。

## 7. 测试与 AC 映射 / Testing & AC Mapping

| AC | 验证方式 / Verification |
|---|---|
| AC-1 | 截图：852×393 与 1280×720 下均无灰色区域（目视 + 像素采样角落颜色） |
| AC-2 | 冒烟：`BJ_MOBILE=1` 时 `btn_h >= 90`、`chip_h >= 60`、`font_btn >= 20` |
| AC-3 | 截图：393×852 只显示转屏遮罩；冒烟断言 `portrait == true` 且 phase 仍在 title |
| AC-4 | 冒烟：`footer_y + safe_bottom <= 720` |
| AC-5 | 读 `build/pwa/manifest.webmanifest` 断言 `orientation == "landscape"` |
| AC-6 | 冒烟：模拟点击后 `pressed_rect` 非空 |
| AC-7 | 222 条单测 + 30 项冒烟在桌面模式全绿；1280 截图目视一致 |

## 8. 风险与备选 / Risks & Alternatives

| 风险 | 兜底 |
|---|---|
| 常量改为变量后，冒烟测试读常量失败 | 同步把断言改为读实例属性 |
| `expand` 在不同引擎版本行为差异 | 以 `get_viewport_rect()` 为准，不假设 16:9 |
| 移动端 6 个筹码按钮一行放不下 | 超宽时按 2 行 3 列排布（本版先按一行，852pt 宽足够） |
| 竖屏遮罩挡住后续旋转检测 | 遮罩只依赖 `portrait` 变量，`size_changed` 时重算 |
