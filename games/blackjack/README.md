# Blackjack · Art Deco 21点

> 一句话：一个零素材（所有卡面/桌面/筹码/音效均由代码生成）的 Art Deco 风格 21 点，Windows 单文件 EXE 直接可玩。

> 工程位置：`E:\DSH\DSH Working\SourceCode\blackjack`（工作区内）
> 规格：仓库根 `specs/004-blackjack/` ~ `007-secret-input/`（SDD 四件套）
> 手机端：见 [PWA 部署文档](../../docs/pwa-deployment.md)

---

## 操作 / Controls

| 按键 | 作用 |
|---|---|
| `空格` / `Enter` | 开始、发牌、下一手、确认 |
| `↑` / `↓` | 加注 / 减注 10 |
| `Shift+↑` / `Shift+↓` | 加注 / 减注 100 |
| 筹码按钮 | `10 / 25 / 50 / 100 / 500 / ALL IN`，点击即叠加 |
| `H` | 要牌（Hit） |
| `S` | 停牌（Stand） |
| `D` | 加倍（Double，仅两张牌且筹码足够） |
| `P` | 分牌（Split，同点数对子，最多 4 手） |
| `I` | 买保险（庄家明牌 A 时） |
| `M` | 静音开关（状态会保存） |
| `E` | CASH OUT（结束本局，写入排行榜） |
| 鼠标 | 所有按钮可点 |

**规则**：6 副牌、庄家 S17（软 17 停）、黑杰克 3:2、保险 2:1（上限半注）、分牌最多 4 手、拆 A 单张且按 1:1、允许分牌后加倍、平局退本金。庄家明牌 A/10 时先偷看暗牌（美式 peek）。

---

## 经济系统与排行榜 / Economy & Leaderboard

**会话流程**：标题页 → **领取本金 5,000** → 牌桌 → `CASH OUT`（或输光后）→ 排行榜 → 再来一局。

| 机制 | 规则 |
|---|---|
| 本金 | 进入牌桌前领取 **5,000** |
| 救急金 | 筹码 < 10 时出现 `BAILOUT +1000`，**不限次数** |
| 峰值 PEAK | 本局出现过的最高筹码（领取救急金也算），HUD 左上角实时显示 |
| CASH OUT | 下注态按 `E` 或点按钮结束本局，写入排行榜 |
| 排行榜 | 本地 `user://leaderboard.cfg`，按**峰值**降序显示前 8 条，每条含峰值与最终金额；当前局高亮 |

> Web 版浏览器无法持久写本地文件，排行榜会退化为内存榜（当次有效）。

---

## 彩蛋 / Easter Egg

按 **↑ ↑ ↓ ↓ ← → ← → B A**（隐藏输入序列）可获得 **+10,000** 筹码，每局一次。
触发时会有金色闪光与 SECRET CODE 提示，并且**该峰值会计入排行榜**。

---

## 环境依赖 / Requirements

- **Godot 4.7.2**（引擎在 `E:\DSH\DSH Working\Godot_v4.7.2-stable_win64.exe\`）
- 导出模板：已安装（Windows + Web，`editor_data/export_templates/4.7.2.stable/`）
- 字体：**Georgia / Segoe UI（Windows 系统自带）**，从 `C:\Windows\Fonts` 复制到 `fonts/`

> ⚠️ **字体授权**：`fonts/` 已加入 `.gitignore`，**不入库**。但导出时会随 PCK 一起打包进 exe
> （约 1.5 MB），因此**该 exe 仅限本机个人使用，不要公开分发**。若要分发，请换成
> OFL 字体（如 Cinzel / Noto Serif SC）并替换 `scripts/table/card_view.gd` 里的加载路径。

---

## 快速开始 / Quick start

```bat
dev\run_game.cmd        :: 直接玩
dev\open_editor.cmd     :: 打开编辑器改东西
```

---

## 构建 / Build

```bat
dev\build_all.cmd
```

产物（实测）：

| 平台 | 路径 | 大小 |
|---|---|---|
| Windows | `build\windows\Blackjack.exe` | **105.6 MB**（单文件，PCK 内嵌） |
| Web | `build\web\` | **约 39 MB**（`index.wasm` 37.7 MB 为主） |

Web 版本地预览需要一个会正确设置 `application/wasm` MIME 的静态服务器
（直接用 `file://` 打开不行）。可复用 `starfall-catch/tools/serve_web.js`。

---

## 发行包 / Distributables

- **Windows**：`dist/Blackjack-win64.zip`（解压即玩，单文件 exe）
- **手机 / 浏览器**：[PWA 部署文档](../../docs/pwa-deployment.md)

构建：

```powershell
dev\build_all.cmd                        # 导出 exe + web
python dev\build_pwa.py                  # 封装成可安装的 PWA
```

### 排行榜存储 / Leaderboard storage

复用仓库的 `shared/leaderboard_db.gd`（原子写 + `.bak` 备份 + 损坏回退），
字段映射：`score = 峰值`、`combo = 最终筹码`、`wave = 1`。
改动共享模块后运行 `tools/sync_shared.cmd` 同步副本，CI 会校验一致。
## 测试 / Tests

```powershell
. .\dev\_godot.ps1
$g = Resolve-GodotPath -Console

# 单元测试（纯逻辑，176 条断言，约 93 ms）
& $g --headless --path . --script "res://dev/tests/run_tests.gd"

# 场景冒烟（键盘整轮 + 帧率，需要渲染上下文，不要 --headless）
& $g --path . --script "res://dev/smoke_test.gd" --quit-after 6000

# 素材检查（AC-9：包内不得有图片/音频）
python dev\check_assets.py build\web\index.pck

# 规格校验
python .github\scripts\check_specs.py
```

---

## 目录结构 / Layout

```text
blackjack/
├── project.godot            1280×720，gl_compatibility
├── main.tscn                唯一场景（根节点挂 table_view.gd）
├── export_presets.cfg       Windows + Web（排除 dev/ 与 samples/）
├── icon.svg                 应用图标（唯一的矢量文件）
├── fonts/                   Georgia / Segoe UI（不入库）
├── scripts/
│   ├── core/                纯逻辑，不依赖 Node：shoe / hand / rules / bankroll / game_flow
│   ├── table/               card_view（矢量卡面）、table_view（桌面与交互）
│   ├── audio/               synth（PCM 合成）、audio_defs（8 类配方）、audio_manager
│   ├── ui/                  （预留）
│   └── anim_consts.gd       动效时长常量（AC-12）
├── dev/
│   ├── tests/               单元测试（run_tests + 7 个套件）
│   ├── smoke_test.gd        场景冒烟 + 帧率
│   ├── check_assets.py      AC-9 素材检查
│   ├── shot.gd / .tscn      界面截图工具
│   └── build_all / run_game / open_editor
├── samples/                 截图与样音（可再生成，不入导出包）
└── specs/001-blackjack/     SDD 四件套
```

---

## 已知限制 / Known limitations

1. **court 牌不是人物画**：J/Q/K 用同族 Art Deco 冠冕（1 / 3 / 5 尖）区分，这是刻意设计——
   程序化画人物几乎必然难看。若想要人物，需要引入矢量插画资源（会打破 AC-9 零素材）。
2. **字体随 exe 打包**：见上文授权提示，仅限本机使用。
3. **设置只有静音**：音量滑杆与"减少动效"开关尚未实现（T-23 未完成）。
4. **Web 版未做实际浏览器验收**：只验证了导出与文件完整性，未在浏览器里跑过交互。
5. **UI 全英文**：默认字体无中文字形（虽然 Georgia 不含 CJK，但系统另有中文字体可接）。
6. **没有历史记录 / 排行榜**：按规格 Q-7 首版不做。

---

## 设计要点 / Design notes

- **零素材**：卡面用 `_draw()` 画多边形与圆；桌面用同心圆叠出径向光；牌背网格用
  Liang–Barsky 自行裁剪（`_draw` 没有裁剪能力）；音效用 PCM 合成写进 `AudioStreamWAV`。
- **规则与表现分离**：`scripts/core/` 全是 `RefCounted`，不碰场景树，所以 176 条断言
  能在 93 ms 内跑完；表现层只读状态。
- **筹码守恒**：`GameFlow.table_total()` 保证「筹码 + 桌上未结算注 == 本手基准」，
  由 1000 手随机对局的不变量测试守着。
