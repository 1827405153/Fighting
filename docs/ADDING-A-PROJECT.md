# 新增作品指南 · Adding a Project

这份文档规定 Fighting 仓库里「一件作品」的标准形态。照着做，仓库就不会长成一团。

## 0. 先写规格 / Spec first

新增作品前，先在 `specs/` 下建 `NNN-slug/`（从 `specs/templates/` 复制 `spec.md`、`plan.md`、`tasks.md`），写清目标与**可测的验收标准**。规格与实现可以放在同一个 PR，也可以拆成两个；CI 的 `规格检查` 会校验结构与 PR 引用。

Create `specs/NNN-slug/` from the templates before writing code. A spec and its implementation may live in one PR or two; CI checks the structure and the PR reference.

## 1. 放在哪里

| 类型 | 位置 | 例子 |
|---|---|---|
| 游戏 | `games/<name>/` | `games/thunder-fighter/` |
| 工具 | `tools/<name>/` | `tools/clip-to-markdown/` |

## 2. 怎么命名

- 小写英文 + 连字符：`thunder-fighter`、`clip-to-markdown`
- 不用空格、下划线、中文、版本号（版本属于 release/tag，不属于目录）
- 名字要能一眼看出是什么，别用 `test`、`demo1`、`new`

## 3. 目录模板

### 游戏（以 Godot 为例）

```text
games/<name>/
├── README.md              # 必须
├── project.godot          # 工程入口
├── main.tscn              # 主场景
├── scripts/               # 逻辑代码
│   ├── main.gd
│   └── ...
├── export_presets.cfg     # 导出预设
└── dev/                   # 构建、运行、测试脚本（不参与导出）
    ├── run_game.ps1 / .cmd
    ├── build_all.ps1 / .cmd
    ├── smoke_test.gd
    └── tests/
        ├── run_tests.gd   # 单元测试入口（固定路径，CI 依赖）
        └── test_*.gd      # 用例，test_ 开头的方法会被自动发现
```

### 工具

```text
tools/<name>/
├── README.md              # 必须
└── <source files>         # 源码或入口脚本
```

## 4. README 必填项

每件作品的 README 至少包含七项：

1. **一句话说明**：做什么、玩什么
2. **操作方式**：按键、命令或参数
3. **环境与依赖**：引擎版本、语言运行时、第三方库
4. **快速开始**：可直接复制的命令
5. **构建 / 打包方式**：产物去哪、怎么生成
6. **目录结构**：文件超过 3 个时给出结构树
7. **已知限制**：平台差异、性能、未实现的功能

## 5. 构建脚本约定（Godot 作品）

- 统一放在 `dev/`，并在 `export_presets.cfg` 里排除：`exclude_filter="dev/*"`
- 至少提供 `dev/run_game.*` 与 `dev/build_all.*`
- 必须提供单元测试：入口固定为 `dev/tests/run_tests.gd`，用例放在 `dev/tests/test_*.gd`；
  全量运行必须小于 5 秒（纯逻辑、直接调用，不依赖帧循环），CI 会执行
- **不要写死 Godot 路径**：按 `GODOT_BIN` 环境变量 → `dev/.godot-path` → `PATH` 的顺序解析
- `.godot-path` 是本机私有文件，已在 `.gitignore` 中排除
- `.ps1` 文件保存为 **UTF-8 with BOM**，否则 Windows PowerShell 5.1 会因中文注释解析失败
- `.cmd` 包装器里用 `powershell -ExecutionPolicy Bypass -File` 绕过受限执行策略

## 6. 提交规范

```text
feat(thunder-fighter): 增加连击倍率
fix(thunder-fighter): 修复炸弹贴边不消失
docs: 补充新增作品指南
chore: 更新 .gitignore
```

- 一件作品的一次改动一个提交，别把三件事混在一起
- 提交信息写「为什么」，不只是「改了什么」
- 不提交 `build/`、`.godot/`、密钥、编辑器缓存

## 7. 收录检查清单

- [ ] 在干净环境（新 clone）里能跑起来
- [ ] README 七项齐全
- [ ] 索引已更新（`games/README.md` 或 `tools/README.md`）
- [ ] 没有单文件超过 50 MB 的二进制
- [ ] `.gitignore` 覆盖了构建产物

## 发布到手机（可选）

单机 Windows 版完成后，如需手机 / 浏览器版本，参考 [PWA 部署文档](pwa-deployment.md)：
新增 Web 导出预设 → `dev/build_pwa.py` 封装 → 推 `gh-pages`。
注意两个作品共用同一个 Pages 站点，新作品要放到独立子路径。
