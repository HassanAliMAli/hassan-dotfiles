#!/usr/bin/env python3
"""Fail when a manifest row is not tab-separated or has no first column."""

from __future__ import annotations

import pathlib
import sys


def main() -> int:
    bad: list[str] = []
    for path in sorted(pathlib.Path("manifest").glob("*.tsv")):
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            if not line.strip() or line.lstrip().startswith("#"):
                continue
            if "\t" not in line or not line.split("\t", 1)[0].strip():
                bad.append(f"{path}:{number}: {line[:70]!r}")
    for line in bad:
        print(line)
    print(f"manifests checked; {len(bad)} bad row(s)")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
