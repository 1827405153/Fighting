# 001 技术方案 / Technical Plan

> 规格 / Spec: [spec.md](spec.md)

## 1. 方案 / Approach

**中文**：自建轻量 SDD 骨架，三部分组成——(1) 根目录宪法 + `specs/` 模板；(2) 一个 Python 结构校验脚本；(3) 一个 CI job 把校验变成硬门槛。不引入外部工具链，规格文件全部是可读的 Markdown。

**English**: A lightweight, self-built SDD skeleton with three parts: (1) a root constitution plus `specs/` templates; (2) a Python structural validator; (3) a CI job turning that validator into a hard gate. No external toolchain; every artifact is plain Markdown.

## 2. 技术选型 / Tech Choices

| 选择 / Choice | 理由 / Why |
|---|---|
| Markdown + 固定双语章节标题 | 人可读，机器可校验；标题即锚点 / Readable and machine-checkable |
| Python 3 标准库校验 | CI runner 自带，零安装；本地也能直接跑 / Zero install, runs locally too |
| 复用现有 `ci.yml` 增加 job | 不新增工作流文件，required check 名称稳定 / Keep one workflow |
| PR 描述作为引用来源 | 不需要额外元数据文件；GitHub 天然记录 / PR body is the source of the link |
| 不引入 Spec Kit CLI | 与「零依赖」原则冲突，且本仓库规模不需要 / Conflicts with the zero-dependency principle |

## 3. 测试策略 / Test Strategy

| AC | 测试 / Test |
|---|---|
| AC-1 | `check_specs.py` 校验本章节存在；人工核对双语 |
| AC-2 | 脚本检查模板文件存在；人工核对内容 |
| AC-3 | 在临时目录构造正反例，验证脚本对缺文件、缺章节、缺 AC、缺任务的判定 |
| AC-4 | 人工检查 PR 模板渲染 |
| AC-5 | 人工核对 AGENTS.md 章节 |
| AC-6 | 人工核对 docs 更新 |
| AC-7 | 本地执行 `python3 .github/scripts/check_specs.py` 通过 |

**中文**：校验脚本本身用「正例 + 四类反例」自测，避免脚本永远返回成功。
**English**: The validator is tested against one valid fixture and four broken fixtures, so it cannot silently pass.

## 4. 风险 / Risks

| 风险 / Risk | 应对 / Mitigation |
|---|---|
| 章节标题改动导致误报 | 模板固化标题；改标题必须同步改脚本与模板 |
| 流程变重、规格注水 | 宪法规定 spec 一页以内；AC 必须可测 |
| PR 描述忘写 spec 链接 | CI 直接失败并提示模板格式 |
| 模板被误纳入校验 | 校验只匹配 `NNN-slug` 目录，`templates/` 被忽略 |
| 与后续 UT/CI 改动冲突 | 本分支基于最新 main，冲突时 rebase |
