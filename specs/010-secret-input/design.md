# 010 详细设计 / Detailed Design

> 规格 / Spec: [spec.md](spec.md)

## 1. 体验目标 / Experience Goals

**中文**：输入层要对"非常规按键序列"有容错能力：手滑多按一次不打断，按错了重来即可；命中后战斗资源立刻拉满并给出清晰反馈。同时 HUD 在任何资源数量下都不崩版式。

**English**: Tolerant sequence matching, immediate resource payoff with clear feedback, and a HUD that holds up at any resource count.

## 2. 序列匹配 / Sequence Matching

**中文**：

| 场景 | 行为 |
|---|---|
| 完整序列 `↑ ↑ ↓ ↓ ← → ← → B A` | 命中，返回 `true`，缓冲清空 |
| 多按一次首键（`↑↑↑↓↓…`） | 仍命中（取最长且仍是前缀的后缀） |
| 中途按错 | 清空重来；若错键正好是首键则作为新的第一步 |
| 半截序列 | 不命中，`progress()` 反映已匹配步数 |

实现：`scripts/core/input_sequence.gd`，纯逻辑 `feed(code) -> bool`，与 21 点的实现一致，可单测。

## 3. 资源兜底 / Resource Guards

| 项 | 规则 |
|---|---|
| 武器等级 | `weapon_level = Weapon.MAX_LEVEL`（3） |
| 炸弹 | `bombs = 99`（HUD 显示 `x99`） |
| 无敌 | `invuln = maxf(invuln, 5.0)` 秒 |

只在 `PLAYING` 状态生效；`PAUSED / TITLE / GAMEOVER / NAME_ENTRY / LEADERBOARD` 不响应。

## 4. 反馈 / Feedback

- 横幅：`SECRET CODE`（金色，像素字体 ×4），副标题 `MAX POWER · 99 BOMBS · 5S SHIELD`，2.5 秒
- 音效：复用 `bomb`
- HUD：本局生效后显示小号 `BOOST` 标记
- HUD 炸弹：≤4 逐个绘制图标，>4 显示 `x N`

## 5. 状态与重置 / State

`used` 标记与序列缓冲在 `start_game()` 重置；排行榜照常记录，HUD 有标记。

## 6. 测试 / Testing

| AC | 方式 |
|---|---|
| AC-1 | `dev/tests/test_input_sequence.gd`：完整 / 多按首键 / 错键 / 半截 / 前缀保留 |
| AC-2/3 | `dev/boost_check.gd`：满级、99 炸弹、≥5 秒无敌、二次不生效、重开重置 |
| AC-4 | `dev/shot.gd` 截图 |
| AC-5 | 冒烟：方向输入仍由键盘驱动 |
| AC-6 | 截图：99 炸弹时 HUD 显示 `x99` 而非图标墙 |

## 7. 风险 / Risks

| 风险 | 兜底 |
|---|---|
| 序列监听吞掉方向键 | 只读监听，移动仍走 `Input.is_key_pressed` 轮询 |
| 浏览器快捷键冲突 | 画布已获焦点且 PWA 全屏 |
| 大额炸弹撑爆 HUD | 图标限流 + 数字显示 |
