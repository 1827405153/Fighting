# 004 隐藏输入序列 / InputSequence Code

> 状态 / Status: Approved
> 负责人 / Owner: @1827405153
> 关联 / Links: 基于 001/002/003
> 分支 / Branch: `spec/004-seq-boost`

## 1. 背景 / Context

**中文**：玩家要求加入经典彩蛋：键盘输入 `↑↑↓↓←→←→BA` 触发作弊，一次性获得一大笔筹码。这是游戏文化里的固定梗，做成彩蛋能显著提升"有人认真做过"的感觉，同时不破坏正常玩法。

**English**: Add the classic InputSequence code Easter egg: `↑↑↓↓←→←→ B A` grants a large one-time pile of chips.

## 2. 目标 / Goals

**中文**：在任意界面按出完整隐藏输入序列后，立刻获得 **+10,000 筹码**，并伴随一次明显的视觉与听觉反馈；同一会话内只能生效一次。

**English**: Anywhere in the game, entering the sequence grants +10,000 chips with a clear audio-visual payoff, once per session.

## 3. 非目标 / Non-goals

**中文**：不做多个隐藏输入、不做作弊菜单、不做密码输入框、不做"作弊后排行榜打标记"（彩蛋不惩罚玩家）、不在屏幕上提示序列内容。

**English**: No other boosts, no boost menu, no password box, no leaderboard flagging, and no on-screen hint of the sequence.

## 4. 验收标准 / Acceptance Criteria

- **AC-1** 序列识别：连续按下 `↑ ↑ ↓ ↓ ← → ← → B A` 返回"触发"；任何一步按错则重新开始匹配（若按错的键正好是序列首键 `↑`，则把它当作新的第一步）。
- **AC-2** 奖励：触发后 `chips += 10000`，且 `peak` 同步更新（作弊产生的峰值计入排行榜）。
- **AC-3** 每会话一次：同一会话内第二次触发不再加钱，只提示 `BOOST ALREADY USED`；重新领取本金（新会话）后恢复可用。
- **AC-4** 反馈：触发时显示 `SECRET CODE` 与 `+10,000`，播放 `blackjack` 音效，全屏金色闪光 0.6 秒内衰减到 0，筹码数字滚动到新值。
- **AC-5** 不干扰正常操作：隐藏输入输入过程中的 `↑/↓` 仍会改变注额（这是正常按键的副作用），但触发瞬间不改变当前游戏阶段。

## 5. 影响面 / Impact

**中文**：新增 `scripts/core/input_sequence.gd`（纯逻辑）与 `test_input_sequence.gd`；`table_view.gd` 只加一个入口与一段表现；不改变规则内核、结算与排行榜格式。

**English**: Adds an engine-free detector plus its test; table_view gains one entry point and one feedback sequence. The rules core, settlement and leaderboard format are unchanged.

## 6. 开放问题 / Open Questions

- [x] Q-1 奖励金额：**+10,000**（约两倍本金，够玩很久但不至于让排行榜失去意义）。
- [x] Q-2 是否可重复：**每会话一次**，避免无限刷分。
- [x] Q-3 是否计入峰值：**计入**（峰值就是"打到过多少"）。
- [x] Q-4 序列里是否需要 `Start`：不需要，经典街机版本到 `B A` 为止。
