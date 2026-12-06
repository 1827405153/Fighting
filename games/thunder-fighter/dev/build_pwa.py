#!/usr/bin/env python3
"""把雷霆战机的 Web 导出封装成可安装的 PWA（竖屏）。

用法：python dev/build_pwa.py
输入：build/web/
输出：build/pwa/
与 21 点的脚本同源，只有配置不同（名称、配色、方向 portrait）。
"""

from __future__ import annotations

import json
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "build" / "web"
DST = ROOT / "build" / "pwa"
CACHE_NAME = "thunder-fighter-v11"

HEAD_INJECT = """\t\t<meta name="apple-mobile-web-app-capable" content="yes">
\t\t<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">
\t\t<meta name="apple-mobile-web-app-title" content="Thunder Fighter">
\t\t<meta name="theme-color" content="#0a0e1a">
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

AUDIO_UNLOCK = """<script>
/* iOS 音频解锁：Safari 要求 AudioContext 在用户手势内 resume。
   劫持构造器记录所有 context，首次触摸/点击时统一 resume。
   该脚本位于 <head> 最前，早于引擎脚本，因此能捕获 Godot 创建的 context。 */
(function () {
	var NativeAC = window.AudioContext || window.webkitAudioContext;
	if (!NativeAC) return;
	var ctxs = [];
	function Wrapped() {
		var c = Reflect.construct(NativeAC, arguments, NativeAC);
		ctxs.push(c);
		return c;
	}
	Wrapped.prototype = NativeAC.prototype;
	window.AudioContext = Wrapped;
	if (window.webkitAudioContext) window.webkitAudioContext = Wrapped;
	function unlock() {
		for (var i = 0; i < ctxs.length; i++) {
			var c = ctxs[i];
			if (c.state === 'suspended') { try { c.resume(); } catch (e) {} }
		}
	}
	['touchstart', 'touchend', 'pointerdown', 'pointerup', 'click', 'keydown']
		.forEach(function (ev) {
			document.addEventListener(ev, unlock, { passive: true, capture: true });
		});
})();
</script>"""

def build() -> int:
    if not SRC.is_dir():
        print(f"失败：找不到 {SRC}，请先运行 dev\\build_all.cmd（含 Web 导出）")
        return 1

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

    html_path = DST / "index.html"
    html = html_path.read_text(encoding="utf-8")
    if "Reflect.construct(NativeAC" not in html:
        html = html.replace("<head>", "<head>" + AUDIO_UNLOCK, 1)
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
        "name": "Thunder Fighter — Pixel Shooter",
        "short_name": "Thunder",
        "description": "零素材的竖屏像素弹幕射击",
        "start_url": "./index.html",
        "scope": "./",
        "display": "standalone",
        "orientation": "portrait",
        "background_color": "#0a0e1a",
        "theme_color": "#0a0e1a",
        "icons": [
            {"src": "icon-192.png", "sizes": "192x192", "type": "image/png", "purpose": "any"},
            {"src": "icon-512.png", "sizes": "512x512", "type": "image/png", "purpose": "any maskable"},
        ],
    }
    (DST / "manifest.webmanifest").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")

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
