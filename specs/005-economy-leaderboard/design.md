# 002 详细设计 / Detailed Design

> 规格 / Spec: [spec.md](spec.md)
> 状态 / Status: Approved

## 1. 体验目标 / Experience Goals

**中文**：进入游戏前先"坐上牌桌"——领取本金这一步要有仪式感，不是弹窗而是邀请。输光时不能是死路：救急金按钮要显眼但不廉价，像赌场经理递上一摞筹码。结束时要有一张"成绩单"，峰值和最终金额并排，像记账本。

**English**: Claiming the bankroll should feel like being invited to a table, not dismissed by a dialog. The bailout must read as the manager sliding you chips, not a free-money button. The end screen is a ledger: peak and final amounts side by side.

## 2. 会话流程 / Session Flow

**中文**：

```
标题页 → 领取本金（5,000）→ 牌桌循环（下注/结算）
                                   ├→ 筹码 < 10 → 救急金（+1,000）或结束
                                   └→ 下注态 END SESSION → 写入排行榜 → 排行榜页
排行榜页 → 再开一局 / 返回标题
```

- 会话 = 一次"领取本金 → 结束"的完整过程
- 一次会话只写一条排行榜记录（AC-5 不得重复写入）
- 中途退出程序视为放弃，不写记录

**English**: Title → claim 5,000 → table loop → bailout or end → leaderboard → replay or title. One session writes exactly one leaderboard entry; quitting mid-session writes nothing.

## 3. 经济系统 / Economy

**中文**：

| 项 | 值 | 说明 |
|---|---|---|
| 初始本金 | **5,000** | 领取后 `bankroll = 5000`（AC-1） |
| 救急金 | **1,000** | 筹码 < 10 时可领，不限次数（AC-2） |
| 峰值 | `max(chips)` | 每次领取与每手结算后更新（AC-3） |
| 最终金额 | 结束时的 `chips` | 允许为 0 |
| 最小/最大注 | 10 / 500 | 沿用 001 |

- 峰值包含本金本身（刚领取时 `peak = final = 5000`）
- 救急金会计入峰值（否则"领了钱却不算数"违背直觉）
- 不设"破产惩罚"，娱乐向

**English**: 5,000 opening, 1,000 bailout (bailout counts toward peak), peak = running max of chips including the opening claim, final = chips at session end.

## 4. 排行榜 / Leaderboard

**中文**：

- 存储：`user://leaderboard.cfg`，`[entries]` 下按 `0..N` 存 `{peak, final, ts}`，最多保留 16 条
- 展示：按 `peak` 降序取前 8 条，同分按 `ts` 新者优先（AC-5）
- 每条显示：`#序号  峰值  最终  相对时间`
- 当前这局的记录高亮（金色描边），其余为普通行
- 空榜时显示 `NO RECORDS YET — GO MAKE ONE`
- 原子写：先写 `.tmp` 再 rename，损坏时回落为空榜并提示一次

**English**: Stores up to 16 entries in `user://leaderboard.cfg`, displays top 8 by peak (ties by recency), highlights the current session, shows an empty state, and writes atomically.

## 5. UI 布局与按钮风格 / Layout & Buttons

**中文**：

**纵向重排（目标：按钮不再贴底）**

| 元素 | 旧 y | 新 y |
|---|---|---|
| 庄家手牌中心 | 140 | 132 |
| 庄家点数标签 | 235 | 224 |
| 桌面标语 | 272 | 252 |
| 注区圆心 / 半径 | 316 / 52 | 302 / 46 |
| 玩家手牌中心 | 440 | 414（底边 491） |
| 玩家点数标签 | 547 | 518 |
| **动作按钮** | **636** | **552（高 50）** |
| 底部提示行 | 596 | 668 |

按钮行下方留出 668–700 的呼吸区放快捷键提示（`M MUTE · ESC PAUSE`）。

**老钱风按钮（AC-6）**，由外到内：

1. 外框：1px 金线（可用态 75% 透明，禁用态 18%）
2. 内衬：inset 4px 的 1px 金线（30% / 8%）
3. 底色：`#04120E` 65% 不透明度，顶部一道 1px 高光（白 8%）模拟打光
4. 端饰：左右各两道短竖线 + 一个 3px 菱形，仅在可用态绘制
5. 文字：Georgia Bold 15px，字距 +3，金色；禁用态 30% 透明
6. 快捷键提示：9px，位于文字下方 6px
7. 主行动（DEAL / HIT / NEXT HAND）额外一道内发光（金 12%），引导视线

**English**: Vertical re-flow lifts the action row from y=636 to y=552 with a 50px height, leaving a breathing band below. Buttons are double-ruled gold with diamond end-caps, a top highlight, Georgia small-caps labels, and a subtle inner glow on the primary action.

## 6. 动效与反馈 / Motion & Feedback

**中文**：

- 领取本金：金额从 0 滚动到 5,000（0.6 秒），伴随 `chip_payout` 音效
- 救急金：同一动效，节奏更快（0.4 秒），音效 `chip_bet` 两连
- 峰值刷新：HUD 上峰值旁出现一次金色闪光（0.3 秒）
- 结束会话：牌桌淡出 0.25 秒 → 排行榜行逐条淡入（每条间隔 60ms）
- 排行榜行不做过冲缩放（账面感要求克制）

**English**: Claim counts up 0→5,000 over 0.6s with chip audio; the bailout uses the same count-up in 0.4s; a new peak flashes gold in the HUD; ending fades the table and staggers leaderboard rows in at 60ms intervals.

## 7. 测试与 AC 映射 / Testing & AC Mapping

| AC | 验证方式 / Verification |
|---|---|
| AC-1 | 冒烟测试：标题 → 领取 → 断言 `bankroll == 5000`、`phase == "betting"` |
| AC-2 | 冒烟测试：把 chips 置为 0 → 领取救急金 → 断言 `== 1000`；单测覆盖边界（chips == 9 可领、== 10 不可领） |
| AC-3 | 单测 `test_leaderboard.gd`：序列 [5000, 4000, 7000, 3000] → `peak == 7000` |
| AC-4 | 冒烟测试：结束会话后 `leaderboard.size() == 1`；再次结束不重复写 |
| AC-5 | 单测：写入 20 条 → 只保留 16，展示前 8，按 peak 降序；序列化往返一致 |
| AC-6 | 冒烟测试断言按钮矩形 `y >= 540 && y + h <= 602`，且玩家手牌底边 ≤ 500 |

## 8. 风险与备选 / Risks & Alternatives

**中文**：

| 风险 | 兜底 |
|---|---|
| 布局上移后注区与玩家手牌重叠 | 已用几何断言（AC-6）卡住；重叠时优先压缩注区半径 |
| 老钱风做过头显得脏 | 金线一律 ≤ 1px，底色不透明度 ≤ 65%，不做纹理 |
| 排行榜无感（每次都是 5,000 开局） | 峰值作为主排序键，鼓励"打到多少"而不是"剩多少"；后续可加"最高连赢" |
| 存档损坏导致排行榜读不出 | 解析失败回落空榜，不阻塞游戏 |

**English**: Overlap risk is capped by a geometry assertion; ornament is limited to 1px rules and ≤65% fills; peak is the ranking key so the board rewards high-water marks; corrupt saves fall back to an empty board.
