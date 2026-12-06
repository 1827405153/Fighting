# 008 技术方案 / Technical Plan

> 规格 / Spec: [spec.md](../008-mobile-touch/spec.md)

## 1. 方案 / Approach

**中文**：把 `table_view.gd` 里写死的布局常量改成**运行期变量**，由 `_relayout()` 按「桌面/移动」两套值填充；所有绘制以 `vp`（可视尺寸）与 `cx`（水平中心）为基准。逻辑、动画、音效、隐藏输入、排行榜代码保持不变。

**English**: Convert hard-coded layout constants into runtime variables filled by `_relayout()`; all drawing is based on `vp`/`cx`. Game logic, animation, audio, boost and leaderboard code is untouched.

## 2. 技术选型 / Tech Choices

| 决策 | 选择 | 理由 | 放弃 |
|---|---|---|---|
| 自适应方式 | `expand` + 运行期布局变量 | 高度恒定 720，纵向代码不用动 | 多套场景（维护成本高） |
| 移动检测 | `DisplayServer.is_touchscreen_available()` + `BJ_MOBILE=1` | 真机自动、本机可测 | 只按窗口宽度猜（桌面窄窗口会误判） |
| 竖屏 | 全屏遮罩 | 10 行代码解决 90% 问题 | 竖屏牌桌布局（工作量大、收益低） |
| 卡片缩放 | 节点 `scale` | 卡面是矢量，缩放无失真 | 重画一套小卡 |
| 按下反馈 | 记录 `pressed_rect` + 时间戳 | 无需额外节点/控件 | 用 Control 主题（要重构 UI） |

## 3. 测试策略 / Test Strategy

| AC | 测试 / Test |
|---|---|
| AC-1 | `dev/shot.gd` 在 852×393 与 1280×720 下出图，角落像素采样非灰 |
| AC-2 | `smoke_test.gd`：`BJ_MOBILE=1` 跑一遍，断言尺寸阈值 |
| AC-3 | 同脚本在 393×852 下断言 `portrait` 为真 |
| AC-4 | 冒烟断言 `footer_y + safe_bottom <= vp.y` |
| AC-5 | 读 `build/pwa/manifest.webmanifest` |
| AC-6 | 冒烟模拟点击后断言 `pressed_rect` 非空 |
| AC-7 | 桌面模式跑全部单测与冒烟 + 1280 截图对比 |

```powershell
$env:BJ_MOBILE=1
& $g --path . --script "res://dev/smoke_test.gd" --quit-after 6000
```

## 4. 风险 / Risks

| 风险 | 兜底 |
|---|---|
| 布局常量改变量后遗漏某处引用（编译错误） | 先跑 `--headless` 编译，再逐屏截图 |
| 移动布局与结算/排行榜界面冲突 | 结算与排行榜沿用统一 `cx`/`vp`，单独截图验证 |
| 触屏与鼠标事件重复触发（点一次算两次） | `_on_click` 内 200ms 去重；冒烟验证只触发一次 |
| 旋转时 Tween 残留坐标错乱 | `size_changed` 时对已存在的卡牌重排位置 |
