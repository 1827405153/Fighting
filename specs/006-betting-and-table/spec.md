# 003 下注体验与牌桌美术 / Betting UX & Table Art

> 状态 / Status: Approved
> 负责人 / Owner: @1827405153
> 关联 / Links: 基于 001/002
> 分支 / Branch: `spec/003-betting-and-table`

## 1. 背景 / Context

**中文**：目前只有 `↑/↓` 每次 ±10，下大注要点几十次；500 的硬上限挡住了"梭哈"；余额变少时注额不会自动下调，还得手动减；桌面只有一块纯色绿布，不像牌桌。

**English**: Betting only moves in ±10 steps, the 500 cap blocks all-in, the bet is not clamped when the bankroll shrinks, and the table is a flat green rectangle.

## 2. 目标 / Goals

**中文**：玩家能用 3 种方式快速下注（逐档、筹码键、梭哈），注额永远不超过余额且不需要手动纠正，桌面上有真正的木质桌沿、皮革包边、金色滚边、下注区弧形文字、筹码盘与牌靴盒。

**English**: Three ways to size a bet, a bet that never exceeds the bankroll without manual fixing, and a table that looks like a table.

## 3. 非目标 / Non-goals

**中文**：不做拖拽筹码、不做多注区、不做注额记忆、不做 3D 透视、不做可换桌布皮肤。

**English**: No chip dragging, multiple betting spots, bet memory, 3D perspective, or table skins.

## 4. 验收标准 / Acceptance Criteria

- **AC-1** 快捷加注：`↑/↓` 每次 ±10；`Shift+↑/↓` 每次 ±100；下注态提供 6 个筹码按钮 `10 / 25 / 50 / 100 / 500 / ALL IN`，点击即把该面额加到当前注额（超过余额时按 AC-4 纠正）。
- **AC-2** 梭哈：`ALL IN` 按钮把注额设为**当前全部余额**（允许非 10 的倍数，如 5,050），并可直接发牌。
- **AC-3** 上限：取消 500 上限，**最大注 = 当前余额**；最小注仍为 10。
- **AC-4** 自动纠正：任何时刻若 `bet > chips`，注额自动降为 `min(chips, floor(chips/10)*10)`；若 `chips < 10` 则注额为 0 且 `DEAL` 禁用。触发点：结算后、领取本金/救急金后、点击筹码按钮后。
- **AC-5** 牌桌美术：桌面必须由以下要素构成，不允许是纯色矩形——木质外沿（含高光）、皮革包边、金色滚边、绒布渐变与中央光、下注区弧形文字 `BLACKJACK PAYS 3 TO 2`、筹码盘（右下）、牌靴盒（右上）。
- **AC-6** 几何不冲突：筹码按钮行与动作按钮行不重叠（`chip_row.y + h <= action_row.y`），且都不与玩家手牌（底边 ≤ 500）重叠。

## 5. 影响面 / Impact

**中文**：改动 `bankroll.gd`（取消上限、允许梭哈）、`game_flow.gd`（下注校验）、`test_actions.gd`（下注规则断言）、`table_view.gd`（下注 UI 与牌桌绘制）。不改变结算与胜负逻辑。

**English**: Touches bankroll, the bet validation in game_flow, one test, and table_view. Settlement and hand evaluation are unchanged.

## 6. 开放问题 / Open Questions

- [x] Q-1 步长：`↑/↓` = 10，`Shift` 修饰 = 100。**不引入输入长按**（键盘长按在不同帧率下不稳定）。
- [x] Q-2 梭哈是否受"10 的倍数"限制：**不受限**，梭哈额 = 全部余额。
- [x] Q-3 牌桌形状：**圆角矩形桌**（非半圆），因为 16:9 画面里半圆桌会浪费两侧空间。

**English**: Step 10 / Shift-step 100, no long-press; all-in is exempt from the multiple-of-10 rule; a rounded-rectangular table fits 16:9 better than a half-round one.
