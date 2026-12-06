# 010 详细设计 / Detailed Design

> 规格 / Spec: [spec.md](spec.md)

## 1. 体验目标 / Experience Goals

**中文**：在弹幕里快死的时候想起来"还有秘籍"，手指一路按下去，屏幕炸出一行金字，火力瞬间变成满级三向弹，炸弹从 2 变 99，身上套 5 秒无敌——一种"作弊被允许"的爽感，但不能让正常玩的人觉得被冒犯。

**English**: A panic-moment payoff: type the code, get a gold banner, triple-shot max power, 99 bombs and a 5-second shield.

## 2. 触发与容错 / Trigger & Tolerance

**中文**：

| 场景 | 行为 |
|---|---|
| 完整序列 | 触发 |
| 多按一次 `↑`（`↑↑↑↓↓←→←→BA`） | 仍触发（取最长且仍是前缀的后缀） |
| 中途按错（如 `↑↑↓↓←←→←→BA`） | 清空缓冲，需重来；若错键正好是 `↑` 则以它重新开始 |
| 序列未完成 | 不触发、无任何提示 |

实现复用 21 点的 `scripts/core/konami.gd`：纯逻辑、可单测，`feed(code) -> bool`。

**English**: Reuse the exact matcher from Blackjack — prefix-based longest-suffix matching, so a stray extra `↑` does not break the sequence.

## 3. 效果数值 / Effect

| 项 | 值 | 来源 |
|---|---|---|
| 武器等级 | `Weapon.MAX_LEVEL`（3） | `weapon.gd` |
| 炸弹 | 99 | 固定值 |
| 无敌 | `max(invuln, 5.0)` 秒 | 与炸弹无敌叠加取大 |

只在 `PLAYING` 状态生效；`PAUSED`、`TITLE`、`GAMEOVER`、`NAME_ENTRY`、`LEADERBOARD` 不响应（避免误触）。

## 4. 反馈 / Feedback

**中文**：

- **横幅**：屏幕上方 1/3 处，`KONAMI CODE` 用强调金色（像素字体 ×4），下方 `MAX POWER · 99 BOMBS · 5S SHIELD`（×1.6），持续 2.5 秒后淡出
- **音效**：`bomb`（低频噪声爆发），与"作弊火力"的听感一致
- **HUD 标记**：本局使用过秘籍时，分数面板右上角显示一个小号 `CHEAT` 标签（避免误以为是正常成绩）

**English**: Gold banner for 2.5 s, a `bomb` sound, and a small `CHEAT` tag in the HUD for the rest of the run.

## 5. 状态与重置 / State

**中文**：`cheat_used` 与 `konami` 缓冲在 `start_game()` 时重置；`game_over` 后保留标记（结算界面不需要展示，但重开清空）。排行榜照常记录——这是本地单人榜，秘籍成绩保留，但 HUD 有 `CHEAT` 标记。

**English**: Reset on `start_game()`; leaderboard entries are still recorded, but flagged in the HUD.

## 6. 测试 / Testing

| AC | 方式 |
|---|---|
| AC-1 | `dev/tests/test_konami.gd`：完整序列、多按首键、中途错键、部分序列 |
| AC-2 | 冒烟：调用 `world.grant_cheat()` 后断言 `weapon_level == MAX_LEVEL`、`bombs == 99`、`invuln >= 5` |
| AC-3 | 冒烟：连续两次触发，第二次不改变数值 |
| AC-4 | 截图：触发后横幅可见 |
| AC-5 | 冒烟：喂方向键后 `world.input_vector` 仍由键盘驱动（不受影响） |

## 7. 风险 / Risks

| 风险 | 兜底 |
|---|---|
| 方向键被秘籍监听"吞掉"导致不能移动 | 监听只读、不拦截事件；移动仍由 `Input.is_key_pressed` 轮询 |
| 与浏览器快捷键冲突（↑↓ 滚动） | 游戏画布已获得焦点，且 PWA 全屏无滚动条 |
| 手机端无法触发引起困惑 | 文档与规格注明"键盘彩蛋" |
