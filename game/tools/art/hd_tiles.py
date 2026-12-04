#!/usr/bin/env python3
"""HD tile atlases for R0/R1 (M6-6, D-085): turns the Gemini tile pieces in `art-inbox/06_tiles/` into periodic atlases.

Why periodic: Gemini cannot draw seamless tiles, and an atlas of random crops shows cut bricks at every cell edge.
Instead every atlas is ONE image mirrored 2x (left-right and/or top-bottom), so the picture continues without a
seam across the atlas edge, and the game picks the cell by `position mod N` (see `RegionArt`).

Outputs (`assets/hd/tiles/`, 48 px per world tile = 3 px/unit, D-071):
  <r>_fill.png    768x768  16x16 cells  stone interior (all solid cells)
  <r>_lip.png     768x48   16x1         walkable lip + grass, drawn on top of a surface cell, shifted up by `lip_up`
  <r>_side.png    48x768   1x16         chipped left wall face (right face = same image flipped by the game)
  <r>_oneway.png  384x48   8x1          one-way platform strip with brackets
  <r>_spikes.png  384x48   8x1          row of grave spikes (rail at the bottom)
  <r>_water.png   144x48   3x1          deep / surface / shallow (procedural, no source image)
  <r>_edge.png    48x48    1x1          ink line under a ceiling (procedural)
  tiles.json                            per region: tile size, cell counts and `lip_up`

Config: `game/assets/_src/hd/hd_art.json` key `tiles`. Usage: python game/tools/art/hd_tiles.py [r0|r1 ...]
"""
from __future__ import annotations

import json
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageOps

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hd_import import CONFIG, GAME, REPO, chroma_key, resize  # noqa: E402

CELL = 48  # px per world tile in the HD atlases (3 px/unit * 16)
FILL_CELLS = 16
LIP_CELLS = 16
SIDE_CELLS = 16
STRIP_CELLS = 8


def mirror4(img: Image.Image) -> Image.Image:
    """2x2 mirror tile: the result continues seamlessly across its own edges."""
    w, h = img.size
    out = Image.new(img.mode, (w * 2, h * 2))
    out.paste(img, (0, 0))
    out.paste(ImageOps.mirror(img), (w, 0))
    out.paste(ImageOps.flip(img), (0, h))
    out.paste(ImageOps.flip(ImageOps.mirror(img)), (w, h))
    return out


def mirror_x(img: Image.Image) -> Image.Image:
    w, h = img.size
    out = Image.new(img.mode, (w * 2, h))
    out.paste(img, (0, 0))
    out.paste(ImageOps.mirror(img), (w, 0))
    return out


def mirror_y(img: Image.Image) -> Image.Image:
    w, h = img.size
    out = Image.new(img.mode, (w, h * 2))
    out.paste(img, (0, 0))
    out.paste(ImageOps.flip(img), (0, h))
    return out


def fade_alpha(img: Image.Image, edge: str, px: int) -> Image.Image:
    """Ramp alpha to 0 over the last `px` rows (edge="bottom") or columns (edge="right")."""
    out = img.convert("RGBA")
    w, h = out.size
    a = out.getchannel("A")
    pix = a.load()
    for i in range(px):
        k = (i + 0.5) / px  # 0 at the very edge -> 1 inside
        for t in range(w if edge == "bottom" else h):
            x, y = (t, h - 1 - i) if edge == "bottom" else (w - 1 - i, t)
            pix[x, y] = int(pix[x, y] * k)
    out.putalpha(a)
    return out


def keyed(path: str) -> Image.Image:
    return chroma_key(Image.open(REPO / path))


def build_fill(cfg: dict, out: Path, prefix: str) -> None:
    src = Image.open(REPO / cfg["file"]).convert("RGBA")
    f = cfg.get("scale", 0.375)
    half = FILL_CELLS * CELL // 2
    tile = src.resize((half, half), Image.LANCZOS) if abs(src.width * f - half) < 1 else resize(src, (round(src.width * f), round(src.width * f))).crop((0, 0, half, half))
    mirror4(tile).convert("RGB").save(out / f"{prefix}_fill.png", optimize=True)


def build_lip(cfg: dict, out: Path, prefix: str) -> int:
    strip = keyed(cfg["file"])
    f = cfg.get("scale", 0.375)
    seg_w = round(LIP_CELLS * CELL / 2 / f)
    y0 = cfg["grass_top"] - 2
    rows = round(CELL / f)
    crop = strip.crop((cfg["x"], y0, cfg["x"] + seg_w, y0 + rows))
    crop = resize(crop, (LIP_CELLS * CELL // 2, CELL))
    crop = fade_alpha(crop, "bottom", cfg.get("fade", 10))
    mirror_x(crop).save(out / f"{prefix}_lip.png", optimize=True)
    return round((cfg["lip_top"] - y0) * f)


def build_side(cfg: dict, out: Path, prefix: str) -> None:
    strip = keyed(cfg["file"])
    f = cfg.get("scale", 0.375)
    seg_h = round(SIDE_CELLS * CELL / 2 / f)
    crop = strip.crop((cfg["x"], 0, cfg["x"] + round(CELL / f), seg_h))
    crop = resize(crop, (CELL, SIDE_CELLS * CELL // 2))
    crop = fade_alpha(crop, "right", cfg.get("fade", 10))
    mirror_y(crop).save(out / f"{prefix}_side.png", optimize=True)


def build_strip(cfg: dict, out: Path, name: str, prefix: str, base: dict | None = None) -> None:
    strip = keyed(cfg["file"])
    f = cfg.get("scale", 0.22)
    seg_w = round(STRIP_CELLS * CELL / 2 / f)
    rows = round(CELL / f)
    crop = strip.crop((cfg["x"], cfg["y"], cfg["x"] + seg_w, cfg["y"] + rows))
    crop = resize(crop, (STRIP_CELLS * CELL // 2, CELL))
    if base:  # steel rail pasted at the bottom of every cell (spikes of R0 have no mid rail)
        rail = keyed(base["file"]).crop(tuple(base["rect"]))
        rail = resize(rail, (round(rail.width * f), round(rail.height * f)))
        for x in range(0, crop.width, rail.width):
            crop.alpha_composite(rail, (x, CELL - rail.height))
    if cfg.get("brighten"):  # dark iron on a dark background must still read as a hazard
        alpha = crop.getchannel("A")
        crop = ImageEnhance.Brightness(crop.convert("RGB")).enhance(cfg["brighten"]).convert("RGBA")
        crop.putalpha(alpha)
    mirror_x(crop).save(out / f"{prefix}_{name}.png", optimize=True)


def build_water(cfg: dict, out: Path, prefix: str) -> None:
    """Deep / surface / shallow cells, painted in the woodcut palette (cold ink water, pale foam line)."""
    rnd = random.Random(cfg.get("seed", 7))
    top = tuple(cfg["top"])
    bottom = tuple(cfg["bottom"])
    foam = tuple(cfg["foam"])
    sheet = Image.new("RGBA", (CELL * 3, CELL), (0, 0, 0, 0))

    def body(height: int) -> Image.Image:
        cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
        d = ImageDraw.Draw(cell)
        for y in range(CELL - height, CELL):
            t = (y - (CELL - height)) / max(1, height - 1)
            d.line((0, y, CELL, y), fill=tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (cfg.get("alpha", 235),))
        for _ in range(7):  # woodcut hatching: short dark horizontal strokes
            y = rnd.randint(CELL - height + 6, CELL - 2)
            x = rnd.randint(0, CELL - 12)
            d.line((x, y, x + rnd.randint(6, 14), y), fill=(10, 14, 24, 150), width=1)
        return cell

    deep = body(CELL)
    surface = body(CELL - 6)
    d = ImageDraw.Draw(surface)
    for x in range(CELL):  # wavy foam line (periodic over the cell so neighbours join)
        y = 6 + round(1.6 * math.sin(x / CELL * math.tau * 2))
        d.line((x, y, x, y + 1), fill=foam + (255,))
        d.point((x, y + 2), fill=foam + (140,))
    shallow = body(round(CELL * 0.55))
    for i, cell in enumerate((deep, surface, shallow)):
        sheet.paste(cell, (i * CELL, 0))
    sheet.save(out / f"{prefix}_water.png", optimize=True)


def build_edge(out: Path, prefix: str) -> None:
    """Ink line + soft shadow along the underside of a ceiling cell."""
    cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(cell)
    for i in range(9):
        a = int(150 * (1 - i / 9) ** 1.6)
        d.line((0, CELL - 1 - 3 - i, CELL, CELL - 1 - 3 - i), fill=(10, 8, 16, a))
    d.rectangle((0, CELL - 3, CELL, CELL), fill=(10, 8, 16, 255))
    cell.save(out / f"{prefix}_edge.png", optimize=True)


def build_region(prefix: str, cfg: dict, out: Path) -> dict:
    build_fill(cfg["fill"], out, prefix)
    lip_up = build_lip(cfg["lip"], out, prefix)
    build_side(cfg["side"], out, prefix)
    build_strip(cfg["oneway"], out, "oneway", prefix)
    build_strip(cfg["spikes"], out, "spikes", prefix, cfg["spikes"].get("base_rail"))
    build_water(cfg["water"], out, prefix)
    build_edge(out, prefix)
    return {"fill": FILL_CELLS, "lip": LIP_CELLS, "side": SIDE_CELLS, "strip": STRIP_CELLS, "lip_up": lip_up}


def preview(prefix: str, out: Path, review: Path) -> None:
    """Mock room (platform, pit with water, spikes, one-way, wall) assembled with the same rules as RegionArt."""
    atlas = {k: Image.open(out / f"{prefix}_{k}.png").convert("RGBA") for k in ("fill", "lip", "side", "oneway", "spikes", "water", "edge")}
    meta = json.loads((out / "tiles.json").read_text())[prefix]
    W, H = 26, 12
    grid = [["." for _ in range(W)] for _ in range(H)]
    for x in range(W):
        for y in range(8, H):
            grid[y][x] = "#"
    for y in range(3, 8):  # tall wall on the right
        for x in range(21, W):
            grid[y][x] = "#"
    for x in range(9, 14):  # water pit
        for y in range(8, 11):
            grid[y][x] = "w" if y > 8 else "s"
    for x in range(4, 8):
        grid[7][x] = "^"
    for x in range(10, 17):
        grid[4][x] = "="
    img = Image.new("RGBA", (W * CELL, H * CELL), (26, 23, 38, 255))
    cell = lambda a, cx, cy, w=CELL, h=CELL: a.crop((cx * w, cy * h, cx * w + w, cy * h + h))  # noqa: E731
    for y in range(H):
        for x in range(W):
            c = grid[y][x]
            if c == "#":
                img.alpha_composite(cell(atlas["fill"], x % FILL_CELLS, y % FILL_CELLS), (x * CELL, y * CELL))
            elif c in "ws":
                img.alpha_composite(cell(atlas["water"], 1 if c == "s" else 0, 0), (x * CELL, y * CELL))
            elif c == "^":
                img.alpha_composite(cell(atlas["spikes"], x % STRIP_CELLS, 0), (x * CELL, y * CELL))
            elif c == "=":
                img.alpha_composite(cell(atlas["oneway"], x % STRIP_CELLS, 0), (x * CELL, y * CELL))
    solid = lambda x, y: 0 <= x < W and 0 <= y < H and grid[y][x] == "#"  # noqa: E731
    for y in range(H):
        for x in range(W):
            if grid[y][x] != "#":
                continue
            if not solid(x, y - 1):
                img.alpha_composite(cell(atlas["lip"], x % LIP_CELLS, 0), (x * CELL, y * CELL - meta["lip_up"]))
            if not solid(x - 1, y):
                img.alpha_composite(cell(atlas["side"], 0, y % SIDE_CELLS, CELL, CELL), (x * CELL, y * CELL))
            if not solid(x + 1, y):
                img.alpha_composite(ImageOps.mirror(cell(atlas["side"], 0, y % SIDE_CELLS, CELL, CELL)), (x * CELL, y * CELL))
            if not solid(x, y + 1) and y + 1 < H:
                img.alpha_composite(atlas["edge"], (x * CELL, y * CELL))
    review.mkdir(parents=True, exist_ok=True)
    img.convert("RGB").save(review / f"tiles_{prefix}.png", optimize=True)


def main(argv: list[str]) -> None:
    cfg = json.loads(CONFIG.read_text(encoding="utf-8"))["tiles"]
    out = GAME / cfg["out"]
    out.mkdir(parents=True, exist_ok=True)
    regions = argv or [k for k in cfg if k != "out"]
    meta_path = out / "tiles.json"
    meta = json.loads(meta_path.read_text()) if meta_path.exists() else {}
    for r in regions:
        meta[r] = build_region(r, cfg[r], out)
        meta_path.write_text(json.dumps(meta, indent=1) + "\n")
        preview(r, out, GAME / "assets" / "hd" / "review")
        print(f"{r}: tiles -> {out}")


if __name__ == "__main__":
    main(sys.argv[1:])
