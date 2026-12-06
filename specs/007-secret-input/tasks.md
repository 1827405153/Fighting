# 004 任务清单 / Tasks

- [x] T-01 `scripts/core/input_sequence.gd`：`feed()` 缓冲区前缀比对 + 首键重启 + `reset()`
- [x] T-02 `dev/tests/test_input_sequence.gd`：完整序列 / 错键 / 重复首键 / 半途（AC-1）
- [x] T-03 `table_view.gd`：`_on_key` 入口喂键，`_apply_boost()` 加 10000（AC-2）
- [x] T-04 每会话一次与复位：`boost_used`，领取本金时清掉（AC-3）
- [x] T-05 表现：金色闪光 + `SECRET CODE` / `+10,000` + `blackjack` 音效 + 数字滚动（AC-4）
- [x] T-06 冒烟测试：触发加钱、二次无效、phase 不变（AC-2/3/5）
- [x] T-07 截图 + 重新导出

## 完成定义 / Definition of Done

- [ ] 所有 AC 在测试中有对应覆盖
- [ ] 单元测试与冒烟测试通过
- [ ] 文档已同步
- [ ] 规格与实现一致
