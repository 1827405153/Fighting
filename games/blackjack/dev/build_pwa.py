#!/usr/bin/env python3
"""把 Godot 的 Web 导出目录封装成可安装的 PWA。

用法：python dev/build_pwa.py
输入：build/web/（Godot 导出产物）
输出：build/pwa/（可直接部署到任意静态托管的目录）

做三件事：
1. 复制导出产物
2. 写 manifest.webmanifest 与 sw.js（离线缓存）
3. 往 index.html 注入 iOS 全屏 meta、manifest 链接、SW 注册
"""

from __future__ import annotations

import json
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "build" / "web"
DST = ROOT / "build" / "pwa"
CACHE_NAME = "blackjack-v5"

HEAD_INJECT = """\t\t<meta name="apple-mobile-web-app-capable" content="yes">
\t\t<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">
\t\t<meta name="apple-mobile-web-app-title" content="Blackjack">
\t\t<meta name="theme-color" content="#0A2B22">
\t\t<meta name="mobile-web-app-capable" content="yes">
\t\t<link rel="manifest" href="manifest.webmanifest">
\t\t<link rel="apple-touch-icon" href="apple-touch-icon.png">
"""

SW_REGISTER = """\t\t<script>
\t\tif ('serviceWorker' in navigator) {
\t\t\twindow.addEventListener('load', function () {
\t\t\t\tnavigator.serviceWorker.register('sw.js').catch(function (e) {
\t\t\t\t\tconsole.warn('SW register failed', e);
\t\t\t\t});
\t\t\t});
\t\t}
\t\t</script>
"""


def build() -> int:
    if not SRC.is_dir():
        print(f"失败：找不到 {SRC}，请先运行 dev\\build_all.cmd")
        return 1

    # 保留已生成的图标（dev/make_pwa_icons.ps1 的产物）
    icons = {}
    if DST.is_dir():
        for p in DST.glob("*.png"):
            icons[p.name] = p.read_bytes()
        shutil.rmtree(DST)
    DST.mkdir(parents=True, exist_ok=True)

    names = []
    for f in sorted(SRC.iterdir()):
        if f.is_file():
            shutil.copy2(f, DST / f.name)
            names.append(f.name)

    for name, data in icons.items():
        (DST / name).write_bytes(data)

    # 让 Godot 的画布铺满 iOS 安全区
    html_path = DST / "index.html"
    html = html_path.read_text(encoding="utf-8")
    html = html.replace(
        '<meta name="viewport" content="width=device-width, user-scalable=no, initial-scale=1.0">',
        '<meta name="viewport" content="width=device-width, user-scalable=no, initial-scale=1.0, viewport-fit=cover">',
    )
    if "manifest.webmanifest" not in html:
        html = html.replace("</head>", HEAD_INJECT + "\t</head>", 1)
    if "serviceWorker" not in html:
        html = html.replace("</body>", SW_REGISTER + "\t</body>", 1)
    html_path.write_text(html, encoding="utf-8")

    manifest = {
        "name": "Blackjack — Art Deco 21",
        "short_name": "Blackjack",
        "description": "零素材的 Art Deco 风格 21 点",
        "start_url": "./index.html",
        "scope": "./",
        "display": "standalone",
        "orientation": "landscape",
        "background_color": "#070c0a",
        "theme_color": "#0A2B22",
        "icons": [
            {"src": "icon-192.png", "sizes": "192x192", "type": "image/png", "purpose": "any"},
            {"src": "icon-512.png", "sizes": "512x512", "type": "image/png", "purpose": "any maskable"},
        ],
    }
    (DST / "manifest.webmanifest").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")

    # 预缓存清单：导出产物 + 图标 + 自身
    assets = names + ["icon-192.png", "icon-512.png", "apple-touch-icon.png",
                      "manifest.webmanifest", "./"]
    sw = f"""// 由 dev/build_pwa.py 生成，请勿手改
const CACHE = '{CACHE_NAME}';
const ASSETS = {json.dumps(assets, ensure_ascii=False)};

self.addEventListener('install', (event) => {{
  event.waitUntil(
    caches.open(CACHE)
      .then((cache) => cache.addAll(ASSETS).catch(() => undefined))
      .then(() => self.skipWaiting())
  );
}});

self.addEventListener('activate', (event) => {{
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
}});

self.addEventListener('fetch', (event) => {{
  const req = event.request;
  if (req.method !== 'GET') return;
  event.respondWith(
    caches.match(req).then((hit) => {{
      if (hit) return hit;
      return fetch(req).then((resp) => {{
        const copy = resp.clone();
        caches.open(CACHE).then((c) => c.put(req, copy)).catch(() => undefined);
        return resp;
      }}).catch(() => caches.match('index.html'));
    }})
  );
}});
"""
    (DST / "sw.js").write_text(sw, encoding="utf-8")

    total = sum(p.stat().st_size for p in DST.iterdir() if p.is_file())
    print(f"PWA 构建完成：{DST}")
    print(f"  文件 {len(list(DST.iterdir()))} 个，共 {total / 1024 / 1024:.1f} MB")
    print(f"  缓存清单 {len(assets)} 项（cache: {CACHE_NAME}）")
    return 0


if __name__ == "__main__":
    raise SystemExit(build())
