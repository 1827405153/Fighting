# 001 技术方案 / Technical Plan

> 规格 / Spec: [spec.md](../004-blackjack/spec.md)

## 1. 方案 / Approach

**中文**：一句话——**把规则做成不依赖引擎的纯逻辑，把表现做成只读逻辑的绘制层**，两者用一层薄状态机连接。

```
输入（键盘/鼠标）
      ↓
GameState（纯数据 + 纯函数转移）  ← 单元测试直接打这里，不建 Node
      ↓ 信号 state_changed
TableView（订阅状态，播放动画，不参与判定）
      ├→ CardView（_draw 矢量卡面）
      ├→ ChipView（_draw 筹码）
      └→ AudioManager（事件 → 合成音效）
```

关键步骤：

1. **规则内核**：`shoe.gd`（312 张、Fisher–Yates）、`hand.gd`（点数/软硬）、`rules.gd`（庄家 S17、结算顺序）、`actions.gd`（HIT/STAND/DOUBLE/SPLIT/INSURANCE 的前置条件与结果）、`bankroll.gd`（筹码守恒）。全部为 `RefCounted`，不 `extends Node`，不碰场景树。
2. **状态机**：`game_flow.gd` 只做"当前该谁动、允许哪些动作"，把 `allowed_actions()` 暴露给 UI，把 `apply(action)` 交给 rules。所有非法动作返回 `ActionError` 而不是静默忽略。
3. **表现层**：`card_view.gd` / `chip_view.gd` / `table_view.gd` 只读状态并画；动画用 `Tween`（`create_tween()`），时长常量集中放在 `anim_consts.gd` 供 AC-12 断言。
4. **音效**：`synth.gd` 生成 PCM → `AudioStreamWAV`；`audio_defs.gd` 存 8 类配方；`audio_manager.gd` 管总线、ducking、60ms 去重、静音持久化。

**English**: Split the game into an engine-free rules core (pure `RefCounted` classes), a thin flow state machine that exposes `allowed_actions()`/`apply()`, and a presentation layer that only reads state and draws. Animations use `Tween` with durations centralized in `anim_consts.gd` so AC-12 can assert them.

## 2. 技术选型 / Tech Choices

**中文**：

| 决策 | 选择 | 理由 | 放弃的方案 |
|---|---|---|---|
| 引擎 | Godot 4.7.2 | 工作区已有、模板已装、已验证可导出双端 | 手写 HTML/JS（无引擎级 Tween/音频合成便利） |
| 渲染后端 | `gl_compatibility` | Web 兼容预留；本项目无 3D/HDR 需求 | Forward+（Web 不可用） |
| 卡面 | `_draw()` 纯矢量 | 零素材（AC-9）、任意分辨率锐利（AC-10） | 生成 PNG 贴图（有素材、会模糊） |
| 阴影 | 多层偏移圆角矩形叠加 | gl_compatibility 无真实模糊，叠加足够 | 高斯模糊 shader（性能与观感都不划算） |
| 音效 | 运行时 PCM 合成 | 零音频文件（AC-9），体积为零 | 下载素材（沙箱无网络 + 授权风险） |
| 动画 | `Tween` + 集中常量 | 可测试、可跳过、可控 | `AnimationPlayer`（重、不便于断言时长） |
| 规则层 | `RefCounted` 纯逻辑 | 单测 <5 秒，不依赖帧循环 | 塞进 Node（测试必须建树，慢且脆） |
| 随机 | `RandomNumberGenerator` + 显式种子 | AC-8 的 1000 手复现需要可控种子 | `randi()` 全局（不可复现） |
| 存档 | `ConfigFile` + 原子写 | 简单、人可读、可回滚 | JSON（无原子写便利）、数据库（过重） |
| 字体 | Godot 默认字体 + 字距/描边/渐变 | 零依赖、无授权风险（Q-1 倾向） | 打包系统字体（公开仓库有授权风险） |
| 中文字形 | UI 全英文 | 默认字体无 CJK（Q-2） | 打包 CJK 字体（体积 + 授权） |

**不引入任何第三方库**，仅用引擎 API 与 GDScript 标准库。

**English**: Godot 4.7.2 on `gl_compatibility`; cards drawn as pure vectors; shadows faked with layered rounded rects; audio synthesized to PCM at runtime; `Tween` with centralized duration constants; rules as engine-free `RefCounted`; seeded RNG for reproducibility; `ConfigFile` with atomic write; default font with tracking and outline. No third-party libraries.

## 3. 测试策略 / Test Strategy

**中文**：三层，全部可一键跑。

| 层 | 位置 | 覆盖 | 速度目标 |
|---|---|---|---|
| 单元测试（纯逻辑） | `dev/tests/test_*.gd` | AC-1/2/3/4/5/6/7/8/11/12 | 全量 < 5 秒 |
| 冒烟测试（场景） | `dev/smoke_test.gd` | AC-10/13，键盘整轮 + 两种窗口尺寸 | < 10 秒 |
| 导出检查（脚本） | `dev/check_assets.py` | AC-9，扫描 pck 内的图像/音频条目 | < 2 秒 |

| AC | 测试 / Test |
|---|---|
| AC-1 | `test_scoring.gd`：≥40 组牌组断言 `hand_value` |
| AC-2 | `test_dealer.gd`：2000 组随机手牌 × S17 判定 |
| AC-3 | `test_payout.gd`：BJ 3:2，1000→1150 |
| AC-4 | `test_payout.gd`：push 净变化 0 |
| AC-5 | `test_actions.gd`：加倍条件 / 只补一张 / 扣筹 |
| AC-6 | `test_split.gd`：4 手上限 / 拆 A 单张 / 1:1 赔付 |
| AC-7 | `test_insurance.gd`：上限 / 2:1 / 非 BJ 判负 |
| AC-8 | `test_conservation.gd`：1000 手（固定种子）不变量 |
| AC-9 | `check_assets.py`：pck 清单无图片/音频扩展名 |
| AC-10 | `smoke_test.gd`：1280×720 与 2560×1440 下卡牌比例与布局边界 |
| AC-11 | `test_audio_defs.gd`：8 类配方齐全 + 静音持久化 |
| AC-12 | `test_timings.gd`：0.35 / 0.28 / 0.60（±0.02） |
| AC-13 | `smoke_test.gd`：模拟键盘完成一整轮 |
| AC-14 | 手工记录：300 帧 `TIME_FPS` 均值 ≥58（附日志） |

**运行方式**：

```powershell
# 单元测试（规则层，最快）
& "$env:GODOT_BIN" --headless --path . --script "res://dev/tests/run_tests.gd"

# 场景冒烟
& "$env:GODOT_BIN" --headless --path . --script "res://dev/smoke_test.gd"

# 素材检查（导出后）
python dev/check_assets.py build/windows/Blackjack.exe
```

**English**: Three layers — pure-logic unit tests (<5s), a scene smoke test (two window sizes plus a keyboard round), and a post-export asset scan. Every AC maps to one row above.

## 4. 风险 / Risks

**中文**：

| 风险 | 影响 | 兜底 |
|---|---|---|
| 纯逻辑与表现层耦合，测试变脆 | AC-1..8 全挂 | 规则层禁止 `extends Node`、禁止 `get_tree()`；用 lint 脚本检查 `scripts/core/` 里不出现 `Node`/`Tween` |
| `_draw()` 每帧重绘导致掉帧（AC-14） | 帧率不达标 | 只在 `state_changed` 时 `queue_redraw()`；用 `Performance.get_monitor(DRAW_CALLS)` 复查 |
| 合成音效听感廉价 | 核心诉求失败 | 先交付 3 个样音（deal/flip/chip_bet）先审后用；兜底为"只保留噪声类、去掉音调类" |
| 程序化卡面做丑 | 核心诉求失败 | 先交付 3 张样张（A/10/K）先审；兜底为极简风（无内框纹章） |
| 分牌 4 手 + 保险 + 加倍组合爆炸 | 筹码算错 | 不可变 `HandState` + 1000 手不变量测试（AC-8） |
| 导出体积被误判为"素材" | AC-9 误报 | 只扫描 `pck` 条目扩展名，不看 exe 本体（exe 含引擎模板属正常） |
| PowerShell 5.1 编码/执行策略 | 脚本跑不起来 | 所有 `.ps1` 存 UTF-8 with BOM；一律配 `.cmd` 包装器走 `-ExecutionPolicy Bypass` |

**进度风险**：本期 20 个任务，若卡在美术（T-05/T-06），先交付"可玩但朴素"的纵向切片（规则 + 基础卡面 + 基础音效），再迭代美化，**不阻塞流程验证**。

**English**: The two real risks are aesthetic (cheap-looking cards, beep-like audio), each mitigated by an early approval checkpoint with three samples before bulk implementation. Logic risk is contained by immutable hand state, a seeded 1000-hand invariant, and a lint rule that keeps `scripts/core/` free of engine types. Encoding and execution-policy findings from `starfall-catch` are already accounted for.
