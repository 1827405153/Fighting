# 003 技术方案 / Technical Plan

> 规格 / Spec: [spec.md](spec.md)
> 设计 / Design: [design.md](design.md)

## 1. 方案 / Approach

**中文**：新增 `shared/leaderboard_db.gd` 作为唯一实现；`tools/sync_shared.cmd` 把它复制进每个游戏工程的 `scripts/shared/`；CI 用 SHA-256 校验副本。Thunder Fighter 删除旧的 `core/leaderboard.gd`，改接共享模块。

**English**: Add `shared/leaderboard_db.gd` as the single implementation; `tools/sync_shared.cmd` copies it into each game's `scripts/shared/`; CI compares hashes. Thunder Fighter drops its local leaderboard and uses the shared module.

## 2. 技术选型 / Tech Choices

| 选择 / Choice | 理由 / Why |
|---|---|
| 单文件 JSON | 零依赖、可读、可备份；排行榜数据量极小 |
| 原子写入（tmp → rename） | 避免写一半断电导致空档 |
| `.bak` 单份备份 | 恢复能力与体积的平衡 |
| 单一源 + 同步副本 | Godot 工程无法跨 `res://` 引用，只能复制 |
| SHA-256 校验 | 用哈希而不是 diff，CI 快且明确 |
| 不引入 SQLite | 需要 GDExtension 与额外二进制，违背零依赖原则 |

## 3. 测试策略 / Test Strategy

| AC | 测试 |
|---|---|
| AC-1/AC-2 | `test_leaderboard.gd`：保存 → 新实例加载、`.tmp` 清理 |
| AC-3 | 写坏主档 → 回退 `.bak`；双坏 → 空榜 |
| AC-4/AC-5 | 默认路径含 game_id、Top-N 截断、名字与排序规则 |
| AC-6 | `check_shared.py` 在 CI 与本地执行 |
| AC-7 | 单元测试全量 < 5 秒（实测约 105 ms） |

测试使用 `res://build/` 下的临时文件，结束后清理，不污染 `user://`。

## 4. 风险 / Risks

| 风险 | 应对 |
|---|---|
| 副本忘记同步 | CI 拦截；提交前跑 `tools/sync_shared.cmd` |
| 写盘失败被静默吞掉 | `save()` 返回 bool；关闭窗口前再存一次 |
| 路径不可写（权限） | 回退为空榜，不影响游玩 |
| 未来加字段 | 用 `version` 做迁移判断 |
