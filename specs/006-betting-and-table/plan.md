# 003 技术方案 / Technical Plan

> 规格 / Spec: [spec.md](../006-betting-and-table/spec.md)

## 1. 方案 / Approach

**中文**：把"注额怎么变"抽成 `Bankroll` 上的两个纯函数（`next_bet` / `clamp_bet`），让 UI 与测试共用同一套规则；`GameFlow.begin` 改用 `bankroll.can_place()` 校验（梭哈豁免 10 的倍数）；牌桌绘制拆成 `_draw_rail / _draw_felt / _draw_table_decor / _draw_arc_text` 四个私有函数。

**English**: Put bet arithmetic into two pure `Bankroll` helpers used by both UI and tests, validate with `can_place()` so all-in is legal, and split table drawing into rail/felt/decor/arc-text helpers.

## 2. 技术选型 / Tech Choices

| 决策 | 选择 | 理由 | 放弃 |
|---|---|---|---|
| 桌沿 | `StyleBoxFlat` 粗边框圆角环 | 一行代码得到平滑圆角环，比手绘路径稳 | 手绘 Polygon2D 圆环（接缝明显） |
| 绒布渐变 | 6 层内缩提亮 + 30 层同心圆 | 无 shader、无贴图（AC-9 继续成立） | 生成贴图（违反零素材）、shader（gl_compatibility 兼容性风险） |
| 弧形文字 | 逐字旋转 + `draw_set_transform` | 无依赖，精确控制字距 | 贴图文字（模糊、不可缩放） |
| 注额规则 | `Bankroll` 静态函数 | 单测直接打，UI 只调用 | 分散在 UI 里（不可测） |
| 自动纠正 | 统一 `_clamp_bet()` 在状态变化后调用 | 一个入口，不会漏 | 每个操作各自判断 |

## 3. 测试策略 / Test Strategy

| AC | 测试 / Test |
|---|---|
| AC-1 | `test_betting.gd`：`next_bet(50, 10, 5000)`、`next_bet(50, 100, 5000)`、上界夹紧 |
| AC-2 | `test_betting.gd`：`valid_bet(5050, 5050) == true`；`begin(5050)` 成功 |
| AC-3 | `test_actions.gd`：`begin(1000)` 在 1000 余额下成功 |
| AC-4 | `test_betting.gd`：`clamp_bet(500, 300) == 300`、`clamp_bet(500, 305) == 300`、`clamp_bet(500, 5) == 0` |
| AC-5 | 人工看截图；冒烟断言牌桌装饰常量存在 |
| AC-6 | 冒烟：筹码行与动作行几何关系 |

```powershell
& $g --headless --path . --script "res://dev/tests/run_tests.gd"
& $g --path . --script "res://dev/smoke_test.gd" --quit-after 3000
```

## 4. 风险 / Risks

**中文**：

| 风险 | 兜底 |
|---|---|
| 取消上限后 `bet` 可能为 0（chips < 10）导致 `begin` 报错 | `_clamp_bet` 把 0 视为"不可下注"，`DEAL` 禁用 |
| 旧测试断言"超过最大注被拒绝"会失败 | 同步改为"超过余额被拒绝"，并在 tasks 中注明规则变更 |
| 圆角环叠加后边缘层级错乱 | 固定绘制顺序：房间 → 绒布 → 光 → 木沿 → 皮革 → 金线 |
| 6 个筹码按钮与 CASH OUT 挤在一起 | 分两行（488/552），中间留 22px |
