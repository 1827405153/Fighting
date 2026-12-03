> 标题格式 / Title: `[项目名][类型] 描述`，例如 `[Thunder Fighter][fix] 修复 Boss 血量`；
> 公共改动用 `[Shared][类型]`（共享模块）或 `[Repo][类型]`（CI / 根文档 / 模板 / tools）。

## 规格 / Spec

- Specs：`specs/NNN-slug`（必填，CI `规格检查` 会校验 / required, checked by CI）
- Design：`specs/NNN-slug/design.md`（新项目/新功能必填 / required for new projects and features）
- 验收标准 / Acceptance criteria：
  - [ ] AC-1
  - [ ] AC-2

## 改了什么 / What changed

<!-- 一句话说明这个 PR 做了什么 -->

## 为什么 / Why

<!-- 解决什么问题？关联的 issue：#123 -->

## 怎么验证的 / How verified

- [ ] 单元测试通过（Godot 作品：`dev/tests/run_tests.gd`）
- [ ] 冒烟测试通过（`dev/smoke_test.gd`）
- [ ] `python3 .github/scripts/check_specs.py` 通过
- [ ] 附截图 / 录屏（UI 或玩法改动）

## 检查清单 / Checklist

- [ ] 分支从最新 `origin/main` 切出，**没有直接推 main**
- [ ] 提交信息符合 Conventional Commits，并引用 spec 编号
- [ ] `tasks.md` 中对应任务已勾选
- [ ] 对应作品的 README 已同步更新
- [ ] 没有提交 `build/`、`.godot/`、密钥、`.godot-path` 等不应入库的内容
- [ ] 新增作品已更新 `games/README.md` 或 `tools/README.md` 索引

## 影响面 / Impact

<!-- 会影响哪些作品 / 平台 / 用户；是否有破坏性变更 -->
