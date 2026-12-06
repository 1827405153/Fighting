# 010 雷霆战机科乐美秘技 / Thunder Fighter Konami Code

> 状态 / Status: Approved（2026-12-06）
> 负责人 / Owner: @1827405153
> 关联 / Links: 参照 007-konami-cheat（21 点的同款彩蛋）、009-thunder-mobile
> 分支 / Branch: `feat/thunder-konami`

## 1. 背景 / Context

**中文**：21 点里已经有科乐美秘技（`↑↑↓↓←→←→BA` 领 10,000 筹码），雷霆战机没有。作为同一仓库的两个作品，彩蛋应当成对出现；雷霆战机的秘籍自然落在"给资源"上——满火力、炸弹管够、短暂无敌。

**English**: Blackjack already has the Konami easter egg; Thunder Fighter does not. In a shooter the natural payoff is resources — max weapon, plenty of bombs, a short shield.

## 2. 目标 / Goals

**中文**：在游戏过程中输入 `↑ ↑ ↓ ↓ ← → ← → B A`，立即获得**火力拉满 + 炸弹 99 + 5 秒无敌**，并给出明确反馈；每局只能触发一次。

**English**: Typing the sequence mid-run grants max weapon, 99 bombs and a 5-second shield, with clear feedback, once per run.

## 3. 非目标 / Non-goals

**中文**：不做手机端的触屏等价输入（无键盘）；不改排行榜结构；不提供关闭秘籍的开关。

**English**: No touch equivalent (no keyboard), no leaderboard schema change, no on/off switch.

## 4. 验收标准 / Acceptance Criteria

- **AC-1** 序列：键盘依次按下 `↑ ↑ ↓ ↓ ← → ← → B A` 触发；**手滑容错**——多按一次 `↑`、或中途按错后重来，仍能触发。
- **AC-2** 效果：武器等级立即拉到 `Weapon.MAX_LEVEL`；炸弹数变为 99；无敌计时至少 5 秒（与已有无敌取较大值）。
- **AC-3** 频次：**每局一次**；`start_game()` 时重置。重复输入提示 `CHEAT ALREADY USED`，不再生效。
- **AC-4** 反馈：触发瞬间屏幕出现横幅 `KONAMI CODE` 与副标题 `MAX POWER · 99 BOMBS · 5S SHIELD`，持续约 2.5 秒；同时播放一次低音音效。
- **AC-5** 不干扰正常操作：方向键仍然驱动移动（秘籍监听不吞事件）；`B`/`A` 在游戏中无既有功能，不冲突；暂停/标题/排行榜等状态不响应秘籍。
- **AC-6** 单测：序列匹配器覆盖"完整序列""多按一次首键""中途按错""部分序列不误触"四类用例。

## 5. 影响面 / Impact

**中文**：新增 `scripts/core/konami.gd`（复用 21 点实现）、`world.gd` 增加 `grant_cheat()`、`game.gd` 增加监听与横幅、`dev/tests/test_konami.gd`；不改玩法数值与存档格式。

**English**: New `konami.gd` (reused from Blackjack), a `grant_cheat()` on world, input + banner in game, and a unit test. No gameplay balance or save-format change.
