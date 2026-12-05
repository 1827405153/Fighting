# 009 任务清单 / Tasks

> 一条任务 = 一次提交；完成后勾选。
> **本清单与上面的 spec/design/plan 一起评审，通过后才开始 T-01。**

## 阶段 A · 输入抽象（不改玩法）

- [x] T-01 `world.gd`：把 `Input.is_key_pressed` 收敛为 `input_vector` + `focus_pressed` 两个字段
- [x] T-02 `game.gd`：新增 `_touch_state`（按下位置、上一次位置、是否在拖动）
- [x] T-03 触屏拖动：`InputEventScreenTouch/Drag` → 相对位移 → 目标点 → 平滑 → 夹紧
- [x] T-04 暂停按钮（右上）+ 随机名字按钮（NAME_ENTRY 面板）并接入输入（手机端不做聚焦）
- [x] T-05 按钮命中优先于拖动；按钮周围 12 单位死区

## 阶段 B · 布局自适应

- [x] T-06 拉伸改 `expand`；HUD/按钮坐标全部改为按 `vp` 计算
- [x] T-07 安全区：顶部 16 / 底部 20 逻辑单位；截图验证刘海与 Home 条
- [x] T-08 横屏遮罩 `ROTATE TO PORTRAIT`（与 21 点对称）
- [x] T-09 触屏文案 `DRAG TO MOVE` 替换键盘提示（无 FOCUS 字样）

## 阶段 C · 界面与名字

- [x] T-10 标题 / 暂停 / 结算三个界面改为胶囊大按钮（≥96 逻辑单位）+ 按下高亮与图标（AC-9）
- [x] T-11 名字录入：一键 RANDOM 为主，可选自定义调起系统键盘（走 `sanitize_name`，失败回退随机）
- [x] T-12 排行榜列表支持触屏拖动滚动，行高 ≥56
- [x] T-12a HUD 半透明底衬、图标化按钮（暂停/随机/重开），星空下可读（AC-9）

## 阶段 D · PWA

- [x] T-13 新增 Web 导出预设（`export_presets.cfg`）
- [x] T-14 `dev/build_pwa.py` 泛化（游戏名 / 图标 / 方向参数化），21 点构建回归
- [x] T-15 生成雷霆战机图标（180/192/512）与 `manifest`（portrait）
- [x] T-16 部署 `gh-pages` 子路径（`/Fighting/thunder-fighter/`），不影响 21 点根路径

## 阶段 E · 验证

- [x] T-17 冒烟测试：拖动位移、无 FOCUS 控件、暂停冻结、安全区、按钮尺寸与文字不裁切（AC-1~AC-6/9）
- [x] T-18 桌面回归：单测 + 冒烟 + 540×960 截图对比（AC-10）
- [x] T-21 平板比例：战场锁定 540:960 居中 + 两侧装饰（AC-11）
- [x] T-22 修复 iOS 旋转后 `size_changed` 不触发导致的转屏卡死
- [ ] T-19 真机验收：iPhone Safari + 添加到主屏幕，60 秒帧率记录（AC-8）
- [x] T-20 文档：README 增加手机端章节、`docs/thunder-mobile.md`、规格 Converge

## 完成定义 / Definition of Done

- [x] 所有 AC 在测试中有对应覆盖（AC-2~AC-9 由 `dev/mobile_check.gd` 覆盖；AC-1 由截图验收）
- [x] 单元测试与冒烟测试通过
- [x] 文档已同步（README 手机端章节）
- [x] 规格与实现一致（Converge）
