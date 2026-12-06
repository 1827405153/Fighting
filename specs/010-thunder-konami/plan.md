# 010 技术方案 / Technical Plan

> 规格 / Spec: [spec.md](../010-thunder-konami/spec.md)

## 1. 方案 / Approach

**中文**：直接复用 21 点已经验证过的三段式结构：

```
Konami（纯逻辑匹配器）→ game.gd 监听键盘 → world.grant_cheat() 改数值
```

- `konami.gd` 从 `blackjack/scripts/core/konami.gd` 原样复制
- `game.gd` 在 `_on_key` 最前面喂键，命中则调用 `_grant_cheat()`
- `world.gd` 提供 `grant_cheat()`，只改 `weapon_level` / `bombs` / `invuln`

**English**: Reuse Blackjack's three-layer pattern: pure matcher → key listener → world mutation.

## 2. 技术选型 / Tech Choices

| 决策 | 选择 | 理由 | 放弃 |
|---|---|---|---|
| 匹配器 | 复用 21 点实现 | 已验证、可单测、行为一致 | 重写（重复且易错） |
| 监听位置 | `game._on_key` 最前 | 一处在手，所有状态可控 | 放到 world（与 UI 状态耦合） |
| 生效状态 | 仅 `PLAYING` | 避免标题/结算误触 | 全局生效（可能在菜单触发） |
| 频次 | 每局一次 | 与 21 点一致 | 无限次（破坏体验） |
| 排行榜 | 照常记录 + HUD 标记 | 不改共享存档结构 | 加字段（要改 shared 模块） |

## 3. 测试策略 / Test Strategy

| AC | 测试 |
|---|---|
| AC-1 | `dev/tests/test_konami.gd` 四类用例 |
| AC-2/3 | `dev/smoke_test.gd` 追加：`grant_cheat()` 后断言数值；二次触发不叠加 |
| AC-4 | `dev/shot.tscn` 增加"触发秘籍"截图 |
| AC-5 | 冒烟断言方向输入仍工作 |

```powershell
& $env:GODOT_BIN --headless --path . --script "res://dev/tests/run_tests.gd"
& $env:GODOT_BIN --headless --path . --script "res://dev/smoke_test.gd"
```

## 4. 风险 / Risks

| 风险 | 兜底 |
|---|---|
| 键盘事件先被 `_unhandled_input` 的 match 吞掉 | 喂键放在 match 之前并 `return` 前先判断 |
| 无敌时间被 `_update_player` 每帧递减覆盖 | 用 `maxf(invuln, 5.0)` 抬升，不减半 |
| 单测运行超过 5 秒 | 匹配器是纯数组操作，微秒级 |
