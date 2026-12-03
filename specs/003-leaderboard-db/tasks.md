# 003 任务清单 / Tasks

> 一条任务 = 一次提交；完成后勾选。

- [x] T-01 实现 `shared/leaderboard_db.gd`（格式、原子写、备份、回退、名字规则）
- [x] T-02 新增 `tools/sync_shared.cmd/.ps1` 同步脚本并复制到 Thunder Fighter
- [x] T-03 Thunder Fighter 改接共享模块，删除本地 leaderboard 实现
- [x] T-04 单元测试：原子保存、备份回退、损坏回退、排序与名字规则
- [x] T-05 CI 增加 `shared 模块同步检查`（SHA-256）
- [x] T-06 更新规格索引、AGENTS 规则、tools 说明与游戏 README

## 完成定义 / Definition of Done

- [x] 所有 AC 在测试中有对应覆盖
- [x] 单元测试与冒烟测试通过
- [x] 文档已同步（AGENTS / tools / 游戏 README）
- [x] 规格、设计与实现三者一致（Converge）
