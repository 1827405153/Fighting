# 002 技术方案 / Technical Plan

> 规格 / Spec: [spec.md](spec.md)
> 设计 / Design: [design.md](design.md)

## 1. 方案 / Approach

**中文**：在 `games/thunder-fighter/` 重写工程，沿用 Godot 4.7.2 + `dev/` 工具链。代码按「纯逻辑 / 实体 / 系统 / UI / 特效」分层，纯逻辑类不依赖节点树，直接喂给单元测试。波次与难度用数据表驱动，像素美术全部程序化生成，排行榜落到 `user://` JSON。

**English**: Rebuild the project under `games/thunder-fighter/`, keeping Godot 4.7.2 and the `dev/` toolchain. Layers: pure logic, entities, systems, UI, FX. Pure logic classes have no node dependencies and are unit-tested directly. Waves and difficulty are data-driven; all pixel art is generated procedurally; the leaderboard lives in `user://` JSON.

分层与目录：

```text
games/thunder-fighter/
├── project.godot
├── scenes/            # main / title / gameover / leaderboard
├── scripts/
│   ├── core/          # 纯逻辑：score, combo, difficulty, wave_table, leaderboard
│   ├── entities/      # player, enemy, bullet, boss, powerup
│   ├── systems/       # spawner, weapon, input, collision, object_pool, audio
│   ├── fx/            # pixel_particles, screen_shake, starfield
│   └── ui/            # hud, menus, name_entry, pixel_font
├── data/              # 调色板、波次表、敌机数值
└── dev/               # run / build / tests（沿用现有结构）
```

## 2. 技术选型 / Tech Choices

| 选择 / Choice | 理由 / Why |
|---|---|
| 纯逻辑类（`RefCounted`）+ 单测 | 毫秒级、确定性，满足 AC-9 的 < 5s |
| 对象池（子弹/敌人/粒子） | 避免运行时分配，保 AC-8 的 60fps |
| 程序化像素贴图（`Image` → `ImageTexture`，nearest） | 零素材、像素精确、可换配色（AC-7） |
| 5×7 像素位图字体（自绘，代码内嵌字形表） | 像素风统一、避免系统字体缩放模糊（AC-1/AC-7） |
| 程序化音频（合成 PCM → `AudioStreamWAV`，启动时生成并缓存） | 零音频素材、音色可调（AC-11） |
| 视口整数缩放 + `canvas_items` | 像素不糊（AC-1） |
| JSON 存档（`user://leaderboard.json`） | 可读、可调试，位于 Windows 用户目录（AC-6） |
| 自建测试 runner（已有） | 不引入 GUT 等插件，保持零依赖 |

## 3. 测试策略 / Test Strategy

| AC | 测试 / Test |
|---|---|
| AC-1 | 手工：窗口 1x/2x 截图对比，确认无模糊与半像素 |
| AC-7 | 单测：像素字体字宽/换行；手工：截图对比调色板与缩放 |
| AC-11 | 单测：音效参数表完整性、并发限流；手工：听感与静音记忆 |
| AC-2 / AC-8 | 手工验证：手感、帧率；`--headless` 冒烟保证不崩 |
| AC-3 | 单测：武器等级 → 射速/伤害；池化后复用次数 |
| AC-4 | 单测：难度曲线在 1/10/30/31 波的数值与封顶 |
| AC-5 | 单测：击杀加分、连击窗口、受击清零、倍率封顶 |
| AC-6 | 单测：Top-10 排序、同分先到、损坏存档回退 |
| AC-9 | 冒烟：开局 → 生成一波 → 强制结算 → 成绩入榜 |
| AC-10 | 手工：导出 EXE 双击运行，重启后排行榜仍在 |

**中文**：纯逻辑全部进 `dev/tests/`，不依赖帧循环；场景级验证放冒烟测试。
**English**: All pure logic goes into `dev/tests/` without frame loops; scene-level checks go into the smoke test.

## 4. 风险 / Risks

| 风险 / Risk | 应对 / Mitigation |
|---|---|
| 范围膨胀（Boss、道具、音效都想要） | 分里程碑：M1 核心循环 → M2 难度与 Boss → M3 排行榜与美术打磨 |
| 程序化像素画不好看 | 先出 3 套调色板小样，选一套再铺开 |
| 弹幕性能 | 池化 + 同屏上限（200 子弹 / 60 粒子），加性能预算检查 |
| 重构断裂 | 旧代码先打 tag；新工程跑通测试再删除旧目录 |
| 手感调不出来 | 输入参数（加速度/阻尼/聚焦）做成 `data/` 可调值，便于快速迭代 |

**里程碑 / Milestones**

- **M1**：移动 + 自动开火 + 一种敌机 + 死亡结算（可玩最小闭环）
- **M2**：5 种敌机 + 难度曲线 + Boss
- **M3**：计分连击 + 排行榜 + 像素特效与配色
- **M4**：性能与 EXE 打包验证、文档收尾
