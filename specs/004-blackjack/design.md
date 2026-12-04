# 001 详细设计 / Detailed Design

> 规格 / Spec: [spec.md](spec.md)
> 状态 / Status: Draft
> 说明：本文件描述「做成什么样」，不写代码。实现细节放 `plan.md`。
> This document describes **what the experience is**. Code-level decisions live in `plan.md`.

## 1. 体验目标 / Experience Goals

**中文**：

第一分钟：玩家看到一张**拱形墨绿绒布赌桌**，中央一束暖光，金色发丝线勾出桌沿。标题 `BLACKJACK` 以宽字距大写衬线感字母浮在光里，下面一行小字 `PAYS 3 TO 2`。按下空格，牌靴"啪"地轻响，第一张牌从靴口滑出、旋转、落定、翻面——**这一个动作要在 0.6 秒内让人觉得"这游戏是花钱做的"**。

第三分钟：玩家已经输了两手、赢了一手。他不再注意界面，而是在等发牌的那 0.35 秒——因为那 0.35 秒有质感：牌在桌面上有影、落地有轻微弹跳、翻面时有厚度感。赢了有克制的上行三和弦和筹码滑动的陶瓷声；输了只有一声闷响和庄家牌轻轻一推。

参考坐标：**《Balatro》的卡牌质感与动效节奏**（但不要它的迷幻滤镜）、**Art Deco 海报的几何秩序**、**《Casino Royale》片头的冷峻金色**。不要的东西：老虎机式烟花、满屏粒子、闪烁的红字。

**English**: Minute one: an arched emerald felt table, a warm key light, gold hairlines outlining the rail. The title `BLACKJACK` floats in wide-tracked capitals with `PAYS 3 TO 2` beneath. Space starts it; the shoe clicks, the first card slides out, spins, settles, flips — that single 0.6s motion must feel expensive. Minute three: the player stops looking at the UI and starts waiting for the 0.35s deal, because it has weight — shadow, a small bounce, thickness on the flip. Wins get a restrained ascending triad and ceramic chip clicks; losses get one low thud. References: Balatro's card materiality and motion rhythm, Art Deco poster geometry, Casino Royale's cold gold. Anti-references: slot-machine fireworks, particle spam, flashing red text.

## 2. 核心循环 / Core Loop

**中文**：

```
下注（筹码拖入注区）→ 发牌 2+2（庄家 1 明 1 暗）→ 玩家决策（要牌/停牌/加倍/分牌/保险）
      → 庄家按 S17 补牌（先补暗牌，逐张翻）→ 结算（筹码滑向赢家）→ 清除桌面 → 下一手
```

- **单手时长**：20–40 秒（含动画）；快节奏玩家连点可压到 12 秒（动画不阻塞决策，只阻塞结算）
- **一局（session）**：从 1000 筹码开始，到低于最小注（10）结束，约 15–40 手
- **局与局之间**：无养成、无解锁。唯一的持续感是**筹码曲线**和**最近一手的结果**（不做历史列表，见 Q-7）

**English**: Bet → deal 2+2 (one dealer hole card) → player decisions → dealer draws to S17 → settle → clear → next hand. A hand takes 20–40s; a session runs from 1000 chips to under the minimum bet, roughly 15–40 hands. No meta-progression; the only continuity is the bankroll curve.

## 3. 操作与手感 / Controls & Feel

**中文**：

| 操作 | 键盘 | 鼠标 | 说明 |
|---|---|---|---|
| 下注 +10 / −10 | `↑` / `↓` | 点筹码 | 注额必须是 10 的倍数 |
| 开始发牌 | `空格` | `DEAL` 按钮 | |
| 要牌 | `H` | `HIT` | 抽牌动画期间不接受重复输入（输入锁 380ms） |
| 停牌 | `S` | `STAND` | |
| 加倍 | `D` | `DOUBLE` | 仅两张牌时高亮，否则灰显 |
| 分牌 | `P` | `SPLIT` | 条件不满足时灰显并**不响应**（不做"点了没反应"的静默失败） |
| 保险 | `I` | `INSURANCE` | 仅庄家明 A 时出现，8 秒倒计时环 |
| 确认 / 继续 | `空格` / `Enter` | 按钮 | 结算页与下一手 |
| 暂停 / 设置 | `Esc` | 齿轮 | 音量、静音、减少动效 |

**手感要点**：

- **输入缓冲**：动画播放中按下 `H`，会在动画结束的下一帧生效（不丢输入），但同一张牌只生效一次
- **禁止连点穿透**：出手后 120ms 内忽略新的决策输入，避免玩家把 `HIT` 连点成两张
- **焦点可见**：键盘操作时当前可交互项有 2px 金色描边 + 轻微外发光（AC-13）
- **失败要有反馈**：条件不满足的按钮点击时给 8ms 的红色描边闪一下 + 极轻的 `deny` 音（不新增音效类型，复用 `lose` 的低频段）

**English**: Keyboard and mouse parity, `↑/↓` to size the bet, Space to deal, `H/S/D/P/I` for actions, `Esc` for settings. A 380ms input lock during deal animations, a 120ms anti-double-click window, buffered input that applies on the next frame, and a visible 2px gold focus ring — plus an explicit deny flash instead of silent no-ops.

## 4. 系统设计 / Systems

**中文**：

### 4.1 牌与牌靴

- **6 副牌**混合成 312 张牌靴；洗牌使用均匀随机（Fisher–Yates），**不用**"随机取一张后重建"的朴素写法
- 剩余 ≤ 25%（78 张）时，在下一手开始前插入 `SHUFFLING…` 提示（1.2 秒），重洗牌靴
- 牌面标识：`rank ∈ {A,2..10,J,Q,K}` + `suit ∈ {♠,♥,♦,♣}`；点数映射 `A=1/11, JQK=10`

### 4.2 点数与软硬手

- 先按 11 累加所有 `A`，超过 21 则逐个把 `A` 降为 1，直到 ≤21 或没有可降的 `A`
- "软手"定义：仍有一张 `A` 被计为 11。软 17 = `A+6`
- 黑杰克定义：**首两张**且合计 21（软硬皆可），且该手未经过分牌

### 4.3 庄家策略（S17）

- 明牌 `A` 或 `10` 时**先偷看暗牌**（Q-3 建议美式 peek）：若为黑杰克，立即亮牌结算，玩家不再有操作
- 否则按序补牌：点数 <17 必须补，≥17 停止（**软 17 停**）

### 4.4 玩家动作

| 动作 | 条件 | 效果 |
|---|---|---|
| HIT | 任意未爆未停的手 | 补 1 张；>21 立即爆牌 |
| STAND | 任意未爆未停的手 | 该手结束 |
| DOUBLE | 该手恰 2 张，且筹码 ≥ 注额 | 筹码 −注额，注额 ×2，补 1 张后强制 STAND |
| SPLIT | 该手恰 2 张且同点数，手数 <4 | 拆成两手，各补 1 张；拆 A 后每手仅补 1 张且不可再要 |
| INSURANCE | 庄家明 A 且尚未偷看 | 额外押 ≤ 注额/2；庄家 BJ 赔 2:1，否则输掉保险注 |

- 分牌后每手可再分牌，直到 4 手上限；4 手时 `SPLIT` 灰显
- 一手爆牌后自动把焦点交到下一手；全部结束后进入庄家回合

### 4.5 结算顺序

1. 玩家爆牌的手直接判负（不参与庄家比较）
2. 庄家爆牌 → 所有未爆手 1:1 赢
3. 双方都未爆 → 比点数：大者胜 1:1，相同为 push（退本金）
4. 玩家黑杰克且庄家非黑杰克 → 3:2（先于第 3 步判断）
5. 双方都是黑杰克 → push
6. 保险在庄家回合开始前独立结算

### 4.6 筹码与下注

- 初始 1000；最小注 10，最大注 500；单次下注必须是 10 的倍数
- 面额：`10 / 25 / 50 / 100 / 500`，筹码颜色与刻痕按面额区分
- 筹码 <10 时进入 `OUT OF CHIPS`，按 `空格` 重置到 1000（会弹二次确认，防误触）

### 4.7 存档

- 只存三类：`bankroll`、`settings`（音量/静音/减少动效）、`stats`（手数/胜/负/平）
- 位置 `user://profile.cfg`，原子写（先写 `.tmp` 再 rename），损坏时回落到默认值并提示一次

**English**: Six-deck shoe (312 cards, Fisher–Yates), reshuffle prompt at ≤25%; ace-valued scoring with soft/hard detection; dealer peeks on A/10 and stands on soft 17; HIT/STAND/DOUBLE/SPLIT/INSURANCE with explicit preconditions; settlement order with blackjack 3:2 checked before plain comparison; bankroll 1000 with 10/25/50/100/500 chips; three-key save (bankroll, settings, stats) written atomically.

## 5. 内容与数值 / Content & Balance

**中文**：本作没有关卡，数值集中在**赔率与节奏**上。

| 项 | 值 | 理由 |
|---|---|---|
| 牌靴 | 6 副 / 312 张 | 接近赌场，黑杰克概率约 4.7% |
| 庄家 | S17 | 庄家优势约 0.4%（比 H17 更公平） |
| 黑杰克赔率 | 3:2 | 经典 |
| 保险赔率 | 2:1 | 数学上期望为负（约 −7.7%），保留作为"错误决策"的教学 |
| 最小/最大注 | 10 / 500 | 1000 起始筹码 ≈ 100 个最小注，够玩 15–40 手 |
| 初始筹码 | 1000 | |
| 重洗阈值 | 剩余 25% | |
| 保险倒计时 | 8 秒 | 不逼决策，但有节奏感 |

**节奏曲线**：

- 0–3 手：动画完整播放（教学期），每手约 30 秒
- 4 手以后：连续点击可跳过"发牌飞行"，但**翻牌与结算动画不可跳过**（保证反馈完整）
- 筹码低于 200 时：不发任何"你快没钱了"的提示——赌场不会安慰你，紧张感来自数字本身

**English**: No levels; the balance lives in odds and pacing. Six-deck shoe, S17 (≈0.4% house edge), 3:2 blackjack, 2:1 insurance (deliberately −EV), 10–500 bet spread over a 1000 bankroll, reshuffle at 25%, 8s insurance timer. The first three hands play full animations; afterwards deal-flight can be skipped but flips and settlement never are.

## 6. UI 与流程 / UI & Flow

**中文**：

设计分辨率 **1280×720**，`canvas_items` 拉伸，16:9 下等比缩放并留安全边距 32px。

```
┌──────────────────────────────────────────────────────────┐
│ BANKROLL 1,000            ♠ 312    SHUFFLING…            │  ← 顶部条 (y 0-64)
│                                                          │
│                    [ 庄家手牌区 ]                         │  ← y 120-300
│                    DEALER  17                             │
│                                                          │
│        ╭─────────────── 拱形桌沿 ───────────────╮        │
│        │            BLACKJACK PAYS 3 TO 2       │        │
│        │                 ◎ 注区                 │        │  ← 中央 (640, 430)
│        │                                          │        │
│                    [ 玩家手牌区 ]                         │  ← y 400-560
│                    YOU  19                                │
│                                                          │
│  [HIT] [STAND] [DOUBLE] [SPLIT] [INSURANCE]   [筹码盘]    │  ← y 600-690
└──────────────────────────────────────────────────────────┘
```

### 界面流转

```
TITLE（标题 + PRESS SPACE）
   └→ TABLE（主界面，循环每一手）
        ├→ INSURANCE 提示（庄家明 A）
        ├→ SETTLEMENT 覆盖层（结算，0.6s 后出现）
        └→ OUT OF CHIPS（筹码耗尽）
   └→ SETTINGS（Esc，任意时刻，暂停牌局）
```

### 各界面要点

**TITLE**：无按钮，只有一个提示。标题用 64px、字距 12px；下方 18px `PAYS 3 TO 2`；底部 12px `SPACE TO SIT DOWN`。背景是缓慢呼吸的绒布光晕（4 秒周期，幅度 4%）。

**TABLE 顶部**：左侧 `BANKROLL` 标签 14px 金色 + 数值 28px 象牙白（变化时数字滚动 0.3s，涨绿跌红但饱和度极低，不刺眼）；右侧牌靴剩余张数 + 重洗提示。

**手牌区**：庄家手牌在 y=170 起、玩家在 y=470 起，水平居中；牌宽 110、高 154、重叠 38px（超过 4 张时自动收紧到 30px）。

**注区**：直径 140 的金色虚线圆环，中心显示当前注额；未下注时是暗金色细环 + `PLACE YOUR BET` 12px 提示。

**动作按钮**：120×44，圆角 6，描边 1px 金色，填充是 6% 金色叠加；可用态文字 `#F3E3A3`，不可用态 28% 透明度且**不接收点击**。当前焦点项多 2px 外描边。

**结算层**：结果文字（`BLACKJACK` / `YOU WIN` / `DEALER WINS` / `PUSH` / `BUST`）以 0.85→1.0 过冲缩放出现（0.18s），下方是净收益数字（`+150` / `−100`）以 0.6s 计数动画滚动；背景压暗 45%，不模糊（gl_compatibility 下模糊代价高且观感不搭）。

**OUT OF CHIPS**：中央一行 `OUT OF CHIPS`，下方 `SPACE TO BUY IN AGAIN`，按空格弹二次确认（`ENTER` 确认 / `ESC` 取消）。

**English**: 1280×720 base, 32px safe margins. Top bar shows bankroll, shoe count and shuffle state; dealer hand at y≈170, player at y≈470; a 140px dashed gold betting ring at center; five 120×44 action buttons with explicit disabled styling and a visible focus ring; a settlement overlay that scales in with overshoot and counts the net result; title screen with a slow 4s breathing light.

## 7. 美术方向 / Art Direction

**中文**：**Art Deco 1920s 赌场**。核心不是"复古"，而是**几何秩序 + 克制用金**：所有装饰都由直线、圆弧、放射线构成，不允许出现写实插图或渐变噪点堆砌。

### 7.0 字体与排版（决议：系统字体）

| 用途 | 字体 | 字号 | 处理 |
|---|---|---|---|
| 标题 `BLACKJACK` | Georgia Bold | 64 | 字距 +12，金色渐变描边 2px |
| 弧形 `PAYS 3 TO 2` | Georgia | 24 | 字距 +6，70% 金 |
| 牌面角标 `A/2..K` | Georgia Bold | 34 | 近黑，字距 0 |
| 牌面 `J/Q/K` 字母 | Georgia Bold | 52 | 金色，外框线 |
| HUD 数值（BANKROLL） | Georgia | 28 | 象牙白，数字等宽对齐 |
| 按钮 / 标签 | Segoe UI Semibold | 18 | 全大写，字距 +3 |
| 正文提示 | Segoe UI | 14 | 70% 透明度 |

**授权处理（重要）**：`fonts/` 目录加入 `.gitignore`，**字体文件不入库**。仓库若公开，使用者需自备（Windows 自带 Georgia / Segoe UI）。README 必须写明这一点。

**为什么不用位图字体**：AC-9 要求零素材，且位图字体无法随窗口缩放保持锐利。

### 7.1 调色板

| 用途 | 色值 | 说明 |
|---|---|---|
| 绒布主色 | `#0A2B22` → `#061A15` | 中心亮、四周暗的径向渐变 |
| 暗角 | `#030C09` | 四角压暗，透明度 0.65 |
| 金 · 亮 | `#F3E3A3` | 高光、文字 |
| 金 · 主 | `#D4AF37` | 线条、描边、装饰 |
| 金 · 暗 | `#8C6B1F` | 阴影侧、不可用态 |
| 象牙 | `#F7F3E8` | 牌面 |
| 牌边 | `#E3D9C0` | 1px 内描边 |
| 红桃/方块 | `#C8102E` | 略偏暗，避免刺眼 |
| 黑桃/梅花 | `#12161A` | 近黑而非纯黑 |
| 提示青 | `#3FD0C9` | 焦点环、可交互高亮（唯一冷色，用于区分"能操作"） |

**用金纪律**：金色只用于**结构线**（桌沿、边框、分隔）与**结果强调**（结算数字、焦点环）。整屏金色面积不超过 8%，否则廉价。

### 7.2 桌面

- 拱形：上半部为半径 620 的圆弧，下半部为直边，整体占屏 92%
- 桌沿：3 条同心弧线（外侧 2px `#D4AF37`、中间 1px 40% 透明、内侧 1px `#8C6B1F`），间距 6px
- 绒布纹理：启动时生成一张 **512×512 噪声图**（3 层柏林噪声叠加，对比度极低），以 0.06 透明度平铺，随窗口缩放用 `tile` 模式
- 中央光：一个 900×900 的径向渐变（中心 `#1A5A47` 12% → 透明），模拟顶灯
- `BLACKJACK PAYS 3 TO 2`：沿半径 320 的弧线排布，字距 6px，24px，金色 70% 透明度

### 7.3 卡面（程序化矢量，AC-9 / AC-10）

**尺寸**：110×154（比例 5:7），圆角 8。

**牌面结构（从下到上）**：

1. 投影：3 层偏移圆角矩形（偏移 6/10/14，透明度 12/8/5%）——**不用真实模糊**，用叠加模拟柔影
2. 牌身：象牙色圆角矩形 + 1px `#E3D9C0` 内描边
3. 内框：3px 内缩的金色发丝线（12% 透明），只有 J/Q/K 与外框变体使用
4. 角标：左上角 `A/2..K`（34px）+ 花色（18px），右下角旋转 180° 重复
5. 中央图案：见下

**点数布局**（中央 3 列 × 5 行网格，单元 26×24）：

- `2..10`：按标准位置排列，`10` 为 2×5 布局；第 3 列仅在需要时使用
- `A`：单个大花色（46px）居中 + 角标；不画 4 个
- `J/Q/K`：**不画人物**（程序化画人物必翻车）。改为"纹章"式：中央大字母（52px，字距 0）+ 上下对称的装饰扇形（4 条同心弧）+ 中央小花色徽章 + 外框金线。视觉上像赌场扑克牌的"专利样式"，且比写实人物更不容易做丑

**花色几何**（全部由点集与 `draw_colored_polygon` 组成，无贴图）：

- `♥`：两个半径 4.2 的圆（圆心 ±3.6, −2.8）+ 下尖三角至 (0, 7.2)
- `♦`：菱形 (0,−7.4) (4.8,0) (0,7.4) (−4.8,0)
- `♠`：`♥` 旋转 180° + 底部梯形茎
- `♣`：三个半径 3.6 的圆（上中、左、右）+ 底部梯形茎

**牌背**：底色 `#4A0E1E`，叠加 45° 金色（18% 透明）细网格（间距 9px），中央 44×44 金色双线菱形徽记 + `21`。

**血统校验（AC-10）**：所有尺寸以"逻辑单位"给出，实际绘制时按 `scale = card_width / 110` 统一缩放；**不使用任何位图**，因此任意窗口下都是矢量锐利。

### 7.4 筹码

- 直径 46，主色按面额：10 灰蓝 `#4A6FA5`、25 绿 `#2E8B57`、50 酒红 `#8C2F39`、100 黑 `#22262B`、500 紫 `#5B3A8C`
- 边缘 12 段白色刻痕（间隔 30°），中心白色圆 + 面额数字
- 堆叠：每层向上偏移 3px、横向随机 ±1.5px，最多叠 8 层后改为"捆"（显示 `×12`）
- 下注时筹码从筹码盘飞向注区（0.22s，二次贝塞尔，落地 1 次 40ms 的 1.06 倍缩放弹跳）

### 7.5 动效（对应 AC-12）

| 动效 | 时长 | 曲线 | 细节 |
|---|---|---|---|
| 发牌 | 0.35s | ease-out-cubic | 从牌靴口 (1180, 90) 沿弧线飞到目标位；旋转 −8°→0°；落地后 y 轴压缩 1→0.96→1（60ms） |
| 翻牌 | 0.28s | ease-in-out | `scale.x` 1→0→1；在 0.5 处换牌面并播放 `flip` 音；同时 y 上抬 6px、影收紧 |
| 筹码下注 | 0.22s | 贝塞尔 | 见 7.4 |
| 结算入账 | 0.60s | ease-out | 赢的筹码滑向玩家筹码盘；净收益数字滚动；金色细线从注区向两侧展开（0.3s） |
| 结果文字 | 0.18s | 过冲（1.15） | 0.85→1.0 |
| 光晕呼吸 | 4.0s | 正弦 | 幅度 4%，仅标题页与空闲态 |

### 7.6 反模式（明确不做）

- 不做屏幕震动（对卡牌游戏无意义，且影响可读性）
- 不做彩色粒子喷发；赢的强调靠**金色细线展开 + 数字滚动**
- 不做背景视频/循环动画；桌面必须是静的，牌才是动的
- 不用纯黑 `#000` 与纯白 `#FFF`

**English**: Art Deco 1920s casino — geometry and restrained gold, never realistic illustration. A fixed palette (felt `#0A2B22`, gold `#D4AF37`/`#F3E3A3`, ivory `#F7F3E8`, red `#C8102E`, near-black `#12161A`, teal focus `#3FD0C9`), gold covering under 8% of the screen. Cards are 110×154 vectors: layered fake shadows, ivory body, hairline inner frame, 34px corner ranks, standard 3×5 pip grid, and J/Q/K as ornamental monograms rather than drawn figures (procedural figures reliably look cheap). Card backs use a burgundy 45° gold lattice with a `21` medallion. Chips are 46px with 12 edge ticks per denomination. Motion is timed (deal 0.35s, flip 0.28s, settlement 0.60s) with fake-shadow and squash for weight — no shake, no particle bursts, no pure black or white.

## 8. 音效与音乐 / Audio

**中文**：**全部运行时合成，零音频文件**（AC-9 / AC-11）。用 `AudioStreamWAV` 在启动时生成 PCM（44100Hz / 16-bit / 单声道），写入 `PackedByteArray`。

### 8.1 合成基元

- 噪声源：白噪声 + 一阶低通（截止可调）
- 音调源：正弦 / 三角 / 方波（带限），支持指数衰减包络
- 瞬态：1–3ms 的 click（用于陶瓷、纸牌边缘）
- 包络：`attack → decay`（指数），统一 2ms attack

### 8.2 音效清单（8 类，AC-11 强制）

| 事件 | 时长 | 合成配方 | 音量 |
|---|---|---|---|
| `deal` 发牌 | 70ms | 噪声 → 低通 3.5kHz + 2ms attack / 60ms 指数衰减 | −12 dB |
| `flip` 翻牌 | 90ms | 噪声 + 1.2kHz 瞬态 click（3ms） | −10 dB |
| `chip_bet` 下注 | 60ms | 两次 1.8k/2.6kHz 带通脉冲，间隔 30ms | −9 dB |
| `chip_payout` 赔付 | 380ms | 8–12 次 click，间隔 20–45ms 随机，滤波随次数变亮 | −14 dB |
| `win` 赢 | 520ms | 三角波琶音 C5-E5-G5-C6，每音 70ms，衰减 200ms | −12 dB |
| `blackjack` | 700ms | C5-E5-G5-C6-E6（更快）+ 高频噪声 shimmer | −10 dB |
| `lose` 输 | 350ms | 正弦 110→70Hz 滑音 + 噪声闷响 | −14 dB |
| `bust` 爆牌 | 420ms | 小二度失谐方波下行（220/233Hz → 110/117Hz） | −13 dB |

### 8.3 环境音（可选，`MUSIC` 总线）

两小节循环的氛围垫：`Dm7 → Gm7`，正弦 + 轻微失谐锯齿，低通 800Hz，−24 dB，16 秒缓慢 LFO 起伏。默认开启但音量很低；**不做爵士鼓点**（会与操作音打架）。

### 8.4 混音与开关

- 总线：`Master → SFX / Music / UI`，三条独立滑杆（0–100，默认 80/60/80）
- 静音：`Master` 增益 0，**持久化到 `user://profile.cfg`**，重启保持（AC-11）
- 优先级：`blackjack` > `win` > `bust` > `lose` > `chip_*` > `deal`/`flip`。高优先级播放时压低正在播放的低优先级音（−6 dB ducking，80ms）
- 同一事件 60ms 内不重复播放（防止连点造成机关枪）

**English**: Everything is synthesized at runtime (44100Hz/16-bit/mono into `AudioStreamWAV`) — zero audio files. Eight required SFX with exact recipes (deal/flip noise bursts, ceramic double-clicks, a C-major arpeggio for wins, a 110→70Hz sine slide for losses, a detuned minor-second descent for busts), an optional 16-second Dm7→Gm7 pad at −24 dB, three buses with independent sliders, a persisted mute, priority ducking, and a 60ms repeat guard.

## 9. 性能与平台 / Performance & Platforms

**中文**：

| 项 | 目标 |
|---|---|
| 平台 | Windows 10/11 x64，单文件 EXE（PCK 内嵌） |
| 渲染 | `gl_compatibility`（Web 兼容预留）；无 3D |
| 帧率 | 1280×720 稳定 60 FPS（AC-14）；1440p 同样 60 FPS |
| 节点上限 | 常驻 ≤ 120 个 Node；牌 ≤ 12 张；筹码 ≤ 24 个 |
| 重绘策略 | 卡面 `_draw()` **只在状态变化时** `queue_redraw()`；不做每帧重绘 |
| 纹理 | 只保留 1 张 512×512 程序化噪声图（约 1 MB） |
| 启动时间 | ≤ 1.5 秒到标题页（含噪声生成与音效合成） |
| 存档 | `user://profile.cfg`；原子写（`.tmp` + rename） |

**平台差异**：Web 版不在本期；但所有输入处理必须同时接受键盘与鼠标，避免将来移植时重写。

**English**: Windows x64 single-file EXE on `gl_compatibility`; 60 FPS at 720p and 1440p; ≤120 nodes, ≤12 cards, ≤24 chips; `_draw()` redraws only on state change; one generated 512×512 noise texture; ≤1.5s to title; atomic save to `user://profile.cfg`.

## 10. 可访问性 / Accessibility

**中文**：

- **不依赖颜色**：花色除红黑外，形状本身不同（`♠♣♥♦` 几何不同），色盲玩家可分辨；点数用数字而非仅图标
- **减少动效**开关：关闭发牌弧线与过冲缩放，改为 0.12s 淡入；结算改为瞬时；光晕呼吸关闭
- **静音**一键可达（`M`），且状态在标题页可见
- **键盘全通**（AC-13）：所有操作有快捷键，焦点环清晰，`Esc` 随时暂停
- **不闪烁**：任何闪烁频率 < 3Hz；结算文字不做 alpha 频闪
- **字号**：最小正文 14px（720p 基准），结算数字 56px
- **对比度**：金色文字在绒布上的对比度 ≥ 4.5:1（`#F3E3A3` on `#0A2B22` ≈ 9.8:1）

**English**: Shape-differentiated suits (not color-only), a reduced-motion toggle, one-key mute, full keyboard play with a visible focus ring, no flashing above 3Hz, 14px minimum body text, and ≥4.5:1 contrast (gold on felt measures ≈9.8:1).

## 11. 测试与验收映射 / Testing & AC Mapping

**中文**：规则层是**纯逻辑**（不依赖 Node 树），因此可以跑得极快；表现层用场景冒烟测试与可复核的人工步骤。

| AC | 验证方式 / Verification |
|---|---|
| AC-1 | 单元测试 `test_scoring.gd`：≥40 组牌组（含多 A、软硬边界、JQK）断言 `hand_value` |
| AC-2 | 单元测试 `test_dealer.gd`：2000 组随机手牌断言 S17 的"该继续/该停" |
| AC-3 | 单元测试 `test_payout.gd`：BJ 场景，断言筹码 1000→1150 |
| AC-4 | 单元测试 `test_payout.gd`：push 场景，断言净变化 0 |
| AC-5 | 单元测试 `test_actions.gd`：加倍条件、只补一张、筹码扣减 |
| AC-6 | 单元测试 `test_split.gd`：分牌上限 4、拆 A 单张、拆 A 的 21 按 1:1 |
| AC-7 | 单元测试 `test_insurance.gd`：上限、2:1 赔付、非 BJ 时保险判负 |
| AC-8 | 单元测试 `test_conservation.gd`：1000 手随机对局，断言筹码守恒与不下溢 |
| AC-9 | 导出后扫描 `pck` 清单，断言图像/音频扩展名条目数 = 0（脚本 `dev/check_assets.py`） |
| AC-10 | 冒烟测试 `dev/smoke_test.gd` 以两种窗口尺寸实例化卡面，断言宽高比与布局边界 |
| AC-11 | 单元测试 `test_audio_defs.gd` 断言 8 类音效定义存在 + 静音持久化；冒烟测试断言事件触发 |
| AC-12 | 单元测试 `test_timings.gd` 断言三个时长常量（0.35/0.28/0.60，±0.02） |
| AC-13 | 冒烟测试 `dev/smoke_test.gd` 模拟键盘事件完成一整轮，断言状态机走到 `NEXT HAND` |
| AC-14 | 手工/脚本：固定场景连续 300 帧，记录 `Performance.get_monitor(TIME_FPS)` 均值 ≥58 |

**English**: The rules layer is pure logic and unit-tested fast (scoring, dealer S17, payouts, actions, splits, insurance, bankroll conservation over 1000 random hands). Presentation checks are a scene smoke test (two window sizes, keyboard round-trip, timings) plus an export asset scan for AC-9 and a 300-frame FPS capture for AC-14.

## 12. 风险与备选 / Risks & Alternatives

**中文**：

| 风险 | 可能性 | 影响 | 备选方案 |
|---|---|---|---|
| 程序化卡面"看起来像学生作业" | 中高 | 直接违背本次核心诉求 | 先做 3 张静态样张（A / 10 / K）给你看，**你确认风格后再批量实现**；备选是简化为"极简高级感"（无内框、无纹章，只留大号数字与花色） |
| 合成音效像"电子蜂鸣" | 中 | 破坏高级感 | 音效先做 `deal`/`flip`/`chip_bet` 三个样音给你听；不行就退到"更短更闷"的极简路线（只保留噪声类，去掉音调类） |
| J/Q/K 纹章方案显得空 | 中 | 牌面不平衡 | 备选：J/Q/K 用"花色 + 罗马数字 + 装饰扇形"；再不行用字母 J/Q/K 大号叠加花色水印 |
| 字体不够赌场感（Q-1） | 高 | 气质打折 | 默认字体 + 字距/描边/渐变做质感；或你提供 OFL 字体我接入 |
| 分牌/保险的状态机复杂度爆炸 | 中 | 逻辑 bug、筹码算错 | 规则层用不可变 `HandState` + 纯函数转移，配 1000 手不变量测试（AC-8）挡回归 |
| gl_compatibility 下某些效果不可用 | 低 | 观感降级 | 已确认只用 CanvasItem 绘制与基础混色，不依赖 HDR/泛光/模糊 |

**English**: The main risks are aesthetic, not technical — procedural card art may look amateur, synthesized audio may sound like beeps, and the J/Q/K treatment may feel empty. Mitigation: build three static sample cards (A/10/K) and three sample SFX (deal/flip/chip_bet) for approval **before** implementing the full set, with a "minimal premium" fallback for both. Font quality is the highest-probability shortfall (Q-1). Logic risk is contained by immutable hand state plus a 1000-hand conservation invariant.
