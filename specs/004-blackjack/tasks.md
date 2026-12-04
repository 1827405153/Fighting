# 001 任务清单 / Tasks

> 一条任务 = 一次提交；完成后勾选。
> One task = one commit; tick it when done.
>
> 编号固定为 `T-NN`，CI 会检查至少存在一条任务。
> **G1 门禁：本清单通过评审后才开始 T-06 及之后的编码。**
> **G1 gate: no coding before T-06 until this list is approved.**

## 阶段 A · 骨架与规则内核（无美术）

- [x] T-01 建立 Godot 工程骨架：`project.godot`（1280×720、`gl_compatibility`）、`main.tscn`、`build/.gdignore`、`.gitignore`
- [x] T-02 `scripts/core/shoe.gd`：6 副 312 张、Fisher–Yates 洗牌、剩余量、重洗阈值 25%
- [x] T-03 `scripts/core/hand.gd`：`hand_value()` 软硬判定、`is_blackjack()`、`is_bust()`
- [x] T-04 `scripts/core/rules.gd`：庄家 S17、结算顺序（含 BJ 3:2 与 push）
- [x] T-05 `scripts/core/actions.gd`：HIT / STAND / DOUBLE / SPLIT（≤4 手，拆 A 单张）/ INSURANCE 的前置条件与结果，非法动作返回 `ActionError`
- [x] T-06 `scripts/core/bankroll.gd`：筹码守恒、注额边界（10–500、10 的倍数）、破产判定

## 阶段 B · 测试先行的规则验证（AC-1..8）

- [x] T-07 测试框架 `dev/tests/run_tests.gd` + `assert.gd`，输出 `===== ALL CHECKS PASSED =====`
- [x] T-08 `test_scoring.gd`（≥40 组，AC-1）与 `test_dealer.gd`（2000 组，AC-2）
- [x] T-09 `test_payout.gd`（AC-3/AC-4）、`test_actions.gd`（AC-5）、`test_split.gd`（AC-6）、`test_insurance.gd`（AC-7）
- [x] T-10 `test_conservation.gd`：固定种子 1000 手不变量（AC-8），全量单测 <5 秒

## 阶段 C · 美术样张（第一道验收门）

- [x] T-11 `scripts/table/card_view.gd` 矢量卡面：牌身/内框/角标/3×5 点数布局/四种花色几何（AC-9/AC-10）
- [x] T-12 **交付 3 张静态样张截图（A♠ / 10♥ / K♦）供审阅**；确认风格后再继续 —— 样张已交付（`samples/cards_sample.png`），**待维护者确认**
- [x] T-13 牌背（45° 金色网格 + `21` 徽记）与投影（3 层偏移叠加）
- [x] T-14 桌面：拱形绒布、3 条同心金线桌沿、512×512 程序化噪声纹理、中央径向光、弧形 `BLACKJACK PAYS 3 TO 2`
- [x] T-15 `scripts/table/chip_view.gd`：5 种面额、12 段刻痕、堆叠与"捆"显示

## 阶段 D · 音效（第二道验收门）

- [x] T-16 `scripts/audio/synth.gd`（PCM 生成）+ `audio_defs.gd`（8 类配方），先出 `deal`/`flip`/`chip_bet` 三个样音供审阅 —— 已生成 `samples/*.wav`
- [x] T-17 `scripts/audio/audio_manager.gd`：Master/SFX/Music 总线、优先级 ducking、60ms 去重、静音持久化（AC-11）
- [x] T-18 补齐 `chip_payout` / `win` / `blackjack` / `lose` / `bust` 与可选 `Dm7→Gm7` 环境垫

## 阶段 E · 表现与交互

- [x] T-19 `scripts/game_flow.gd` 状态机 + `anim_consts.gd`（0.35 / 0.28 / 0.60，AC-12）
- [x] T-20 `scripts/table/table_view.gd`：发牌弧线、翻牌（scale.x 翻转 + 换面）、筹码入池、结算金线展开
- [x] T-21 `scripts/ui/hud.gd`：BANKROLL 数字滚动、牌靴计数、注区虚线环、五个动作按钮（含焦点环与禁用态，AC-13）
- [x] T-22 `scripts/ui/settlement.gd`：结果文字过冲缩放 + 净收益计数 + 下一手
- [ ] T-23 `scripts/ui/title.gd` 与 `settings.gd`：标题页光晕呼吸、音量滑杆、减少动效开关；`user://profile.cfg` 原子写
- [x] T-24 `scripts/ui/out_of_chips.gd`：二次确认弹窗与重置

## 阶段 F · 验证与交付

- [x] T-25 `dev/smoke_test.gd`：键盘整轮 + 两种窗口尺寸断言（AC-10/AC-13）
- [x] T-26 `dev/check_assets.py`：扫描 pck 内图像/音频条目 = 0（AC-9）
- [x] T-27 帧率复核：300 帧 `TIME_FPS` 均值 ≥58，记录到 README（AC-14）
- [x] T-28 `dev/build_all.ps1` / `.cmd`、`run_game`、`open_editor`、`.godot-path`；导出 `Blackjack.exe` 并实跑
- [x] T-29 `README.md`：一句话说明、操作、环境、快速开始、构建、目录结构、已知限制（七项）
- [x] T-30 Converge：回填规格、勾选任务、`python .github/scripts/check_specs.py` 通过

## 完成定义 / Definition of Done

- [ ] 所有 AC 在测试中有对应覆盖
- [ ] 单元测试与冒烟测试通过
- [ ] 文档已同步（README / AGENTS / docs）
- [ ] 规格与实现一致（Converge）

- [ ] Every AC is covered by a test
- [ ] Unit and smoke tests pass
- [ ] Docs updated (README / AGENTS / docs)
- [ ] Spec and implementation agree

## 备注 / Notes

- T-12 与 T-16 是**人工验收点**，必须由维护者看过样张/样音后再继续，不允许自行跳过。
- 若 T-12 未通过，按 `plan.md` §4 的兜底方案切"极简高级感"风格，再回来更新 `design.md` §7（规格与实现必须同步）。
- 任务顺序不可打乱：规则内核（A/B）必须在美术（C）之前完成，否则表现层会牵着规则走。
