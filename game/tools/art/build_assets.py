"""Render hand-edited `.pxt` sources to PNG (12 §1.2: the `.pxt` file is the source of truth).

Default mapping: every `game/assets/_src/<set>/<name>.pxt` -> `game/assets/<out>/<name>.png`, where
`<out>` is `_golden` for the `golden` set and `<set>` otherwise. Each source is validated first
(12 §5); invalid sources are reported and not rendered.

    python3 game/tools/art/build_assets.py            # render all sets
    python3 game/tools/art/build_assets.py --check    # exit 1 if any PNG is stale/missing (CI/tests)
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

from PIL import Image, ImageChops

sys.path.insert(0, str(Path(__file__).resolve().parent))
from palette_lib import Palette, parse_pxt  # noqa: E402
from pxt2png import render_pxt_strip  # noqa: E402
from validate_art import validate_path  # noqa: E402

ASSETS_ROOT: Path = Path(__file__).resolve().parents[2] / "assets"
SRC_ROOT: Path = ASSETS_ROOT / "_src"
OUT_DIR_FOR_SET: dict[str, str] = {"golden": "_golden"}


def output_path_for(pxt_path: Path, src_root: Path = SRC_ROOT, assets_root: Path = ASSETS_ROOT) -> Path:
    rel: Path = pxt_path.relative_to(src_root)
    set_name: str = rel.parts[0]
    out_dir: Path = assets_root / OUT_DIR_FOR_SET.get(set_name, set_name) / Path(*rel.parts[1:-1])
    return out_dir / f"{pxt_path.stem}.png"


def _images_equal(a: Image.Image, b: Image.Image) -> bool:
    if a.size != b.size:
        return False
    return ImageChops.difference(a.convert("RGBA"), b.convert("RGBA")).getbbox() is None


def build(check_only: bool = False, src_root: Path = SRC_ROOT, assets_root: Path = ASSETS_ROOT) -> list[str]:
    """Render (or check) all sources. Returns a list of problems (empty = success)."""
    palette = Palette()
    problems: list[str] = []
    for pxt_path in sorted(src_root.rglob("*.pxt")):
        result = validate_path(pxt_path, palette)
        if not result.passed:
            problems.append(f"{pxt_path.name}: invalid source: {'; '.join(result.errors)}")
            continue
        rendered: Image.Image = render_pxt_strip(parse_pxt(pxt_path, palette), palette, scale=1)
        out: Path = output_path_for(pxt_path, src_root, assets_root)
        if check_only:
            if not out.exists():
                problems.append(f"{pxt_path.name}: missing {out.relative_to(assets_root)}")
            else:
                with Image.open(out) as current:
                    if not _images_equal(current, rendered):
                        problems.append(f"{pxt_path.name}: {out.relative_to(assets_root)} is stale")
            continue
        out.parent.mkdir(parents=True, exist_ok=True)
        rendered.save(out)
    return problems


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Render .pxt sources to PNG.")
    parser.add_argument("--check", action="store_true", help="Only verify PNGs are up to date")
    args = parser.parse_args(argv)
    problems: list[str] = build(check_only=args.check)
    for p in problems:
        print(f"[FAIL] {p}")
    print("OK" if not problems else f"{len(problems)} problem(s)")
    return 1 if problems else 0


if __name__ == "__main__":
    raise SystemExit(main())
