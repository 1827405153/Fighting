# 002 经济系统与排行榜 / Economy & Leaderboard

> 状态 / Status: Approved
> 负责人 / Owner: @1827405153
> 关联 / Links: 基于 001-blackjack
> 分支 / Branch: `spec/002-economy-leaderboard`

## 1. 背景 / Context

**中文**：001 里筹码是硬编码的 1000，输光只能重置，没有"我的钱"的感觉，也没有任何留存理由。玩家提出：进游戏前先领本金、输光能领救急金、并有一个记录峰值与最终金额的排行榜。

**English**: In 001 the bankroll was a hardcoded 1000 with a bare reset. Players asked for a pre-game claim, a bailout when broke, and a leaderboard recording peak and final bankroll.

## 2. 目标 / Goals

**中文**：玩家打开游戏 → 领 5,000 本金 → 牌桌上能看到自己的钱在变 → 输光能领救急金继续 → 结束时看到自己这局的峰值与最终金额，且历史最好成绩被保留。

**English**: Open the game, claim a 5,000 bankroll, watch it move at the table, take a bailout when broke, and see peak and final amounts recorded on a persistent leaderboard.

## 3. 非目标 / Non-goals

**中文**：不做充值、不做真实货币、不做联网/多人排行榜、不做每日任务、不做多账户、不做利息或投资。

**English**: No purchases, no real money, no online or multiplayer leaderboard, no dailies, no accounts, no interest or investment mechanics.

## 4. 验收标准 / Acceptance Criteria

- **AC-1** 本金领取：标题页之后进入领取页，显示 `STARTING BANKROLL 5,000`；确认后 `bankroll == 5000` 且进入下注状态。
- **AC-2** 救急金：筹码 < 10 时出现 `CLAIM BAILOUT +1,000`；点击后 `bankroll == 1000` 并回到下注状态；同一次会话内可重复领取。
- **AC-3** 峰值跟踪：会话内任意时刻 `peak == max(历史 chips)`；每手结算与每次领取后都要更新。
- **AC-4** 结束会话：`END SESSION` 按钮（任意下注态可用）或筹码耗尽后选择结束时，把 `{peak, final}` 写入排行榜一次。
- **AC-5** 排行榜：本地持久化到 `user://leaderboard.cfg`，按 `peak` 降序显示最多 8 条，每条同时显示峰值与最终金额；重启游戏后仍存在；相同会话不得重复写入。
- **AC-6** 按钮布局与风格：动作按钮整体位于 `y ∈ [540, 602]`，不与玩家手牌（底边 ≤ 500）重叠；按钮为双层金线 + 端饰 + 高光的老钱风格；禁用态不接收点击。

## 5. 影响面 / Impact

**中文**：只改 `table_view.gd` 与新增 `scripts/core/leaderboard.gd`；不改变 001 的规则内核与既有测试。新增 `user://leaderboard.cfg` 存档。UI 布局整体上移，牌桌纵向坐标调整。

**English**: Touches `table_view.gd` and adds `scripts/core/leaderboard.gd`. The rules core and its 176 assertions stay untouched. Adds one save file and shifts the table layout upward.

## 6. 开放问题 / Open Questions

**中文**：全部按下列默认实现，若有异议再改。

- [x] Q-1 本金金额：**5,000**（约 100 个最小注）。
- [x] Q-2 救急金金额与次数：**1,000，不限次数**（娱乐向，不做惩罚）。
- [x] Q-3 排行榜条数：**8 条**，只存本地。
- [x] Q-4 结束方式：下注态 `END SESSION` 按钮；筹码耗尽页也提供结束入口。

**English**: Defaults chosen: 5,000 opening bankroll, unlimited 1,000 bailouts, an 8-entry local leaderboard, and an explicit END SESSION action.
