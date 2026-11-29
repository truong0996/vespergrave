"""LEGACY one-shot bootstrap for the M5 Golden Set (frozen after Gate G3, D-062).

The sprites/tiles/icons were first drawn here with Python primitives, then written out as `.pxt`.
Since G3 the `.pxt` files in `game/assets/_src/golden/` are the hand-editable source of truth
(12 §1.2) and PNGs are rendered by `tools/art/build_assets.py`. This script therefore:
  * `--parallax`          regenerates only the R1 procedural value-study backgrounds (12 §4 allows
                          block-built value studies for backgrounds) + their prompt records;
  * `--bootstrap-sprites` re-draws sprites from code and REFUSES to overwrite existing `.pxt`
                          unless `--force` is given (that would discard hand edits).
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from gradient_map import apply_gradient_map  # noqa: E402
from palette_lib import Palette, PxtAsset, write_pxt  # noqa: E402
from pxt2png import render_pxt_strip  # noqa: E402

ASSETS_ROOT: Path = Path(__file__).resolve().parents[3] / "assets"
SRC_DIR: Path = ASSETS_ROOT / "_src" / "golden"
GOLDEN_DIR: Path = ASSETS_ROOT / "_golden"
PROMPTS_DIR: Path = ASSETS_ROOT / "_prompts"


def _blank(w: int, h: int, fill: str = ".") -> list[list[str]]:
    return [[fill] * w for _ in range(h)]


def _rect(g: list[list[str]], x0: int, y0: int, x1: int, y1: int, ch: str) -> None:
    h: int = len(g)
    w: int = len(g[0]) if h else 0
    for y in range(max(0, y0), min(h, y1 + 1)):
        for x in range(max(0, x0), min(w, x1 + 1)):
            g[y][x] = ch


def _px(g: list[list[str]], x: int, y: int, ch: str) -> None:
    if 0 <= y < len(g) and 0 <= x < len(g[0]):
        g[y][x] = ch


def _line(g: list[list[str]], x0: int, y0: int, x1: int, y1: int, ch: str) -> None:
    dx: int = abs(x1 - x0)
    dy: int = -abs(y1 - y0)
    sx: int = 1 if x0 < x1 else -1
    sy: int = 1 if y0 < y1 else -1
    err: int = dx + dy
    x, y = x0, y0
    while True:
        _px(g, x, y, ch)
        if x == x1 and y == y1:
            break
        e2: int = 2 * err
        if e2 >= dy:
            err += dy
            x += sx
        if e2 <= dx:
            err += dx
            y += sy


def _outline_and_clean(
    g: list[list[str]],
    outline_ch: str = "0",
    preserve_edge: set[str] | None = None,
) -> list[list[str]]:
    """Add N0 4-neighbor outline around opaque pixels and remove any orphan 1px specks."""
    h: int = len(g)
    w: int = len(g[0]) if h else 0
    keep: set[str] = preserve_edge or set()
    out: list[list[str]] = [row[:] for row in g]
    for y in range(h):
        for x in range(w):
            if g[y][x] != ".":
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and g[ny][nx] != ".":
                    if g[ny][nx] in keep and dy == -1:
                        # Selective outline: light edge on top-facing surfaces stays lit.
                        continue
                    out[y][x] = outline_ch
                    break
    # Remove accidental 1px orphan specks.
    cleaned: list[list[str]] = [row[:] for row in out]
    for y in range(h):
        for x in range(w):
            if out[y][x] == ".":
                continue
            neighbors: int = 0
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and out[ny][nx] != ".":
                    neighbors += 1
            if neighbors == 0:
                cleaned[y][x] = "."
    return cleaned


def _rows(g: list[list[str]]) -> list[str]:
    return ["".join(r) for r in g]


def _draw_taper_base(
    head_dy: int = 0,
    lean_x: int = 0,
    cloak_flare: int = 0,
    leg_mode: str = "idle",
    arm_pose: str = "rest",
    drip_y: int | None = None,
) -> list[list[str]]:
    """Draw Taper (32x32, facing right, feet at y=30, N0/N2/S1/S3/S4/W0/W2/W3)."""
    g: list[list[str]] = _blank(32, 32)
    hx: int = 16 + lean_x
    hy: int = 6 + head_dy

    # Candle head (rounded wax-drip crown + bright top-front highlight).
    _rect(g, hx - 2, hy, hx + 2, hy + 8, "y")
    _rect(g, hx - 3, hy + 2, hx + 3, hy + 7, "y")
    _rect(g, hx - 1, hy, hx + 2, hy + 6, "z")
    _px(g, hx - 2, hy + 1, "z")
    _px(g, hx + 2, hy + 2, "z")
    _rect(g, hx - 3, hy + 5, hx - 2, hy + 8, "w")  # back shadow (top-front light)
    # Melted wax drips along head edge
    _px(g, hx - 3, hy + 8, "y")
    _px(g, hx - 3, hy + 9, "w")
    _px(g, hx + 3, hy + 6, "z")
    _px(g, hx + 3, hy + 7, "y")
    _px(g, hx + 3, hy + 8, "w")
    # Dark eye slit looking right
    _px(g, hx + 1, hy + 4, "0")
    _px(g, hx + 2, hy + 4, "0")
    # Wick tip
    _px(g, hx, hy - 1, "0")
    _px(g, hx, hy - 2, "0")

    # Neck wax collar + shroud shoulders
    _rect(g, hx - 4, hy + 9, hx + 3, hy + 11, "y")
    _rect(g, hx - 2, hy + 9, hx + 2, hy + 10, "z")

    # Shroud cloak (tattered funeral wrap, N2/S1)
    bx: int = 15 + lean_x
    _rect(g, bx - 4, hy + 11, bx + 3, hy + 18, "2")
    _rect(g, bx - 1, hy + 11, bx + 3, hy + 17, "5")
    # Two-tier tattered cloak hem fluttering softly behind
    tail_x: int = bx - 5 - cloak_flare
    _line(g, bx - 4, hy + 12, tail_x, hy + 18, "2")
    _line(g, bx - 3, hy + 14, tail_x + 1, hy + 20, "2")
    _line(g, bx - 2, hy + 16, tail_x + 3, hy + 21, "5")
    _px(g, tail_x, hy + 18, "5")

    # Lower wax stem / legs
    if leg_mode == "idle":
        _rect(g, bx - 2, 24, bx - 1, 29, "y")
        _rect(g, bx + 1, 24, bx + 2, 29, "z")
        _rect(g, bx - 3, 29, bx - 1, 30, "w")
        _rect(g, bx + 1, 29, bx + 3, 30, "y")
    elif leg_mode == "stride_a":
        _line(g, bx - 1, 24, bx - 4, 30, "y")
        _line(g, bx + 1, 24, bx + 4, 29, "z")
        _px(g, bx + 5, 29, "y")
    elif leg_mode == "stride_b":
        _line(g, bx, 24, bx - 2, 30, "w")
        _line(g, bx + 1, 24, bx + 2, 28, "z")
        _px(g, bx + 3, 28, "z")
    elif leg_mode == "stride_c":
        _line(g, bx, 24, bx + 4, 30, "z")
        _line(g, bx - 1, 24, bx - 4, 28, "y")
        _px(g, bx - 5, 28, "w")
    elif leg_mode == "stride_d":
        _line(g, bx, 24, bx + 1, 30, "z")
        _line(g, bx - 1, 24, bx - 2, 27, "y")

    # Pricket needle-sword & arm
    if arm_pose == "rest":
        _line(g, bx + 2, hy + 13, bx + 6, hy + 17, "5")
        _line(g, bx + 6, hy + 17, bx + 10, hy + 11, "8")
        _px(g, bx + 5, hy + 16, "y")
    elif arm_pose == "run":
        _line(g, bx - 1, hy + 14, bx - 7, hy + 16, "5")
        _line(g, bx - 7, hy + 16, bx - 11, hy + 15, "8")
        _px(g, bx + 2, hy + 13, "z")
    elif arm_pose == "anticipation":
        _line(g, bx - 2, hy + 12, bx - 8, hy + 10, "5")
        _line(g, bx - 8, hy + 10, bx - 12, hy + 8, "8")
    elif arm_pose == "slash_smear":
        # Wide bright crescent slash smear (F3/W3)
        _line(g, bx + 3, hy + 12, bx + 11, hy + 12, "8")
        _line(g, bx + 4, hy + 7, bx + 13, hy + 10, "i")
        _line(g, bx + 6, hy + 8, bx + 14, hy + 12, "z")
        _line(g, bx + 5, hy + 15, bx + 13, hy + 13, "i")
        _rect(g, bx + 12, hy + 10, bx + 14, hy + 13, "z")
    elif arm_pose == "slash_extend":
        _line(g, bx + 3, hy + 12, bx + 14, hy + 12, "8")
        _line(g, bx + 9, hy + 11, bx + 14, hy + 11, "z")
        _px(g, bx + 13, hy + 9, "i")
        _px(g, bx + 12, hy + 15, "i")
    elif arm_pose == "recover":
        _line(g, bx + 3, hy + 13, bx + 9, hy + 16, "5")
        _line(g, bx + 9, hy + 16, bx + 12, hy + 14, "8")

    if drip_y is not None:
        _px(g, bx - 5, drip_y, "z")
        _px(g, bx - 5, drip_y + 1, "y")

    return _outline_and_clean(g, "0", preserve_edge={"z", "8", "i", "h"})


def build_taper_assets() -> list[PxtAsset]:
    idle_frames: list[list[str]] = []
    # 6f breathing + subtle shroud sway + wax drip
    idle_params = [
        (0, 0, 0, None),
        (0, 0, 1, None),
        (1, 0, 1, 18),
        (1, 0, 2, 22),
        (0, 0, 1, 26),
        (0, 0, 0, None),
    ]
    for dy, lx, cf, drip in idle_params:
        idle_frames.append(_rows(_draw_taper_base(dy, lx, cf, "idle", "rest", drip)))

    taper_idle = PxtAsset(
        name="taper_idle",
        width=32,
        height=32,
        palette_name="vesper32",
        tags=["character", "friendly"],
        asset_type="character",
        fps=12,
        frames=idle_frames,
    )

    run_params = [
        (0, 2, 3, "stride_a", None),
        (1, 2, 4, "stride_b", 19),
        (0, 2, 3, "stride_c", 23),
        (-1, 2, 2, "stride_d", 27),
        (0, 2, 3, "stride_a", None),
        (1, 2, 4, "stride_b", None),
        (0, 2, 3, "stride_c", 20),
        (-1, 2, 2, "stride_d", 25),
    ]
    run_frames = [
        _rows(_draw_taper_base(dy, lx, cf, lm, "run", drip))
        for dy, lx, cf, lm, drip in run_params
    ]
    taper_run = PxtAsset(
        name="taper_run",
        width=32,
        height=32,
        palette_name="vesper32",
        tags=["character", "friendly"],
        asset_type="character",
        fps=12,
        frames=run_frames,
    )

    atk_params = [
        (0, -1, 1, "idle", "anticipation"),
        (0, 2, 3, "stride_a", "slash_smear"),
        (0, 2, 2, "stride_a", "slash_extend"),
        (1, 1, 1, "idle", "recover"),
    ]
    atk_frames = [
        _rows(_draw_taper_base(dy, lx, cf, lm, pose, None))
        for dy, lx, cf, lm, pose in atk_params
    ]
    taper_attack = PxtAsset(
        name="taper_attack_side",
        width=32,
        height=32,
        palette_name="vesper32",
        tags=["character", "friendly"],
        asset_type="character",
        fps=22,
        frames=atk_frames,
    )

    # Taper living candle flame (16x16, 4f, Ramp F only, no_outline)
    flame_frames: list[list[str]] = []
    tips = [
        [(8, 3), (7, 4), (8, 4), (7, 5), (8, 5), (9, 5)],
        [(7, 2), (7, 3), (8, 3), (7, 4), (8, 4), (9, 5)],
        [(8, 2), (8, 3), (9, 3), (7, 4), (8, 4), (9, 4)],
        [(9, 3), (8, 4), (9, 4), (7, 5), (8, 5), (9, 5)],
    ]
    for idx in range(4):
        fg = _blank(16, 16)
        _rect(fg, 6, 9, 9, 12, "g")
        _rect(fg, 6, 6, 9, 10, "h")
        _rect(fg, 7, 7, 8, 11, "i")
        _rect(fg, 7, 9, 8, 11, "j")
        _px(fg, 7, 13, "f")
        _px(fg, 8, 13, "f")
        for tx, ty in tips[idx]:
            _px(fg, tx, ty, "h" if ty > 3 else "g")
        _px(fg, 7 + (idx % 2), 6, "i")
        flame_frames.append(_rows(fg))
    taper_flame = PxtAsset(
        name="taper_flame",
        width=16,
        height=16,
        palette_name="vesper32",
        tags=["vfx", "friendly", "no_outline"],
        asset_type="vfx",
        fps=12,
        frames=flame_frames,
    )
    return [taper_idle, taper_run, taper_attack, taper_flame]


def build_enemy_assets() -> list[PxtAsset]:
    # 1. Gutterling (24x20, 4f, <=7 colors: 0, w, x, y, p, r, s — NO Ramp F)
    gut_frames: list[list[str]] = []
    for f in range(4):
        g = _blank(24, 20)
        squash = 1 if f in (1, 2) else 0
        # Melted wax puddle base (asymmetric low drip silhouette)
        _rect(g, 5, 11 + squash, 18, 17, "x")
        _rect(g, 7, 9 + squash, 16, 15, "y")
        _rect(g, 6, 15, 19, 17, "w")
        # Trailing wax drops behind
        _px(g, 3 + (f % 2), 16, "w")
        _px(g, 4 + (f % 2), 16, "x")
        _px(g, 19, 17, "w")
        # Eaten-away hollow eyes
        _px(g, 14, 12 + squash, "p")
        _px(g, 16, 12 + squash, "p")
        # Eroded violet Gloam flame flickering up-back (Ramp G)
        fx = 10 + (f % 2)
        _rect(g, fx - 1, 5 + squash, fx + 2, 9 + squash, "r")
        _rect(g, fx, 4 + squash, fx + 1, 7 + squash, "s")
        _px(g, fx - 1, 3 + (f % 3), "r")
        _px(g, fx + 2, 6, "p")
        gut_frames.append(_rows(_outline_and_clean(g, "0", preserve_edge={"y", "s"})))

    gutterling = PxtAsset(
        name="gutterling_walk",
        width=24,
        height=20,
        palette_name="vesper32",
        tags=["enemy", "gloam", "character"],
        asset_type="enemy",
        fps=10,
        frames=gut_frames,
    )

    # 2. Lychgate Guard (48x48, 4f, <=8 colors: 0, 2, 4, 6, 8, d, q, s — NO Ramp F)
    guard_frames: list[list[str]] = []
    for f in range(4):
        g = _blank(48, 48)
        bob = 1 if f == 1 else 0
        # Tall lancet helmet & spire crest (shape motif: lancet)
        _line(g, 21, 5 + bob, 21, 14 + bob, "8")
        _line(g, 20, 7 + bob, 20, 15 + bob, "6")
        _line(g, 22, 8 + bob, 22, 15 + bob, "4")
        _rect(g, 17, 13 + bob, 24, 18 + bob, "4")
        _rect(g, 19, 13 + bob, 23, 17 + bob, "6")
        # Gloam visor eye glow
        _px(g, 21, 15 + bob, "q")
        _px(g, 22, 15 + bob, "s")
        _px(g, 23, 15 + bob, "s")

        # Armored lancet cloak & bronze pauldrons
        _rect(g, 14, 19 + bob, 26, 35, "2")
        _rect(g, 16, 19 + bob, 25, 33, "4")
        _rect(g, 19, 20 + bob, 24, 30, "6")
        _rect(g, 14, 19 + bob, 26, 20 + bob, "d")  # bronze collar trim
        _rect(g, 15, 29, 25, 30, "d")  # bronze belt

        # Greaves / feet at y=45
        if f == 0:
            _rect(g, 16, 35, 18, 45, "4")
            _rect(g, 22, 35, 24, 45, "6")
        elif f == 1:
            _rect(g, 15, 35, 17, 45, "4")
            _rect(g, 23, 35, 25, 44, "6")
        elif f == 2:
            _rect(g, 14, 35, 17, 45, "4")
            _rect(g, 23, 35, 26, 45, "6")
        else:
            _line(g, 16, 35, 13, 45, "4")
            _line(g, 23, 35, 28, 45, "6")

        # Tower lancet shield (lowered/pulled back slightly during thrust)
        if f != 3:
            sx = 25 if f != 2 else 23
            _rect(g, sx, 18 + bob, sx + 5, 38, "4")
            _rect(g, sx + 1, 19 + bob, sx + 4, 37, "6")
            _line(g, sx + 4, 19 + bob, sx + 4, 37, "8")
            _px(g, sx + 2, 17 + bob, "8")
            _px(g, sx + 3, 17 + bob, "8")
            _rect(g, sx + 1, 24 + bob, sx + 4, 25 + bob, "d")
        else:
            _rect(g, 13, 22, 17, 36, "4")
            _rect(g, 14, 23, 16, 35, "6")

        # Halberd (patrol -> telegraph pull-back with Gloam sigil -> long forward thrust)
        if f in (0, 1):
            _line(g, 18, 25 + bob, 32, 10 + bob, "6")
            _line(g, 31, 11 + bob, 35, 7 + bob, "8")
            _px(g, 33, 12 + bob, "d")
        elif f == 2:
            _line(g, 7, 25, 29, 25, "6")
            _line(g, 28, 24, 33, 24, "8")
            _rect(g, 29, 22, 32, 23, "q")
            _px(g, 31, 22, "s")
        else:
            _line(g, 16, 26, 42, 26, "6")
            _line(g, 38, 25, 45, 25, "8")
            _line(g, 39, 26, 46, 26, "8")
            _line(g, 36, 23, 44, 24, "s")
            _px(g, 37, 27, "q")

        guard_frames.append(_rows(_outline_and_clean(g, "0", preserve_edge={"8", "d", "s"})))

    lychgate_guard = PxtAsset(
        name="lychgate_guard",
        width=48,
        height=48,
        palette_name="vesper32",
        tags=["enemy", "gloam", "character"],
        asset_type="enemy",
        fps=10,
        frames=guard_frames,
    )
    return [gutterling, lychgate_guard]


def _fill_stone_block(g: list[list[str]], tx: int, ty: int, top_edge: bool, left_wall: bool, right_wall: bool, cracked: bool = False) -> None:
    x0, y0 = tx * 16, ty * 16
    _rect(g, x0, y0, x0 + 15, y0 + 15, "4")
    # Carved stone block pattern (woodcut horizontal grooves, no outline)
    _rect(g, x0 + 1, y0 + 2, x0 + 14, y0 + 6, "5")
    _rect(g, x0 + 1, y0 + 9, x0 + 14, y0 + 14, "5")
    _rect(g, x0 + 7, y0 + 1, x0 + 8, y0 + 7, "1")  # mortar seam
    _rect(g, x0, y0 + 7, x0 + 15, y0 + 8, "1")
    _rect(g, x0 + 13, y0 + 9, x0 + 14, y0 + 15, "1")
    if top_edge:
        # Mandatory 1px bright S4 top ledge (11 §5)
        _rect(g, x0, y0, x0 + 15, y0, "8")
        _rect(g, x0, y0 + 1, x0 + 15, y0 + 1, "6")
    if left_wall:
        _rect(g, x0, y0, x0, y0 + 15, "6")
        _rect(g, x0 + 1, y0, x0 + 1, y0 + 15, "4")
    if right_wall:
        _rect(g, x0 + 15, y0, x0 + 15, y0 + 15, "0")
        _rect(g, x0 + 14, y0, x0 + 14, y0 + 15, "1")
    if cracked:
        _line(g, x0 + 4, y0 + 2, x0 + 8, y0 + 6, "0")
        _line(g, x0 + 8, y0 + 6, x0 + 6, y0 + 12, "0")
        _px(g, x0 + 5, y0 + 13, "1")


def build_tileset_assets() -> list[PxtAsset]:
    # 1. r1_tile_stone (64x64 = 16 tiles 16x16, <=6 colors: 0, 1, 4, 5, 6, 8)
    sg = _blank(64, 64, "1")
    # Row 0: top floors (solo, left, mid, right)
    _fill_stone_block(sg, 0, 0, True, True, True)
    _fill_stone_block(sg, 1, 0, True, True, False)
    _fill_stone_block(sg, 2, 0, True, False, False)
    _fill_stone_block(sg, 3, 0, True, False, True)
    # Row 1: inner solid, left wall, right wall, cracked stone
    _fill_stone_block(sg, 0, 1, False, False, False)
    _fill_stone_block(sg, 1, 1, False, True, False)
    _fill_stone_block(sg, 2, 1, False, False, True)
    _fill_stone_block(sg, 3, 1, False, False, False, cracked=True)
    # Row 2: lancet pillar base, shaft, arch apex, weathered block
    # (0,2) pillar base
    _rect(sg, 0, 32, 15, 47, "1")
    _rect(sg, 2, 32, 13, 47, "5")
    _rect(sg, 4, 32, 11, 43, "6")
    _rect(sg, 1, 44, 14, 47, "4")
    _rect(sg, 1, 44, 14, 44, "8")
    # (1,2) lancet shaft
    _rect(sg, 16, 32, 31, 47, "1")
    _rect(sg, 19, 32, 28, 47, "4")
    _rect(sg, 21, 32, 26, 47, "5")
    _rect(sg, 23, 32, 24, 47, "6")
    # (2,2) lancet arch top
    _fill_stone_block(sg, 2, 2, True, False, False)
    _rect(sg, 36, 38, 43, 47, "0")
    _line(sg, 39, 35, 36, 40, "6")
    _line(sg, 40, 35, 43, 40, "6")
    # (3,2) recessed ashlar brick
    _fill_stone_block(sg, 3, 2, False, False, False)
    _rect(sg, 50, 35, 61, 37, "6")
    # Row 3: ceiling underside, stepped stone, grave plinth, deep void
    _fill_stone_block(sg, 0, 3, False, False, False)
    _rect(sg, 0, 62, 15, 63, "0")
    _fill_stone_block(sg, 1, 3, True, False, False, cracked=True)
    _rect(sg, 32, 48, 47, 63, "1")
    _rect(sg, 34, 52, 45, 63, "4")
    _rect(sg, 35, 50, 44, 51, "8")
    _rect(sg, 48, 48, 63, 63, "0")
    _rect(sg, 50, 50, 61, 61, "1")

    r1_stone = PxtAsset(
        name="r1_tile_stone",
        width=64,
        height=64,
        palette_name="vesper32",
        tags=["tile"],
        asset_type="tile",
        frames=[_rows(sg)],
    )

    # 2. r1_tile_oneway (64x16 = 4 tiles 16x16, <=6 colors: 0, 4, 5, 6, 8, c)
    og = _blank(64, 16)
    for idx in range(4):
        x0 = idx * 16
        _rect(og, x0, 0, x0 + 15, 5, "4")
        _rect(og, x0, 0, x0 + 15, 0, "8")  # 1px S4 top edge
        _rect(og, x0, 1, x0 + 15, 2, "6")
        _rect(og, x0, 5, x0 + 15, 5, "0")
        # Wrought-iron brackets under slab
        _rect(og, x0 + 2, 6, x0 + 3, 9, "c")
        _rect(og, x0 + 12, 6, x0 + 13, 9, "c")
        _px(og, x0 + 2, 10, "0")
        _px(og, x0 + 13, 10, "0")
        if idx in (0, 3):  # left or solo endcap
            _rect(og, x0, 0, x0 + 1, 6, "0")
            _px(og, x0 + 1, 0, "8")
        if idx in (2, 3):  # right or solo endcap
            _rect(og, x0 + 14, 0, x0 + 15, 6, "0")
            _px(og, x0 + 14, 0, "8")

    r1_oneway = PxtAsset(
        name="r1_tile_oneway",
        width=64,
        height=16,
        palette_name="vesper32",
        tags=["tile"],
        asset_type="tile",
        frames=[_rows(og)],
    )

    # 3. r1_tile_hazards (64x16 = 4 tiles: spike, deep water, water surface, shallow water; <=6 colors: 0, 5, 7, 8, t, v)
    hg = _blank(64, 16)
    # Tile 0: Iron gothic spikes (high contrast S4 tips on N0/S1 blades)
    for sx in (2, 7, 12):
        _line(hg, sx, 4, sx, 15, "8")
        _line(hg, sx - 1, 7, sx - 1, 15, "7")
        _line(hg, sx + 1, 7, sx + 1, 15, "5")
        _px(hg, sx, 3, "8")
        _px(hg, sx - 2, 11, "0")
        _px(hg, sx + 2, 11, "0")
    _rect(hg, 0, 14, 15, 15, "0")
    # Tile 1: Deep cemetery water
    _rect(hg, 16, 0, 31, 15, "t")
    for y in (3, 9, 13):
        _rect(hg, 17 + (y % 3), y, 25 + (y % 2), y, "0")
    # Tile 2: Water surface ripples
    _rect(hg, 32, 3, 47, 15, "t")
    _rect(hg, 32, 3, 47, 3, "v")
    _rect(hg, 34, 4, 39, 4, "v")
    _rect(hg, 42, 4, 46, 4, "v")
    _rect(hg, 35, 8, 43, 8, "0")
    # Tile 3: Shallow water tint
    _rect(hg, 48, 5, 63, 15, "t")
    _rect(hg, 48, 5, 63, 5, "v")
    _rect(hg, 51, 9, 58, 9, "v")

    r1_hazards = PxtAsset(
        name="r1_tile_hazards",
        width=64,
        height=16,
        palette_name="vesper32",
        tags=["tile"],
        asset_type="tile",
        frames=[_rows(hg)],
    )

    # 4. r1_tile_shelter (64x16 = 4 tiles: left, mid, right, solo canopy roof; <=6 colors: 0, 4, 5, 6, 8, d)
    shg = _blank(64, 16)
    for idx in range(4):
        x0 = idx * 16
        _rect(shg, x0, 0, x0 + 15, 6, "4")
        _rect(shg, x0, 0, x0 + 15, 0, "8")  # 1px S4 walkable top edge
        _rect(shg, x0, 1, x0 + 15, 3, "5")
        _rect(shg, x0, 6, x0 + 15, 7, "0")
        # Bronze rivets & rain gutter eaves
        _px(shg, x0 + 4, 4, "d")
        _px(shg, x0 + 11, 4, "d")
        _rect(shg, x0 + 2, 7, x0 + 13, 8, "6")
        if idx in (0, 3):
            _rect(shg, x0, 3, x0 + 2, 10, "5")
            _px(shg, x0, 10, "0")
        if idx in (2, 3):
            _rect(shg, x0 + 13, 3, x0 + 15, 10, "5")
            _px(shg, x0 + 15, 10, "0")

    r1_shelter = PxtAsset(
        name="r1_tile_shelter",
        width=64,
        height=16,
        palette_name="vesper32",
        tags=["tile"],
        asset_type="tile",
        frames=[_rows(shg)],
    )
    return [r1_stone, r1_oneway, r1_hazards, r1_shelter]


def build_prop_hud_font_icon_assets() -> list[PxtAsset]:
    # 1. Votive Altar (32x32, 2f: unlit / lit; bell pedestal + iron pricket + wax dish + warm flame; <=8 colors)
    altar_frames: list[list[str]] = []
    for lit in (False, True):
        g = _blank(32, 32)
        # Bell-shaped carved stone base
        _rect(g, 7, 27, 24, 30, "5")
        _rect(g, 9, 21, 22, 27, "5")
        _rect(g, 11, 18, 20, 21, "7")
        _rect(g, 8, 27, 23, 27, "7")
        # Iron pricket dish (shared interactable grammar 11 §3)
        _rect(g, 10, 16, 21, 17, "c")
        _rect(g, 12, 17, 19, 18, "c")
        # Thick votive wax candle
        _rect(g, 13, 10, 18, 16, "y")
        _rect(g, 14, 10, 17, 15, "z")
        _px(g, 18, 12, "y")
        _px(g, 15, 9, "0")
        if lit:
            _rect(g, 14, 5, 17, 9, "h")
            _rect(g, 15, 4, 16, 8, "i")
            _px(g, 15, 3, "h")
            _px(g, 15, 7, "z")
        altar_frames.append(_rows(_outline_and_clean(g, "0", preserve_edge={"7", "z", "h", "i"})))

    altar = PxtAsset(
        name="votive_altar",
        width=32,
        height=32,
        palette_name="vesper32",
        tags=["prop", "interactable", "friendly"],
        asset_type="prop",
        fps=6,
        frames=altar_frames,
    )

    # 2. Sconce (16x24, 2f flicker; iron pricket + wax dish + warm flame; <=8 colors)
    sconce_frames: list[list[str]] = []
    for f in range(2):
        g = _blank(16, 24)
        # Iron post & pricket base
        _rect(g, 7, 15, 8, 22, "5")
        _rect(g, 5, 21, 10, 22, "7")
        _rect(g, 4, 13, 11, 14, "c")
        _rect(g, 6, 14, 9, 15, "c")
        # Candle stub
        _rect(g, 6, 8, 9, 13, "y")
        _rect(g, 7, 8, 8, 12, "z")
        # Warm flame
        _rect(g, 6, 4 + f, 9, 7, "h")
        _rect(g, 7, 3 + f, 8, 6, "i")
        _px(g, 7 + f, 2, "h")
        sconce_frames.append(_rows(_outline_and_clean(g, "0", preserve_edge={"7", "z", "h", "i"})))

    sconce = PxtAsset(
        name="sconce",
        width=16,
        height=24,
        palette_name="vesper32",
        tags=["prop", "interactable", "friendly"],
        asset_type="prop",
        fps=6,
        frames=sconce_frames,
    )

    # 3. HUD Flame Vessel (24x24 bell crystal flask, <=8 colors)
    vg = _blank(24, 24)
    _rect(vg, 9, 2, 14, 4, "d")  # bronze bell crown
    _rect(vg, 10, 5, 13, 7, "c")
    _rect(vg, 7, 8, 16, 14, "2")
    _rect(vg, 6, 14, 17, 19, "2")
    _rect(vg, 8, 9, 15, 17, "h")
    _rect(vg, 9, 10, 14, 16, "i")
    _px(vg, 15, 11, "8")  # glass specular
    _px(vg, 15, 12, "7")
    _rect(vg, 5, 19, 18, 21, "d")  # bronze bell rim
    hud_vessel = PxtAsset(
        name="hud_flame_vessel",
        width=24,
        height=24,
        palette_name="vesper32",
        tags=["ui", "friendly"],
        asset_type="ui",
        frames=[_rows(_outline_and_clean(vg, "0", preserve_edge={"d", "8"}))],
    )

    # 4. HUD Wax Pip (8x12, 2f: lit ivory candle / spent dark stub)
    pip_frames: list[list[str]] = []
    for full in (True, False):
        g = _blank(8, 12)
        _rect(g, 1, 10, 6, 10, "c")  # bronze tray
        if full:
            _rect(g, 2, 5, 5, 9, "y")
            _rect(g, 3, 5, 4, 9, "z")
            _px(g, 3, 2, "i")
            _px(g, 4, 3, "h")
            _px(g, 3, 3, "i")
            _px(g, 3, 4, "0")
        else:
            _rect(g, 2, 7, 5, 9, "2")
            _rect(g, 3, 7, 4, 9, "x")
            _px(g, 3, 6, "0")
        pip_frames.append(_rows(_outline_and_clean(g, "0", preserve_edge={"z", "i", "h"})))

    hud_pip = PxtAsset(
        name="hud_wax_pip",
        width=8,
        height=12,
        palette_name="vesper32",
        tags=["ui", "friendly"],
        asset_type="ui",
        frames=pip_frames,
    )

    # 5. Font sample: 10 glyphs 8x12 = 80x12 ("V E S P R 0 1 Ă Ê Ự"), <=4 colors: 0, y, z
    glyphs: dict[str, list[str]] = {
        "V": [
            "........",
            "........",
            "........",
            "zz....zz",
            ".z....z.",
            ".zy..zy.",
            "..z..z..",
            "..z..z..",
            "...zz...",
            "...zy...",
            "........",
            "........",
        ],
        "E": [
            "........",
            "........",
            "........",
            "zzzzzzz.",
            ".z...y..",
            ".z......",
            ".zzzz...",
            ".z..y...",
            ".z......",
            "zzzzzzz.",
            "........",
            "........",
        ],
        "S": [
            "........",
            "........",
            "........",
            ".zzzzz..",
            "zz...zy.",
            "z.......",
            ".zzzz...",
            "....zz..",
            "y....z..",
            ".zzzzz..",
            "........",
            "........",
        ],
        "P": [
            "........",
            "........",
            "........",
            "zzzzzz..",
            ".z...zz.",
            ".z...zz.",
            ".zzzzz..",
            ".z......",
            ".z......",
            "zzz.....",
            "........",
            "........",
        ],
        "R": [
            "........",
            "........",
            "........",
            "zzzzzz..",
            ".z...zz.",
            ".z...zz.",
            ".zzzzz..",
            ".z..z...",
            ".z...z..",
            "zzz..zz.",
            "........",
            "........",
        ],
        "0": [
            "........",
            "........",
            "........",
            ".zzzz...",
            "zz..zz..",
            "z...zz..",
            "z..z.z..",
            "zz...z..",
            "zz..zz..",
            ".zzzz...",
            "........",
            "........",
        ],
        "1": [
            "........",
            "........",
            "........",
            "...zz...",
            "..zzz...",
            "...zz...",
            "...zz...",
            "...zz...",
            "...zz...",
            "..zzzz..",
            "........",
            "........",
        ],
        "Ă": [
            "..z..z..",
            "...zz...",
            "........",
            "...zz...",
            "..z..z..",
            ".z....z.",
            ".zzzzzz.",
            ".z....z.",
            ".z....z.",
            "zzz..zzz",
            "........",
            "........",
        ],
        "Ê": [
            "...zz...",
            "..z..z..",
            "........",
            "zzzzzzz.",
            ".z...y..",
            ".z......",
            ".zzzz...",
            ".z......",
            ".z...y..",
            "zzzzzzz.",
            "........",
            "........",
        ],
        "Ự": [
            "......z.",
            ".....zz.",
            "........",
            "zz...zz.",
            ".z....z.",
            ".z....z.",
            ".z....z.",
            ".z....z.",
            "..zzzz..",
            "........",
            "...zz...",
            "........",
        ],
    }
    fg = _blank(80, 12)
    order = ("V", "E", "S", "P", "R", "0", "1", "Ă", "Ê", "Ự")
    for gi, ch_key in enumerate(order):
        pat = glyphs[ch_key]
        ox = gi * 8
        for y in range(12):
            for x in range(8):
                val = pat[y][x]
                if val != ".":
                    fg[y][ox + x] = val
                    if x + 1 < 8 and y + 1 < 12 and pat[y + 1][x + 1] == ".":
                        fg[y + 1][ox + x + 1] = "0"
    font_sample = PxtAsset(
        name="font_vesper_sample",
        width=80,
        height=12,
        palette_name="vesper32",
        tags=["font"],
        asset_type="font",
        frames=[_rows(fg)],
    )

    # 6. 4 Icons 16x16 (N0 outline, top-front light, friendly)
    # 6a. icon_obol (bronze bell coin)
    g_obol = _blank(16, 16)
    _rect(g_obol, 4, 3, 11, 12, "c")
    _rect(g_obol, 3, 5, 12, 10, "c")
    _rect(g_obol, 5, 4, 10, 11, "d")
    _rect(g_obol, 4, 6, 11, 9, "d")
    _rect(g_obol, 7, 5, 8, 9, "b")  # bell silhouette inside coin
    _rect(g_obol, 6, 9, 9, 10, "b")
    icon_obol = PxtAsset(
        name="icon_obol",
        width=16,
        height=16,
        palette_name="vesper32",
        tags=["icon", "friendly"],
        asset_type="icon",
        frames=[_rows(_outline_and_clean(g_obol, "0", preserve_edge={"d"}))],
    )

    # 6b. icon_pricket (iron candle-spike sword)
    g_pricket = _blank(16, 16)
    _line(g_pricket, 3, 12, 12, 3, "8")
    _line(g_pricket, 4, 12, 12, 4, "7")
    _line(g_pricket, 3, 11, 11, 3, "5")
    _line(g_pricket, 3, 9, 6, 12, "d")  # bronze crossguard
    _px(g_pricket, 2, 13, "c")
    icon_pricket = PxtAsset(
        name="icon_pricket",
        width=16,
        height=16,
        palette_name="vesper32",
        tags=["icon", "friendly"],
        asset_type="icon",
        frames=[_rows(_outline_and_clean(g_pricket, "0", preserve_edge={"8", "d"}))],
    )

    # 6c. icon_wax_shard (ivory shard on warm bell aura)
    g_shard = _blank(16, 16)
    _rect(g_shard, 4, 4, 11, 12, "h")  # warm bell glow
    _rect(g_shard, 3, 10, 12, 12, "g")
    _line(g_shard, 7, 2, 10, 7, "y")
    _line(g_shard, 7, 2, 5, 8, "z")
    _rect(g_shard, 6, 5, 9, 11, "z")
    _rect(g_shard, 8, 7, 10, 11, "y")
    icon_wax_shard = PxtAsset(
        name="icon_wax_shard",
        width=16,
        height=16,
        palette_name="vesper32",
        tags=["icon", "friendly"],
        asset_type="icon",
        frames=[_rows(_outline_and_clean(g_shard, "0", preserve_edge={"z", "h"}))],
    )

    # 6d. icon_sigil_bell (bronze bell crest with rare Rose R0 wax seal)
    g_sigil = _blank(16, 16)
    _rect(g_sigil, 6, 3, 9, 4, "d")
    _rect(g_sigil, 5, 5, 10, 9, "c")
    _rect(g_sigil, 4, 9, 11, 11, "d")
    _rect(g_sigil, 6, 5, 9, 9, "d")
    _rect(g_sigil, 7, 12, 8, 13, "y")
    _rect(g_sigil, 7, 7, 8, 8, "k")  # Rose mourning seal (11 §4 R0)
    icon_sigil = PxtAsset(
        name="icon_sigil_bell",
        width=16,
        height=16,
        palette_name="vesper32",
        tags=["icon", "friendly"],
        asset_type="icon",
        frames=[_rows(_outline_and_clean(g_sigil, "0", preserve_edge={"d"}))],
    )

    return [
        altar,
        sconce,
        hud_vessel,
        hud_pip,
        font_sample,
        icon_obol,
        icon_pricket,
        icon_wax_shard,
        icon_sigil,
    ]


def _build_r1_parallax(palette: Palette) -> list[Path]:
    """Generate 3 seamless 640x360 R1 parallax layers via grayscale value study + gradient_map."""
    written: list[Path] = []
    color_ids: list[str] = ["N0", "N1", "N2", "S0", "S1", "S2"]

    # Layer 0: r1_bg_far (opaque night sky + crescent moon + misty distant lancet spires)
    far_study = Image.new("RGBA", (640, 360), (26, 26, 26, 255))
    draw = ImageDraw.Draw(far_study)
    for y in range(360):
        # Smooth top-down misty night sky gradient
        v = int(34 + 98 * (y / 359.0) ** 1.35)
        draw.line([(0, y), (639, y)], fill=(v, v, v, 255))
    # Pale cold crescent moon at top-right (carved cleanly against sky gradient)
    mx, my, mr = 504, 66, 26
    far_px = far_study.load()
    for y in range(my - mr - 2, my + mr + 3):
        for x in range(mx - mr - 2, mx + mr + 3):
            d_outer = math.hypot(x - mx, y - my)
            d_cut = math.hypot(x - (mx - 10), y - (my - 5))
            if d_outer <= mr and d_cut > mr - 3:
                lum = 228 if d_outer <= mr - 4 else 182
                far_px[x, y] = (lum, lum, lum, 255)
    # Seamless distant necropolis skyline (repeats cleanly every 160 px with varied spires)
    for bx in range(0, 640, 160):
        draw.rectangle([bx, 224, bx + 160, 360], fill=(52, 52, 52, 255))
        draw.polygon([(bx + 16, 224), (bx + 32, 134), (bx + 48, 224)], fill=(40, 40, 40, 255))
        draw.rectangle([bx + 70, 174, bx + 112, 360], fill=(46, 46, 46, 255))
        draw.polygon([(bx + 70, 174), (bx + 91, 108), (bx + 112, 174)], fill=(36, 36, 36, 255))
        draw.rectangle([bx + 86, 194, bx + 96, 226], fill=(92, 92, 92, 255))
        # Secondary broken bell-gable silhouette
        draw.rectangle([bx + 128, 198, bx + 148, 360], fill=(42, 42, 42, 255))
        draw.polygon([(bx + 128, 198), (bx + 138, 170), (bx + 148, 198)], fill=(36, 36, 36, 255))
    draw.rectangle([0, 290, 639, 360], fill=(20, 20, 20, 255))

    far_mapped = apply_gradient_map(
        far_study,
        palette,
        region="r1",
        color_ids=color_ids,
        dither="bayer4",
        hatch=True,
        hatch_max_band=0,
        hatch_spacing=2,
    )
    far_path = GOLDEN_DIR / "r1_bg_far.png"
    far_mapped.save(far_path)
    written.append(far_path)

    # Layer 1: r1_bg_mid (transparent upper sky + curved Gothic lancet colonnade + weeping statue silhouettes)
    mid_study = Image.new("RGBA", (640, 360), (0, 0, 0, 0))
    draw_m = ImageDraw.Draw(mid_study)
    mid_px = mid_study.load()
    # 5 pointed curved lancet arches across 640 px (every 8 tiles = 128 px, 11 §3)
    for bx in range(0, 640, 128):
        # Stone column with carved highlight & base plinth
        draw_m.rectangle([bx, 118, bx + 28, 360], fill=(64, 64, 64, 255))
        draw_m.rectangle([bx + 6, 124, bx + 18, 360], fill=(115, 115, 115, 255))
        draw_m.rectangle([bx - 2, 148, bx + 30, 155], fill=(98, 98, 98, 255))
        if bx == 0:  # wrap the plinth's left lip so the layer tiles seamlessly
            draw_m.rectangle([638, 148, 639, 155], fill=(98, 98, 98, 255))
        # Curved Gothic pointed arch (two intersecting circular arcs spanning bx+24 .. bx+104)
        span_half: float = 40.0
        arch_base_y: int = 156
        arch_apex_y: int = 96
        arch_h: float = float(arch_base_y - arch_apex_y)
        cx: int = bx + 64
        for y in range(arch_apex_y, arch_base_y + 1):
            t: float = max(0.0, min(1.0, float(arch_base_y - y) / arch_h))
            # Concave gothic pointed curve from springline to apex
            inner_half: float = span_half * math.sqrt(max(0.0, 1.0 - t * t))
            outer_half: float = min(span_half + 8.0, inner_half + 14.0)
            for side in (-1, 1):
                x_in: int = int(round(cx + side * inner_half))
                x_out: int = int(round(cx + side * outer_half))
                lo, hi = min(x_in, x_out), max(x_in, x_out)
                for px_x in range(max(0, lo), min(640, hi + 1)):
                    is_rim = abs(px_x - x_in) <= 2
                    val = 112 if is_rim else 76
                    mid_px[px_x, y] = (val, val, val, 255)
        # Subtle trefoil / lancet mullion rib in spandrel
        draw_m.rectangle([cx - 1, arch_apex_y + 20, cx + 1, arch_base_y], fill=(60, 60, 60, 255))
        # Plinth & weeping winged statue between pillars (missing one on bx==384 to hint rhythm)
        if bx != 384:
            draw_m.rectangle([bx + 50, 260, bx + 78, 360], fill=(70, 70, 70, 255))
            draw_m.polygon(
                [(bx + 64, 210), (bx + 54, 260), (bx + 74, 260)],
                fill=(108, 108, 108, 255),
            )
            draw_m.polygon([(bx + 58, 224), (bx + 44, 246), (bx + 56, 252)], fill=(86, 86, 86, 255))
            draw_m.polygon([(bx + 70, 224), (bx + 84, 246), (bx + 72, 252)], fill=(86, 86, 86, 255))
    # Low graveyard wall + mist bank at bottom
    draw_m.rectangle([0, 304, 639, 360], fill=(40, 40, 40, 255))
    draw_m.rectangle([0, 304, 639, 310], fill=(135, 135, 135, 255))

    mid_mapped = apply_gradient_map(
        mid_study,
        palette,
        region="r1",
        color_ids=color_ids,
        dither="bayer4",
        hatch=True,
        hatch_max_band=1,
        hatch_spacing=2,
    )
    mid_path = GOLDEN_DIR / "r1_bg_mid.png"
    mid_mapped.save(mid_path)
    written.append(mid_path)

    # Layer 2: r1_bg_near (foreground cemetery iron fence + tilted headstones + dead willow silhouettes)
    near_study = Image.new("RGBA", (640, 360), (0, 0, 0, 0))
    draw_n = ImageDraw.Draw(near_study)
    # Iron fence rails & lancet pickets every 16 px
    draw_n.rectangle([0, 296, 639, 300], fill=(60, 60, 60, 255))
    draw_n.rectangle([0, 332, 639, 336], fill=(45, 45, 45, 255))
    for fx in range(4, 640, 16):
        draw_n.rectangle([fx, 282, fx + 2, 360], fill=(50, 50, 50, 255))
        draw_n.polygon([(fx - 1, 282), (fx + 1, 274), (fx + 3, 282)], fill=(95, 95, 95, 255))
    # Dead cypress / willow trunks every 320 px
    for tx in (48, 368):
        draw_n.rectangle([tx, 148, tx + 18, 360], fill=(24, 24, 24, 255))
        draw_n.rectangle([tx + 12, 152, tx + 16, 360], fill=(68, 68, 68, 255))
        for b_off in (-28, -12, 8, 24):
            draw_n.line([(tx + 9, 176), (tx + 9 + b_off, 238)], fill=(32, 32, 32, 255), width=3)
    # Tilted headstone silhouettes every 160 px
    for hx in (128, 288, 448, 608):
        draw_n.polygon([(hx, 360), (hx + 4, 296), (hx + 18, 284), (hx + 28, 298), (hx + 24, 360)], fill=(42, 42, 42, 255))
    draw_n.rectangle([0, 342, 639, 360], fill=(16, 16, 16, 255))

    near_mapped = apply_gradient_map(
        near_study,
        palette,
        region="r1",
        color_ids=color_ids,
        dither="bayer4",
        hatch=True,
        hatch_max_band=0,
        hatch_spacing=2,
    )
    near_path = GOLDEN_DIR / "r1_bg_near.png"
    near_mapped.save(near_path)
    written.append(near_path)
    return written


def _write_parallax_prompts() -> None:
    PROMPTS_DIR.mkdir(parents=True, exist_ok=True)
    specs = [
        ("r1_bg_far", "Far sky, pale moon halo, and distant necropolis lancet spires (opaque 640x360 seamless)"),
        ("r1_bg_mid", "Midground 128px lancet colonnade, weeping winged statues, and graveyard wall (transparent sky, seamless)"),
        ("r1_bg_near", "Foreground iron picket fence, tilted headstones, and dead cypress trunks (transparent upper, seamless)"),
    ]
    for stem, desc in specs:
        prompt_path = PROMPTS_DIR / f"{stem}.md"
        prompt_path.write_text(
            "\n".join(
                [
                    f"# Asset Prompt: {stem}",
                    "",
                    "- **Model / Method:** procedural grayscale value study + `gradient_map.py --region r1 --dither bayer4 --hatch`",
                    "- **Date:** 2026-11-29",
                    "- **Target Size:** 640x360 (1 frame, horizontal seamless)",
                    "- **Type / Tags:** parallax_layer",
                    "- **Shape Motif (11 §3):** lancet arches & cemetery silhouettes",
                    "- **Flame Faction Rule (11 §2):** unlit / cold stone & night ramps (N0-N2, S0-S2, <=6 colors)",
                    "- **Golden Reference:** establishing M5 golden set",
                    "- **Approved By:** User 2026-11-29 (Gate G3, D-061)",
                    "",
                    "## Description",
                    f"{desc}",
                    "",
                    "## Generator",
                    "Generated deterministically by `game/tools/art/legacy/bootstrap_golden_set.py --parallax`.",
                    "",
                ]
            ),
            encoding="utf-8",
        )


class SourceOverwriteError(RuntimeError):
    """Raised when bootstrapping would overwrite hand-edited `.pxt` sources."""


def build_parallax() -> list[Path]:
    """Regenerate the procedural R1 parallax value studies and their prompt records."""
    palette = Palette()
    GOLDEN_DIR.mkdir(parents=True, exist_ok=True)
    written: list[Path] = _build_r1_parallax(palette)
    _write_parallax_prompts()
    return written


def bootstrap_sprites(force: bool = False) -> list[Path]:
    """Re-draw sprite `.pxt` sources from code. Refuses if sources exist unless `force`."""
    palette = Palette()
    existing: list[Path] = sorted(SRC_DIR.glob("*.pxt")) if SRC_DIR.exists() else []
    if existing and not force:
        raise SourceOverwriteError(
            f"{len(existing)} .pxt sources already exist in {SRC_DIR}; they are the source of truth. "
            "Edit them by hand and run tools/art/build_assets.py (or pass --force to discard edits)."
        )
    SRC_DIR.mkdir(parents=True, exist_ok=True)
    GOLDEN_DIR.mkdir(parents=True, exist_ok=True)
    assets: list[PxtAsset] = (
        build_taper_assets()
        + build_enemy_assets()
        + build_tileset_assets()
        + build_prop_hud_font_icon_assets()
    )
    written: list[Path] = []
    for asset in assets:
        write_pxt(asset, SRC_DIR / f"{asset.name}.pxt")
        png_path = GOLDEN_DIR / f"{asset.name}.png"
        render_pxt_strip(asset, palette, scale=1).save(png_path)
        written.append(png_path)
    return written


if __name__ == "__main__":
    import argparse

    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--parallax", action="store_true", help="Regenerate R1 parallax value studies")
    parser.add_argument("--bootstrap-sprites", action="store_true", help="Re-draw sprite .pxt from code")
    parser.add_argument("--force", action="store_true", help="Allow overwriting existing .pxt sources")
    args = parser.parse_args()
    if not (args.parallax or args.bootstrap_sprites):
        parser.error("nothing to do: pass --parallax and/or --bootstrap-sprites")
    out: list[Path] = []
    if args.bootstrap_sprites:
        out += bootstrap_sprites(force=args.force)
    if args.parallax:
        out += build_parallax()
    print(f"Wrote {len(out)} files")
