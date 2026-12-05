# 009 详细设计 / Detailed Design

> 规格 / Spec: [spec.md](spec.md)
> 状态 / Status: Draft
> 说明：本文件描述「做成什么样」，不写代码。实现细节放 `plan.md`。

## 1. 体验目标 / Experience Goals

**中文**：

第一分钟：从主屏幕点开图标，**竖屏直接满屏**（没有黑边、没有地址栏），标题页三个大字，下面一行 `TAP TO START`。点一下就进游戏，不用找按钮。

第三分钟：单手拇指按住屏幕任意位置拖动，飞船跟着走，**不需要看手指在哪**（相对位移，不是"点哪飞哪"）。手机端速度恒定，不做减速聚焦——少一个按钮，拇指少挪一次。

参考：手机上的竖屏弹幕游戏（雷电、Sky Force）都是"拖动 + 自动开火"，不要引入虚拟摇杆——摇杆会让拇指遮住飞船。

**English**: Tap the icon, get a full-bleed portrait title screen, tap anywhere to start. Drag anywhere with one thumb and the ship follows by relative delta, so your thumb never has to sit on the ship. Mobile runs at constant speed — no focus button to hunt for.

## 2. 屏幕与布局模型 / Layout Model

**中文**：

- 设计基准 **540×960**（现有工程值，不动）
- 拉伸从 `aspect = keep` 改为 **`expand`**：宽度固定 540，**高度随手机比例增加**（19.5:9 的手机上约 540×1170）
- **战场锁定 540:960**：`field_w = min(vp.x, vp.y * 540/960)`，水平居中；两侧留暗底 + 细金线装饰
- 手机上 `field_w == vp.x`，铺满宽度；平板上战场居中，不会被拉宽（否则飞船与按钮相对屏幕变小）
- 横向中心 `cx = field_x + field_w / 2`；纵向"可玩区"仍占满，多出来的高度由星空与 HUD 吸收
- 需要贴边的元素改为**按视口计算**：

| 元素 | 位置 |
|---|---|
| 分数 / 关卡 | 左上，距边 24 |
| 暂停按钮 | 右上，60×60，距边 24 |
| 随机名字（仅 NAME_ENTRY） | 面板内胶囊按钮，高 96 |
| 生命 / 炸弹 | 左下，距边 24 |
| 重启按钮（仅 GAMEOVER） | 面板内，高 96 |
| 游戏世界 | 全屏，飞船可移动区域 = 视口内缩 28 |

**English**: Keep the 540×960 design size, switch stretch to `expand` so height grows on tall phones; centre horizontally; anchor HUD/buttons to the viewport corners.

## 3. 触屏操作 / Touch Controls

**中文**：

| 操作 | 触屏 | 键盘（保留） |
|---|---|---|
| 移动 | **任意处按下拖动**，飞船按手指相对位移 1:1 跟随，0.12s 平滑 | 方向键 / WASD |
| 聚焦 | **不支持**（手机端恒速） | SHIFT（×0.4，仅桌面） |
| 暂停 | 右上按钮 | ESC |
| 开始 / 确认 | 点击屏幕任意处 / 菜单项 | SPACE / ENTER |
| 退出全屏 | —（PWA 自带） | F11（仅桌面） |

**手感细节**：

- **相对拖动**：按下时记录手指位置，之后每帧把位移加到飞船目标点，**飞船不会瞬移到手指下**（避免手指遮挡与"跳跃"）
- **平滑**：目标点与当前位置做 `lerp`，系数约 `1 - exp(-dt/0.06)`，避免抖动
- **边框夹紧**：飞船中心限制在 `[28, 540-28] × [28, vp.y-28]`
- **按钮区排除**：暂停按钮上的按下**不触发拖动**（先判定按钮命中）

**English**: Relative drag with a 0.12s smoothing, clamped to the playfield; button presses are excluded from drag handling.

## 4. 状态机与界面 / States & Screens

**中文**：现有状态 `TITLE / PLAYING / PAUSED / GAMEOVER / NAME_ENTRY / LEADERBOARD` 全部保留，只改**入口方式**与**布局**。

| 状态 | 触屏入口 | 布局 |
|---|---|---|
| TITLE | 点任意处 | 标题居中，底部 `TAP TO START`，右上角静音按钮 |
| PLAYING | 拖动 / 暂停 | HUD 贴四角（见 §2） |
| PAUSED | 暂停按钮 | 半透明面板 + 三个大按钮（继续 / 重开 / 退出），每个 ≥ 60 逻辑单位高 |
| GAMEOVER | 自动 | 结果面板 + `再来一局 / 排行榜 / 退出` |
| NAME_ENTRY | 见 §5 | 预设名字列表（倾向方案 b）+ `确定` |
| LEADERBOARD | 菜单进入 | 列表滚动（触屏可拖动滚动），每行 ≥ 56 高 |

**English**: All six states stay; only their entry points and layout change. Menus use ≥60-unit-high buttons; the leaderboard scrolls by touch.

## 5. 名字录入 / Name Entry

**中文**：手机打字成本高，而排行榜名字本来就短（2–20 位大写字母/数字）。

- **默认（零打字）**：一键 `RANDOM`，从 `ACE / NOVA / VIPER / BLAZE / GHOST` 里抽一个，可带两位数字后缀（如 `NOVA-07`）
- **可选**：面板上的「自定义」入口调起系统键盘（`LineEdit`）；键盘不可用或输入不合法时**回退到随机结果**，不阻塞流程
- 两条路径都走现有的 `sanitize_name()`，**不改变存档格式**

**English**: Prefer a short preset list plus RANDOM (no typing); a LineEdit fallback must reuse `sanitize_name()` so the save format stays identical.

## 6. 安全区与方向 / Safe Area & Orientation

**中文**：

- `viewport-fit=cover` 已由 PWA 模板注入；游戏内顶部留 `12 + 刘海高度估计`，底部留 `12 + Home 条`
- 采用 `DisplayServer.get_display_safe_area()` 不可靠（Web 上多为整屏），因此用**保守常量**：顶部 16、底部 20 逻辑单位（约 12–15pt）
- **横屏**：显示 `ROTATE TO PORTRAIT` 遮罩（与 21 点的 `ROTATE TO LANDSCAPE` 对称），不渲染游戏、不接收输入
- `manifest` 声明 `orientation: portrait`

**English**: Conservative safe-area insets (16 top / 20 bottom in logical units), a rotate-to-portrait overlay in landscape, and `orientation: portrait` in the manifest.

## 7. 美术与反馈 / Art & Feedback

**中文**：

**配色**（沿用现有）：底 `#0a0e1a`、面板 `rgba(10,15,30,0.92)`、主文本 `#e2e8f0`、强调 `#ffd166`、危险 `#ef476f`、玩家 `#4cc9f0`。

**移动端 UI 规范**：

| 元素 | 规格 |
|---|---|
| 圆角 | 面板 20、按钮 999（胶囊）、图标按钮 50% |
| 描边 | 2 逻辑单位，强调色 70% 透明；按下时 100% + 外发光 6 |
| 按钮高度 | ≥ 96（约 70pt），横向内边距 ≥ 40 |
| HUD 底衬 | 半透明胶囊 `rgba(6,10,20,0.55)`，保证星空中可读 |
| 图标 | 暂停 = 两条竖线；随机 = 环形箭头；重开 = 单箭头回环（全部代码绘制，零素材） |
| 字体 | 沿用 `PixelFont`，移动端标题 ×1.6、正文 ×1.25 |
| 按下反馈 | 底色叠加 12% 白色 + 边框提亮，140ms；松开后 90ms 淡出 |

**英文**：Mobile UI: 20-unit panel radii, pill buttons ≥96 units tall, 2-unit accent strokes that brighten and glow on press, translucent capsules behind the HUD for readability over the starfield, and code-drawn icons (pause/random/restart) — still zero assets.

**English**: Bigger radius/thicker borders for buttons, 140ms press highlight, and touch-specific hint text.

## 8. 性能 / Performance

**中文**：

| 项 | 目标 |
|---|---|
| 帧率 | iPhone 12+ 60 FPS；弹幕峰值 ≥ 300 弹丸时仍 ≤ 16.7ms |
| 触屏输入 | 拖动不使用 `Input.is_key_pressed`，改为事件驱动 + 目标点插值 |
| 绘制 | 沿用现有 `_draw()` 批量绘制，不新增节点；按钮不超过 6 个 |
| 内存 | 不新增贴图资源（仍为零素材） |

**English**: 60 FPS with ≥300 bullets on iPhone 12+, event-driven touch input, no new nodes or textures.

## 9. 测试与 AC 映射 / Testing & AC Mapping

| AC | 验证方式 / Verification |
|---|---|
| AC-1 | `dev/shot.gd` 在 393×852 / 430×932 / 540×960 出图，角落像素非黑边；横屏 852×393 断言 `portrait == false → 遮罩` |
| AC-2 | 冒烟：模拟 `InputEventScreenTouch` 按下 + 三次 `InputEventScreenDrag`，断言飞船位移 ≈ 手指位移 |
| AC-3 | 冒烟：手机模式下断言不存在 FOCUS 按钮且速度系数恒为 1.0；桌面模式 SHIFT 仍为 0.4 |
| AC-4 | 冒烟：点击暂停按钮，断言 `state == PAUSED` 且世界 `process_mode` 冻结 |
| AC-5 | 冒烟：点一次 RANDOM 生成合法名字（2–20 位）且库存格式不变；自定义输入非法时回退随机 |
| AC-6 | 冒烟：断言 HUD 矩形 y ≥ 16 且底部按钮 `y + h ≤ vp.y - 20` |
| AC-7 | `python dev/build_pwa.py` 产物含 `manifest`（portrait）与 `sw.js`；`check_assets.py` 仍为零素材 |
| AC-8 | 手工：iPhone 上最高弹幕密度跑 60 秒，记录平均帧时间 |
| AC-9 | 冒烟：模拟点击后 `pressed_rect` 非空；按钮文字宽度 ≤ 按钮宽 - 2×内边距 |
| AC-10 | 桌面：现有单测 + 冒烟全绿；540×960 截图与旧版逐像素对比（允许字体抗锯齿差异） |

## 10. 风险与备选 / Risks & Alternatives

**中文**：

| 风险 | 兜底 |
|---|---|
| 拖动与暂停按钮误触 | 按钮命中优先，且按钮周围留 12 逻辑单位"死区" |
| iOS 键盘弹出把面板顶出屏幕 | 默认走随机名字不弹键盘；自定义路径把面板整体上移 |
| `expand` 后旧 HUD 坐标写死导致错位 | 全部改按 `vp` 计算，冒烟断言四角元素 |
| 弹幕密度大时触屏事件积压 | 拖动只取最新一次 `ScreenDrag`，合并事件 |
| 横屏遮罩与 PWA 方向声明冲突 | 遮罩是运行时判断，不依赖系统旋转事件 |
