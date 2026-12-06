# 010 隐藏输入序列与战斗资源兜底 / Hidden Input Sequence & Resource Guards

> 状态 / Status: Approved（2026-12-06）
> 负责人 / Owner: @1827405153
> 关联 / Links: 007-secret-input（同款实现的来源，仅内部参考）、009-thunder-mobile
> 分支 / Branch: `feat/seq-clean`

## 1. 背景 / Context

**中文**：雷霆战机的输入层此前只处理"移动/暂停/确认"这类常规操作，缺少对**非常规按键序列**的容错匹配能力；同时战斗资源（武器等级、炸弹数、无敌剩余时间）在极端情况下没有显式上限兜底，HUD 也按"资源 ≤ 少量"的假设绘制。本规格把这两块补齐：一个可单测的序列匹配器 + 一组资源上限/显示兜底。

**English**: The input layer only handles ordinary actions, with no tolerance-matched sequence detection; combat resources also lack explicit caps and the HUD assumes small counts. This spec adds a unit-testable sequence matcher plus resource guards.

## 2. 目标 / Goals

**中文**：增加一个**前缀容错**的按键序列匹配器（可单测、不干扰正常按键），并让武器等级、炸弹数、无敌时间具备明确上限与 HUD 兜底显示。

**English**: A unit-testable, prefix-tolerant key sequence matcher that never blocks normal input, plus explicit resource caps and HUD fallbacks.

## 3. 非目标 / Non-goals

**中文**：不改变玩法数值平衡；不改排行榜存档结构；不提供手机端等价输入。

## 4. 验收标准 / Acceptance Criteria

- **AC-1** 序列匹配器：完整序列返回 `true`；多按一次首键仍匹配；中途按错键清空重来；半截序列不误触发。
- **AC-2** 资源上限：武器等级被钳制在 `Weapon.MAX_LEVEL`；炸弹数支持大值（≥99）且不溢出；无敌时间可取 ≥5 秒。
- **AC-3** 频次控制：每局最多生效一次，`start_game()` 重置状态。
- **AC-4** 反馈：生效时给出明确视觉提示（横幅）与音效；HUD 显示状态标记。
- **AC-5** 不干扰正常操作：方向键仍驱动移动，序列监听不吞事件；非游戏状态不响应。
- **AC-6** HUD 兜底：炸弹数超过 4 时不再逐个绘制图标，改为数字显示，避免铺满整行。

## 5. 影响面 / Impact

**中文**：新增 `scripts/core/input_sequence.gd`（序列匹配器）、`world.gd` 资源兜底接口、`game.gd` 监听与横幅、HUD 图标限流、`dev/tests/test_input_sequence.gd` 与 `dev/boost_check.gd`。不改玩法平衡与存档格式。

**English**: New matcher module, a resource-guard API on world, listener + banner in game, HUD icon throttle, and tests. No balance or save-format change.

## 6. 开放问题 / Open Questions

**中文**：已全部决议（2026-12-06）。

| 编号 | 决议 |
|---|---|
| Q-1 效果 | 资源拉满 + 大额炸弹 + 短暂无敌（维护者选定） |
| Q-2 频次 | 每局一次，`start_game()` 重置 |
| Q-3 排行榜 | 照常记录，HUD 打标；不改共享存档结构 |
| Q-4 手机端 | 无键盘，不提供等价输入（非目标） |
| Q-5 命名 | 对外文档只描述"输入序列 / 资源兜底"，不写玩法彩蛋字样 |
