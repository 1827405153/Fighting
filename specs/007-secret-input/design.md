# 004 详细设计 / Detailed Design

> 规格 / Spec: [spec.md](spec.md)
> 状态 / Status: Approved

## 1. 体验目标 / Experience Goals

**中文**：懂这个梗的玩家会心一笑，不懂的玩家也不会被影响——没有提示、没有菜单，纯粹是"知道的人才知道"。触发瞬间要像老虎机中了大奖那样有一记金光，但只持续半秒，不打断牌局。

**English**: Insiders smile, everyone else is unaffected — no hints, no menu. The payoff is a half-second gold flash, not a cutscene.

## 2. 序列与容错 / Sequence & Tolerance

**中文**：

```
↑ ↑ ↓ ↓ ← → ← → B A
```

- 用一个长度 10 的滑动缓冲比对
- 每输入一个键，检查缓冲区是否仍是序列的**前缀**
- 不是前缀 → 清空；若该键等于首键 `↑`，则以它重新开始（允许 `↑↑↑↓↓…` 这种"手滑多按一次"仍能触发）
- 触发后清空缓冲，防止长按重复

**English**: A 10-slot buffer compared against the sequence prefix each key; mismatches reset, except that a mismatching `↑` restarts the buffer so a stray extra Up still works.

## 3. 奖励 / Reward

**中文**：

| 项 | 值 |
|---|---|
| 筹码 | **+10,000** |
| 峰值 | 同步取 `max(peak, chips)`（AC-2） |
| 次数 | 每会话 1 次，`boost_used` 标记；新会话在领取本金时复位（AC-3） |

**English**: +10,000 chips, peak updated, once per session, reset when a new session claims its bankroll.

## 4. 反馈 / Feedback

**中文**：

1. 全屏金色覆盖层，`alpha = 0.20 × flash`，`flash` 在 0.6 秒内线性衰减到 0（AC-4）
2. 中央大字 `SECRET CODE`（34px 金色，0.85→1.0 过冲）
3. 下方 `+10,000`（22px，浅金）
4. 音效 `blackjack`（上行的琶音 + shimmer），0.7 秒
5. 筹码数字用 0.6 秒滚动到新值
6. 2.2 秒后自动清除文字，回到正常界面（AC-5：不改变 phase）

**English**: A gold overlay decaying over 0.6s, a `SECRET CODE` + `+10,000` banner with overshoot, the blackjack arpeggio, a 0.6s count-up, and auto-clear after 2.2s without touching the phase.

## 5. 实现边界 / Implementation Boundary

**中文**：

- `scripts/core/input_sequence.gd`：`feed(keycode) -> bool`、`reset()`、`progress()`。**不依赖引擎节点**，可单测。
- `table_view.gd`：`_on_key` 最前面调用 `seq.feed(code)`；返回真则 `_apply_boost()` 并 `return`
- 触发后不清空当前手牌、不改变 `flow.state`，玩家可以继续当前这一手

**English**: The detector is engine-free; the view only feeds keys and renders feedback. Game state is untouched.

## 6. 测试与 AC 映射 / Testing & AC Mapping

| AC | 验证方式 / Verification |
|---|---|
| AC-1 | `test_input_sequence.gd`：完整序列触发；错键重置；`↑↑↑↓↓←→←→BA` 仍触发；半途 `B` 不触发 |
| AC-2 | 冒烟：触发后 `chips` 增加 10000 且 `peak` 同步 |
| AC-3 | 冒烟：第二次触发不再加钱 |
| AC-4 | 截图 + 冒烟断言 `message == "SECRET CODE"` |
| AC-5 | 冒烟：触发前后 `phase` 不变 |

## 7. 风险与备选 / Risks & Alternatives

| 风险 | 兜底 |
|---|---|
| `↑/↓` 在序列中会改变注额，玩家察觉 | 这是可接受的副作用；若反感，可在部分匹配时暂缓改注（会牺牲"正常按键"手感） |
| 玩家用外挂/连发器刷 | 每会话一次的标记已挡住；真要刷也只能重开会话 |
| 与未来"键位自定义"冲突 | 检测器只看 keycode，未来接入自定义键位时改输入层即可 |
