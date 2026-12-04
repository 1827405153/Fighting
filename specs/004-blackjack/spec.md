# 001 21点 · Blackjack

> 状态 / Status: Draft
> 负责人 / Owner: @1827405153
> 关联 / Links: 新工程，无 issue；PR 待创建
> 分支 / Branch: `spec/001-blackjack`
> 工程路径 / Project: `games/blackjack`

## 1. 背景 / Context

**中文**：这是 SDD 流程在"小工具/小游戏"上的第一次完整落地，选 21 点是因为规则边界清晰（可以彻底单元测试），而表现层空间极大（光影、牌面、手感、音效）——正好用来验证这套流程能不能同时管住"逻辑正确"和"体验好看"这两件性质完全不同的事。不做的话，工作区里只有一个已完成的接星星工程，SDD 在非 Fighting 仓库里是否真的可执行仍未验证。

**English**: This is the first full SDD run on a small game outside the Fighting repo. Blackjack is chosen because its rule edges are crisp (fully unit-testable) while its presentation surface is wide (light, card art, feel, audio) — which tests whether one process can govern both "correct" and "beautiful". Without it, SDD remains unproven for this workspace.

## 2. 目标 / Goals

**中文**：玩家双击 EXE 后，能在 30 秒内看懂界面并完成一手牌；每一手牌的结算都给出零歧义的视觉与听觉反馈；整个游戏在 2560×1440 窗口下依然锐利、在 1280×720 下依然清晰，且**不依赖任何外部图片与音频素材**。

**English**: A player launches the EXE, understands the table within 30 seconds, and finishes a hand; every settlement has unambiguous visual and audio feedback; the game stays sharp at 2560×1440 and legible at 1280×720 — with **zero external image or audio assets**.

## 3. 非目标 / Non-goals

**中文**：

- 不做多人、联机、排行榜（`shared/leaderboard_db.gd` 不在本期范围）
- 不做真钱、充值、任何赌博性质的经济系统（纯娱乐筹码）
- 不做移动端与 Web 端（本期只交付 Windows 单文件 EXE；Web 另开规格）
- 不做 3D、不做真人荷官视频
- 不做多语言 UI（UI 固定英文，符合赌场语汇；文档双语）
- 不做算牌提示、策略表教学、胜率显示（会破坏"玩家自己判断"的体验）

**English**: No multiplayer, online play, or leaderboards; no real-money or gambling economy (entertainment chips only); no mobile/Web in this scope (Windows EXE only; Web gets its own spec); no 3D or live-dealer video; no localized UI (English UI, bilingual docs); no card-counting hints, strategy tables, or odds display.

## 4. 验收标准 / Acceptance Criteria

**中文**：每条都必须能被自动测试或可复核的步骤验证。

- **AC-1** 点数计算：`A` 自动按 1 或 11 取值，使手牌总和 ≤21 且尽可能大；含多张 `A`（如 A+A+9 计 21、A+A+A 计 13）；J/Q/K 计 10。给定任意牌组，`hand_value()` 结果与手工计算的期望值一致（≥ 40 组用例）。
- **AC-2** 庄家策略 S17：庄家点数 <17 必须继续要牌，≥17 必须停牌；**软 17 停牌**（A+6 不再要）。对 2000 组随机手牌断言"该继续/该停"的判定完全符合 S17。
- **AC-3** 黑杰克赔付 3:2：下注 100、玩家首两张为黑杰克、庄家非黑杰克时，净赢 150（筹码 1000 → 1150）。
- **AC-4** 平局退还本金：玩家与庄家最终点数相同（含同为 21 但非黑杰克）→ 净变化 0，筹码回到下注前数值。
- **AC-5** 加倍：仅在手牌恰为 2 张时可用；加倍后筹码扣除与注额等量，且**只补一张牌**后立即结算；3 张及以后禁止加倍。
- **AC-6** 分牌：同点数两张可拆，最多拆到 4 手；每手独立与庄家结算；拆 `A` 后每手仅发一张且不可再要牌，此时 21 点按 1:1 赔付（不按 3:2）；拆后每手可再加倍（`A` 除外）。
- **AC-7** 保险：庄家明牌为 `A` 时可选；保险额上限为原注一半；庄家黑杰克时保险赔 2:1 且原注判负；庄家非黑杰克时保险注判负、牌局继续。
- **AC-8** 筹码守恒：任意一手结束后，`结算后筹码 = 结算前筹码 + 净收益`，且净收益与手牌结果、注额、加倍/分牌/保险记录一致。用 1000 手随机对局做不变量断言，不允许出现筹码凭空增减或负数下注。
- **AC-9** 零外部素材：导出产物中**不含任何图片或音频资源**（`Import`/`pck` 清单中 `.png/.jpg/.webp/.ogg/.wav/.mp3` 条目数 = 0）；所有卡面、桌面、筹码、音效均由代码生成。
- **AC-10** 矢量卡面与缩放：在 1280×720 与 2560×1440 两个窗口尺寸下，卡牌宽高比偏差 ≤1%，牌面元素（点数、花色、边框）不出现位图拉伸或模糊；窗口任意缩放到 16:9 下布局不重叠、不出界。
- **AC-11** 音效齐全与静音：8 类事件音效（`deal` `flip` `chip_bet` `chip_payout` `win` `lose` `blackjack` `bust`）全部存在且能被对应事件触发；静音开关打开后主输出增益 = 0 且重启后仍保持静音。
- **AC-12** 动效时序：发牌单张 0.35s（±0.02）、翻牌 0.28s（±0.02）、结算动画 0.60s（±0.02），动画控制器可被测试直接读取时长常量并断言。
- **AC-13** 键盘完整可玩：全程不碰鼠标可完成"下注 → 发牌 → 要牌/停牌 → 结算 → 下一手"一整轮；当前可交互项有可见焦点，每个操作在界面上有快捷键提示。
- **AC-14** 帧率：1280×720、桌面上同时存在 12 张牌 + 20 个筹码、连续 300 帧，平均帧时间 ≤16.7ms（60 FPS）。

**English**: Each criterion is automatically testable or has a reproducible manual step. AC-1 soft/hard ace values; AC-2 dealer stands on soft 17; AC-3 blackjack pays 3:2; AC-4 push refunds; AC-5 double only on two cards and draws exactly one; AC-6 splits up to four hands, split aces get one card and pay 1:1; AC-7 insurance at half the bet; AC-8 bankroll conservation over 1000 random hands; AC-9 zero image/audio assets in the export; AC-10 vector cards, ≤1% aspect drift across two window sizes; AC-11 eight synthesized SFX plus a persistent mute; AC-12 fixed animation timings readable by tests; AC-13 full keyboard play with visible focus; AC-14 60 FPS at 1280×720.

## 5. 影响面 / Impact

**中文**：

- 新增独立工程 `games/blackjack/`，不修改 `starfall-catch`、`Fighting` 及任何现有代码
- 复用 Fighting 的 `specs/templates/` 与 `check_specs.py`，不改动其内容
- 无破坏性变更；不触碰 `main` 分支，本工程独立提交
- 产物：`build/windows/Blackjack.exe`（单文件，约 100–110 MB，与引擎模板体积一致）
- 磁盘：预计新增 ≤ 250 MB（工程 + 导出产物），在 100 GB 预算内

**English**: Adds an isolated project; changes nothing in existing projects; reuses Fighting's templates and validator unchanged; no breaking change. Output is a single-file EXE around 100–110 MB; disk impact ≤ 250 MB.

## 6. 开放问题 / Open Questions

**中文**：以下问题已全部决议（2026-12-04 G1 评审），实现阶段按此执行。

| 编号 | 决议 | 说明 |
|---|---|---|
| Q-1 字体 | **复制 Windows 系统字体**（Georgia 系列） | 维护者决定。缓解措施：`fonts/` 加入 `.gitignore` **不入库**，仅本机使用；仓库若公开不携带该字体。README 标注授权限制 |
| Q-2 UI 语言 | **英文 UI**（`DEALER` `HIT` `STAND` `DOUBLE` `SPLIT` `INSURANCE` `BLACKJACK` `PUSH`） | 符合赌场语汇；字体已有 CJK 字形但 UI 不用中文 |
| Q-3 庄家偷看 | **美式 peek**：明牌 `A`/`10` 时先看暗牌，庄家黑杰克立即结算 | 与多数赌场一致 |
| Q-4 分牌后加倍 | **允许**（DAS），拆 `A` 除外 | 标准规则 |
| Q-5 视觉基调 | **Art Deco 1920s 赌场** | 墨绿绒布 + 发丝金线 + 几何放射 + 暖光晕 |
| Q-6 音效风格 | **克制的高级感**：噪声类为主 + 大三和弦上行；不做老虎机音效 | 无异议，按 design §8 |
| Q-7 历史记录 | **首版不做** | 不记录最近 10 手，保持界面干净 |

**规则集最终确定**：6 副牌 / 庄家 S17 / 黑杰克 3:2 / 保险 2:1（上限半注）/ 分牌最多 4 手 / 拆 A 单张按 1:1 / 允许 DAS / 平局退本金。

**English**: All seven questions are resolved as of the 2026-12-04 G1 review. Font: Windows system fonts (Georgia family), kept out of version control via `.gitignore` because redistribution is not licensed. UI stays English. Dealer peeks on A/10 (American peek). Double after split allowed except aces. Art Deco visual direction. Restrained audio. No hand history in v1. Final rule set: six decks, S17, 3:2 blackjack, 2:1 insurance capped at half the bet, up to four hands, split aces get one card and pay 1:1, DAS allowed, pushes refund.

---

## 需求确认 / Confirmation

> 本规格已于 2026-12-04 通过 G1 评审：视觉 Art Deco、系统字体、标准赌场规则、先出样卡与样音再实现。
> State: **Approved**。代码实现从 T-01 开始，T-12/T-16 两个样张门禁仍需人工确认。
> Approved at G1 on 2026-12-04. Implementation starts at T-01; the T-12 and T-16 sample gates still require human sign-off.
