"""Gradient-map grayscale value studies to Vesper 32 regional ramps with ordered dither & woodcut hatching."""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from palette_lib import Palette  # noqa: E402

REGION_PRESETS: dict[str, list[str]] = {
    "r0": ["N0", "N1", "N2", "S0", "S1", "M0"],
    "r1": ["N0", "N1", "N2", "S0", "S1", "S2"],
    "r2": ["N0", "N1", "N2", "N3", "W0", "W1"],
    "r3": ["N0", "N1", "B0", "B1", "W0", "W1"],
    "r4": ["N0", "N1", "T0", "T1", "S1", "S2"],
    "r5": ["N0", "N1", "B0", "B3", "S1", "S2"],
    "r6": ["N0", "N1", "N2", "S1", "S2", "S4"],
    "r7": ["N0", "N1", "G0", "G1", "G2", "G3"],
}

_CHECKER_2X2: tuple[tuple[int, int], tuple[int, int]] = (
    (0, 2),
    (3, 1),
)

_BAYER_4X4: tuple[tuple[int, int, int, int], ...] = (
    (0, 8, 2, 10),
    (12, 4, 14, 6),
    (3, 11, 1, 9),
    (15, 7, 13, 5),
)


def apply_gradient_map(
    img: Image.Image,
    palette: Palette,
    *,
    region: str = "r1",
    color_ids: list[str] | None = None,
    dither: str = "none",
    hatch: bool = False,
    hatch_max_band: int = 1,
    hatch_spacing: int = 2,
    alpha_threshold: int = 128,
) -> Image.Image:
    """Map an input image's luminance onto <=6 Vesper 32 colors with optional ordered dither and hatching."""
    ids: list[str] = list(color_ids) if color_ids else list(REGION_PRESETS[region.lower()])
    if len(ids) < 2:
        raise ValueError("Gradient map requires at least 2 color IDs")
    if hatch_spacing < 2:
        raise ValueError("hatch_spacing must be >= 2")

    ramp_rgbs: list[tuple[int, int, int]] = [
        palette.by_id[cid]["rgb_tuple"] for cid in ids
    ]
    n_bands: int = len(ramp_rgbs)

    rgba: Image.Image = img.convert("RGBA")
    w, h = rgba.size
    src = rgba.load()

    bands: list[list[int | None]] = [[None] * w for _ in range(h)]
    opaque_count: int = 0

    for y in range(h):
        for x in range(w):
            r, g, b, a = src[x, y]
            if a < alpha_threshold:
                continue
            opaque_count += 1
            luma: float = 0.299 * r + 0.587 * g + 0.114 * b
            pos: float = (luma / 255.0) * (n_bands - 1)
            offset: float = 0.0
            if dither == "checker":
                offset = ((_CHECKER_2X2[y % 2][x % 2] + 0.5) / 4.0) - 0.5
            elif dither == "bayer4":
                offset = ((_BAYER_4X4[y % 4][x % 4] + 0.5) / 16.0) - 0.5
            band: int = int(round(pos + offset))
            if band < 0:
                band = 0
            elif band >= n_bands:
                band = n_bands - 1
            bands[y][x] = band

    if hatch and opaque_count > 0:
        max_hatched: int = int(0.20 * opaque_count)
        candidates_by_band: dict[int, list[tuple[int, int]]] = {}
        for y in range(h):
            if y % hatch_spacing != 0:
                continue
            for x in range(w):
                b_idx = bands[y][x]
                if b_idx is not None and b_idx <= hatch_max_band and b_idx + 1 < n_bands:
                    candidates_by_band.setdefault(b_idx, []).append((x, y))

        hatched: int = 0
        for b_idx in sorted(candidates_by_band.keys()):
            for x, y in candidates_by_band[b_idx]:
                if hatched >= max_hatched:
                    break
                bands[y][x] = b_idx + 1
                hatched += 1
            if hatched >= max_hatched:
                break

    out: Image.Image = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dst = out.load()
    for y in range(h):
        for x in range(w):
            b_idx = bands[y][x]
            if b_idx is None:
                continue
            rgb = ramp_rgbs[b_idx]
            dst[x, y] = (rgb[0], rgb[1], rgb[2], 255)
    return out


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Gradient-map value studies to Vesper 32 ramps.")
    parser.add_argument("input", help="Input grayscale/value study PNG")
    parser.add_argument("-o", "--output", required=True, help="Output RGBA PNG")
    parser.add_argument("--region", default="r1", choices=sorted(REGION_PRESETS.keys()), help="Region ramp preset")
    parser.add_argument("--colors", help="Custom comma-separated Vesper 32 color IDs (dark to light)")
    parser.add_argument("--dither", choices=("none", "checker", "bayer4"), default="none", help="Ordered dither mode")
    parser.add_argument("--hatch", action="store_true", help="Add horizontal woodcut hatching in deep shadows (<=20%%)")
    parser.add_argument("--hatch-max-band", type=int, default=1, help="Highest shadow band index to hatch")
    parser.add_argument("--hatch-spacing", type=int, default=2, help="Vertical spacing between hatch lines (>=2)")
    parser.add_argument("--palette", help="Override vesper32.json path")
    args = parser.parse_args(argv)

    palette: Palette = Palette(args.palette)
    color_ids: list[str] | None = (
        [c.strip() for c in args.colors.split(",") if c.strip()]
        if args.colors
        else None
    )
    in_path: Path = Path(args.input)
    out_path: Path = Path(args.output)
    out_path.parent.mkdir(parents=True, exist_ok=True)

    with Image.open(in_path) as img:
        mapped: Image.Image = apply_gradient_map(
            img,
            palette,
            region=args.region,
            color_ids=color_ids,
            dither=args.dither,
            hatch=args.hatch,
            hatch_max_band=args.hatch_max_band,
            hatch_spacing=args.hatch_spacing,
        )
        mapped.save(out_path)
    print(f"Wrote gradient-mapped PNG {out_path} ({mapped.width}x{mapped.height})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
