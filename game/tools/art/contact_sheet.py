"""Build 1x / 4x (and optional N0 silhouette) contact sheets for art review."""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
from palette_lib import Palette, PxtAsset, parse_pxt  # noqa: E402
from pxt2png import render_pxt_strip  # noqa: E402


def _parse_hex_rgb(hex_str: str) -> tuple[int, int, int, int]:
    cleaned: str = hex_str.strip().lstrip("#")
    return (
        int(cleaned[0:2], 16),
        int(cleaned[2:4], 16),
        int(cleaned[4:6], 16),
        255,
    )


def _load_asset_image(path: Path, palette: Palette) -> tuple[str, Image.Image]:
    if path.suffix.lower() == ".pxt":
        asset: PxtAsset = parse_pxt(path, palette)
        return (asset.name, render_pxt_strip(asset, palette, scale=1))
    with Image.open(path) as img:
        return (path.stem, img.convert("RGBA"))


def _make_silhouette(img: Image.Image, palette: Palette) -> Image.Image:
    outline_rgb: tuple[int, int, int] = palette.by_id[palette.outline_id]["rgb_tuple"]
    sil: Image.Image = Image.new("RGBA", img.size, (0, 0, 0, 0))
    src = img.load()
    dst = sil.load()
    for y in range(img.height):
        for x in range(img.width):
            if src[x, y][3] > 0:
                dst[x, y] = (outline_rgb[0], outline_rgb[1], outline_rgb[2], 255)
    return sil


def build_contact_sheet(
    input_paths: list[Path],
    output_path: Path,
    palette: Palette,
    *,
    scales: list[int] | None = None,
    columns: int = 4,
    padding: int = 12,
    bg_hex: str = "#1a1726",
    title: str | None = None,
    golden_path: Path | None = None,
    silhouette: bool = False,
) -> Path:
    """Arrange sprites/tiles into a nearest-neighbor comparison sheet."""
    scale_list: list[int] = scales if scales else [1, 4]
    font = ImageFont.load_default()
    bg_rgba: tuple[int, int, int, int] = _parse_hex_rgb(bg_hex)
    card_bg: tuple[int, int, int, int] = _parse_hex_rgb("#27243a")
    text_color: tuple[int, int, int, int] = _parse_hex_rgb("#d4c3a3")
    label_h: int = 18
    inner_gap: int = 8

    items: list[tuple[str, Image.Image]] = [
        _load_asset_image(p, palette) for p in input_paths
    ]
    if not items:
        raise ValueError("No input assets provided for contact sheet")

    def _cell_variants(img: Image.Image) -> list[tuple[str, Image.Image]]:
        variants: list[tuple[str, Image.Image]] = []
        if silhouette:
            variants.append(("sil", _make_silhouette(img, palette)))
        for sc in scale_list:
            scaled: Image.Image = (
                img.resize((img.width * sc, img.height * sc), Image.NEAREST)
                if sc > 1
                else img
            )
            variants.append((f"{sc}x", scaled))
        return variants

    rendered_cells: list[tuple[str, list[tuple[str, Image.Image]], int, int]] = []
    max_cell_w: int = 80
    max_cell_h: int = label_h + 16
    for name, img in items:
        variants = _cell_variants(img)
        row_w: int = sum(v.width for _, v in variants) + inner_gap * (len(variants) - 1)
        row_h: int = max(v.height for _, v in variants)
        cell_w: int = max(row_w + 16, len(name) * 7 + 16)
        cell_h: int = label_h + row_h + 16
        max_cell_w = max(max_cell_w, cell_w)
        max_cell_h = max(max_cell_h, cell_h)
        rendered_cells.append((f"{name} ({img.width}x{img.height})", variants, row_w, row_h))

    cols: int = max(1, min(columns, len(rendered_cells)))
    rows: int = math.ceil(len(rendered_cells) / cols)

    header_h: int = 28 if title else 0
    golden_img: Image.Image | None = None
    golden_h: int = 0
    if golden_path is not None and golden_path.exists():
        _, golden_img = _load_asset_image(golden_path, palette)
        golden_h = golden_img.height + label_h + padding

    sheet_w: int = max(
        padding + cols * (max_cell_w + padding),
        (golden_img.width + 2 * padding) if golden_img else 0,
    )
    sheet_h: int = header_h + golden_h + padding + rows * (max_cell_h + padding)

    sheet: Image.Image = Image.new("RGBA", (sheet_w, sheet_h), bg_rgba)
    draw: ImageDraw.ImageDraw = ImageDraw.Draw(sheet)

    y_offset: int = 0
    if title:
        draw.text((padding, 8), title, fill=text_color, font=font)
        y_offset = header_h

    if golden_img is not None:
        draw.text((padding, y_offset + 2), f"Golden Reference: {golden_path.name}", fill=text_color, font=font)
        sheet.paste(golden_img, (padding, y_offset + label_h), golden_img)
        y_offset += golden_h

    for idx, (caption, variants, _, _) in enumerate(rendered_cells):
        col: int = idx % cols
        row: int = idx // cols
        cx: int = padding + col * (max_cell_w + padding)
        cy: int = y_offset + padding + row * (max_cell_h + padding)
        draw.rectangle([cx, cy, cx + max_cell_w, cy + max_cell_h], fill=card_bg)
        draw.text((cx + 6, cy + 4), caption, fill=text_color, font=font)

        vx: int = cx + 8
        vy_base: int = cy + label_h + 4
        for _, vimg in variants:
            sheet.paste(vimg, (vx, vy_base), vimg)
            vx += vimg.width + inner_gap

    output_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(output_path)
    return output_path


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Generate art review contact sheets.")
    parser.add_argument("inputs", nargs="+", help="Input .pxt or .png files")
    parser.add_argument("-o", "--output", required=True, help="Output PNG path")
    parser.add_argument("--scales", default="1,4", help="Comma-separated integer scales (default 1,4)")
    parser.add_argument("--columns", type=int, default=4, help="Grid columns")
    parser.add_argument("--padding", type=int, default=12, help="Padding in pixels")
    parser.add_argument("--bg", default="#1a1726", help="Background hex color")
    parser.add_argument("--title", help="Header title")
    parser.add_argument("--golden", help="Optional golden reference image path")
    parser.add_argument("--silhouette", action="store_true", help="Include 1x N0 silhouette")
    parser.add_argument("--palette", help="Override vesper32.json path")
    args = parser.parse_args(argv)

    palette: Palette = Palette(args.palette)
    scales: list[int] = [int(s.strip()) for s in args.scales.split(",") if s.strip()]
    input_paths: list[Path] = [Path(p) for p in args.inputs]
    out: Path = build_contact_sheet(
        input_paths,
        Path(args.output),
        palette,
        scales=scales,
        columns=args.columns,
        padding=args.padding,
        bg_hex=args.bg,
        title=args.title,
        golden_path=Path(args.golden) if args.golden else None,
        silhouette=args.silhouette,
    )
    print(f"Wrote contact sheet {out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
