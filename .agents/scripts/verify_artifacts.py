#!/usr/bin/env python3
"""Check the standard planning map and active artifact placement.

This verifier does not lint artifact content or infer lifecycle transitions.
"""

from __future__ import annotations

import argparse
import re
import sys
from dataclasses import dataclass
from datetime import date
from pathlib import Path
from urllib.parse import unquote


MAP = Path("docs/planning/README.md")
ACTIVE = (Path("docs/planning/designs"), Path("docs/planning/plans"))
CURRENT_TARGETS = ("designs/", "plans/")
NAME = re.compile(r"^([0-9]{4})-([0-9]{2})-([0-9]{2})-[a-z0-9]+(?:-[a-z0-9]+)*\.md$")
LINK = re.compile(r"(?<!!)\[[^\]]+\]\(([^)\s]+)\)")
ROUTE = re.compile(r"^- \[[^\]]+\]\(([^)\s]+)\)$")
SCHEME = re.compile(r"^[A-Za-z][A-Za-z0-9+.-]*:")


@dataclass(frozen=True, order=True)
class Diagnostic:
    path: str
    line: int
    code: str
    message: str

    def render(self) -> str:
        location = f"{self.path}:{self.line}" if self.line else self.path
        return f"{self.code} {location} {self.message}"


@dataclass(frozen=True)
class Result:
    checked: int
    diagnostics: tuple[Diagnostic, ...]


def valid_name(name: str) -> bool:
    match = NAME.fullmatch(name)
    if match is None:
        return False
    year, month, day = map(int, match.group(1, 2, 3))
    if year == 0:
        return False
    try:
        date(year, month, day)
    except ValueError:
        return False
    return True


def _local_target(target: str) -> bool:
    return not (target.startswith(("#", "//")) or SCHEME.match(target))


def _resolve(root: Path, map_file: Path, target: str) -> Path | None:
    raw = unquote(target.split("#", 1)[0].split("?", 1)[0])
    if not raw:
        return None
    destination = (
        root / raw.lstrip("/") if raw.startswith("/") else map_file.parent / raw
    )
    resolved = destination.resolve()
    try:
        resolved.relative_to(root)
    except ValueError:
        return None
    return resolved


def verify(root: Path) -> Result:
    """Return placement and map diagnostics for one project root."""
    root = root.resolve()
    map_file = root / MAP
    lines = map_file.read_text(encoding="utf-8").splitlines()
    diagnostics: list[Diagnostic] = []
    current_entries: list[tuple[int, str]] = []
    in_current = False
    for line_number, line in enumerate(lines, start=1):
        if line == "## Current work":
            in_current = True
            continue
        if in_current and line.startswith("## "):
            in_current = False
        elif in_current and line.strip():
            current_entries.append((line_number, line))

        for match in LINK.finditer(line):
            target = match.group(1)
            if not _local_target(target):
                continue
            destination = _resolve(root, map_file, target)
            if destination is None or not destination.exists():
                diagnostics.append(
                    Diagnostic(
                        str(MAP),
                        line_number,
                        "NAV_MISSING_CANONICAL_TARGET",
                        f"target does not exist: {target}",
                    )
                )

    seen: set[str] = set()
    for line_number, line in current_entries:
        match = ROUTE.fullmatch(line)
        target = match.group(1) if match else None
        if target not in CURRENT_TARGETS or target in seen:
            diagnostics.append(
                Diagnostic(
                    str(MAP),
                    line_number,
                    "PLAN_UNEXPECTED_CURRENT_WORK_ROUTE",
                    "Current work may link only once to designs/ and plans/",
                )
            )
        else:
            seen.add(target)
    for target in CURRENT_TARGETS:
        if target not in seen:
            diagnostics.append(
                Diagnostic(
                    str(MAP),
                    0,
                    "PLAN_MISSING_CURRENT_WORK_ROUTE",
                    f"Current work must link to {target}",
                )
            )

    checked = 1
    for directory in ACTIVE:
        absolute = root / directory
        if not absolute.exists():
            continue
        for entry in sorted(absolute.iterdir()):
            if not entry.is_file() or entry.suffix != ".md":
                continue
            checked += 1
            if not valid_name(entry.name):
                diagnostics.append(
                    Diagnostic(
                        str(directory / entry.name),
                        0,
                        "PLAN_INVALID_ACTIVE_ARTIFACT_NAME",
                        "active artifact must use YYYY-MM-DD-kebab-case.md with a valid date",
                    )
                )
    return Result(checked, tuple(sorted(diagnostics)))


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--root", type=Path, default=Path.cwd(), help="project root (default: current directory)"
    )
    args = parser.parse_args(argv)
    if not args.root.is_dir():
        print(f"ERROR artifacts root is not a directory: {args.root}", file=sys.stderr)
        return 2
    try:
        result = verify(args.root)
    except (OSError, UnicodeError) as error:
        print(f"ERROR artifacts cannot read named input: {error}", file=sys.stderr)
        return 2
    if result.diagnostics:
        for diagnostic in result.diagnostics:
            print(diagnostic.render(), file=sys.stderr)
        print(f"FAIL artifacts errors={len(result.diagnostics)}", file=sys.stderr)
        return 1
    print(f"OK artifacts checked={result.checked}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
