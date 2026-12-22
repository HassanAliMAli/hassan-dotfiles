#!/usr/bin/env python3
"""Compile every Python entry point (scripts with a python shebang + the installer)."""

from __future__ import annotations

import pathlib
import sys


def python_files() -> list[pathlib.Path]:
    files = [pathlib.Path("bin/hdf-installer")]
    for path in sorted(pathlib.Path("scripts").iterdir()):
        if not path.is_file():
            continue
        first = path.read_bytes().split(b"\n", 1)[0]
        if b"python" in first:
            files.append(path)
    return files


def main() -> int:
    failed = 0
    files = python_files()
    for path in files:
        try:
            compile(path.read_text(encoding="utf-8"), str(path), "exec")
        except SyntaxError as error:
            print(f"{path}: {error}")
            failed = 1
    print(f"compiled {len(files)} python files; failures: {failed}")
    return failed


if __name__ == "__main__":
    sys.exit(main())
