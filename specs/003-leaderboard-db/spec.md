# 003 排行榜持久化数据库 / Leaderboard Persistence DB

> 状态 / Status: Implemented
> 负责人 / Owner: @1827405153
> 关联 / Links: [002-thunder-fighter](../002-thunder-fighter/spec.md)（首个使用方）
> 分支 / Branch: `feat/002-thunder-fighter`（随 002 一起交付）

## 1. 背景 / Context

**中文**：002 的排行榜是裸 JSON 文件，没有备份、没有原子写入，且代码写死在游戏里，换一个游戏就得重抄一遍。用户要求：分数保存后要真正落盘，用一个小而轻的数据库层管理，并且以后所有带排行榜的游戏都用同一套。

**English**: The 002 leaderboard was a bare JSON file with no backup or atomic writes, and the code lived inside the game. The user asked for a small, lightweight persistence layer that survives restarts and is reused by every game with a leaderboard.

## 2. 目标 / Goals

**中文**：提供一个零依赖、单文件、可跨游戏复用的排行榜数据库：原子写入、自动备份、损坏回退、按游戏隔离、Top-N 可配。

**English**: Provide a zero-dependency, single-file, reusable leaderboard database with atomic writes, automatic backup, corruption fallback, per-game isolation and configurable Top-N.

## 3. 非目标 / Non-goals

- 不引入 SQLite、ORM 或任何第三方数据库依赖 / No SQLite, ORM or third-party database dependencies.
- 不做在线排行榜、云同步、多进程并发写 / No online boards, cloud sync or multi-process writes.
- 不做数据加密 / No encryption.
- 不做跨设备迁移 / No cross-device migration.

## 4. 验收标准 / Acceptance Criteria

- **AC-1**：保存分数后重启游戏，排行榜仍在（写入 `user://` 持久化目录）。
- **AC-2**：保存为原子操作：先写 `.tmp`，成功后再替换正式档；中途失败不损坏原档，且旧档自动备份为 `.bak`。
- **AC-3**：主档损坏时回退读取 `.bak`；两者都坏则回退空榜且不崩溃。
- **AC-4**：按 `game_id` 隔离数据，默认路径为 `user://<game_id>_leaderboard.json`；Top-N 可配置。
- **AC-5**：名字规则保持 2–20 字符、只允许字母数字空格与 `-_`；分数降序、同分先到先排。
- **AC-6**：模块以 `shared/leaderboard_db.gd` 为唯一源，通过 `tools/sync_shared.cmd` 同步到各游戏；CI 校验副本一致性。
- **AC-7**：单元测试覆盖原子写入、备份回退、损坏回退、名字规则与排序（全量 < 5 秒）。

## 5. 影响面 / Impact

**中文**：Thunder Fighter 的排行榜改用共享模块；未来游戏直接复用；`仓库规范检查` 新增 shared 同步校验。

**English**: Thunder Fighter switches to the shared module; future games reuse it; the repo CI gains a shared-sync check.

## 6. 开放问题 / Open Questions

> 本轮已全部关闭 / all resolved.

- [x] Q-1：用 SQLite 还是单文件 JSON？→ JSON：零依赖、可读、可跨平台。
- [x] Q-2：数据库文件放哪？→ `user://`（Windows 为 `%APPDATA%\Godot\app_userdata\<游戏>\`），能随 EXE 运行持久化；EXE 本身只读，不能写入。
- [x] Q-3：要不要备份？→ 要，保留一份 `.bak`，损坏时自动回退。
