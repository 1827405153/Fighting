# 手机端 · PWA 部署 / Mobile Web App

> 目标：朋友用 iPhone 打开一个网址 → 添加到主屏幕 → 全屏玩，**不经过 App Store、不需要装 App**。

## 在线地址 / Live URLs

| 作品 | 地址 | 方向 |
|---|---|---|
| **Blackjack** 21 点 | <https://1827405153.github.io/Fighting/> | 横屏 |
| **Thunder Fighter** 雷霆战机 | <https://1827405153.github.io/Fighting/thunder-fighter/> | 竖屏 |
| 声音自检 | `/soundtest.html`（两处各一份） | — |

一个 `gh-pages` 分支同时托管两个作品：根目录是 21 点，`/thunder-fighter/` 是雷霆战机。

## 为什么不是"发个 html 文件"

iOS 的 Safari 对 `file://` 限制严格：本地 html 里的 JavaScript 与相对路径资源会被拦，
从微信 / AirDrop /「文件」App 直接双击经常白屏。所以手机端走 **PWA（网页应用）**。

## 原理

1. 游戏挂在任意 HTTPS 静态托管上（GitHub Pages / Cloudflare Pages / Vercel 都免费）
2. 朋友用 **Safari** 打开 →「分享」→「添加到主屏幕」
3. 首次加载后由 `sw.js` 缓存到本地，之后**断网也能玩**
4. 从主屏幕打开时以独立窗口运行（无地址栏）

## 构建

两个游戏流程相同，脚本各自放在 `games/<game>/dev/`：

```powershell
cd games/thunder-fighter      # 或 games/blackjack

# 1. 导出 Web（产物在 build/web，需先建目录）
& $env:GODOT_BIN --headless --path . --export-release "Web" "build/web/index.html"

# 2. 生成 PWA 图标（代码绘制，零素材）
python dev\make_icons.py

# 3. 封装成 PWA（注入 manifest、Service Worker、iOS meta、音频解锁脚本）
python dev\build_pwa.py
```

`build/pwa/` 就是可以直接上传的目录（约 38–40 MB，其中 `index.wasm` 是引擎主体）。

## 部署到 GitHub Pages

仓库只有一个 Pages 站点，因此**两个作品一起发布**：

```
gh-pages/
├── index.html                 # 21 点（根路径）
├── soundtest.html
└── thunder-fighter/           # 雷霆战机（子路径）
    ├── index.html
    └── soundtest.html
```

用 `--force` 推到一个只含站点内容的临时目录即可（历史不需要保留）：

```powershell
# 组装站点
copy games/blackjack/build/pwa/*      -> $site\
copy games/thunder-fighter/build/pwa/* -> $site\thunder-fighter\
copy 两个 soundtest.html              -> 对应位置
# 推送
git init -b gh-pages; git add -A; git commit -m "chore: 发布"
git push --force origin gh-pages
```

仓库 **Settings → Pages → Source: gh-pages / (root)**。

> 也可以用 Cloudflare Pages：新建项目 → 直接拖 `build/pwa` 文件夹 → 得到 `https://xxx.pages.dev`。

## 发给朋友的话术

> **21 点**：<https://1827405153.github.io/Fighting/>
> **雷霆战机**：<https://1827405153.github.io/Fighting/thunder-fighter/>
>
> 用 **Safari** 打开（不要用微信内置浏览器），点底部「分享」→「添加到主屏幕」，
> 以后从桌面图标进就是全屏，断网也能玩。第一次加载要等 10–20 秒。

## 横竖屏 / Orientation

| 作品 | manifest | 反向提示 |
|---|---|---|
| Blackjack | `landscape` | 竖屏时显示 `ROTATE TO LANDSCAPE` |
| Thunder Fighter | `portrait` | 横屏时显示 `ROTATE TO PORTRAIT` |

iOS 不强制旋转，提示由游戏内逻辑判断视口比例后绘制。

## 声音 / Audio on iOS

两个游戏都是**零素材**：音效在运行时合成 `AudioStreamWAV`。

| 坑 | 说明 | 处理 |
|---|---|---|
| **侧边静音开关** | iPhone 的物理静音开关会让**网页音频**整体静音，音量键与游戏内开关都无关 | 玩之前拨到响铃档；`soundtest.html` 可自检 |
| 音频需要手势解锁 | Safari 要求 `AudioContext` 在用户手势内 `resume()` | `build_pwa.py` 会注入解锁脚本，首次触摸统一 resume |
| **总线** | 音效必须挂在自建的 `SFX` 总线并显式设音量，`Master` 在 iOS Web 上曾出现无声 | 两个游戏都已改为 `SFX` 总线 |
| 采样率 | 合成用 `AudioServer.get_mix_rate()`（44.1k/48k），避免重采样异常 | 已统一 |

排查顺序：`soundtest.html` 有没有声 → 游戏首个音效有没有声 → 检查静音开关。

## 已知限制

| 限制 | 说明 |
|---|---|
| 首次需要联网 | 至少加载一次才能写入缓存 |
| 约 24 小时不活跃会被清缓存 | iOS 会回收 PWA 缓存，久不玩可能需重新联网加载 |
| 微信内不能安装 | 微信内置浏览器没有「添加到主屏幕」，必须「在 Safari 中打开」 |
| 体积偏大 | 38 MB 主要是 Godot 引擎 wasm；若要秒开，需改用单文件 Canvas 版本 |
| 更新需要重开 | 改版后用户需完全关闭再打开（或打开两次）才能切到新缓存 |

## 触屏支持 / Touch

两个作品均已适配触屏，**不需要键盘**：

| 作品 | 移动方式 | 其它 |
|---|---|---|
| Blackjack | 点按钮 | 标题页点任意处开始；筹码 / 动作按钮均为大按钮 |
| Thunder Fighter | 屏幕任意处拖动（相对位移） | 右上角暂停；手机端不提供慢速聚焦 |
