# 003 详细设计 / Detailed Design

> 规格 / Spec: [spec.md](spec.md)
> 说明：本文件描述存储与恢复策略，不写代码。

## 1. 存储格式 / Storage Format

单个 JSON 文件，结构固定：

```json
{
  "version": 1,
  "game": "thunder-fighter",
  "entries": [
    {"name": "ACE", "score": 1234, "wave": 7, "combo": 12, "date": 1796309858}
  ]
}
```

- `version`：结构版本，未来迁移用。
- `game`：写入时的游戏标识，读取只信目录隔离，不靠该字段。
- `entries`：已排序、已截断到 Top-N 的数组。

**中文**：JSON 便于人工排查与备份，体积通常 < 10 KB，读写一次在毫秒级。
**English**: JSON keeps the file inspectable and tiny; reads and writes stay in the millisecond range.

## 2. 原子写入 / Atomic Writes

```text
1. 写入 <path>.tmp
2. 若正式档存在：覆盖 <path>.bak 为当前正式档
3. 删除正式档，把 .tmp 重命名为正式档
```

- 任何一步失败都不影响已有正式档。
- 正常路径下 `.tmp` 不会残留；测试断言其不存在。
- 备份策略只保留一份，够用且不膨胀。

## 3. 损坏恢复 / Corruption Recovery

| 情况 | 行为 |
|---|---|
| 正式档合法 | 直接加载 |
| 正式档损坏、`.bak` 合法 | 回退加载 `.bak`，下次保存自动重建正式档 |
| 两者都损坏 | 回退空榜，游戏可继续玩，不崩溃 |

**中文**：损坏不等于丢档——只要曾经成功保存过一次，`.bak` 里就有一份上一版数据。
**English**: A corrupt file is not a lost board: the previous successful save still lives in `.bak`.

## 4. 共享机制 / Sharing Across Games

- 唯一源：`shared/leaderboard_db.gd`。
- 同步工具：`tools/sync_shared.cmd` 把 `shared/*.gd` 复制到 `games/<game>/scripts/shared/`。
- CI：`.github/scripts/check_shared.py` 比较 SHA-256，副本与源不一致直接失败。
- 新增游戏时：运行同步脚本即可获得同一套排行榜能力，不需要重写。
- 引擎限制：每个游戏是独立 Godot 工程，`res://` 不能跨工程引用，因此采用「单一源 + 同步副本 + CI 校验」而不是软链接。

## 5. 游戏集成 / Game Integration

Thunder Fighter 的接入点：

| 时机 | 行为 |
|---|---|
| 启动 | `LeaderboardDB.new("thunder-fighter")` → `load_saved()` |
| 提交成绩 | `add(...)` → `save()` → 进入排行榜界面 |
| 关闭窗口 | `NOTIFICATION_WM_CLOSE_REQUEST` 再保存一次 |
| 读取失败 | 回退空榜，UI 显示 `NO SCORES YET` |

文件位置：`%APPDATA%\Godot\app_userdata\Thunder Fighter\thunder-fighter_leaderboard.json`（`.bak` 同目录）。

## 6. 测试与验收 / Testing & AC Mapping

| AC | 验证方式 |
|---|---|
| AC-1 | 单测：保存 → 新建实例加载 → 记录仍在 |
| AC-2 | 单测：保存后 `.tmp` 不存在；重复保存产生 `.bak` |
| AC-3 | 单测：手工写坏主档 → 加载回退 `.bak`；双坏 → 空榜 |
| AC-4 | 单测：默认路径含 `game_id`；Top-N 截断 |
| AC-5 | 单测：名字规则、排序、同分先到 |
| AC-6 | CI：`check_shared.py` 比对副本哈希 |
| AC-7 | `dev/tests/test_leaderboard.gd`，全量 < 5 秒 |

## 7. 风险 / Risks

| 风险 | 应对 |
|---|---|
| 玩家手工改档刷分 | 本地单机不防作弊，属已知限制 |
| 磁盘满/权限不足导致保存失败 | `save()` 返回 false，游戏内不崩溃，下次再存 |
| 两份副本漂移 | CI 哈希校验 + 同步脚本 |
| 未来结构变更 | `version` 字段预留迁移入口 |
