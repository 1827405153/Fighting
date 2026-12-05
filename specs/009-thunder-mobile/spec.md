# 009 雷霆战机手机端 / Thunder Fighter Mobile

> 状态 / Status: Implemented（2026-12-05）
> 负责人 / Owner: @1827405153
> 关联 / Links: 延续 002-thunder-fighter；参照 008-mobile-touch（21 点的手机适配）
> 分支 / Branch: `spec/009-thunder-mobile`

## 1. 背景 / Context

**中文**：雷霆战机目前只有 Windows 版，操作**完全依赖键盘**（方向键/WASD 移动、SHIFT 聚焦、ESC 暂停、SPACE 确认），名字录入还是自己写的键盘逻辑（`_name_input` 处理 BACKSPACE/ENTER/ESC）。手机上既没有方向键也无法输入名字，等于完全不能玩。而 21 点已经跑通了一套 PWA 方案（Web 导出 + Service Worker + 添加到主屏幕），可以复用。

**English**: Thunder Fighter ships as a Windows build and is keyboard-only (arrows/WASD, Shift focus, Esc pause, Space confirm); name entry is a hand-rolled key handler. Neither works on a phone. Blackjack already proved out a PWA path worth reusing.

## 2. 目标 / Goals

**中文**：朋友在 iPhone 上用 Safari 打开链接 → 添加到主屏幕 → **竖屏满屏**，单指拖动就能玩，成绩能录进排行榜；桌面版不受影响。

**English**: On an iPhone: open the link in Safari, add to Home Screen, play full-bleed in portrait with one-finger drag, and record a score. The desktop build must not regress.

## 3. 非目标 / Non-goals

**中文**：

- 不做横屏玩法（这是竖屏弹幕游戏，横屏只提示转回竖屏）
- 不做虚拟摇杆（拖动比摇杆更适合弹幕躲避，见 design §3）
- 不改玩法、数值、弹道、Boss 行为
- 不做安卓/iPad 专门适配（先以 iPhone Safari 为准，其他能跑即可）
- 不做账号、云同步、在线排行榜

**English**: No landscape mode (portrait-only shooter), no virtual joystick, no gameplay/balance changes, no Android/iPad-specific work, no accounts or cloud sync.

## 4. 验收标准 / Acceptance Criteria

- **AC-1** 满屏：任意竖屏比例（19.5:9 / 16:9 / 4:3）下画面铺满视口、**无黑边**，内容水平居中；横屏时显示 `ROTATE TO PORTRAIT` 遮罩且不接受游戏输入。
- **AC-2** 拖动移动：单指在屏幕任意位置按下并拖动，飞船按**手指的相对位移 1:1 跟随**（带约 0.12s 平滑），松手后停止；手指移出屏幕边缘时飞船夹在可玩区域内。
- **AC-3** 聚焦策略：**手机端不提供聚焦**，移动始终为常速；桌面端保留 SHIFT 慢速（×0.4）不受影响。
- **AC-4** 暂停：右上角暂停按钮（≥44pt）点击后进入 `PAUSED`，菜单项可点「继续 / 重开 / 退出」；暂停时游戏世界冻结。
- **AC-5** 名字录入：手机端默认**一键随机**（`ACE/NOVA/VIPER/BLAZE/GHOST` + 数字后缀），**零打字**；另提供「自定义」入口调起系统键盘，输入规则沿用 `sanitize_name`（2–20 位大写字母/数字/空格/-/_）；桌面端保留现有键盘逻辑不受影响。
- **AC-6** 安全区：顶部（刘海）与底部（Home 指示条）各留 ≥ 12 逻辑单位，HUD 与按钮不被遮挡；`viewport-fit=cover` 下仍然安全。
- **AC-7** PWA：新增 Web 导出预设，`manifest` 声明 `display: standalone`、`orientation: portrait`；首次加载后可离线；图标与 21 点一致风格（自有图标，不复用）。
- **AC-8** 帧率：iPhone 12 及更新机型，弹幕高峰期稳定 60 FPS（平均帧时间 ≤ 16.7ms）。
- **AC-9** 触屏反馈与视觉：所有可点按钮按下时有可见高亮（≥120ms）、文字不被裁切；HUD 有半透明底衬保证星空中可读；按钮为胶囊/圆形，圆角与描边统一（详见 design §7）。
- **AC-11** 战场比例：战场始终保持 **540:960 竖向比例并水平居中**；在平板（4:3 等宽视口）上不被拉伸变宽，两侧留装饰边（细金线）。平板横屏如果战场仍占屏宽 ≥40%，直接可玩；只有更极端的比例（手机横屏）才显示 `ROTATE TO PORTRAIT`。
- **AC-10** 桌面不回归：Windows 版键盘操作、单元测试与冒烟测试全部通过；540×960 下画面与现有版本一致。

## 5. 影响面 / Impact

**中文**：

- 主要改 `games/thunder-fighter/scripts/game.gd`（输入、状态机、UI 布局）与 `world.gd`（移动输入）
- 新增 Web 导出预设、PWA 封装脚本（把 21 点的 `build_pwa.py` 泛化成可复用工具）
- 新增 `specs/009-thunder-mobile/`
- 不改 `scripts/core/`（score/difficulty/boss_patterns/weapon）与 `shared/leaderboard_db.gd`
- 产物：Windows exe（不变）+ Web/PWA 目录（新增）

**English**: Touches game.gd (input, states, UI layout) and world.gd (movement); adds a Web export preset, a generalized PWA packager, and this spec. `scripts/core/` and the shared leaderboard module are untouched.

## 6. 开放问题 / Open Questions

**中文**：已全部决议（2026-12-05 评审）。

| 编号 | 决议 | 说明 |
|---|---|---|
| Q-1 聚焦 | **手机端取消聚焦** | 桌面保留 SHIFT 的 0.4 倍慢速；手机端只有常速拖动，不新增按钮 |
| Q-2 名字 | **随机名字为主** | 一键 `RANDOM`；另提供「自定义」入口调起系统键盘，键盘不可用时回退随机 |
| Q-3 横屏 | **竖屏为主，平板横屏可玩** | 战场固定 540:960 居中；平板横屏战场占比 ≥40% 直接可玩，手机横屏仍提示转屏（2026-12-05 补充） |
| Q-4 自动开火 | **不提示** | 保持静默自动开火，标题页不加说明文字 |
| Q-5 全屏键 | **手机端移除 F11** | PWA 本身全屏；桌面保留 |

**English**: Decisions locked: no focus on mobile (desktop keeps Shift), random name with an optional keyboard path, portrait only, no auto-fire hint, and no fullscreen key on mobile.

---

## 需求确认 / Confirmation

> 状态：**Approved**（2026-12-05）。实现从 T-01 开始；触屏真机验收（T-19）仍需人工确认。
