# 002 雷霆战机 / Thunder Fighter

> 状态 / Status: Implemented
> 负责人 / Owner: @1827405153
> 关联 / Links: 重构 `games/starfall-catch`
> 设计 / Design: [design.md](design.md)
> 分支 / Branch: `spec/002-thunder-fighter`

## 1. 背景 / Context

**中文**：现有的 Starfall Catch 是「左右接星星」的单线玩法，操作维度少、没有成长曲线，玩两分钟就见底。希望把它重构成竖屏弹幕射击（雷霆战机）：敌人越来越强、连击计分、本地排行榜，配合像素美术和顺滑手感，成为仓库里第一个「能反复玩」的作品。

**English**: The current Starfall Catch is a one-dimensional catch-the-star game with no progression. We are rebuilding it as a vertical bullet-hell shooter (Thunder Fighter): escalating enemies, combo scoring, a local leaderboard, pixel art and smooth controls — the first genuinely replayable piece in this repo.

## 2. 目标 / Goals

**中文**：玩家在 540×960 竖屏中驾驶战机自动开火，穿越不断增强的敌机波次，用连击拿分，阵亡后成绩进入本地 Top-10 排行榜。

**English**: The player pilots a ship in a 540×960 portrait field with auto-fire, survives increasingly hard waves, scores through combos, and lands on a local Top-10 leaderboard after dying.

## 3. 非目标 / Non-goals

- 不做在线排行榜（v1 只做本地 Top-10）/ No online leaderboard in v1.
- 不做多人、联机、云存档 / No multiplayer, networking or cloud saves.
- 不做背景音乐（BGM），v1 只做程序化音效 / No background music in v1; procedural SFX only.
- **本期只做 Windows EXE**，不做 Web / 移动端导出；后续按需单独立项 / Windows EXE only in this version; no Web or mobile export yet.
- 不做触屏专门适配（Web 手机可玩，但不做虚拟摇杆）/ No dedicated touch controls.
- 不引入外部美术素材、字体、音频或第三方库 / No external art, font, audio assets or third-party libraries.

## 4. 验收标准 / Acceptance Criteria

| # | 中文 | English |
|---|---|---|
| **AC-1** | 视口 540×960，窗口可缩放；像素按整数倍最近邻放大，不出现模糊或半像素。 | 540×960 viewport; resizable window; integer nearest scaling, no blur or half-pixels. |
| **AC-2** | 方向键/WASD 移动：加速度 1800 px/s²、上限 420 px/s、松手阻尼；按住 Shift 聚焦，速度降为 40% 并显示 3 px 判定点；60 与 120Hz 下手感一致。 | Arrow/WASD movement with 1800 px/s² acceleration, 420 px/s cap and damping; Shift focus slows to 40% and shows a 3 px hitbox; identical feel at 60 and 120 Hz. |
| **AC-3** | 自动开火；武器 1 级 8 发/秒、3 级 16 发/秒；子弹走对象池，游戏过程中发射路径零 `new`。 | Auto-fire: 8 shots/s at level 1, 16 at level 3; bullets use object pooling with zero allocation on the fire path. |
| **AC-4** | 5 种敌机（直冲、斜飞、蛇形、炮台、重甲）+ 每 5 波 Boss；每波 HP +8%、速度 +6%、弹速 +4%，30 波封顶。 | 5 enemy types (diver, strafer, zigzag, turret, tank) plus a boss every 5 waves; per wave HP +8%, speed +6%, bullet speed +4%, capped at wave 30. |
| **AC-5** | 得分 = 基础分 × 连击倍率；2.5 秒内连续击杀累积连击，受击清零；倍率 1–5x 封顶。 | Score = base × combo multiplier; kills within 2.5 s build combo, taking damage resets it; multiplier capped at 5x. |
| **AC-6** | 本地排行榜保留 Top-10：分数降序、同分先到先排；结束后玩家输入名字（2–20 字符，非法长度不可提交）；重启后保留；存档损坏时回退空榜且不崩溃。 | Local Top-10: score descending, earlier entry wins ties; player enters a name after the run (2–20 chars, invalid length cannot submit); survives restart; corrupt save falls back to an empty board without crashing. |
| **AC-7** | 像素风（pixel style）：全部图形程序化绘制、无图片文件；整数倍最近邻缩放；爆炸为像素粒子（≤60），受击闪白、屏幕震动、三层视差星空。 | Pixel-art style: all graphics procedurally drawn with no image files; integer nearest scaling; pixel-particle explosions (≤60), hit flash, screen shake and a 3-layer parallax starfield. |
| **AC-8** | 中端机 60 fps：同屏 200 发子弹 + 30 敌人不丢帧；游戏循环内无每帧堆分配。 | 60 fps on mid-range hardware with 200 bullets and 30 enemies on screen; no per-frame heap allocation in the game loop. |
| **AC-9** | 计分/连击/难度曲线/排行榜为纯逻辑类，单测全绿且全量 < 5 秒；冒烟测试覆盖「开局 → 一波 → 结算」。 | Scoring, combo, difficulty and leaderboard are pure logic classes with green unit tests under 5 s; smoke test covers start → one wave → game over. |
| **AC-10** | Windows 单文件 EXE 可运行：导出 `build/windows/ThunderFighter.exe`，双击即玩，无需安装运行库。 | Windows single-file EXE: exports `build/windows/ThunderFighter.exe`, double-click to play with no extra runtime. |
| **AC-11** | 音效程序化合成（无音频文件）：射击、命中、爆炸、受击、拾取、Boss 警告、结算；同时发声 ≤ 8；可静音并记忆设置。 | Procedurally synthesized SFX (no audio files) for shoot, hit, explosion, player hit, pickup, boss warning and game over; ≤ 8 concurrent voices; mute toggle persisted. |

## 5. 影响面 / Impact

- **中文**：替换现有 `games/starfall-catch`（git 历史保留）；`games/README.md`、根 README、CI 测试路径、`dev/` 脚本同步更新；旧玩法与旧场景删除。
- **English**: Replaces `games/starfall-catch` (history preserved in git); updates the games index, root README, CI test paths and `dev/` scripts; old mechanics and scenes are removed.

## 6. 开放问题 / Open Questions

> 本轮已全部关闭 / all resolved in review.

- [x] Q-1：「像素分割」= **像素风格（pixel style）**；程序化像素美术，不做低分辨率后处理，也不做画面分割。
- [x] Q-2：**替换** Starfall Catch（git 历史保留，旧目录删除）。
- [x] Q-3：结束后由玩家**自己输入名字**，长度 **2–20 字符**。
- [x] Q-4：**暂定竖屏 540×960**；维护者说明后续可能要求改横屏，届时另开 spec 调整。
- [x] Q-5：v1 **需要程序化音效**（不引入音频素材），BGM 不在本期范围。
