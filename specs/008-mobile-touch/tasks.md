# 008 任务清单 / Tasks

- [ ] T-01 `table_view.gd`：布局常量改为运行期变量 + `_relayout()` + `size_changed` 重排
- [ ] T-02 绘制铺满：绒布/桌沿/中央光/文字宽度全部以 `vp`、`cx` 为基准（AC-1）
- [ ] T-03 移动布局参数与检测（`is_touchscreen_available()` / `BJ_MOBILE=1`）（AC-2）
- [ ] T-04 竖屏遮罩（AC-3）
- [ ] T-05 底部安全区（AC-4）
- [ ] T-06 manifest 声明 `orientation: landscape`（AC-5）
- [ ] T-07 按下/悬停反馈（AC-6）
- [ ] T-08 冒烟测试：移动模式尺寸断言、竖屏断言、按下断言（AC-2/3/4/6）
- [ ] T-09 截图验收：1280×720 / 852×393 / 393×852（AC-1/3/7）
- [ ] T-10 重新导出、重建 PWA、部署 gh-pages、开 PR

## 完成定义 / Definition of Done

- [ ] 所有 AC 在测试中有对应覆盖
- [ ] 单元测试与冒烟测试通过
- [ ] 文档已同步
- [ ] 规格与实现一致
