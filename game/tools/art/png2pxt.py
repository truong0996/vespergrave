"""Quantize RGBA PNGs to Vesper 32 (OKLab, no dither) and emit .pxt sprites."""

from __future__ import annotations

import argparse
import sys
from collections import Counter
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from palette_lib import Palette, PxtAsset, oklab_dist_sq, write_pxt  # noqa: E402
from pxt2png import render_pxt_strip  # noqa: E402


def _center_sample_resize(
    img: Image.Image,
    target_w: int,
    target_h: int,
) -> Image.Image:
    """Downscale/resample by sampling the exact center of each target cell."""
    if img.width == target_w and img.height == target_h:
        return img
    src = img.load()
    out: Image.Image = Image.new("RGBA", (target_w, target_h))
    dst = out.load()
    src_w: int = img.width
    src_h: int = img.height
    for y in range(target_h):
        sy: int = min(src_h - 1, int((y + 0.5) * src_h / target_h))
        for x in range(target_w):
            sx: int = min(src_w - 1, int((x + 0.5) * src_w / target_w))
            dst[x, y] = src[sx, sy]
    return out


def _select_limited_palette(
    counts: Counter[str],
    max_colors: int,
    palette: Palette,
    candidates: list[dict],
) -> list[dict]:
    """Keep up to max_colors entries, prioritizing N0 and distinct high-frequency colors."""
    by_id: dict[str, dict] = {str(c["id"]): c for c in candidates}
    used_ids: list[str] = [cid for cid, _ in counts.most_common() if cid in by_id]
    if len(used_ids) <= max_colors:
        return [by_id[cid] for cid in used_ids]

    selected_ids: list[str] = []
    if palette.outline_id in counts and palette.outline_id in by_id:
        selected_ids.append(palette.outline_id)

    remaining: list[str] = [cid for cid in used_ids if cid not in selected_ids]
    while remaining and len(selected_ids) < max_colors:
        if not selected_ids:
            chosen: str = remaining.pop(0)
            selected_ids.append(chosen)
            continue
        best_id: str = remaining[0]
        best_score: float = -1.0
        for cid in remaining:
            min_dist: float = min(
                oklab_dist_sq(palette.oklab_by_id[cid], palette.oklab_by_id[sid])
                for sid in selected_ids
            )
            score: float = float(counts[cid]) * (1.0 + min_dist * 40.0)
            if score > best_score:
                best_score = score
                best_id = cid
        remaining.remove(best_id)
        selected_ids.append(best_id)

    return [by_id[cid] for cid in selected_ids]


def _lint_grid(grid: list[list[str]], palette: Palette) -> list[list[str]]:
    """Remove orphan 1px specks and isolated 1px interior speckles."""
    h: int = len(grid)
    w: int = len(grid[0]) if h else 0
    trans: str = palette.transparent_symbol
    outline: str = palette.outline_symbol

    # Pass 1: remove isolated opaque pixels (0 opaque 4-neighbors).
    pass1: list[list[str]] = [row[:] for row in grid]
    for y in range(h):
        for x in range(w):
            if grid[y][x] == trans:
                continue
            opaque_neighbors: int = 0
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and grid[ny][nx] != trans:
                    opaque_neighbors += 1
            if opaque_neighbors == 0:
                pass1[y][x] = trans

    # Pass 2: replace interior 1px specks surrounded on all 4 sides by a single other symbol.
    pass2: list[list[str]] = [row[:] for row in pass1]
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            cur: str = pass1[y][x]
            if cur == trans or cur == outline:
                continue
            neighbors: list[str] = [
                pass1[y - 1][x],
                pass1[y + 1][x],
                pass1[y][x - 1],
                pass1[y][x + 1],
            ]
            if trans not in neighbors and len(set(neighbors)) == 1 and neighbors[0] != cur:
                pass2[y][x] = neighbors[0]
    return pass2


def _apply_outline(grid: list[list[str]], palette: Palette) -> list[list[str]]:
    """Draw N0 outline onto transparent pixels 4-adjacent to opaque pixels."""
    h: int = len(grid)
    w: int = len(grid[0]) if h else 0
    trans: str = palette.transparent_symbol
    outline: str = palette.outline_symbol
    out: list[list[str]] = [row[:] for row in grid]
    for y in range(h):
        for x in range(w):
            if grid[y][x] != trans:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and grid[ny][nx] != trans:
                    out[y][x] = outline
                    break
    return out


def convert_png_to_pxt(
    img: Image.Image,
    palette: Palette,
    *,
    name: str,
    width: int | None = None,
    height: int | None = None,
    frames: int = 1,
    asset_type: str | None = None,
    tags: list[str] | None = None,
    max_colors: int | None = None,
    allowed_ramps: list[str] | None = None,
    alpha_threshold: int = 128,
    lint: bool = False,
    outline: bool = False,
) -> PxtAsset:
    """Quantize an RGBA image to a PxtAsset using Vesper 32 OKLab distance."""
    if frames < 1:
        raise ValueError("frames must be >= 1")
    rgba: Image.Image = img.convert("RGBA")

    if width is not None or height is not None:
        frame_w: int = width if width is not None else max(1, rgba.width // frames)
        frame_h: int = height if height is not None else rgba.height
        rgba = _center_sample_resize(rgba, frame_w * frames, frame_h)
    else:
        if rgba.width % frames != 0:
            raise ValueError(
                f"Image width {rgba.width} is not divisible by frames={frames}"
            )
        frame_w = rgba.width // frames
        frame_h = rgba.height

    tag_list: list[str] = list(tags or [])
    resolved_type: str = palette.infer_asset_type(tag_list, asset_type)
    color_limit: int = (
        max_colors if max_colors is not None else palette.limit_for(tag_list, resolved_type)
    )
    candidates: list[dict] = palette.allowed_colors(tag_list, allowed_ramps)
    if not candidates:
        raise ValueError("No palette colors remain after tag/ramp filtering")

    pixels = rgba.load()
    total_w: int = rgba.width
    total_h: int = rgba.height

    cache: dict[tuple[int, int, int], dict] = {}
    mapped_ids: list[list[str | None]] = [[None] * total_w for _ in range(total_h)]
    rgb_cache_grid: list[list[tuple[int, int, int] | None]] = [
        [None] * total_w for _ in range(total_h)
    ]
    counts: Counter[str] = Counter()

    for y in range(total_h):
        for x in range(total_w):
            r, g, b, a = pixels[x, y]
            if a < alpha_threshold:
                continue
            rgb: tuple[int, int, int] = (r, g, b)
            rgb_cache_grid[y][x] = rgb
            match: dict | None = cache.get(rgb)
            if match is None:
                match = palette.nearest_color(rgb, candidates)
                cache[rgb] = match
            cid: str = str(match["id"])
            mapped_ids[y][x] = cid
            counts[cid] += 1

    # Enforce per-asset max color count without dithering. When --outline will add N0 afterwards,
    # reserve a slot for it so the final sprite still respects the limit.
    effective_limit: int = color_limit
    if outline and palette.outline_id not in counts:
        effective_limit = max(color_limit - 1, 1)
    if len(counts) > effective_limit:
        kept: list[dict] = _select_limited_palette(counts, effective_limit, palette, candidates)
        remap_cache: dict[tuple[int, int, int], dict] = {}
        for y in range(total_h):
            for x in range(total_w):
                rgb = rgb_cache_grid[y][x]
                if rgb is None:
                    continue
                remapped: dict | None = remap_cache.get(rgb)
                if remapped is None:
                    remapped = palette.nearest_color(rgb, kept)
                    remap_cache[rgb] = remapped
                mapped_ids[y][x] = str(remapped["id"])

    trans: str = palette.transparent_symbol
    frame_grids: list[list[list[str]]] = []
    for f_idx in range(frames):
        x0: int = f_idx * frame_w
        grid: list[list[str]] = []
        for y in range(frame_h):
            row_chars: list[str] = []
            for x in range(x0, x0 + frame_w):
                cid = mapped_ids[y][x]
                if cid is None:
                    row_chars.append(trans)
                else:
                    row_chars.append(str(palette.by_id[cid]["symbol"]))
            grid.append(row_chars)
        if lint:
            grid = _lint_grid(grid, palette)
        if outline:
            grid = _apply_outline(grid, palette)
        frame_grids.append(grid)

    serialized_frames: list[list[str]] = [
        ["".join(row) for row in grid] for grid in frame_grids
    ]
    return PxtAsset(
        name=name,
        width=frame_w,
        height=frame_h,
        palette_name=palette.name,
        tags=tag_list,
        frames=serialized_frames,
        asset_type=asset_type or resolved_type,
    )


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Quantize PNG to Vesper 32 (OKLab, no dither) and write .pxt."
    )
    parser.add_argument("input", help="Input PNG file")
    parser.add_argument("-o", "--output", help="Output .pxt path")
    parser.add_argument("--width", type=int, help="Target single-frame width")
    parser.add_argument("--height", type=int, help="Target single-frame height")
    parser.add_argument("--frames", type=int, default=1, help="Number of horizontal frames")
    parser.add_argument("--asset", help="Asset name in .pxt header")
    parser.add_argument("--type", dest="asset_type", help="Asset type (tile, character, enemy, boss, ...)")
    parser.add_argument("--tags", default="", help="Comma-separated tags (e.g. enemy,gloam)")
    parser.add_argument("--max-colors", type=int, help="Override max palette colors")
    parser.add_argument("--allowed-ramps", help="Comma-separated allowed ramp letters (e.g. N,S,G)")
    parser.add_argument("--alpha-threshold", type=int, default=128, help="Binary alpha cutoff (0..255)")
    parser.add_argument("--lint", action="store_true", help="Remove orphan specks & 1px noise")
    parser.add_argument("--outline", action="store_true", help="Add N0 outer silhouette outline")
    parser.add_argument("--out-png", help="Also write quantized PNG strip")
    parser.add_argument("--palette", help="Override vesper32.json path")
    args = parser.parse_args(argv)

    palette: Palette = Palette(args.palette)
    in_path: Path = Path(args.input)
    out_pxt: Path = Path(args.output) if args.output else in_path.with_suffix(".pxt")
    tags: list[str] = [t.strip() for t in args.tags.split(",") if t.strip()]
    ramps: list[str] | None = (
        [r.strip() for r in args.allowed_ramps.split(",") if r.strip()]
        if args.allowed_ramps
        else None
    )

    with Image.open(in_path) as img:
        asset: PxtAsset = convert_png_to_pxt(
            img,
            palette,
            name=args.asset or out_pxt.stem,
            width=args.width,
            height=args.height,
            frames=args.frames,
            asset_type=args.asset_type,
            tags=tags,
            max_colors=args.max_colors,
            allowed_ramps=ramps,
            alpha_threshold=args.alpha_threshold,
            lint=args.lint,
            outline=args.outline,
        )

    write_pxt(asset, out_pxt)
    print(f"Wrote {out_pxt} ({asset.width}x{asset.height}, {len(asset.frames)} frame(s))")

    if args.out_png:
        out_png: Path = Path(args.out_png)
        out_png.parent.mkdir(parents=True, exist_ok=True)
        strip: Image.Image = render_pxt_strip(asset, palette)
        strip.save(out_png)
        print(f"Wrote {out_png} ({strip.width}x{strip.height})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
