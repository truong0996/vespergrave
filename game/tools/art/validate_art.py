"""Validate Vespergrave .pxt and .png assets against Vesper 32 & 12 §5 rules."""

from __future__ import annotations

import argparse
import json
import re
import sys
from dataclasses import asdict, dataclass, field
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from palette_lib import Palette, PxtAsset, parse_pxt  # noqa: E402

SNAKE_CASE_RE: re.Pattern[str] = re.compile(r"^[a-z0-9]+(_[a-z0-9]+)*$")


@dataclass
class ValidationResult:
    """Validation outcome for a single asset file."""

    path: str
    passed: bool
    asset_type: str
    color_count: int
    max_colors: int
    errors: list[str] = field(default_factory=list)


SKIP_DIR_NAMES: frozenset[str] = frozenset({"screenshots", "__pycache__"})
PROMPT_TAGS_RE: re.Pattern[str] = re.compile(r"\*\*Type / Tags:\*\*\s*(.+)")
PROMPT_SIZE_RE: re.Pattern[str] = re.compile(r"\*\*Target Size:\*\*\s*(\d+)x(\d+)")


def _find_source_pxt(png_path: Path, assets_root: Path) -> Path | None:
    sibling: Path = png_path.with_suffix(".pxt")
    if sibling.exists():
        return sibling
    src_dir: Path = assets_root / "_src"
    if src_dir.exists():
        for candidate in sorted(src_dir.rglob(f"{png_path.stem}.pxt")):
            return candidate
    return None


def _find_prompt_record(png_path: Path, assets_root: Path) -> Path | None:
    prompt_file: Path = assets_root / "_prompts" / f"{png_path.stem}.md"
    return prompt_file if prompt_file.exists() else None


def _has_source_record(png_path: Path, assets_root: Path) -> bool:
    return _find_source_pxt(png_path, assets_root) is not None or _find_prompt_record(
        png_path, assets_root
    ) is not None


def _prompt_metadata(prompt: Path) -> tuple[list[str], tuple[int, int] | None]:
    """Tags and declared size from a `_prompts/<asset>.md` record (12 §6)."""
    text: str = prompt.read_text(encoding="utf-8")
    tags: list[str] = []
    m = PROMPT_TAGS_RE.search(text)
    if m:
        tags = [t.strip(" `") for t in re.split(r"[,/]", m.group(1)) if t.strip(" `")]
    size: tuple[int, int] | None = None
    sm = PROMPT_SIZE_RE.search(text)
    if sm:
        size = (int(sm.group(1)), int(sm.group(2)))
    return tags, size


def _check_pxt(
    path: Path,
    palette: Palette,
    override_type: str | None,
    override_tags: list[str] | None,
) -> ValidationResult:
    errors: list[str] = []
    if not SNAKE_CASE_RE.match(path.stem):
        errors.append(f"Filename stem '{path.stem}' is not snake_case")

    try:
        asset: PxtAsset = parse_pxt(path, palette)
    except Exception as exc:
        return ValidationResult(
            path=str(path),
            passed=False,
            asset_type=override_type or "unknown",
            color_count=0,
            max_colors=0,
            errors=[f"PXT parse error: {exc}"],
        )

    tags: list[str] = list(override_tags) if override_tags is not None else list(asset.tags)
    asset_type: str = palette.infer_asset_type(tags, override_type or asset.asset_type)
    max_colors: int = palette.limit_for(tags, asset_type)
    forbidden_ramps: set[str] = palette.forbidden_ramps(tags)
    allowed_outline_ids: set[str] = palette.selective_outline_ids()

    used_ids: set[str] = set()
    trans: str = palette.transparent_symbol
    check_outline: bool = "character" in {t.lower() for t in tags} and not (
        {"no_outline", "vfx"} & {t.lower() for t in tags}
    )

    if asset_type == "tile" or "tile" in {t.lower() for t in tags}:
        if asset.width < 16 or asset.height < 16 or asset.width % 16 != 0 or asset.height % 16 != 0:
            errors.append(
                f"Tile size {asset.width}x{asset.height} must be a positive multiple of 16"
            )

    bad_outline_coords: list[tuple[int, int, int, str]] = []
    for f_idx, frame in enumerate(asset.frames):
        h: int = len(frame)
        w: int = len(frame[0]) if h else 0
        for y, row in enumerate(frame):
            for x, ch in enumerate(row):
                if ch == trans:
                    continue
                entry: dict = palette.by_symbol[ch]
                cid: str = str(entry["id"])
                used_ids.add(cid)
                if check_outline:
                    is_edge: bool = False
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = x + dx, y + dy
                        if nx < 0 or nx >= w or ny < 0 or ny >= h or frame[ny][nx] == trans:
                            is_edge = True
                            break
                    if is_edge and cid not in allowed_outline_ids:
                        bad_outline_coords.append((f_idx, x, y, cid))

    if len(used_ids) > max_colors:
        errors.append(
            f"Uses {len(used_ids)} colors (limit {max_colors} for type '{asset_type}')"
        )

    for cid in sorted(used_ids):
        ramp: str = str(palette.by_id[cid]["ramp"]).upper()
        if ramp in forbidden_ramps:
            errors.append(
                f"Color {cid} (ramp {ramp}) is forbidden for tags {tags}"
            )

    if bad_outline_coords:
        sample = bad_outline_coords[0]
        errors.append(
            f"Character outline violation at frame {sample[0]} ({sample[1]},{sample[2]}): "
            f"{sample[3]} is not N0 or selective light outline ({len(bad_outline_coords)} edge pixels)"
        )

    return ValidationResult(
        path=str(path),
        passed=not errors,
        asset_type=asset_type,
        color_count=len(used_ids),
        max_colors=max_colors,
        errors=errors,
    )


def _check_png(
    path: Path,
    palette: Palette,
    override_type: str | None,
    override_tags: list[str] | None,
    require_source: bool,
) -> ValidationResult:
    errors: list[str] = []
    if not SNAKE_CASE_RE.match(path.stem):
        errors.append(f"Filename stem '{path.stem}' is not snake_case")

    assets_root: Path = palette.path.resolve().parents[1]
    if require_source and not _has_source_record(path, assets_root):
        errors.append(
            f"Missing source .pxt or _prompts/{path.stem}.md for '{path.name}'"
        )

    # Metadata comes from the source record so faction/outline rules apply to PNGs too (12 §5).
    tags: list[str] = list(override_tags or [])
    expected_size: tuple[int, int] | None = None
    source_type: str | None = None
    source_pxt: Path | None = _find_source_pxt(path, assets_root)
    prompt: Path | None = _find_prompt_record(path, assets_root)
    if source_pxt is not None:
        try:
            src_asset: PxtAsset = parse_pxt(source_pxt, palette)
            if not override_tags:
                tags = list(src_asset.tags)
            source_type = src_asset.asset_type
            expected_size = (src_asset.width * len(src_asset.frames), src_asset.height)
        except Exception as exc:  # reported, not fatal for the PNG checks
            errors.append(f"Source {source_pxt.name} does not parse: {exc}")
    elif prompt is not None:
        prompt_tags, expected_size = _prompt_metadata(prompt)
        if not override_tags:
            tags = prompt_tags
    if not override_type and not tags:
        # Infer sensible defaults from folder name when validating loose directories.
        parent_name: str = path.parent.name.lower()
        if "tileset" in parent_name:
            tags.append("tile")
        elif "background" in parent_name:
            tags.append("parallax_layer")
        elif "font" in parent_name:
            tags.append("font")

    asset_type: str = palette.infer_asset_type(tags, override_type or source_type)
    max_colors: int = palette.limit_for(tags, asset_type)
    forbidden_ramps: set[str] = palette.forbidden_ramps(tags)
    allowed_outline_ids: set[str] = palette.selective_outline_ids()
    check_outline: bool = "character" in {t.lower() for t in tags} and not (
        {"no_outline", "vfx"} & {t.lower() for t in tags}
    )

    with Image.open(path) as raw_img:
        rgba: Image.Image = raw_img.convert("RGBA")
        w, h = rgba.size
        if expected_size is not None and (w, h) != expected_size and (
            w % expected_size[0] != 0 or h % expected_size[1] != 0 or w // expected_size[0] != h // expected_size[1]
        ):
            errors.append(
                f"Size {w}x{h} does not match declared {expected_size[0]}x{expected_size[1]} (or an integer scale of it)"
            )
        if asset_type == "tile" or "tile" in {t.lower() for t in tags}:
            if w < 16 or h < 16 or w % 16 != 0 or h % 16 != 0:
                errors.append(
                    f"Tile size {w}x{h} must be a positive multiple of 16"
                )

        pixels = rgba.load()
        non_binary_alpha: int = 0
        non_palette_rgb: set[tuple[int, int, int]] = set()
        used_ids: set[str] = set()
        bad_outline_count: int = 0
        first_bad_outline: tuple[int, int, str] | None = None

        for y in range(h):
            for x in range(w):
                r, g, b, a = pixels[x, y]
                if a not in (0, 255):
                    non_binary_alpha += 1
                    continue
                if a == 0:
                    continue
                rgb: tuple[int, int, int] = (r, g, b)
                entry: dict | None = palette.by_rgb.get(rgb)
                if entry is None:
                    non_palette_rgb.add(rgb)
                    continue
                cid: str = str(entry["id"])
                used_ids.add(cid)

                if check_outline:
                    is_edge: bool = False
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = x + dx, y + dy
                        if nx < 0 or nx >= w or ny < 0 or ny >= h or pixels[nx, ny][3] == 0:
                            is_edge = True
                            break
                    if is_edge and cid not in allowed_outline_ids:
                        bad_outline_count += 1
                        if first_bad_outline is None:
                            first_bad_outline = (x, y, cid)

    if non_binary_alpha > 0:
        errors.append(
            f"Found {non_binary_alpha} pixel(s) with non-binary alpha (must be 0 or 255)"
        )
    if non_palette_rgb:
        sample_rgb = sorted(non_palette_rgb)[:3]
        errors.append(
            f"Found {len(non_palette_rgb)} non-Vesper32 color(s), e.g. {sample_rgb}"
        )
    if len(used_ids) > max_colors:
        errors.append(
            f"Uses {len(used_ids)} colors (limit {max_colors} for type '{asset_type}')"
        )
    for cid in sorted(used_ids):
        ramp: str = str(palette.by_id[cid]["ramp"]).upper()
        if ramp in forbidden_ramps:
            errors.append(
                f"Color {cid} (ramp {ramp}) is forbidden for tags {tags}"
            )
    if first_bad_outline is not None:
        errors.append(
            f"Character outline violation at ({first_bad_outline[0]},{first_bad_outline[1]}): "
            f"{first_bad_outline[2]} is not N0 or selective light outline ({bad_outline_count} edge pixels)"
        )

    return ValidationResult(
        path=str(path),
        passed=not errors,
        asset_type=asset_type,
        color_count=len(used_ids),
        max_colors=max_colors,
        errors=errors,
    )


def validate_path(
    path: Path | str,
    palette: Palette | None = None,
    *,
    asset_type: str | None = None,
    tags: list[str] | None = None,
    require_source: bool = True,
) -> ValidationResult:
    """Validate a single .pxt or .png file."""
    pal: Palette = palette if palette is not None else Palette()
    file_path: Path = Path(path)
    suffix: str = file_path.suffix.lower()
    if suffix == ".pxt":
        return _check_pxt(file_path, pal, asset_type, tags)
    if suffix == ".png":
        return _check_png(file_path, pal, asset_type, tags, require_source)
    return ValidationResult(
        path=str(file_path),
        passed=False,
        asset_type=asset_type or "unknown",
        color_count=0,
        max_colors=0,
        errors=[f"Unsupported asset extension '{suffix}'"],
    )


def _iter_targets(inputs: list[str]) -> list[Path]:
    files: list[Path] = []
    for raw in inputs:
        p: Path = Path(raw)
        if p.is_file():
            files.append(p)
        elif p.is_dir():
            for child in sorted(p.rglob("*")):
                if not child.is_file():
                    continue
                if SKIP_DIR_NAMES & {part.lower() for part in child.relative_to(p).parts[:-1]}:
                    continue  # runtime screenshots are not assets
                if child.suffix.lower() not in (".pxt", ".png"):
                    continue
                if child.name.startswith("contact_sheet"):
                    continue
                if child.suffix.lower() == ".png" and "_src" in child.resolve().parts:
                    continue  # grayscale value studies (12 §4); their gradient-mapped output is validated

                files.append(child)
        else:
            files.append(p)
    return files


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Validate Vespergrave art assets.")
    parser.add_argument("paths", nargs="+", help="Asset files or directories to validate")
    parser.add_argument("--type", dest="asset_type", help="Override asset type")
    parser.add_argument("--tags", help="Override comma-separated tags")
    parser.add_argument("--palette", help="Override vesper32.json path")
    parser.add_argument(
        "--require-source",
        action=argparse.BooleanOptionalAction,
        default=True,
        help="Require a .pxt or _prompts/<stem>.md source record for PNGs (12 §5; default on)",
    )
    parser.add_argument("--json", action="store_true", help="Emit JSON report")
    args = parser.parse_args(argv)

    palette: Palette = Palette(args.palette)
    tags: list[str] | None = (
        [t.strip() for t in args.tags.split(",") if t.strip()]
        if args.tags is not None
        else None
    )
    targets: list[Path] = _iter_targets(args.paths)
    results: list[ValidationResult] = [
        validate_path(
            t,
            palette,
            asset_type=args.asset_type,
            tags=tags,
            require_source=args.require_source,
        )
        for t in targets
    ]

    passed_count: int = sum(1 for r in results if r.passed)
    failed_count: int = len(results) - passed_count

    if args.json:
        print(
            json.dumps(
                {
                    "passed": passed_count,
                    "failed": failed_count,
                    "results": [asdict(r) for r in results],
                },
                indent=2,
            )
        )
    else:
        for res in results:
            status: str = "PASS" if res.passed else "FAIL"
            print(
                f"[{status}] {res.path} (type={res.asset_type}, colors={res.color_count}/{res.max_colors})"
            )
            for err in res.errors:
                print(f"  - {err}")
        print(f"Summary: {passed_count}/{len(results)} passed, {failed_count} failed")

    return 0 if failed_count == 0 and len(results) > 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
