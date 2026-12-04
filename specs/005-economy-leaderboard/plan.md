# 002 技术方案 / Technical Plan

> 规格 / Spec: [spec.md](../005-economy-leaderboard/spec.md)

## 1. 方案 / Approach

**中文**：新增一个引擎无关的 `Leaderboard`（RefCounted，负责读写与排序），把"会话"的概念显式加到 `table_view.gd`（`session_peak` / `session_recorded`），并把按钮绘制抽成一个带装饰的私有函数。规则内核（`scripts/core/` 的 shoe/hand/rules/game_flow）**一行不改**。

**English**: Add an engine-free `Leaderboard` (RefCounted) for persistence and sorting, make the session explicit in `table_view.gd` (`session_peak`, `session_recorded`), and extract ornate button drawing into one helper. The rules core is untouched.

## 2. 技术选型 / Tech Choices

| 决策 | 选择 | 理由 | 放弃 |
|---|---|---|---|
| 存储 | `ConfigFile` + `.tmp` 原子写 | 人可读、易回滚、无依赖 | JSON 文件、SQLite |
| 记录结构 | `{peak:int, final:int, ts:int}` | 够排行榜用，不引额外字段 | 保存每手历史（体积大、无用） |
| 排序 | `Array.sort_custom` 按 peak 降序、ts 降序 | 稳定、可测 | 每次插入排序（无必要） |
| 会话状态 | `table_view` 上的两个字段 | 最小改动，不污染 GameFlow | 给 GameFlow 加会话概念 |
| 按钮绘制 | 一个 `_draw_ornate_button()` | 五处按钮共用，风格一致 | 每处单独画 |
| 数字滚动 | `Tween.method` 插值 | 已有动效体系 | 手写计时器 |

## 3. 测试策略 / Test Strategy

| AC | 测试 / Test |
|---|---|
| AC-1 | `smoke_test.gd`：标题 → 领取 → 断言 5000 |
| AC-2 | `test_leaderboard.gd` 边界 + `smoke_test.gd` 领取流程 |
| AC-3 | `test_leaderboard.gd`：峰值序列 |
| AC-4 | `smoke_test.gd`：结束后条数 = 1，重复结束不变 |
| AC-5 | `test_leaderboard.gd`：16 条上限、前 8 排序、序列化往返 |
| AC-6 | `smoke_test.gd`：按钮矩形与手牌底边几何断言 |

```powershell
& $g --headless --path . --script "res://dev/tests/run_tests.gd"
& $g --path . --script "res://dev/smoke_test.gd" --quit-after 3000
```

## 4. 风险 / Risks

**中文**：

| 风险 | 兜底 |
|---|---|
| 排行榜写文件在 Web 导出下不可用（浏览器无 `user://` 持久写） | Web 版降级为内存榜（仍可玩），README 标注 |
| 重复写入同一会话 | 用 `session_recorded` 布尔位锁死，单测覆盖"结束两次" |
| 布局改动破坏既有冒烟断言 | 冒烟测试同步更新为新的几何常量，失败即回滚布局 |
| 存档路径受沙箱限制（开发期） | 开发期写入失败只打印，不抛异常 |

**English**: The Web build degrades to an in-memory board; a `session_recorded` latch prevents double writes; smoke geometry assertions move with the layout; save failures print and continue.
