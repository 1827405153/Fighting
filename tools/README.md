# 🧰 工具 · Tools

> 顺手做的小东西，解决具体的小麻烦。

## 目录 · Index

| 工具 | 用途 | 语言 | 状态 |
|---|---|---|---|
| *待补充* | — | — | 🚧 施工中 |

## 仓库工具 / Repo utilities

| 脚本 | 用途 |
|---|---|
| `sync_shared.cmd` / `.ps1` | 把 `shared/*.gd` 同步到 `games/<game>/scripts/shared/`；改完共享模块必须运行 |

```bash
tools\sync_shared.cmd
```

> CI 的 `仓库规范检查` 会比对共享模块与副本的哈希，忘记同步会直接失败。

## 收录约定

每个工具一个目录，命名小写 kebab-case：

```text
tools/<name>/
├── README.md     # 必须：做什么、怎么用、参数说明
└── ...           # 源码 / 入口脚本
```

- 单一文件的脚本可以直接放 `tools/<name>.ps1` / `.js` / `.py`，不必强行建目录
- 尽量零依赖；需要依赖时在 README 里写清安装方式
- 涉及网络请求或删除操作的工具，README 必须写明风险和默认行为

## 新增一个工具

参考 [docs/ADDING-A-PROJECT.md](../docs/ADDING-A-PROJECT.md)。
