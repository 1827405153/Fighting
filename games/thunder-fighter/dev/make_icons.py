#!/usr/bin/env python3
"""生成雷霆战机的 PWA 图标（零素材，全部代码绘制）。

用法：python dev/make_icons.py
输出：build/pwa/icon-1024.png / icon-512.png / icon-192.png / apple-touch-icon.png
说明：需要在 build_pwa.py 之后运行（先把目录建出来）。
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
DST = ROOT / "build" / "pwa"

BG = (10, 14, 26, 255)
CYAN = (76, 201, 240, 255)
DARK = (31, 111, 139, 255)
WHITE = (226, 232, 240, 255)
GOLD = (255, 209, 102, 255)


def draw_icon(size: int) -> Image.Image:
    img = Image.new("RGBA", (size, size), BG)
    d = ImageDraw.Draw(img)
    s = size / 1024.0

    # 星空
    stars = [(120, 180), (300, 120), (760, 200), (880, 420), (160, 780),
             (420, 880), (700, 820), (920, 700), (520, 260), (240, 520)]
    for i, (x, y) in enumerate(stars):
        r = (3 if i % 3 else 5) * s
        d.ellipse([x * s - r, y * s - r, x * s + r, y * s + r],
                  fill=(140, 155, 180, 160))

    # 飞船：两翼 + 机身 + 座舱 + 尾焰（与游戏内造型一致）
    d.polygon([(256 * s, 470 * s), (256 * s, 700 * s), (330 * s, 640 * s)], fill=CYAN)
    d.polygon([(768 * s, 470 * s), (768 * s, 700 * s), (694 * s, 640 * s)], fill=CYAN)
    d.polygon([(512 * s, 250 * s), (620 * s, 560 * s), (620 * s, 720 * s),
               (404 * s, 720 * s), (404 * s, 560 * s)], fill=CYAN)
    d.polygon([(512 * s, 360 * s), (560 * s, 520 * s), (464 * s, 520 * s)], fill=WHITE)
    d.polygon([(470 * s, 730 * s), (554 * s, 730 * s), (512 * s, 860 * s)], fill=GOLD)
    d.rectangle([404 * s, 560 * s, 620 * s, 600 * s], fill=DARK)

    return img


def main() -> int:
    DST.mkdir(parents=True, exist_ok=True)
    base = draw_icon(1024)
    out = {
        "icon-1024.png": 1024,
        "icon-512.png": 512,
        "icon-192.png": 192,
        "apple-touch-icon.png": 180,
    }
    for name, size in out.items():
        img = base if size == 1024 else base.resize((size, size), Image.LANCZOS)
        img.save(DST / name)
        print(f"  {name}  {size}x{size}")
    print(f"图标生成完成：{DST}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
