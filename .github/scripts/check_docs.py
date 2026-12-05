#!/usr/bin/env python3
"""Doc consistency checks for 2-person work (investigate/WORKFLOW.md §8, D-099).

- decision-log.md: every `D-xxx` row ID is unique and strictly increasing.
- investigate/sessions/: every file is named `YYYY-MM-DD-<login>-<slug>.md`.
- the old single `investigate/session-log.md` must not come back.

Exit code 1 with a readable message on failure. No dependencies.
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DOCS = ROOT / "investigate"
ROW_ID = re.compile(r"^\|\s*D-(\d+)\s*\|")
SESSION_NAME = re.compile(r"^\d{4}-\d{2}-\d{2}-[A-Za-z0-9][A-Za-z0-9-]*\.md$")


def check_decision_ids(text: str) -> list[str]:
    errors: list[str] = []
    seen: dict[int, int] = {}
    prev = 0
    for lineno, line in enumerate(text.splitlines(), start=1):
        m = ROW_ID.match(line)
        if not m:
            continue
        num = int(m.group(1))
        if num in seen:
            errors.append(
                f"decision-log.md:{lineno}: D-{num:03d} already used on line {seen[num]} "
                "-> renumber your row to the next free ID (WORKFLOW §3 step 9)"
            )
        elif num <= prev:
            errors.append(f"decision-log.md:{lineno}: D-{num:03d} comes after D-{prev:03d} (IDs must increase)")
        seen.setdefault(num, lineno)
        prev = max(prev, num)
    return errors


def check_session_names(names: list[str]) -> list[str]:
    return [
        f"sessions/{n}: name must be YYYY-MM-DD-<login>-<slug>.md (WORKFLOW §9)"
        for n in names
        if not SESSION_NAME.match(n)
    ]


def main() -> int:
    errors = check_decision_ids((DOCS / "decision-log.md").read_text(encoding="utf-8"))
    sessions = DOCS / "sessions"
    errors += check_session_names(sorted(p.name for p in sessions.iterdir() if p.is_file()))
    if (DOCS / "session-log.md").exists():
        errors.append("investigate/session-log.md is retired: write a new file in investigate/sessions/ instead")
    for e in errors:
        print(f"ERROR {e}")
    if not errors:
        print("docs OK")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
