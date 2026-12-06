# 004 技术方案 / Technical Plan

> 规格 / Spec: [spec.md](../007-secret-input/spec.md)

## 1. 方案 / Approach

**中文**：新增 `InputSequence`（RefCounted）做序列识别，`table_view` 在 `_on_key` 入口喂键；触发后只改筹码与表现，不动状态机。

**English**: A `InputSequence` detector fed at the top of `_on_key`; on success only chips and visuals change.

## 2. 技术选型 / Tech Choices

| 决策 | 选择 | 理由 | 放弃 |
|---|---|---|---|
| 识别算法 | 缓冲区前缀比对 | 10 个键、O(1) 状态，容错逻辑清晰 | 正则/字符串拼接（两套状态，易错） |
| 存放位置 | `scripts/core/` | 纯逻辑，能进单测套件 | 写在 view 里（不可测） |
| 金色闪光 | `_draw()` 全屏 `draw_rect` + 衰减变量 | 零依赖、不打断输入 | shader（过度设计） |
| 一次性标记 | `boost_used` 布尔，领取本金时复位 | 最小状态 | 记到存档（彩蛋不该持久） |

## 3. 测试策略 / Test Strategy

| AC | 测试 / Test |
|---|---|
| AC-1 | `test_input_sequence.gd`：5 组序列（完整/错键/重复首键/半途/大小写无关的 B、A） |
| AC-2 | `smoke_test.gd`：喂完整序列后断言筹码与峰值 |
| AC-3 | `smoke_test.gd`：再次喂序列，断言筹码不变 |
| AC-4 | `smoke_test.gd`：断言 `message == "SECRET CODE"` |
| AC-5 | `smoke_test.gd`：断言 phase 不变 |

```powershell
& $g --headless --path . --script "res://dev/tests/run_tests.gd"
& $g --path . --script "res://dev/smoke_test.gd" --quit-after 3000
```

## 4. 风险 / Risks

**中文**：

| 风险 | 兜底 |
|---|---|
| 序列中的方向键会改注额 | 触发瞬间不做额外处理；若要更"干净"，后续可在 `progress() > 0` 时暂缓改注 |
| 有玩家反馈"按了没反应" | 提供 `BOOST ALREADY USED` 的明确提示，不静默 |
| 手滑多按一次 `↑` 导致白按 | 首键重启逻辑已覆盖 |
