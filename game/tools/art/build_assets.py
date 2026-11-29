"""Render hand-edited `.pxt` sources to PNG (12 §1.2: the `.pxt` file is the source of truth).

Default mapping: every `game/assets/_src/<set>/<name>.pxt` -> `game/assets/<out>/<name>.png`, where
`<out>` is `_golden` for the `golden` set and `<set>` otherwise. Each source is validated first
(12 §5); invalid sources are reported and not rendered.

    python3 game/tools/art/build_assets.py            # render all sets
    python3 game/tools/art/build_assets.py --check    # exit 1 if any PNG is stale/missing (CI/tests)

Animation metadata: a source with a `# loop: true|false` header is an animation strip. All strips of one
output directory are listed in `<out>/anims.json` (frames, fps, loop, per-frame `anchor_*` points such
as `# anchor_flame: 16,3 17,4 -` where `-` = no anchor that frame). The game reads this manifest.

Parallax layers (12 §4): every `game/assets/_src/backgrounds/<name>.png` is a grayscale value study (binary
alpha) with a sidecar `<name>.json` (`colors`: Vesper 32 IDs dark->light, `dither`: none|checker|bayer4). It is
gradient-mapped (`gradient_map.py`) to `game/assets/backgrounds/<name>.png` and validated like any PNG.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from PIL import Image, ImageChops

sys.path.insert(0, str(Path(__file__).resolve().parent))
from palette_lib import Palette, PxtAsset, parse_pxt  # noqa: E402
from pxt2png import render_pxt_strip  # noqa: E402
from validate_art import validate_path  # noqa: E402
from gradient_map import apply_gradient_map  # noqa: E402

ASSETS_ROOT: Path = Path(__file__).resolve().parents[2] / "assets"
SRC_ROOT: Path = ASSETS_ROOT / "_src"
OUT_DIR_FOR_SET: dict[str, str] = {"golden": "_golden"}
BACKGROUND_SET: str = "backgrounds"


def output_path_for(pxt_path: Path, src_root: Path = SRC_ROOT, assets_root: Path = ASSETS_ROOT) -> Path:
    rel: Path = pxt_path.relative_to(src_root)
    set_name: str = rel.parts[0]
    out_dir: Path = assets_root / OUT_DIR_FOR_SET.get(set_name, set_name) / Path(*rel.parts[1:-1])
    return out_dir / f"{pxt_path.stem}.png"


def _images_equal(a: Image.Image, b: Image.Image) -> bool:
    if a.size != b.size:
        return False
    return ImageChops.difference(a.convert("RGBA"), b.convert("RGBA")).getbbox() is None


def anim_entry(asset: PxtAsset, png_name: str) -> dict:
    """Manifest entry for one animation strip (see module docstring)."""
    entry: dict = {
        "texture": png_name,
        "frames": len(asset.frames),
        "fps": asset.fps or 12,
        "loop": asset.extra_headers.get("loop", "false").strip().lower() == "true",
    }
    for key, value in sorted(asset.extra_headers.items()):
        if not key.startswith("anchor_"):
            continue
        points: list[list[int] | None] = []
        for token in value.split():
            if token == "-":
                points.append(None)
            else:
                x_str, y_str = token.split(",")
                points.append([int(x_str), int(y_str)])
        if len(points) != len(asset.frames):
            raise ValueError(f"{asset.name}: {key} lists {len(points)} points for {len(asset.frames)} frames")
        entry[key] = points
    return entry


def _manifest_text(entries: dict[str, dict]) -> str:
    lines: list[str] = [f" {json.dumps(k)}: {json.dumps(v, sort_keys=True)}" for k, v in sorted(entries.items())]
    return "{\n" + ",\n".join(lines) + "\n}\n"


def build(check_only: bool = False, src_root: Path = SRC_ROOT, assets_root: Path = ASSETS_ROOT) -> list[str]:
    """Render (or check) all sources. Returns a list of problems (empty = success)."""
    palette = Palette()
    problems: list[str] = []
    manifests: dict[Path, dict[str, dict]] = {}
    for pxt_path in sorted(src_root.rglob("*.pxt")):
        result = validate_path(pxt_path, palette)
        if not result.passed:
            problems.append(f"{pxt_path.name}: invalid source: {'; '.join(result.errors)}")
            continue
        asset: PxtAsset = parse_pxt(pxt_path, palette)
        rendered: Image.Image = render_pxt_strip(asset, palette, scale=1)
        out: Path = output_path_for(pxt_path, src_root, assets_root)
        if "loop" in asset.extra_headers:
            try:
                manifests.setdefault(out.parent, {})[pxt_path.stem] = anim_entry(asset, out.name)
            except ValueError as exc:
                problems.append(f"{pxt_path.name}: {exc}")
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
    problems.extend(build_backgrounds(palette, check_only, src_root, assets_root))
    for out_dir, entries in sorted(manifests.items()):
        manifest: Path = out_dir / "anims.json"
        text: str = _manifest_text(entries)
        if check_only:
            if not manifest.exists() or manifest.read_text(encoding="utf-8") != text:
                problems.append(f"{manifest.relative_to(assets_root)} is stale or missing")
            continue
        manifest.write_text(text, encoding="utf-8")
    return problems


def render_background(study_path: Path, palette: Palette) -> Image.Image:
    """Gradient-map one value study with the settings from its sidecar JSON."""
    spec: dict = json.loads(study_path.with_suffix(".json").read_text(encoding="utf-8"))
    with Image.open(study_path) as study:
        return apply_gradient_map(study, palette, color_ids=list(spec["colors"]), dither=str(spec.get("dither", "none")))


def build_backgrounds(
    palette: Palette, check_only: bool = False, src_root: Path = SRC_ROOT, assets_root: Path = ASSETS_ROOT
) -> list[str]:
    problems: list[str] = []
    study_dir: Path = src_root / BACKGROUND_SET
    if not study_dir.exists():
        return problems
    for study_path in sorted(study_dir.glob("*.png")):
        if not study_path.with_suffix(".json").exists():
            problems.append(f"{study_path.name}: missing sidecar {study_path.stem}.json")
            continue
        rendered: Image.Image = render_background(study_path, palette)
        out: Path = assets_root / BACKGROUND_SET / study_path.name
        if check_only:
            if not out.exists():
                problems.append(f"{study_path.name}: missing {out.relative_to(assets_root)}")
            else:
                with Image.open(out) as current:
                    if not _images_equal(current, rendered):
                        problems.append(f"{study_path.name}: {out.relative_to(assets_root)} is stale")
            continue
        out.parent.mkdir(parents=True, exist_ok=True)
        rendered.save(out)
        result = validate_path(out, palette)
        if not result.passed:
            problems.append(f"{out.name}: {'; '.join(result.errors)}")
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
