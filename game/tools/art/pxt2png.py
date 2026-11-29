"""Convert .pxt palette-indexed text sprites/tiles to RGBA PNGs."""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from palette_lib import Palette, PxtAsset, parse_pxt  # noqa: E402


def render_pxt_frames(asset: PxtAsset, palette: Palette) -> list[Image.Image]:
    """Render each frame of a PxtAsset as an RGBA Image at 1x."""
    images: list[Image.Image] = []
    for rows in asset.frames:
        img: Image.Image = Image.new("RGBA", (asset.width, asset.height), (0, 0, 0, 0))
        pixels = img.load()
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch == palette.transparent_symbol:
                    continue
                rgb: tuple[int, int, int] = palette.by_symbol[ch]["rgb_tuple"]
                pixels[x, y] = (rgb[0], rgb[1], rgb[2], 255)
        images.append(img)
    return images


def render_pxt_strip(
    asset: PxtAsset,
    palette: Palette,
    scale: int = 1,
) -> Image.Image:
    """Render all frames horizontally as one RGBA strip."""
    if scale < 1:
        raise ValueError("scale must be >= 1")
    frames: list[Image.Image] = render_pxt_frames(asset, palette)
    strip: Image.Image = Image.new(
        "RGBA", (asset.width * len(frames), asset.height), (0, 0, 0, 0)
    )
    for idx, frame in enumerate(frames):
        strip.paste(frame, (idx * asset.width, 0))
    if scale > 1:
        strip = strip.resize((strip.width * scale, strip.height * scale), Image.NEAREST)
    return strip


def render_tiling_grid(
    frame: Image.Image,
    repeats: int = 3,
    scale: int = 1,
) -> Image.Image:
    """Tile a single frame into a repeats x repeats grid (default 3x3)."""
    grid: Image.Image = Image.new(
        "RGBA", (frame.width * repeats, frame.height * repeats), (0, 0, 0, 0)
    )
    for gy in range(repeats):
        for gx in range(repeats):
            grid.paste(frame, (gx * frame.width, gy * frame.height))
    if scale > 1:
        grid = grid.resize((grid.width * scale, grid.height * scale), Image.NEAREST)
    return grid


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Convert .pxt to RGBA PNG.")
    parser.add_argument("input", help="Input .pxt file")
    parser.add_argument("-o", "--output", help="Output PNG path (or prefix for --layout frames)")
    parser.add_argument("--scale", type=int, default=1, help="Integer upscale factor (>= 1)")
    parser.add_argument(
        "--layout",
        choices=("strip", "frames"),
        default="strip",
        help="Horizontal strip (default) or separate frame files",
    )
    parser.add_argument(
        "--tiling",
        action="store_true",
        help="Render frame 0 as a 3x3 tiled PNG to inspect edges",
    )
    parser.add_argument("--palette", help="Override vesper32.json path")
    args = parser.parse_args(argv)

    if args.scale < 1:
        parser.error("--scale must be >= 1")

    palette: Palette = Palette(args.palette)
    in_path: Path = Path(args.input)
    asset: PxtAsset = parse_pxt(in_path, palette)

    if args.tiling:
        frames: list[Image.Image] = render_pxt_frames(asset, palette)
        out_img: Image.Image = render_tiling_grid(frames[0], repeats=3, scale=args.scale)
        out_path: Path = Path(args.output) if args.output else in_path.with_name(f"{in_path.stem}_3x3.png")
        out_path.parent.mkdir(parents=True, exist_ok=True)
        out_img.save(out_path)
        print(f"Wrote {out_path} ({out_img.width}x{out_img.height})")
        return 0

    if args.layout == "frames":
        frames = render_pxt_frames(asset, palette)
        if args.output:
            out_dir: Path = Path(args.output)
            if out_dir.suffix.lower() == ".png":
                stem: str = out_dir.stem
                base_dir: Path = out_dir.parent
            else:
                stem = asset.name
                base_dir = out_dir
        else:
            stem = in_path.stem
            base_dir = in_path.parent
        base_dir.mkdir(parents=True, exist_ok=True)
        for idx, frame in enumerate(frames):
            scaled: Image.Image = (
                frame.resize((frame.width * args.scale, frame.height * args.scale), Image.NEAREST)
                if args.scale > 1
                else frame
            )
            frame_path: Path = base_dir / f"{stem}_{idx}.png"
            scaled.save(frame_path)
            print(f"Wrote {frame_path} ({scaled.width}x{scaled.height})")
        return 0

    strip: Image.Image = render_pxt_strip(asset, palette, scale=args.scale)
    out_path = Path(args.output) if args.output else in_path.with_suffix(".png")
    out_path.parent.mkdir(parents=True, exist_ok=True)
    strip.save(out_path)
    print(f"Wrote {out_path} ({strip.width}x{strip.height})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
