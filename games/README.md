# 🎮 游戏 · Games

> 一部分时间用来做游戏，另一部分时间用来证明它真的能跑。

## 目录 · Index

| 作品 | 玩法 | 技术栈 | 平台 | 在线试玩 | 状态 |
|---|---|---|---|---|---|
| [Thunder Fighter](thunder-fighter) | 竖屏弹幕射击：移动、自动开火、连击、Boss、排行榜 | Godot 4.7.2 | Windows / Web (PWA) | [竖屏](https://1827405153.github.io/Fighting/thunder-fighter/) | ✅ 可玩 |
| [Blackjack](blackjack) | Art Deco 风格 21 点：下注、分牌、保险、排行榜、隐藏输入序列 | Godot 4.7.2 | Windows / Web (PWA) | [横屏](https://1827405153.github.io/Fighting/) | ✅ 可玩 |

## 收录约定

每个游戏一个目录，目录名用小写 kebab-case（如 `thunder-fighter`）。

```text
games/<name>/
├── README.md            # 必须：玩法、操作、运行、构建
├── project.godot        # Godot 工程入口
├── scripts/             # 逻辑代码
└── dev/                 # 构建与测试脚本（不随游戏导出）
```

- 有可玩的版本，README 里写清楚怎么跑
- 构建产物（`build/`）和编辑器缓存（`.godot/`）不提交
- 新增游戏后，记得在上面的索引表里加一行

## 新增一个游戏

参考 [docs/ADDING-A-PROJECT.md](../docs/ADDING-A-PROJECT.md)。
