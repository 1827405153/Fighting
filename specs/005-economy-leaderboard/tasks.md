# 002 任务清单 / Tasks

> 一条任务 = 一次提交；完成后勾选。

- [x] T-01 `scripts/core/leaderboard.gd`：`{peak, final, ts}` 记录、16 条上限、peak 降序、ConfigFile 原子写
- [x] T-02 `dev/tests/test_leaderboard.gd`：峰值序列、上限、排序、序列化往返（AC-3/AC-5）
- [x] T-03 `table_view.gd` 纵向重排：庄家 132 / 注区 302·46 / 玩家 414 / 按钮 552（AC-6）
- [x] T-04 `_draw_ornate_button()`：双层金线 + 端饰菱形 + 顶部高光 + 主行动内发光（AC-6）
- [x] T-05 领取本金页：`phase == "claim"`，显示 `STARTING BANKROLL 5,000`，确认后进牌桌（AC-1）
- [x] T-06 救急金：筹码 < 10 时显示 `CLAIM BAILOUT +1,000`，领取后回到下注态（AC-2）
- [x] T-07 会话与结算：`session_peak` 跟踪（AC-3）、`END SESSION` 写入一次（AC-4）
- [x] T-08 排行榜页：前 8 条、当前局高亮、空榜文案、再开一局/回标题（AC-5）
- [x] T-09 冒烟测试补三项：领取本金、救急金、几何断言（AC-1/AC-2/AC-6）
- [x] T-10 重新导出 exe + Web，截图确认布局与按钮风格

## 完成定义 / Definition of Done

- [ ] 所有 AC 在测试中有对应覆盖
- [ ] 单元测试与冒烟测试通过
- [ ] 文档已同步（README / tasks）
- [ ] 规格与实现一致（Converge）

- [ ] Every AC is covered by a test
- [ ] Unit and smoke tests pass
- [ ] Docs updated
- [ ] Spec and implementation agree
