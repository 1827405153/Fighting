#!/usr/bin/env python3
"""AC-9 素材检查：导出包里不允许出现图片/音频资源。

用法：
    python dev/check_assets.py build/web/index.pck

原理：PCK 内部文件表以路径字符串存储，直接扫描字节流里的扩展名。
命中任何图片/音频扩展名即失败。
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

FORBIDDEN = (".png", ".jpg", ".jpeg", ".webp", ".ogg", ".wav", ".mp3", ".bmp", ".tga")
PATH_RE = re.compile(rb"[\w./\\-]{1,120}\.(?:png|jpg|jpeg|webp|ogg|wav|mp3|bmp|tga)", re.IGNORECASE)


def main() -> int:
    if len(sys.argv) < 2:
        print("用法: python dev/check_assets.py <pck 文件>")
        return 2
    pck = Path(sys.argv[1])
    if not pck.is_file():
        print(f"失败：找不到 {pck}")
        return 2

    data = pck.read_bytes()
    hits = sorted({m.group(0).decode("utf-8", "replace") for m in PATH_RE.finditer(data)})

    print(f"检查 {pck.name}（{len(data) / 1024:.1f} KB）")
    if hits:
        print("失败 / failed：发现图片或音频资源")
        for h in hits:
            print("  -", h)
        return 1

    print("OK：包内没有图片/音频资源（全部由代码生成）")
    return 0


if __name__ == "__main__":
    sys.exit(main())
