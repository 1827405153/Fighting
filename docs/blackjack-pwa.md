# Blackjack 手机端 · PWA 部署 / Mobile Web App

> 目标：朋友用 iPhone 打开一个网址 → 添加到主屏幕 → 全屏玩，**不经过 App Store、不需要装 App**。

## 为什么不是"发个 html 文件"

iOS 的 Safari 对 `file://` 限制严格：本地 html 里的 JavaScript 与相对路径资源会被拦，
从微信/AirDrop/"文件"App 直接双击经常白屏。所以手机端走 **PWA（网页应用）**。

## 原理

1. 游戏挂在任意 HTTPS 静态托管上（GitHub Pages / Cloudflare Pages / Vercel 都免费）
2. 朋友用 **Safari** 打开 → 「分享」→「添加到主屏幕」
3. 首次加载后由 `sw.js` 缓存到本地，之后**断网也能玩**
4. iOS 26 起，从主屏幕打开的网页默认以独立 App 模式运行（无地址栏）

## 构建

```powershell
# 1. 先导出 Web 版（产物在 build/web）
dev\build_all.cmd

# 2. 生成 PWA 图标（只需一次；产物在 build/pwa）
powershell -ExecutionPolicy Bypass -File dev\make_pwa_icons.ps1

# 3. 封装成 PWA（注入 manifest、Service Worker、iOS meta）
python dev\build_pwa.py

# 4. 本地预览
node dev\serve_pwa.js        # http://localhost:8080
```

`build/pwa/` 就是可以直接上传的目录（约 40 MB，其中 `index.wasm` 37.7 MB 是引擎）。

## 部署到 GitHub Pages

```powershell
# 在仓库根执行：把 build/pwa 推到 gh-pages 分支
$pwa = "games/blackjack/build/pwa"
git switch --orphan gh-pages
git rm -rf --cached . 2>$null
Copy-Item "$pwa\*" . -Recurse -Force
git add -A
git commit -m "chore(blackjack): 部署 PWA 到 Pages"
git push origin gh-pages
```

然后仓库 **Settings → Pages → Source: gh-pages / (root)**，地址形如
`https://<用户名>.github.io/Fighting/`。

> 也可以用 Cloudflare Pages：新建项目 → 直接拖 `build/pwa` 文件夹 → 得到 `https://xxx.pages.dev`。

## 发给朋友的话术

> 用 **Safari** 打开这个链接（不要用微信内置浏览器）：
> `https://xxx.github.io/Fighting/`
> 然后点底部「分享」→「添加到主屏幕」，以后从桌面图标进就能玩，断网也行。

## 横竖屏 / Orientation

manifest 声明 `orientation: landscape`；iOS 不强制旋转，竖屏时会显示 `ROTATE TO LANDSCAPE` 提示。

## 已知限制

| 限制 | 说明 |
|---|---|
| 首次需要联网 | 至少加载一次才能写入缓存 |
| 约 24 小时不活跃会被清缓存 | iOS 会回收 PWA 缓存，久不玩可能需重新联网加载 |
| 微信内不能安装 | 微信内置浏览器没有「添加到主屏幕」，必须「在 Safari 中打开」 |
| 体积偏大 | 38 MB 主要是 Godot 引擎 wasm；若追求秒开，应改用单文件 Canvas 版本 |

## 可访问性

手机上**没有键盘**，当前版本只支持键盘与鼠标。触屏按钮属于后续规格，
在此之前手机端只能观感预览，不能完整操作。
