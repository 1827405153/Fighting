#!/usr/bin/env python3
"""校验 shared/ 模块与各游戏内的副本一致。

规则：shared/<file>.gd 必须与 games/<game>/scripts/shared/<file>.gd 内容完全相同。
不一致时运行 tools/sync_shared.cmd 重新同步。
"""

from __future__ import annotations

import hashlib
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SHARED = ROOT / "shared"
GAMES = ROOT / "games"


def digest(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main() -> int:
    if not SHARED.is_dir():
        print("shared/ 目录不存在 / shared/ directory is missing")
        return 1

    sources = sorted(SHARED.glob("*.gd"))
    if not sources:
        print("shared/ 下没有 .gd 模块，跳过 / no shared modules, skipping")
        return 0

    games = [p for p in GAMES.iterdir() if p.is_dir() and (p / "project.godot").is_file()]
    errors: list[str] = []

    for source in sources:
        expected = digest(source)
        for game in games:
            target = game / "scripts" / "shared" / source.name
            if not target.is_file():
                errors.append(f"{game.name}: 缺少 scripts/shared/{source.name}")
            elif digest(target) != expected:
                errors.append(
                    f"{game.name}: scripts/shared/{source.name} 与 shared/ 不一致，"
                    "请运行 tools/sync_shared.cmd"
                )

    if errors:
        print("shared 模块同步检查失败 / shared sync check failed:")
        for err in errors:
            print("  -", err)
        return 1

    print(f"OK: {len(sources)} 个共享模块在 {len(games)} 个游戏里保持一致")
    return 0


if __name__ == "__main__":
    sys.exit(main())
