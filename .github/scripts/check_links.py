#!/usr/bin/env python3
"""检查 Markdown 中的相对链接是否指向仓库里真实存在的文件。

- 跳过 http(s)、mailto、页内锚点
- 跳过代码块内的内容（避免把命令示例当成链接）
- 相对路径以当前 Markdown 文件所在目录为基准
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

FILES = [
    "README.md",
    "CONTRIBUTING.md",
    "AGENTS.md",
    "games/README.md",
    "tools/README.md",
    "games/starfall-catch/README.md",
    "docs/ADDING-A-PROJECT.md",
    ".github/pull_request_template.md",
]

LINK = re.compile(r"\]\(([^)\s]+)(?:\s+\"[^\"]*\")?\)")
SKIP_PREFIX = ("http://", "https://", "mailto:", "#")


def strip_code_fences(text: str) -> str:
    lines = []
    in_fence = False
    for line in text.splitlines():
        if line.lstrip().startswith("```"):
            in_fence = not in_fence
            continue
        if not in_fence:
            lines.append(line)
    return "\n".join(lines)


def main() -> int:
    errors: list[str] = []
    checked = 0

    for rel in FILES:
        path = ROOT / rel
        if not path.exists():
            errors.append(f"缺少文件: {rel}")
            continue

        text = strip_code_fences(path.read_text(encoding="utf-8"))
        for match in LINK.finditer(text):
            target = match.group(1)
            if target.startswith(SKIP_PREFIX):
                continue

            clean = target.split("#")[0].split("?")[0]
            if not clean:
                continue

            resolved = (path.parent / clean).resolve()
            if not resolved.exists():
                errors.append(f"{rel}: 链接失效 -> {target}")

            checked += 1

    if errors:
        print("发现失效链接：")
        for err in errors:
            print(f"  - {err}")
        return 1

    print(f"OK：检查了 {len(FILES)} 个 Markdown 文件，{checked} 条相对链接全部有效")
    return 0


if __name__ == "__main__":
    sys.exit(main())
