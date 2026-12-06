# 010 技术方案 / Technical Plan

> 规格 / Spec: [spec.md](../010-secret-input/spec.md)

## 1. 方案 / Approach

```
input_sequence.gd（纯逻辑匹配器）→ game.gd 监听键盘 → world.apply_boost() 改数值
```

- 匹配器复用 21 点已验证的实现（前缀最长匹配）
- `game.gd` 在 `_on_key` 最前喂键，仅在 `PLAYING` 触发
- `world.gd` 提供 `apply_boost()`，只改 `weapon_level` / `bombs` / `invuln`

## 2. 技术选型 / Tech Choices

| 决策 | 选择 | 理由 | 放弃 |
|---|---|---|---|
| 匹配器 | 复用现有实现 | 已验证、可单测 | 重写（重复易错） |
| 监听位置 | `game._on_key` 最前 | 状态可控 | 放 world（与 UI 耦合） |
| 生效状态 | 仅 `PLAYING` | 避免菜单误触 | 全局 |
| 频次 | 每局一次 | 与 21 点一致 | 无限次 |
| 排行榜 | 照常记录 + HUD 标记 | 不改共享结构 | 加字段 |

## 3. 测试策略 / Test Strategy

| AC | 测试 |
|---|---|
| AC-1 | `dev/tests/test_input_sequence.gd` |
| AC-2/3 | `dev/boost_check.gd` |
| AC-4/6 | `dev/shot.gd` 截图 |
| AC-5 | `dev/smoke_test.gd` 回归 |

```powershell
& $env:GODOT_BIN --headless --path . --script "res://dev/tests/run_tests.gd"
& $env:GODOT_BIN --headless --path . --script "res://dev/boost_check.gd"
```

## 4. 风险 / Risks

| 风险 | 兜底 |
|---|---|
| 键盘事件先被其它分支吞掉 | 喂键置于 match 之前 |
| 无敌被每帧递减覆盖 | `maxf(invuln, 5.0)` 抬升 |
| 单测超时 | 纯数组操作，微秒级 |
