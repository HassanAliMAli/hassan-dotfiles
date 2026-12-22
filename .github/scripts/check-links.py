#!/usr/bin/env python3
"""Fail when a relative link or anchor in README.md or docs/reference/*.md is broken."""

from __future__ import annotations

import pathlib
import re
import sys
import urllib.parse


def slug(heading: str) -> str:
    text = heading.strip().lower()
    text = re.sub(r"[^\w\s-]", "", text)
    return re.sub(r"\s+", "-", text)


def anchors(path: pathlib.Path) -> set[str]:
    found: set[str] = set()
    fence = False
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.strip().startswith("```"):
            fence = not fence
            continue
        if fence:
            continue
        match = re.match(r"^(#{1,6})\s+(.*)$", line)
        if match:
            found.add(slug(match.group(2)))
    return found


def main() -> int:
    root = pathlib.Path(".").resolve()
    files = [pathlib.Path("README.md")]
    files += sorted(pathlib.Path("docs/reference").glob("*.md"))
    broken: list[str] = []
    checked = 0
    for page in files:
        body = re.sub(r"```.*?```", "", page.read_text(encoding="utf-8"), flags=re.S)
        for match in re.finditer(r"(?<!!)\[[^\]]*\]\(([^)\s]+)\)", body):
            target = match.group(1)
            if target.startswith(("http", "mailto:", "#")):
                continue
            checked += 1
            path_part, _, fragment = target.partition("#")
            resolved = (root / page.parent / urllib.parse.unquote(path_part)).resolve()
            if not resolved.exists():
                broken.append(f"{page}: missing {target}")
            elif fragment and resolved.suffix == ".md":
                if fragment not in anchors(resolved):
                    broken.append(f"{page}: bad anchor {target}")
    print(f"checked {checked} relative links in {len(files)} files")
    for line in broken:
        print(line)
    return 1 if broken else 0


if __name__ == "__main__":
    sys.exit(main())
