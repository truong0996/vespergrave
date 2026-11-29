"""ONE-OFF bootstrap for M6 Task 2: R0 tileset `.pxt` + R0/R1 parallax value studies (12 §4).

Writes, once:
- `assets/_src/tiles/r0_tile_{stone,oneway,hazards,shelter}.pxt` — same atlas layout as the Golden R1 tiles
  (`RegionArt` autotiles both regions with one rule set).
- `assets/_src/backgrounds/<region>_bg_<layer>.png` — grayscale value studies (alpha = binary mask), plus a
  sidecar `<name>.json` with the gradient map (color IDs dark→light, ordered dither). `build_assets.py`
  gradient-maps them to `assets/backgrounds/<name>.png`.

Value studies are drawn on exact band levels (band i = i * 51) so flat shapes map to one color; only
in-between values (sky, fog) get ordered dither. Woodcut hatching (11 §6) is drawn here by hand along the
forms instead of `gradient_map --hatch` (that one fills the first 20 % of candidates top-down).

After the first run the files in `_src/` are the source of truth (D-062): edit them (pixel editor for the
value studies, text editor for `.pxt`) and run `tools/art/build_assets.py`. This script refuses to overwrite
existing sources unless `--force` is given.

    python3 game/tools/art/legacy/bootstrap_region_art.py [--force]
"""

from __future__ import annotations

import argparse
import json
import math
import sys
from collections.abc import Callable
from pathlib import Path

from PIL import Image, ImageDraw

ART_DIR: Path = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ART_DIR))
from palette_lib import PxtAsset, write_pxt  # noqa: E402

GAME_ROOT: Path = ART_DIR.parents[1]
TILES_SRC: Path = GAME_ROOT / "assets" / "_src" / "tiles"
BG_SRC: Path = GAME_ROOT / "assets" / "_src" / "backgrounds"

W: int = 640
H: int = 360
T: str = "."


# =====================================================================================================
# R0 tiles (16x16 cells in 4x4 / 4x1 atlases). Palette per sheet <= 6 colors (11 §4).
# =====================================================================================================
def _grid(w: int, h: int, fill: str = T) -> list[list[str]]:
    return [[fill] * w for _ in range(h)]


# Dry-stone (rubble) courses: rows of each course, joint columns per course. Period 16 both ways so every
# combination of stone tiles butts seamlessly. Rubble (irregular courses, rounded stones) vs R1's ashlar.
_COURSES: list[tuple[int, int, tuple[int, ...]]] = [(0, 4, (6, 13)), (5, 10, (2, 10)), (11, 15, (5, 12))]


def _rubble(x: int, y: int, *, merge_mid: bool = False) -> str:
    for top, bottom, joints in _COURSES:
        if not top <= y <= bottom:
            continue
        if merge_mid and top == 5:
            joints = (2,)
        if y == bottom:
            return "0"
        if x in joints:
            return "0"
        near_joint = (x - 1) % 16 in joints or (x + 1) % 16 in joints
        if near_joint and (y == top or y == bottom - 1):
            return "0"  # rounded stone corners
        if y == top:
            return "6"
        if y == bottom - 1:
            return "4"
        return "5"
    return "5"


def _stone_cell(kind: str) -> list[list[str]]:
    g = _grid(16, 16)
    for y in range(16):
        for x in range(16):
            g[y][x] = _rubble(x, y, merge_mid=(kind == "big"))
    if kind == "moss":
        for x, y in ((6, 1), (6, 2), (5, 4), (6, 4), (7, 4), (2, 7), (2, 8), (3, 10), (11, 15), (12, 15)):
            g[y][x] = "m"
    if kind in ("cap", "cap_l", "cap_r", "cap_lr"):
        for x in range(16):
            g[0][x] = "8"
            g[1][x] = "m"
        for x, depth in ((1, 3), (4, 2), (5, 4), (9, 2), (12, 3), (14, 2)):
            for y in range(2, depth + 1):
                g[y][x] = "m"
        if kind in ("cap_l", "cap_lr"):
            for y in range(1, 16):
                g[y][0] = "6" if g[y][0] != "0" else "4"
            g[0][0] = T
            g[1][0] = "8"
        if kind in ("cap_r", "cap_lr"):
            for y in range(1, 16):
                g[y][15] = "0"
                if g[y][14] not in ("0", "m"):
                    g[y][14] = "4"
            g[0][15] = T
    if kind == "wall_l":
        for y in range(16):
            g[y][0] = "4" if g[y][0] == "0" else "6"
    if kind == "wall_r":
        for y in range(16):
            g[y][15] = "0"
            if g[y][14] != "0":
                g[y][14] = "4"
    if kind == "bottom":
        for x in range(16):
            g[15][x] = "0"
            if g[14][x] != "0":
                g[14][x] = "4"
        for x, depth in ((3, 13), (10, 12)):
            g[depth][x] = "m"
            g[depth + 1][x] = "m"
    return g


def _paste(sheet: list[list[str]], cell: list[list[str]], cx: int, cy: int) -> None:
    for y, row in enumerate(cell):
        for x, ch in enumerate(row):
            sheet[cy * 16 + y][cx * 16 + x] = ch


def r0_stone() -> list[str]:
    sheet = _grid(64, 64)
    layout: dict[tuple[int, int], str] = {
        (0, 0): "cap_lr", (1, 0): "cap_l", (2, 0): "cap", (3, 0): "cap_r",
        (0, 1): "plain", (1, 1): "wall_l", (2, 1): "wall_r", (3, 1): "moss",
        (0, 2): "big", (1, 2): "plain", (2, 2): "moss", (3, 2): "big",
        (0, 3): "bottom", (1, 3): "plain", (2, 3): "big", (3, 3): "plain",
    }
    for (cx, cy), kind in layout.items():
        _paste(sheet, _stone_cell(kind), cx, cy)
    return ["".join(r) for r in sheet]


def _beam_cell(left_end: bool, right_end: bool) -> list[list[str]]:
    """Lychgate timber beam (one-way): light top edge, grain, corbel braces under the ends."""
    g = _grid(16, 16)
    for x in range(16):
        g[0][x] = "8"
        g[1][x] = "c"
        g[2][x] = "c"
        g[3][x] = "c"
        g[4][x] = "b"
        g[5][x] = "0"
    for x in (2, 3, 4, 9, 10, 13):
        g[2][x] = "w"
    for x in (6, 7, 14):
        g[3][x] = "b"
    if left_end:
        for y in range(6):
            g[y][0] = "0"
        for y, (a, b) in enumerate(((1, 6), (1, 4), (1, 3), (1, 2)), start=6):
            for x in range(a, b + 1):
                g[y][x] = "b"
            g[y][b + 1] = "0"
        g[10][1] = "0"
        g[10][2] = "0"
    if right_end:
        for y in range(6):
            g[y][15] = "0"
        for y, (a, b) in enumerate(((9, 14), (11, 14), (12, 14), (13, 14)), start=6):
            for x in range(a, b + 1):
                g[y][x] = "b"
            g[y][a - 1] = "0"
        g[10][13] = "0"
        g[10][14] = "0"
    if not left_end and not right_end:
        g[6][8] = "m"
        g[7][8] = "m"
    return g


def r0_oneway() -> list[str]:
    sheet = _grid(64, 16)
    for cx, (le, re) in enumerate(((True, False), (False, False), (False, True), (True, True))):
        _paste(sheet, _beam_cell(le, re), cx, 0)
    return ["".join(r) for r in sheet]


def _roof_cell(left_end: bool, right_end: bool) -> list[list[str]]:
    """Lychgate shingle roof (cover tile): two staggered shingle courses, fascia beam, barge boards."""
    g = _grid(16, 16)
    for x in range(16):
        g[0][x] = "8"
        for y, joint in ((1, 0), (2, 0), (3, 0), (4, 4), (5, 4), (6, 4)):
            if x % 8 == joint:
                g[y][x] = "0"
            elif y in (3, 6):
                g[y][x] = "b"
            else:
                g[y][x] = "c"
        g[7][x] = "w"
        g[8][x] = "b"
        g[9][x] = "0"
    for x, y in ((5, 1), (6, 1), (13, 4)):
        g[y][x] = "m"
    for x in (3, 11):
        g[3][x] = "0"  # scalloped shingle butts
    for x in (7, 15):
        g[6][x] = "0"
    if left_end:
        g[0][0] = T
        g[0][1] = T
        g[1][0] = T
        g[1][1] = "8"
        for y in range(2, 10):
            g[y][0] = "w" if y < 9 else "0"
        g[10][0] = "0"
        g[10][1] = "b"
        g[11][1] = "0"
    if right_end:
        g[0][15] = T
        g[0][14] = T
        g[1][15] = T
        g[1][14] = "8"
        for y in range(2, 10):
            g[y][15] = "w" if y < 9 else "0"
        g[10][15] = "0"
        g[10][14] = "b"
        g[11][14] = "0"
    return g


def r0_shelter() -> list[str]:
    sheet = _grid(64, 16)
    for cx, (le, re) in enumerate(((True, False), (False, False), (False, True), (True, True))):
        _paste(sheet, _roof_cell(le, re), cx, 0)
    return ["".join(r) for r in sheet]


def r0_hazards() -> list[str]:
    sheet = _grid(64, 16)
    spikes = _grid(16, 16)
    for sx in (2, 7, 12):  # iron railing spear finials
        spikes[3][sx] = "6"
        for x in (sx - 1, sx, sx + 1):
            spikes[4][x] = "6" if x == sx - 1 else ("4" if x == sx else "0")
            spikes[5][x] = "6" if x == sx - 1 else ("4" if x == sx else "0")
        spikes[6][sx] = "4"
        for y in range(7, 14):
            spikes[y][sx] = "4"
            spikes[y][sx - 1] = "6" if y < 9 else "0"
    for x in range(16):
        spikes[10][x] = "0"
        spikes[14][x] = "0"
        spikes[15][x] = "0"
    _paste(sheet, spikes, 0, 0)

    def water(surface_row: int | None) -> list[list[str]]:
        g = _grid(16, 16)
        for y in range(16):
            for x in range(16):
                if surface_row is not None and y < surface_row:
                    continue
                g[y][x] = "t"
        for y, xs in ((6, range(2, 9)), (11, range(9, 14)), (14, range(1, 6))):
            for x in xs:
                if g[y][x] == "t":
                    g[y][x] = "u"
        if surface_row is not None:
            for x in range(16):
                g[surface_row][x] = "v" if x % 8 not in (5, 6) else "u"
                g[surface_row + 1][x] = "u" if x % 8 in (1, 2, 3) else "t"
        return g

    _paste(sheet, water(None), 1, 0)
    _paste(sheet, water(3), 2, 0)
    shallow = water(5)
    for x in (3, 12):  # dead reeds through the shallows
        for y in range(1, 5):
            shallow[y][x] = "0"
    _paste(sheet, shallow, 3, 0)
    return ["".join(r) for r in sheet]


R0_TILES: dict[str, tuple[int, int, Callable[[], list[str]]]] = {
    "r0_tile_stone": (64, 64, r0_stone),
    "r0_tile_oneway": (64, 16, r0_oneway),
    "r0_tile_shelter": (64, 16, r0_shelter),
    "r0_tile_hazards": (64, 16, r0_hazards),
}


# =====================================================================================================
# Value studies. Band level helpers: v(i) = exact luma of band i for a 6-band gradient map.
# =====================================================================================================
def v(band: float) -> int:
    return int(round(band * 51))


class Study:
    """640x360 grayscale value study with binary alpha; every shape is drawn 3x (x-640, x, x+640) to wrap."""

    def __init__(self, opaque: bool) -> None:
        self.img = Image.new("RGBA", (W, H), (0, 0, 0, 255 if opaque else 0))
        self.draw = ImageDraw.Draw(self.img)

    def _c(self, val: int) -> tuple[int, int, int, int]:
        return (val, val, val, 255)

    def poly(self, pts: list[tuple[float, float]], val: int) -> None:
        for off in (-W, 0, W):
            self.draw.polygon([(round(x + off), round(y)) for x, y in pts], fill=self._c(val))

    def rect(self, x0: float, y0: float, x1: float, y1: float, val: int) -> None:
        for off in (-W, 0, W):
            self.draw.rectangle((round(x0 + off), round(y0), round(x1 + off), round(y1)), fill=self._c(val))

    def ellipse(self, x0: float, y0: float, x1: float, y1: float, val: int) -> None:
        for off in (-W, 0, W):
            self.draw.ellipse((round(x0 + off), round(y0), round(x1 + off), round(y1)), fill=self._c(val))

    def hline(self, x0: int, x1: int, y: int, val: int) -> None:
        self.rect(x0, y, x1, y, val)

    def px(self, x: int, y: int, val: int) -> None:
        if 0 <= y < H:
            self.img.putpixel((x % W, y), self._c(val))

    def clear(self, pts: list[tuple[float, float]]) -> None:
        for off in (-W, 0, W):
            self.draw.polygon([(round(x + off), round(y)) for x, y in pts], fill=(0, 0, 0, 0))

    def gradient(self, y0: int, y1: int, b0: float, b1: float) -> None:
        for y in range(y0, y1 + 1):
            t = (y - y0) / max(1, y1 - y0)
            self.draw.line((0, y, W - 1, y), fill=self._c(v(b0 + (b1 - b0) * t)))

    def hatch(self, mask_val: int, val: int, y0: int, y1: int, spacing: int = 2, x_ranges: list[tuple[int, int]] | None = None) -> None:
        """Woodcut hatching: 1 px horizontal lines every `spacing` rows over pixels currently == mask_val."""
        px = self.img.load()
        for y in range(y0, y1 + 1, spacing):
            for x in range(W):
                if x_ranges and not any(a <= x <= b for a, b in x_ranges):
                    continue
                r, _, _, a = px[x, y]
                if a == 255 and r == mask_val:
                    px[x, y] = self._c(val)


def lancet(cx: float, spring_y: float, half_w: float, apex_scale: float = 1.0, steps: int = 24) -> list[tuple[float, float]]:
    """Equilateral lancet (pointed) arch outline from left springing point over the apex to the right one."""
    r = 2 * half_w * apex_scale
    left_c = cx + half_w - r  # centre of the right-hand arc sits left of the opening, and vice versa
    right_c = cx - half_w + r
    pts: list[tuple[float, float]] = []
    for i in range(steps + 1):  # left arc: centred on right_c, from springing (cx - half_w) to apex
        x = cx - half_w + half_w * i / steps
        y = spring_y - math.sqrt(max(0.0, r * r - (x - right_c) ** 2))
        pts.append((x, y))
    for i in range(1, steps + 1):
        x = cx + half_w * i / steps
        y = spring_y - math.sqrt(max(0.0, r * r - (x - left_c) ** 2))
        pts.append((x, y))
    return pts


def opening(cx: float, spring_y: float, half_w: float, bottom: float, apex_scale: float = 1.0) -> list[tuple[float, float]]:
    pts = lancet(cx, spring_y, half_w, apex_scale)
    return [(cx - half_w, bottom)] + pts + [(cx + half_w, bottom)]


# ----------------------------------------------------------------------------------------------- R1
def r1_far() -> Study:
    s = Study(opaque=True)
    s.gradient(0, 150, 0.0, 0.9)  # night sky N0 -> N1 (dithered)
    s.gradient(151, 250, 0.9, 1.8)  # horizon glow -> N2
    s.rect(0, 251, W, H, v(1.8))
    # Crescent moon (S3 shade, S5 lit): disc minus offset disc.
    sky = s.img.copy()
    s.ellipse(470, 34, 518, 82, v(5))
    s.ellipse(476, 40, 512, 76, v(4))
    s.ellipse(478, 38, 512, 76, v(5))
    bite = Image.new("L", (W, H), 0)
    ImageDraw.Draw(bite).ellipse((486, 30, 530, 76), fill=255)
    s.img.paste(sky, (0, 0), bite)  # crescent = disc minus offset disc; restore the dithered sky exactly
    # Distant necropolis skyline (N1): pointed mausoleum roofs, lancet spires, a bell-less tower.
    base = 268
    shapes: list[tuple[str, int, int, int]] = [
        ("roof", 0, 70, 30), ("spire", 78, 8, 92), ("roof", 92, 56, 24), ("tower", 160, 26, 70),
        ("roof", 196, 80, 34), ("spire", 286, 6, 70), ("roof", 300, 60, 20), ("spire", 372, 10, 118),
        ("roof", 392, 74, 28), ("tower", 476, 22, 54), ("roof", 506, 70, 32), ("spire", 590, 7, 80),
        ("roof", 602, 46, 22),
    ]
    for kind, x, w, h in shapes:
        if kind == "roof":
            s.rect(x, base - h * 0.45, x + w, base, v(1))
            s.poly([(x - 4, base - h * 0.45), (x + w / 2, base - h), (x + w + 4, base - h * 0.45)], v(1))
        elif kind == "spire":
            s.rect(x - w, base - h * 0.4, x + w, base, v(1))
            s.poly([(x - w, base - h * 0.4), (x, base - h), (x + w, base - h * 0.4)], v(1))
        else:
            s.rect(x, base - h, x + w, base, v(1))
            s.poly([(x - 2, base - h), (x + w / 2, base - h - w * 1.4), (x + w + 2, base - h)], v(1))
            s.poly(opening(x + w / 2, base - h + 18, 4, base - h + 30), v(1.8))  # lit lancet slit
    s.rect(0, base, W, H, v(1))
    return s


def r1_mid() -> Study:
    """Lancet colonnade (128 px bays) with weeping hooded statues and a graveyard wall; sky transparent."""
    s = Study(opaque=False)
    top, spring, floor = 70, 150, 300
    bay = 128
    for i in range(5):
        x0 = i * bay
        s.rect(x0, top, x0 + bay - 1, floor, v(2))  # wall mass N2
        s.rect(x0, top - 6, x0 + bay - 1, top, v(3))  # cornice N3
        s.hline(x0, x0 + bay - 1, top - 6, v(4))  # S0 rim on cornice top
    for i in range(5):
        cx = i * bay + bay / 2
        s.clear(opening(cx, spring, 44, floor - 40))  # lancet opening shows the far layer
        # Tracery mullion + hood moulding (one band lighter on the lit upper edge).
        hood = lancet(cx, spring, 48)
        for (x_a, y_a), (x_b, y_b) in zip(hood, hood[1:]):
            s.draw.line((round(x_a), round(y_a), round(x_b), round(y_b)), fill=(v(3), v(3), v(3), 255))
        s.rect(cx - 1, spring - 10, cx + 1, floor - 40, v(2))
        s.poly(opening(cx - 22, spring + 8, 20, spring + 10, 0.9), v(2))  # sub-arches
        s.poly(opening(cx + 22, spring + 8, 20, spring + 10, 0.9), v(2))
        s.clear(opening(cx - 22, spring + 12, 16, spring + 30, 0.9))
        s.clear(opening(cx + 22, spring + 12, 16, spring + 30, 0.9))
    for i in range(5):
        px_ = i * bay
        # Pier with buttress steps; lit left face S0, hatched shadow face N1/N2.
        s.rect(px_ - 9, top - 14, px_ + 9, floor, v(3))
        s.rect(px_ - 9, top - 14, px_ - 8, floor, v(4))
        s.rect(px_ + 3, top - 4, px_ + 9, floor, v(1))
        s.poly([(px_ - 9, top - 14), (px_, top - 34), (px_ + 9, top - 14)], v(3))  # pinnacle
        s.rect(px_ - 13, floor - 70, px_ + 13, floor, v(3))
        s.rect(px_ + 4, floor - 70, px_ + 13, floor, v(1))
        s.rect(px_ - 13, floor - 70, px_ - 12, floor, v(4))
    # Weeping statues on plinths inside every other opening (hooded, head bowed into hands).
    for i in range(5):
        cx = i * bay + bay / 2
        if i % 2 == 0:
            continue
        sx = cx - 22 if i == 1 else cx + 22
        s.rect(sx - 10, floor - 70, sx + 10, floor - 40, v(3))
        s.hline(int(sx - 10), int(sx + 10), floor - 70, v(4))
        s.poly([(sx - 8, floor - 70), (sx - 9, floor - 104), (sx - 5, floor - 118), (sx + 1, floor - 124),
                (sx + 7, floor - 118), (sx + 8, floor - 106), (sx + 9, floor - 70)], v(3))
        s.poly([(sx - 1, floor - 120), (sx + 7, floor - 117), (sx + 8, floor - 106), (sx + 2, floor - 104)], v(2))
        s.poly([(sx + 1, floor - 112), (sx + 9, floor - 110), (sx + 8, floor - 100), (sx + 2, floor - 102)], v(4))
    # Graveyard wall in front of the colonnade base.
    s.rect(0, floor - 40, W, floor, v(2))
    for i in range(0, W, 32):
        s.hline(i, i + 30, floor - 40, v(3))
    s.hatch(v(1), v(2), top, floor, spacing=3)
    s.hatch(v(2), v(1), floor - 36, floor - 4, spacing=4)
    s.rect(0, floor + 1, W, H, v(1))
    return s


def r1_near() -> Study:
    """Iron fence, tilted pointed headstones and dead cypress trunks (darkest layer)."""
    s = Study(opaque=False)
    ground = 318
    for x in range(0, W, 10):  # fence pickets with spear tips (steps divide 640 so the wrap keeps rhythm)
        s.rect(x, ground - 44, x + 1, ground, v(1))
        s.poly([(x - 1, ground - 44), (x + 0.5, ground - 50), (x + 2, ground - 44)], v(1))
    s.rect(0, ground - 38, W, ground - 37, v(1))
    s.rect(0, ground - 14, W, ground - 13, v(1))
    stones = [(30, 18, 34, -2), (118, 14, 26, 3), (205, 22, 40, -4), (330, 16, 30, 2), (452, 20, 36, -3),
              (560, 14, 28, 4)]
    for x, w, h, tilt in stones:
        pts = [(x, ground), (x + tilt, ground - h * 0.7), (x + w / 2 + tilt, ground - h),
               (x + w + tilt, ground - h * 0.7), (x + w, ground)]
        s.poly(pts, v(0))
        s.poly([(x + tilt + 1, ground - h * 0.7), (x + w / 2 + tilt, ground - h + 1), (x + w / 2 + tilt, ground - h + 3),
                (x + tilt + 2, ground - h * 0.7 + 1)], v(2))  # lit upper-left bevel
    for x, h in ((80, 210), (270, 240), (500, 196)):  # dead cypress: trunk + broken limbs
        s.poly([(x - 5, ground), (x - 3, ground - h), (x + 3, ground - h), (x + 6, ground)], v(0))
        for k, (dy, dx) in enumerate(((60, 26), (100, -22), (140, 18), (170, -14))):
            y = ground - dy - (h - 196)
            s.poly([(x, y), (x + dx, y - 18 - k * 3), (x + dx + (2 if dx > 0 else -2), y - 16 - k * 3), (x + 1, y + 4)], v(0))
        s.rect(x - 4, ground - h, x - 4, ground - 20, v(1))
    s.rect(0, ground, W, H, v(0))
    for x in range(0, W, 5):
        s.px(x, ground, v(1))
    return s


# ----------------------------------------------------------------------------------------------- R0
def r0_far() -> Study:
    """Overcast night over Lychgate: cloud bands, mossy hills with yews, a far chapel with bell-cote."""
    s = Study(opaque=True)
    s.gradient(0, 200, 0.0, 1.0)
    s.gradient(201, 260, 1.0, 2.0)
    s.rect(0, 261, W, H, v(2))
    for y, x0, length in ((40, 60, 180), (52, 120, 140), (78, 380, 210), (90, 430, 120), (118, 10, 160), (126, 560, 140)):
        s.rect(x0, y, x0 + length, y + 3, v(1))  # cloud bands (N1 on dithered sky)
        s.hline(x0 + 8, x0 + length - 12, y - 1, v(1.5))
    # Rolling hills: back ridge (N2-ish moss) and front ridge (M0) as sine sums with period 640.
    for band, base, amp, phase in ((1.5, 250, 16, 0.0), (2, 280, 12, 1.7)):
        pts = [(0.0, float(H))]
        for x in range(0, W + 1, 4):
            y = base - amp * math.sin(2 * math.pi * x / W + phase) - amp * 0.5 * math.sin(6 * math.pi * x / W + phase)
            pts.append((float(x), y))
        pts.append((float(W), float(H)))
        s.poly(pts, v(band))
    # Yews (rounded flame shapes) on the back ridge.
    for x, h in ((40, 26), (58, 34), (230, 30), (420, 24), (436, 30), (600, 28)):
        y = 250 - 16 * math.sin(2 * math.pi * x / W) - 8
        s.ellipse(x - 7, y - h, x + 7, y, v(1))
        s.poly([(x - 4, y - h + 2), (x, y - h - 8), (x + 4, y - h + 2)], v(1))
    # Far chapel: steep roof, bell-cote (no religious symbol), one warm-less lit slit.
    cx, by = 300, 236
    s.rect(cx - 30, by - 22, cx + 30, by + 8, v(1))
    s.poly([(cx - 34, by - 22), (cx, by - 50), (cx + 34, by - 22)], v(1))
    s.rect(cx + 18, by - 62, cx + 26, by - 30, v(1))
    s.poly([(cx + 16, by - 62), (cx + 22, by - 72), (cx + 28, by - 62)], v(1))
    s.poly(opening(cx, by - 8, 3, by + 2), v(2))
    s.poly(opening(cx + 22, by - 52, 2, by - 46), v(2))
    return s


def r0_mid() -> Study:
    """Lychgate roofs on posts, mossy boundary wall with iron railing, yews; sky transparent."""
    s = Study(opaque=False)
    floor = 296
    wall_top = floor - 34
    s.rect(0, wall_top, W, floor, v(2))  # boundary wall
    s.rect(0, wall_top - 3, W, wall_top, v(3))  # moss cap (M0 band)
    for x in range(0, W, 8):
        s.px(x, wall_top + 1, v(3))
        if x % 32 == 0:
            s.px(x, wall_top + 2, v(3))
    for y in range(wall_top + 8, floor, 9):  # coursing lines
        s.hline(0, W, y, v(1))
    for x in range(0, W, 8):  # railing on the wall
        s.rect(x, wall_top - 26, x, wall_top - 3, v(1))
        s.px(x, wall_top - 27, v(1))
    s.hline(0, W, wall_top - 20, v(1))
    # Two lychgates: steep shingled roof on four posts, open passage.
    for gx in (150, 470):
        s.rect(gx - 36, floor - 92, gx - 30, floor, v(2))
        s.rect(gx + 30, floor - 92, gx + 36, floor, v(2))
        s.rect(gx + 33, floor - 92, gx + 36, floor, v(1))
        s.rect(gx - 29, wall_top - 30, gx + 29, floor, v(1))  # passage into the dark churchyard
        s.rect(gx - 29, floor - 6, gx + 29, floor, v(2))
        s.rect(gx - 40, floor - 96, gx + 40, floor - 90, v(2))  # tie beam
        s.poly([(gx - 58, floor - 88), (gx, floor - 146), (gx + 58, floor - 88)], v(2))
        s.poly([(gx - 58, floor - 88), (gx, floor - 146), (gx + 4, floor - 142), (gx - 50, floor - 88)], v(3.6))  # lit pitch (S0)
        for k in range(6):  # shingle hatching on the shadow pitch
            y = floor - 136 + k * 8
            half = (y - (floor - 146)) * 58 / 58
            s.hline(int(gx + 6), int(gx + half - 2), y, v(1))
        s.rect(gx - 2, floor - 156, gx + 2, floor - 146, v(2))  # ridge finial (plain post)
        s.hatch(v(2), v(1), floor - 86, floor - 2, spacing=3, x_ranges=[(gx + 30, gx + 36)])
    for x, h in ((40, 70), (300, 84), (330, 64), (600, 76)):  # yews behind the wall
        s.ellipse(x - 14, wall_top - h, x + 14, wall_top + 4, v(1))
        s.poly([(x - 9, wall_top - h + 6), (x, wall_top - h - 14), (x + 9, wall_top - h + 6)], v(1))
    s.rect(0, floor + 1, W, H, v(1))
    return s


def r0_near() -> Study:
    """Leaning headstones and fence posts drowned in low ground fog (fog = ordered-alpha dither)."""
    s = Study(opaque=False)
    ground = 322
    for x, w, h, tilt in ((20, 16, 30, 3), (140, 20, 24, -2), (250, 14, 34, 4), (390, 18, 28, -3), (520, 16, 32, 2)):
        s.poly([(x, ground), (x + tilt, ground - h + 6), (x + w / 2 + tilt, ground - h), (x + w + tilt, ground - h + 6),
                (x + w, ground)], v(0))
        s.px(x + int(w / 2) + tilt, ground - h + 1, v(1))
    for x in (90, 96, 102, 330, 336, 342, 348, 600, 606):  # broken railing stubs
        s.rect(x, ground - 22, x + 1, ground, v(0))
        s.poly([(x - 1, ground - 22), (x + 0.5, ground - 27), (x + 2, ground - 22)], v(0))
    s.rect(0, ground, W, H, v(0))
    # Low fog: rising mist band, S1 core fading upward through checker/Bayer alpha.
    px = s.img.load()
    bayer = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))
    for y in range(280, H):
        for x in range(W):
            wave = 6 * math.sin(2 * math.pi * x / W * 3) + 4 * math.sin(2 * math.pi * x / W * 7 + 1.3)
            depth = (y - (300 + wave)) / 40.0  # 0 at the fog top, 1 deep inside
            if depth <= 0:
                continue
            coverage = min(0.5, depth * 0.8)  # never solid: the ground and gameplay stay readable
            if (bayer[y % 4][x % 4] + 0.5) / 16.0 >= coverage:
                continue
            px[x, y] = (v(4), v(4), v(4), 255)
    return s


STUDIES: dict[str, tuple[Callable[[], Study], list[str], str]] = {
    "r1_bg_far": (r1_far, ["N0", "N1", "N2", "S3", "S4", "S5"], "bayer4"),
    "r1_bg_mid": (r1_mid, ["N0", "N1", "N2", "N3", "S0", "S1"], "bayer4"),
    "r1_bg_near": (r1_near, ["N0", "N1", "N2", "N3", "S0", "S1"], "none"),
    "r0_bg_far": (r0_far, ["N0", "N1", "N2", "M0", "S0", "S1"], "bayer4"),
    "r0_bg_mid": (r0_mid, ["N0", "N1", "N2", "M0", "S0", "S1"], "none"),
    "r0_bg_near": (r0_near, ["N0", "N1", "N2", "M0", "S0", "S1"], "none"),
}


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--force", action="store_true", help="Overwrite existing sources (destroys hand edits)")
    parser.add_argument("--only", help="Comma-separated asset names to (re)generate")
    args = parser.parse_args(argv)
    only: set[str] | None = {n.strip() for n in args.only.split(",")} if args.only else None

    def allowed(name: str, path: Path) -> bool:
        if only is not None and name not in only:
            return False
        if path.exists() and not args.force:
            print(f"[skip] {path.relative_to(GAME_ROOT)} exists (use --force)")
            return False
        return True

    for name, (w, h, fn) in R0_TILES.items():
        path = TILES_SRC / f"{name}.pxt"
        if not allowed(name, path):
            continue
        rows = fn()
        asset = PxtAsset(name=name, width=w, height=h, palette_name="vesper32", tags=["tile", "r0"], frames=[rows], asset_type="tile")
        write_pxt(asset, path)
        print(f"[ok] {path.relative_to(GAME_ROOT)}")

    BG_SRC.mkdir(parents=True, exist_ok=True)
    for name, (fn, colors, dither) in STUDIES.items():
        path = BG_SRC / f"{name}.png"
        if not allowed(name, path):
            continue
        fn().img.save(path)
        spec = {"colors": colors, "dither": dither, "tags": ["parallax_layer", name.split("_")[0]]}
        (BG_SRC / f"{name}.json").write_text(json.dumps(spec, indent=1) + "\n", encoding="utf-8")
        print(f"[ok] {path.relative_to(GAME_ROOT)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
