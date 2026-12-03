#!/usr/bin/env python3
"""校验 specs/ 目录结构与 PR 描述中的规格引用。

四件套 / Four artifacts: spec.md, design.md, plan.md, tasks.md

校验内容 / Checks:
1. 每个 NNN-slug/ 目录包含四件套
2. spec.md 含 6 个双语章节，且至少一条 AC-N
3. design.md 至少 6 个二级章节，并引用 AC-N（详细设计文档）
4. plan.md 含 4 个双语章节
5. tasks.md 至少一条 "- [ ] T-NN" 或 "- [x] T-NN"
6. PR 描述包含 specs/NNN-slug，且目录存在（仅在 PR 事件中检查）

退出码 / Exit codes: 0 通过, 1 失败
"""

from __future__ import annotations

import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SPECS = ROOT / "specs"

SPEC_DIR_RE = re.compile(r"^\d{3}-[a-z0-9]+(?:-[a-z0-9]+)*$")
AC_RE = re.compile(r"\bAC-\d+\b")
TASK_RE = re.compile(r"^\s*-\s*\[[ xX]\]\s*T-\d+", re.MULTILINE)
SECTION_RE = re.compile(r"^## .+", re.MULTILINE)
PR_REF_RE = re.compile(r"specs/(\d{3}-[a-z0-9-]+)")

SPEC_SECTIONS = (
    "## 1. 背景 / Context",
    "## 2. 目标 / Goals",
    "## 3. 非目标 / Non-goals",
    "## 4. 验收标准 / Acceptance Criteria",
    "## 5. 影响面 / Impact",
    "## 6. 开放问题 / Open Questions",
)

PLAN_SECTIONS = (
    "## 1. 方案 / Approach",
    "## 2. 技术选型 / Tech Choices",
    "## 3. 测试策略 / Test Strategy",
    "## 4. 风险 / Risks",
)

MIN_DESIGN_SECTIONS = 6


def read(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def check_spec_dir(spec_dir: Path) -> list[str]:
    errors: list[str] = []
    name = spec_dir.name

    for file_name in ("spec.md", "design.md", "plan.md", "tasks.md"):
        if not (spec_dir / file_name).is_file():
            errors.append(f"{name}: 缺少 {file_name} / missing {file_name}")

    spec_path = spec_dir / "spec.md"
    design_path = spec_dir / "design.md"
    plan_path = spec_dir / "plan.md"
    tasks_path = spec_dir / "tasks.md"

    spec = read(spec_path) if spec_path.is_file() else ""
    design = read(design_path) if design_path.is_file() else ""
    plan = read(plan_path) if plan_path.is_file() else ""
    tasks = read(tasks_path) if tasks_path.is_file() else ""

    for section in SPEC_SECTIONS:
        if section not in spec:
            errors.append(f"{name}/spec.md: 缺少章节 / missing section: {section}")
    if not AC_RE.search(spec):
        errors.append(f"{name}/spec.md: 至少需要一条 AC-N / at least one AC-N required")

    if design:
        sections = SECTION_RE.findall(design)
        if len(sections) < MIN_DESIGN_SECTIONS:
            errors.append(
                f"{name}/design.md: 至少需要 {MIN_DESIGN_SECTIONS} 个二级章节"
                f" / at least {MIN_DESIGN_SECTIONS} level-2 sections (found {len(sections)})"
            )
        if not AC_RE.search(design):
            errors.append(f"{name}/design.md: 需要引用 AC-N / must reference AC-N")

    for section in PLAN_SECTIONS:
        if section not in plan:
            errors.append(f"{name}/plan.md: 缺少章节 / missing section: {section}")

    if not TASK_RE.search(tasks):
        errors.append(f"{name}/tasks.md: 至少需要一条 '- [ ] T-NN' / at least one task required")

    return errors


def main() -> int:
    if not SPECS.is_dir():
        print("失败：缺少 specs/ 目录 / failed: specs/ directory is missing")
        return 1

    subdirs = sorted(p for p in SPECS.iterdir() if p.is_dir())
    spec_dirs = [p for p in subdirs if SPEC_DIR_RE.match(p.name)]
    ignored = [p.name for p in subdirs if not SPEC_DIR_RE.match(p.name)]

    if ignored:
        print(f"忽略非规格目录 / ignored non-spec directories: {', '.join(ignored)}")

    if not spec_dirs:
        print("失败：没有找到任何 NNN-slug 规格目录 / failed: no spec directories")
        return 1

    errors: list[str] = []
    for spec_dir in spec_dirs:
        errors.extend(check_spec_dir(spec_dir))

    body = (os.environ.get("PR_BODY") or "").strip()
    if body and body.lower() != "null":
        refs = set(PR_REF_RE.findall(body))
        if not refs:
            errors.append("PR 描述缺少规格链接 / PR body must reference specs/NNN-slug")
        for ref in sorted(refs):
            if not (SPECS / ref).is_dir():
                errors.append(f"PR 引用的规格不存在 / referenced spec not found: specs/{ref}")

    if errors:
        print("失败 / failed:")
        for err in errors:
            print("  -", err)
        return 1

    print(f"OK: {len(spec_dirs)} 个规格通过校验（四件套）/ spec(s) passed all checks")
    return 0


if __name__ == "__main__":
    sys.exit(main())
