# 003 详细设计 / Detailed Design

> 规格 / Spec: [spec.md](spec.md)
> 状态 / Status: Approved

## 1. 体验目标 / Experience Goals

**中文**：下注要像在真桌上"推筹码"——点一下 100 的筹码就加上去，想压上全部就一巴掌推过去（ALL IN）。注额永远合法，不需要玩家自己算。桌面要有分量：木质桌沿的光泽、皮革包边的厚度、金线的秩序感。

**English**: Sizing a bet should feel like pushing chips: tap a 100 chip to add it, slap everything forward for ALL IN. The bet is always legal. The table should have weight: wood sheen, leather thickness, gold order.

## 2. 下注模型 / Betting Model

**中文**：

| 操作 | 增量 | 说明 |
|---|---|---|
| `↑` / `↓` | ±10 | 常规微调 |
| `Shift+↑` / `Shift+↓` | ±100 | 快速跳档 |
| 筹码 `10/25/50/100/500` | +面额 | 点击叠加；点数即筹码面额 |
| `ALL IN` | 设为余额 | 允许非 10 倍数（AC-2） |

- 下界：`MIN_BET = 10`；上界：`chips`（AC-3）
- 合法性：`bet >= 10` 且（`bet % 10 == 0` 或 `bet == chips`）——梭哈是唯一豁免（AC-2）
- 余额不足时自动纠正：`bet = min(chips, floor(chips/10)*10)`（AC-4）

**English**: Steps of 10, 100 with Shift, denomination chips added on click, ALL IN = entire bankroll. Legal bet = ≥10 and (multiple of 10 or all-in). Auto-clamp to the affordable amount.

## 3. 布局 / Layout

**中文**：

```
y=44    ┌──────────── 木质桌沿 ────────────┐
        │  绒布（渐变 + 中央光）            │
y=238   │        BLACKJACK PAYS 3 TO 2     │  ← 弧形文字
y=296   │            ◎ 注区                │
y=414   │        玩家手牌（底边 491）       │
y=498   │  [10][25][50][100][500][ALL IN]  │  ← 筹码按钮行（高 32）
y=552   │  [DEAL][BET−][BET+][CASH OUT]    │  ← 动作按钮行（高 50）
y=668   └──────────── 快捷键提示 ───────────┘
```

筹码行 `y=498`、高 32 → 底边 530；动作行 `y=552` → 间隔 22px（AC-6）。
筹码按钮宽 76、间隔 8：6 个共 6×76+5×8 = 496，居中。

**English**: A 32px chip row at y=498 sits above the 50px action row at y=552, with a 22px gap; six chip buttons 76px wide.

## 4. 牌桌美术 / Table Art

**中文**：从外到内 6 层，全部程序化：

1. **房间底**：`#070c0a`（近黑，衬托桌沿）
2. **木质外沿**：`#3a2418` 30px 厚的圆角环（半径 70），外侧再叠一道 `#5a3a24` 2px 高光，模拟打磨过的木边
3. **皮革包边**：`#123b2f` 16px 圆角环（半径 56），比木沿内缩 22px
4. **金色滚边**：`#d4af37` 55% 1.5px 环，压在皮革与绒布交界
5. **绒布**：`#0b3a2c` 圆角填充（半径 50），叠 6 层逐渐内缩的提亮圆角（每层 +5% 透明），再叠 30 层同心圆做中央光
6. **桌面装饰**：
   - 下注区：直径 96 的虚线圆环 + 沿半径 150 的**弧形文字** `BLACKJACK PAYS 3 TO 2`
   - 筹码盘：右下 `Rect2(1000, 566, 212, 62)` 的皮革凹槽 + 5 摞筹码预览
   - 牌靴盒：右上 `Rect2(1090, 62, 96, 74)` 的木盒 + 探出的牌背

**English**: Six procedural layers: room floor, walnut rail with a sheen highlight, leather border, gold piping, felt with layered lift and a central light, then a dashed betting ring with arc text, a chip tray, and a shoe box.

## 5. 反馈 / Feedback

**中文**：

- 加注：`chip_bet` 音效 + 注额数字不做滚动（要即时感）
- 梭哈：`chip_payout` 音效 + 注区筹码堆满到 7 层（视觉上加倍"压上全部"的重量）
- 自动纠正：`bet` 变化时下方短暂显示 `BET ADJUSTED TO BALANCE`（1 秒）
- 禁用态：`chips < 10` 时 `DEAL` 与所有筹码按钮灰显且不接收点击（AC-4）

**English**: Chip sounds on add, a payout cascade on all-in, a one-second "BET ADJUSTED TO BALANCE" hint, and disabled controls when the bankroll is below the minimum.

## 6. 测试与 AC 映射 / Testing & AC Mapping

| AC | 验证方式 / Verification |
|---|---|
| AC-1 | 单测：步进辅助函数 `next_bet(current, delta, chips)` 的边界；冒烟：点击筹码按钮后注额增加 |
| AC-2 | 单测：`valid_bet(chips)` 在非 10 倍数（5050）时为真；冒烟：ALL IN 后 `bet == chips` 且能发牌 |
| AC-3 | 单测：`begin(1000)` 在 1000 余额下成功（旧规则会失败） |
| AC-4 | 单测：`clamp_bet(bet, chips)` 的四种情形；冒烟：把 chips 改成 300 后注额自动降 |
| AC-5 | 截图人工验收 + 断言：`_draw_table` 调用链包含 rail/felt/tray/shoe（以常量断言几何矩形存在） |
| AC-6 | 冒烟：`CHIP_ROW_Y + CHIP_BTN_H <= BUTTON_Y` 且 `BUTTON_Y + BUTTON_H <= 602` |

## 7. 风险与备选 / Risks & Alternatives

| 风险 | 兜底 |
|---|---|
| 6 个筹码按钮让底部拥挤 | 若拥挤，改为 4 个（10/50/100/ALL IN）+ Shift 大跳 |
| 圆角环用 StyleBoxFlat border 模拟木沿，边角可能出锯齿 | 降低边框宽度到 26px、提高圆角半径；必要时改为两层填充圆角矩形相减 |
| 弧形文字逐字旋转在低分辨率下发虚 | 字号 13、字距 0.08 rad，必要时退化为直排 |
| 梭哈导致余额为 0 → 破产流程 | 复用 002 的救急金界面，不新增状态 |
