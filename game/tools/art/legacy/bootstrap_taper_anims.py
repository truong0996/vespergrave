"""ONE-OFF bootstrap for M6 Task 1: compose Taper's full animation set (07 §2) as `.pxt` sources.

Parts (candle head, robe, cape, legs, pricket, smears) are lifted from the approved Golden Set
(`assets/_src/golden/taper_*.pxt`) and posed per frame; a 4-neighbour N0 outline is added afterwards.
`idle` and `attack_side_a` are copied verbatim from the Golden Set.

After the first run the `.pxt` files in `assets/_src/taper/` are the source of truth (D-062): edit them
by hand and run `tools/art/build_assets.py`. Re-running this script OVERWRITES hand edits.

    python3 game/tools/art/legacy/bootstrap_taper_anims.py
"""

from __future__ import annotations

import math
import sys
from dataclasses import dataclass, field
from pathlib import Path

ART_DIR: Path = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ART_DIR))
from palette_lib import Palette, PxtAsset, parse_pxt, write_pxt  # noqa: E402

GAME_ROOT: Path = ART_DIR.parents[1]
GOLDEN_SRC: Path = GAME_ROOT / "assets" / "_src" / "golden"
OUT_SRC: Path = GAME_ROOT / "assets" / "_src" / "taper"

W: int = 32
H: int = 32
T: str = "."
INK: str = "0"

# --- Parts -----------------------------------------------------------------------------------------
# Candle head (Golden Set idle frame 0, outline stripped). Wick tip = local (4, 0).
HEAD_ROWS: list[str] = [
    "....0...",
    "...000..",
    "..00000.",
    "..yzzzz.",
    "..zzzzz.",
    ".yyzzzzy",
    ".yyzzzzy",
    ".yyzzzzy",
    ".wwzzzzy",
    ".wwzzzzz",
    ".wwyyyyy",
    ".ywyyyyw",
    "yyzzzzzy",
    "yyzzzzzy",
]
WICK: tuple[int, int] = (4, 0)
EYE_ROW: dict[str, int] = {"n": 7, "up": 5, "dn": 9, "shut": 8, "hurt": 6}


def head_grid(eye: str = "n") -> list[str]:
    rows: list[str] = list(HEAD_ROWS)
    r: int = EYE_ROW[eye]
    row: list[str] = list(rows[r])
    if eye == "shut":
        row[5], row[6] = "y", "y"
    elif eye == "hurt":
        row[5], row[6] = "0", "y"
        nxt: list[str] = list(rows[r + 1])
        nxt[6] = "0"
        rows[r + 1] = "".join(nxt)
    else:
        row[5], row[6] = "0", "0"
    rows[r] = "".join(row)
    return rows


@dataclass
class Canvas:
    px: list[list[str]] = field(default_factory=lambda: [[T] * W for _ in range(H)])
    owner: list[list[int]] = field(default_factory=lambda: [[-1] * W for _ in range(H)])
    part_id: int = 0

    def begin(self) -> int:
        self.part_id += 1
        return self.part_id

    def put(self, x: int, y: int, ch: str, pid: int) -> None:
        if 0 <= x < W and 0 <= y < H and ch != T:
            self.px[y][x] = ch
            self.owner[y][x] = pid

    def get(self, x: int, y: int) -> str:
        if 0 <= x < W and 0 <= y < H:
            return self.px[y][x]
        return T

    def separate(self, pid: int) -> None:
        """Ink a 1 px line where part `pid` borders pixels of earlier parts (golden leg gap / pricket edge)."""
        marks: list[tuple[int, int]] = []
        for y in range(H):
            for x in range(W):
                if self.owner[y][x] != pid or self.px[y][x] == INK:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < W and 0 <= ny < H and self.owner[ny][nx] not in (-1, pid):
                        marks.append((nx, ny))
        for nx, ny in marks:
            self.px[ny][nx] = INK
            self.owner[ny][nx] = 0

    def outline(self) -> None:
        marks: list[tuple[int, int]] = []
        for y in range(H):
            for x in range(W):
                if self.px[y][x] != T:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    ch: str = self.get(x + dx, y + dy)
                    if ch not in (T, INK):
                        marks.append((x, y))
                        break
        for x, y in marks:
            self.px[y][x] = INK
        for y in range(H):
            for x in range(W):
                if (x in (0, W - 1) or y in (0, H - 1)) and self.px[y][x] != T:
                    self.px[y][x] = INK

    def rows(self) -> list[str]:
        return ["".join(r) for r in self.px]


def stamp(cv: Canvas, grid: list[str], x0: int, y0: int, sep: bool = False) -> None:
    pid: int = cv.begin()
    for dy, row in enumerate(grid):
        for dx, ch in enumerate(row):
            cv.put(x0 + dx, y0 + dy, ch, pid)
    if sep:
        cv.separate(pid)


def spans(cv: Canvas, rows: list[tuple[int, int, int, str]], sep: bool = False) -> None:
    """rows: (y, x0, x1 inclusive, color)."""
    pid: int = cv.begin()
    for y, x0, x1, ch in rows:
        for x in range(min(x0, x1), max(x0, x1) + 1):
            cv.put(x, y, ch, pid)
    if sep:
        cv.separate(pid)


def line_pts(a: tuple[int, int], b: tuple[int, int]) -> list[tuple[int, int]]:
    (x0, y0), (x1, y1) = a, b
    pts: list[tuple[int, int]] = []
    dx, dy = abs(x1 - x0), -abs(y1 - y0)
    sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
    err: int = dx + dy
    while True:
        pts.append((x0, y0))
        if x0 == x1 and y0 == y1:
            return pts
        e2: int = 2 * err
        if e2 >= dy:
            err += dy
            x0 += sx
        if e2 <= dx:
            err += dx
            y0 += sy


def limb(cv: Canvas, pts: list[tuple[int, int]], color: str, foot: str | None, foot_dir: int = 1,
         sep: bool = False, thick: int = 2) -> None:
    """2 px thick leg/arm through joints; optional 3x2 foot at the last joint."""
    pid: int = cv.begin()
    for a, b in zip(pts, pts[1:]):
        vertical: bool = abs(b[1] - a[1]) >= abs(b[0] - a[0])
        for x, y in line_pts(a, b):
            cv.put(x, y, color, pid)
            if thick > 1:
                cv.put(x + 1, y, color, pid) if vertical else cv.put(x, y + 1, color, pid)
    if foot is not None:
        fx, fy = pts[-1]
        for yy in (fy, fy + 1):
            for xx in range(3):
                cv.put(fx + (xx if foot_dir > 0 else 1 - xx), yy, foot, pid)
    if sep:
        cv.separate(pid)


def pricket(cv: Canvas, hand: tuple[int, int], angle_deg: float, length: int = 8, sep: bool = True) -> None:
    """Iron pricket (S7 shaft) from the hand; angle 0 = forward (+x), 90 = up. Hand = W2 pixel."""
    a: float = math.radians(angle_deg)
    tip: tuple[int, int] = (hand[0] + round(math.cos(a) * length), hand[1] - round(math.sin(a) * length))
    pid: int = cv.begin()
    for x, y in line_pts(hand, tip)[1:]:
        cv.put(x, y, "8", pid)
    cv.put(hand[0], hand[1], "y", pid)
    if sep:
        cv.separate(pid)


def smear(cv: Canvas, pivot: tuple[float, float], r_in: float, r_out: float, a0: float, a1: float) -> None:
    """Crescent smear (11 §8): outer band F3, inner band W3; angles in degrees, 0 = +x, 90 = up."""
    pid: int = cv.begin()
    lo, hi = min(a0, a1), max(a0, a1)
    for y in range(H):
        for x in range(W):
            dx, dy = x + 0.5 - pivot[0], -(y + 0.5 - pivot[1])
            r: float = math.hypot(dx, dy)
            ang: float = math.degrees(math.atan2(dy, dx))
            if ang < lo - 1e-6:
                ang += 360.0
            if not (lo <= ang <= hi and r_in <= r <= r_out):
                continue
            # taper the crescent: thin at the start of the swing, full at the end
            t: float = (ang - lo) / max(hi - lo, 1.0)
            if a0 > a1:
                t = 1.0 - t
            if r > r_in + (r_out - r_in) * (0.35 + 0.65 * t) + 0.01:
                continue
            cv.put(x, y, "i" if r >= (r_in + r_out) * 0.5 else "z", pid)
    cv.separate(pid)


# --- Body pose ---------------------------------------------------------------------------------------
@dataclass
class Pose:
    dx: int = 0  # whole-body shift
    dy: int = 0
    head: tuple[int, int] = (0, 0)  # head offset relative to body
    eye: str = "n"
    lean: int = 0  # robe top shift (+ = forward)
    robe_h: int = 7  # robe rows (neck -> hip)
    cape: str = "hang"
    cape_phase: int = 0
    legs: tuple[list[tuple[int, int]], list[tuple[int, int]]] | None = None  # (back, front), hip-relative
    feet: tuple[int, int] = (1, 1)  # foot direction per leg (0 = no foot)
    arm: list[tuple[int, int]] | None = None  # visible sleeve joints, absolute
    hand: tuple[int, int] | None = (20, 22)
    pricket_angle: float | None = 60.0
    pricket_len: int = 7
    smear: tuple | None = None
    smear_first: bool = False
    extras: list[tuple[int, int, str]] = field(default_factory=list)  # loose pixels (ash, wax drips)


NECK_Y: int = 17
STAND_LEGS: tuple[list[tuple[int, int]], list[tuple[int, int]]] = (
    [(13, 23), (13, 28)],
    [(16, 23), (16, 28)],
)


def cape_rows(kind: str, phase: int, top: int, back_x: int, robe_h: int) -> list[tuple[int, int, int, str]]:
    """Mourning shroud behind the robe (N2). `back_x` = robe's back edge column."""
    rows: list[tuple[int, int, int, str]] = []
    if kind == "hang":
        for i in range(robe_h + 2):
            w: int = 2 if i < 4 else 3
            x1: int = back_x - 1 if i < robe_h else back_x - 2
            rows.append((top + i, x1 - w + 1 + (1 if i >= robe_h else 0), x1, "2"))
    elif kind == "trail":  # running / dashing: streams back, flutters
        for i in range(robe_h + 1):
            spread: int = 2 + i // 2 + (1 if (i + phase) % 3 == 0 else 0)
            x1 = back_x - 1 - (1 if i > robe_h - 2 else 0)
            rows.append((top + i, x1 - spread + 1, x1, "2"))
    elif kind == "stream":  # dash: long horizontal
        for i in range(robe_h - 1):
            spread = 5 + i - (1 if (i + phase) % 2 else 0)
            rows.append((top + 1 + i, back_x - spread, back_x - 1, "2"))
    elif kind == "up":  # falling: blows upward behind the head
        for i in range(-3 + phase, robe_h - 1):
            w = 2 + (1 if i < 1 else 0)
            rows.append((top + i, back_x - w - (1 if i < 0 else 0), back_x - 1, "2"))
    elif kind == "float":  # apex: drifts horizontally
        for i in range(robe_h - 1):
            spread = 3 + (2 if i in (1, 2) else 1) + (1 if (i + phase) % 2 else 0)
            rows.append((top + i, back_x - spread, back_x - 1, "2"))
    elif kind == "spread":  # glide (Ash Wings): held wide like a wing, above the shoulders
        lift: int = phase
        rows.append((top - 2 + lift, back_x - 6, back_x - 3, "5"))
        rows.append((top - 1 + lift, back_x - 9, back_x - 1, "5"))
        rows.append((top + lift, back_x - 11, back_x - 1, "2"))
        rows.append((top + 1 + lift, back_x - 10, back_x - 1, "2"))
        rows.append((top + 2, back_x - 7, back_x - 1, "2"))
        for i in range(3, robe_h):
            rows.append((top + i, back_x - 2, back_x - 1, "2"))
    elif kind == "flare":  # double jump: bursts open downward like a bell (ash wings)
        for i in range(robe_h + 3):
            w = 2 + max(0, i - 2) // (1 + phase)
            rows.append((top + i, back_x - w, back_x - 1, "2"))
    elif kind == "forward":  # skid stop: swings ahead of the body
        for i in range(robe_h + 1):
            rows.append((top + i, back_x - 2 + (1 if i > 3 else 0), back_x - 1 + (1 if i > 4 else 0), "2"))
    elif kind == "pool":  # kneeling: spreads on the floor
        for i in range(robe_h):
            w = 2 if i < robe_h - 2 else 4
            rows.append((top + i, back_x - w, back_x - 1, "2"))
    return rows


def compose(p: Pose) -> Canvas:
    cv: Canvas = Canvas()
    ox, oy = p.dx, p.dy
    top: int = NECK_Y + (7 - p.robe_h) + oy
    hip_y: int = top + p.robe_h - 1
    robe_x: int = 14 + ox
    # robe spans (golden: x14-18 shoulders, widening one px at the hem, back hem steps out)
    robe: list[tuple[int, int, int, str]] = []
    for i in range(p.robe_h):
        shift: int = round(p.lean * (1.0 - i / max(p.robe_h - 1, 1)))
        x0, x1 = robe_x + shift, robe_x + 4 + shift
        if i >= p.robe_h - 3:
            x0 -= 1
        if i == p.robe_h - 3:
            x1 += 1
        robe.append((top + i, x0, x1, "5"))
    back_x: int = robe_x + round(p.lean * 0.6)
    spans(cv, cape_rows(p.cape, p.cape_phase, top, back_x, p.robe_h))
    behind: bool = p.pricket_angle is not None and math.cos(math.radians(p.pricket_angle)) < -0.01
    if behind:  # held behind the back (run trail, wind-ups): drawn under robe/head, golden run style
        if p.arm is not None:
            limb(cv, [(x + ox, y + oy) for x, y in p.arm], "5", None, thick=2)
        pricket(cv, (p.hand[0] + ox, p.hand[1] + oy), p.pricket_angle, p.pricket_len, sep=False)
    if p.smear is not None and p.smear_first:
        smear(cv, *p.smear)
    legs = p.legs if p.legs is not None else STAND_LEGS
    if legs:
        back, front = legs
        shift_y: int = hip_y - 22
        b = [(x + ox, y + shift_y) for x, y in back]
        f = [(x + ox, y + shift_y) for x, y in front]
        limb(cv, b, "y", "w" if p.feet[0] else None, p.feet[0] or 1)
        limb(cv, f, "z", "y" if p.feet[1] else None, p.feet[1] or 1, sep=True)
    spans(cv, robe)
    # shoulder highlight (golden row 17, x19)
    cv.put(robe_x + 5 + p.lean, top, "y", cv.part_id)
    hx: int = 12 + ox + p.lean + p.head[0]
    hy: int = 3 + oy + (7 - p.robe_h) + p.head[1]
    stamp(cv, head_grid(p.eye), hx, hy)
    if p.arm is not None and not behind:
        limb(cv, [(x + ox, y + oy) for x, y in p.arm], "5", None, sep=True, thick=2)
    if behind:
        pass
    elif p.hand is not None and p.pricket_angle is not None:
        pricket(cv, (p.hand[0] + ox, p.hand[1] + oy), p.pricket_angle, p.pricket_len)
    elif p.hand is not None:
        stamp(cv, ["y"], p.hand[0] + ox, p.hand[1] + oy)
    if p.smear is not None and not p.smear_first:
        smear(cv, *p.smear)
    pid = cv.begin()
    for x, y, ch in p.extras:
        cv.put(x + ox, y + oy, ch, pid)
    cv.outline()
    cv.wick = (hx + WICK[0], hy + WICK[1])  # type: ignore[attr-defined]
    return cv


# --- Frame helpers ------------------------------------------------------------------------------------
def rotate(rows: list[str], quarter_turns: int) -> list[str]:
    g: list[str] = rows
    for _ in range(quarter_turns % 4):
        g = ["".join(g[H - 1 - y][x] for y in range(H)) for x in range(W)]
    return g


def find_wick(rows: list[str]) -> tuple[int, int]:
    """Topmost ink pixel of the charred wick cap (golden pattern 0 / 000)."""
    for y in range(H - 1):
        for x in range(1, W - 1):
            if rows[y][x] == INK and rows[y + 1][x - 1 : x + 2] == "000":
                return (x, y)
    return (16, 3)


def melt(rows: list[str], amount: float) -> list[str]:
    """Death melt: squash every column toward the floor and spread a wax puddle (no gore, 11 §8)."""
    floor_y: int = 30
    # strip the old outline, squash all rows together, then re-outline (keeps shapes coherent)
    body: list[str] = ["".join(T if ch == INK else ch for ch in r) for r in rows]
    used: list[int] = [y for y in range(H) if body[y].strip(T)]
    y0, y1 = used[0], min(used[-1], floor_y)
    src_h: int = y1 - y0 + 1
    keep: int = max(2, round(src_h * (1.0 - amount)))
    out: list[list[str]] = [[T] * W for _ in range(H)]
    for k in range(keep):
        sy: int = y0 + round(k * (src_h - 1) / max(keep - 1, 1))
        for x in range(W):
            if body[sy][x] != T:
                out[floor_y - keep + 1 + k][x] = body[sy][x]
    # widening puddle at the base
    half: int = 4 + round(amount * 4)
    for x in range(16 - half, 16 + half + 1):
        out[floor_y][x] = "w" if abs(x - 16) >= half - 1 else "y"
    cv: Canvas = Canvas()
    cv.px = out
    cv.outline()
    return cv.rows()


def puddle(rows: list[str], width: int, wick: bool = True, drip: int = 0) -> list[str]:
    out: list[list[str]] = [list(r) for r in rows]
    cx: int = 16
    for x in range(cx - width // 2, cx + width // 2 + 1):
        out[30][x] = "y" if abs(x - cx) < width // 2 - 1 else "w"
        if abs(x - cx) < width // 2 - 2:
            out[29][x] = "z" if abs(x - cx) < 2 else "y"
    if wick:
        out[28][cx] = INK
        out[27][cx + drip] = INK
    cv: Canvas = Canvas()
    cv.px = out
    cv.outline()
    return cv.rows()


@dataclass
class Anim:
    name: str
    fps: int
    loop: bool
    frames: list[list[str]]
    wicks: list[tuple[int, int] | None]
    tags: str = "character, friendly"
    asset_type: str = "character"
    extra: dict[str, str] = field(default_factory=dict)


def frames_of(poses: list[Pose]) -> tuple[list[list[str]], list[tuple[int, int] | None]]:
    frames: list[list[str]] = []
    wicks: list[tuple[int, int] | None] = []
    for p in poses:
        cv = compose(p)
        frames.append(cv.rows())
        wicks.append(cv.wick)  # type: ignore[attr-defined]
    return frames, wicks


def build_anims(palette: Palette) -> list[Anim]:
    anims: list[Anim] = []

    def add(name: str, fps: int, loop: bool, poses: list[Pose]) -> None:
        f, w = frames_of(poses)
        anims.append(Anim(name, fps, loop, f, w))

    gold_idle: PxtAsset = parse_pxt(GOLDEN_SRC / "taper_idle.pxt", palette)
    anims.append(Anim("idle", 12, True, gold_idle.frames, [find_wick(f) for f in gold_idle.frames]))
    gold_atk: PxtAsset = parse_pxt(GOLDEN_SRC / "taper_attack_side.pxt", palette)
    anims.append(Anim("attack_side_a", 22, False, gold_atk.frames, [find_wick(f) for f in gold_atk.frames]))

    # run: 8 distinct stride poses (contact, down, pass, up) x 2, lean +1, cape trails
    run_legs = [
        ([(13, 23), (11, 26), (10, 28)], [(16, 23), (18, 26), (19, 28)]),  # contact
        ([(13, 23), (12, 26), (11, 27)], [(16, 23), (17, 26), (17, 28)]),  # down
        ([(13, 23), (13, 25), (11, 25)], [(16, 23), (16, 26), (15, 28)]),  # pass (back leg kicks up)
        ([(13, 23), (15, 25), (15, 26)], [(16, 23), (14, 26), (13, 28)]),  # up
    ]
    run: list[Pose] = []
    for i in range(8):
        b, f = run_legs[i % 4]
        if i >= 4:  # mirror: swap which limb leads
            b, f = [(x - 3, y) for x, y in f], [(x + 3, y) for x, y in b]
        bob: int = (0, 1, 0, -1)[i % 4]
        run.append(Pose(dy=bob, lean=1, cape="trail", cape_phase=i, legs=(b, f), hand=(12, 21 + (i % 2)),
                        pricket_angle=185.0 - 10 * (i % 2), pricket_len=8))
    add("run", 12, True, run)
    add("run_start", 12, False, [
        Pose(lean=1, dy=1, legs=([(13, 23), (12, 27)], [(16, 23), (17, 26), (17, 28)]), hand=(13, 22),
             pricket_angle=200.0, cape="hang"),
        Pose(lean=2, legs=run_legs[0], hand=(12, 21), pricket_angle=180.0, pricket_len=8, cape="trail"),
    ])
    add("run_stop", 12, False, [
        Pose(lean=-1, dy=1, legs=([(13, 23), (12, 27)], [(16, 23), (19, 26), (20, 28)]), cape="forward",
             hand=(19, 22), pricket_angle=150.0),
        Pose(lean=-1, dy=1, legs=([(13, 23), (13, 28)], [(16, 23), (18, 26), (18, 28)]), cape="forward",
             hand=(20, 22), pricket_angle=110.0),
        Pose(legs=STAND_LEGS, cape="hang"),
    ])

    tuck = ([(13, 23), (12, 25), (13, 27)], [(16, 23), (18, 24), (17, 26)])
    add("jump_up", 12, True, [
        Pose(legs=([(13, 23), (12, 27), (11, 29)], [(16, 23), (18, 25), (17, 27)]), cape="hang",
             hand=(13, 21), pricket_angle=210.0),
        Pose(legs=tuck, cape="hang", hand=(13, 21), pricket_angle=215.0),
    ])
    add("jump_apex", 12, True, [
        Pose(legs=([(13, 23), (12, 26), (12, 27)], [(16, 23), (17, 25), (17, 27)]), cape="float", cape_phase=0,
             hand=(20, 21), pricket_angle=10.0),
        Pose(legs=([(13, 23), (12, 26), (12, 27)], [(16, 23), (17, 25), (17, 27)]), cape="float", cape_phase=1,
             hand=(20, 21), pricket_angle=10.0),
    ])
    fall_legs = ([(13, 23), (12, 26), (12, 28)], [(16, 23), (17, 26), (17, 28)])
    add("jump_fall", 12, True, [
        Pose(legs=fall_legs, cape="up", cape_phase=0, hand=(20, 20), pricket_angle=30.0),
        Pose(legs=fall_legs, cape="up", cape_phase=1, hand=(20, 20), pricket_angle=30.0),
    ])
    add("land", 12, False, [
        Pose(dy=3, robe_h=6, legs=([(13, 23), (11, 25), (12, 26)], [(16, 23), (18, 25), (18, 26)]), cape="pool",
             hand=(19, 22), pricket_angle=-20.0),
        Pose(dy=1, legs=([(13, 23), (12, 26), (12, 28)], [(16, 23), (17, 26), (17, 28)]), cape="hang"),
        Pose(legs=STAND_LEGS, cape="hang"),
    ])

    dash_legs = ([(13, 23), (10, 25), (8, 25)], [(16, 23), (14, 26), (12, 27)])
    add("dash", 20, False, [
        Pose(lean=-1, dy=1, legs=([(13, 23), (12, 27)], [(16, 23), (17, 26), (17, 28)]), cape="hang",
             hand=(13, 22), pricket_angle=200.0),
        Pose(lean=3, dy=1, legs=dash_legs, feet=(-1, -1), cape="stream", cape_phase=0, hand=(13, 21),
             pricket_angle=180.0, pricket_len=9),
        Pose(lean=3, dy=1, legs=dash_legs, feet=(-1, -1), cape="stream", cape_phase=1, hand=(13, 21),
             pricket_angle=180.0, pricket_len=9),
        Pose(lean=1, legs=run_legs[0], cape="trail", hand=(12, 21), pricket_angle=180.0, pricket_len=8),
    ])

    # wall slide: drawn with the wall on Taper's FRONT (+x); hand braced on the wall, cape blown up
    wall_legs = ([(13, 23), (15, 25), (16, 27)], [(16, 23), (19, 24), (19, 27)])
    add("wall_slide", 12, True, [
        Pose(lean=0, legs=wall_legs, feet=(1, 0), cape="up", cape_phase=0, arm=[(19, 18), (21, 15)],
             hand=(22, 14), pricket_angle=None, eye="dn"),
        Pose(lean=0, legs=wall_legs, feet=(1, 0), cape="up", cape_phase=1, arm=[(19, 18), (21, 15)],
             hand=(22, 14), pricket_angle=None, eye="dn"),
    ])
    add("wall_jump", 12, False, [
        Pose(dx=1, lean=-1, legs=([(13, 23), (15, 25), (17, 25)], [(16, 23), (19, 24), (21, 23)]), feet=(1, 1),
             cape="hang", hand=(13, 22), pricket_angle=230.0),
        Pose(lean=2, legs=([(13, 23), (10, 26), (9, 28)], [(16, 23), (17, 26), (16, 28)]), cape="trail",
             hand=(12, 21), pricket_angle=180.0, pricket_len=8),
        Pose(lean=1, legs=tuck, cape="float", hand=(20, 21), pricket_angle=20.0),
    ])

    add("glide", 12, True, [
        Pose(legs=fall_legs, cape="spread", cape_phase=0, hand=(20, 21), pricket_angle=-30.0),
        Pose(legs=fall_legs, cape="spread", cape_phase=1, hand=(20, 21), pricket_angle=-30.0),
        Pose(legs=fall_legs, cape="spread", cape_phase=0, hand=(20, 22), pricket_angle=-35.0),
    ])
    # double jump (Ash Wings): shroud bursts open like a bell, ash (S2) puffs below the feet
    add("double_jump", 16, False, [
        Pose(dy=-2, legs=tuck, cape="flare", cape_phase=0, hand=(20, 20), pricket_angle=-40.0,
             extras=[(9, 29, "6"), (10, 29, "6"), (14, 30, "6"), (19, 29, "6"), (20, 29, "6")]),
        Pose(dy=-2, legs=tuck, cape="flare", cape_phase=1, hand=(20, 20), pricket_angle=-40.0,
             extras=[(7, 30, "6"), (12, 30, "6"), (16, 29, "6"), (22, 30, "6")]),
        Pose(dy=-1, legs=([(13, 23), (12, 26), (12, 27)], [(16, 23), (17, 25), (17, 27)]), cape="hang",
             hand=(20, 21), pricket_angle=-20.0, extras=[(6, 30, "6"), (23, 30, "6")]),
        Pose(legs=fall_legs, cape="float", hand=(20, 21), pricket_angle=0.0),
    ])

    # attack B: overhead backhand (pricket raised behind -> smear over the top -> low thrust -> recover)
    add("attack_side_b", 22, False, [
        Pose(lean=-1, legs=([(13, 23), (12, 28)], [(16, 23), (17, 26), (17, 28)]), arm=[(15, 18), (13, 15)],
             hand=(12, 14), pricket_angle=140.0, pricket_len=7),
        Pose(lean=1, legs=run_legs[0], arm=[(18, 18), (21, 16)], hand=(22, 16), pricket_angle=-15.0,
             pricket_len=7, smear=((19.0, 20.0), 8.0, 13.0, 80.0, -40.0)),
        Pose(lean=2, legs=run_legs[0], hand=(22, 21), pricket_angle=-20.0, pricket_len=8),
        Pose(lean=0, legs=STAND_LEGS, hand=(20, 22), pricket_angle=-35.0, pricket_len=6),
    ])
    add("attack_up", 22, False, [
        Pose(dy=1, legs=([(13, 23), (12, 28)], [(16, 23), (17, 28)]), hand=(19, 23), pricket_angle=-10.0),
        Pose(legs=STAND_LEGS, arm=[(18, 18), (20, 12)], hand=(20, 11), pricket_angle=95.0, pricket_len=8,
             smear=((17.0, 13.0), 6.0, 11.0, 10.0, 170.0), smear_first=True),
        Pose(legs=STAND_LEGS, arm=[(18, 18), (19, 12)], hand=(19, 11), pricket_angle=90.0, pricket_len=9),
        Pose(legs=STAND_LEGS, hand=(20, 21), pricket_angle=60.0),
    ])
    pogo_legs = ([(13, 23), (14, 25), (13, 26)], [(16, 23), (18, 24), (18, 26)])
    add("attack_down", 22, False, [
        Pose(dy=-1, legs=pogo_legs, feet=(1, 1), arm=[(18, 17), (20, 12)], hand=(20, 11), pricket_angle=80.0,
             pricket_len=6),
        Pose(dy=-1, legs=pogo_legs, feet=(1, 1), hand=(20, 18), pricket_angle=-90.0, pricket_len=11,
             smear=((20.0, 21.0), 5.0, 10.0, -150.0, -30.0), smear_first=True),
        Pose(dy=-1, legs=pogo_legs, feet=(1, 1), hand=(20, 18), pricket_angle=-90.0, pricket_len=11),
        Pose(legs=tuck, hand=(20, 21), pricket_angle=-60.0, pricket_len=7),
    ])

    kneel_legs = ([(13, 23), (12, 25), (10, 26)], [(16, 23), (19, 23), (19, 26)])
    remelt: list[Pose] = []
    for i in range(6):
        remelt.append(Pose(dy=3, robe_h=6, eye="shut", legs=kneel_legs, feet=(-1, 1), cape="pool",
                           arm=[(18, 18), (19, 16)], hand=(19, 15 + (1 if i % 3 == 2 else 0)), pricket_angle=None,
                           extras=[(16, 19 + i, "z"), (16, 18 + i, "z")] if i < 5 else [(16, 24, "z")]))
    add("remelt", 12, True, remelt)
    add("remelt_end", 12, False, [
        Pose(dy=2, robe_h=6, legs=kneel_legs, feet=(-1, 1), cape="pool", hand=(20, 22), pricket_angle=20.0),
        Pose(dy=1, legs=([(13, 23), (12, 26), (12, 28)], [(16, 23), (17, 26), (17, 28)]), cape="hang"),
        Pose(legs=STAND_LEGS, cape="hang"),
    ])
    add("cast", 20, False, [
        Pose(lean=-1, legs=STAND_LEGS, arm=[(15, 18), (13, 16)], hand=(12, 15), pricket_angle=160.0, pricket_len=6),
        Pose(lean=-1, legs=STAND_LEGS, arm=[(15, 18), (13, 16)], hand=(12, 15), pricket_angle=165.0, pricket_len=6),
        Pose(lean=2, legs=run_legs[0], arm=[(19, 18), (23, 18)], hand=(24, 18), pricket_angle=0.0, pricket_len=6),
        Pose(lean=2, legs=run_legs[0], arm=[(19, 18), (23, 18)], hand=(24, 18), pricket_angle=0.0, pricket_len=6),
        Pose(lean=0, legs=STAND_LEGS, hand=(20, 22), pricket_angle=40.0),
    ])
    add("hurt", 12, False, [
        Pose(dx=-1, lean=-2, head=(-1, 0), eye="hurt", legs=([(13, 23), (11, 27), (11, 28)], [(16, 23), (16, 28)]),
             cape="forward", hand=(19, 21), pricket_angle=120.0),
        Pose(lean=-1, eye="hurt", legs=STAND_LEGS, cape="hang", hand=(20, 22), pricket_angle=80.0),
    ])

    # death (10): stagger, kneel, melt into a wax puddle, wick topples (no gore, 11 §8)
    kneel: Canvas = compose(Pose(dy=3, robe_h=6, eye="shut", legs=kneel_legs, feet=(-1, 1), cape="pool",
                                 hand=(20, 24), pricket_angle=-10.0, pricket_len=6))
    death_poses: list[list[str]] = [
        compose(Pose(dx=-1, lean=-2, head=(-1, 0), eye="hurt", legs=([(13, 23), (11, 27), (11, 28)],
                     [(16, 23), (16, 28)]), cape="forward", hand=(19, 21), pricket_angle=120.0)).rows(),
        compose(Pose(dy=1, eye="shut", legs=([(13, 23), (12, 27), (12, 28)], [(16, 23), (17, 26), (17, 28)]),
                     cape="hang", hand=(20, 23), pricket_angle=-30.0)).rows(),
        kneel.rows(),
    ]
    for amt in (0.25, 0.5, 0.72, 0.88):
        death_poses.append(melt(kneel.rows(), amt))
    death_poses.append(melt(kneel.rows(), 0.95))
    death_poses.append(puddle(["." * W] * H, 15, drip=1))
    death_poses.append(puddle(["." * W] * H, 15, wick=False))
    death_wicks: list[tuple[int, int] | None] = [find_wick(death_poses[0]), find_wick(death_poses[1]), kneel.wick]  # type: ignore[attr-defined]
    death_wicks += [None] * 7
    anims.append(Anim("death", 12, False, death_poses, death_wicks))

    # rest at the Votive Altar: 4 kneel-down frames + 2-frame breathing loop (rest_loop)
    add("rest", 12, False, [
        Pose(dy=1, legs=([(13, 23), (12, 26), (12, 28)], [(16, 23), (17, 26), (17, 28)]), hand=(20, 22),
             pricket_angle=30.0),
        Pose(dy=2, robe_h=6, legs=([(13, 23), (12, 25), (11, 27)], [(16, 23), (18, 24), (18, 27)]), cape="pool",
             hand=(20, 23), pricket_angle=10.0),
        Pose(dy=3, robe_h=6, legs=kneel_legs, feet=(-1, 1), cape="pool", hand=(20, 24), pricket_angle=0.0,
             pricket_len=6),
        Pose(dy=3, robe_h=6, eye="shut", legs=kneel_legs, feet=(-1, 1), cape="pool", hand=(20, 24),
             pricket_angle=0.0, pricket_len=6),
    ])
    add("rest_loop", 4, True, [
        Pose(dy=3, robe_h=6, eye="shut", legs=kneel_legs, feet=(-1, 1), cape="pool", hand=(20, 24),
             pricket_angle=0.0, pricket_len=6),
        Pose(dy=4, robe_h=6, eye="shut", legs=kneel_legs, feet=(-1, 1), cape="pool", hand=(20, 25),
             pricket_angle=0.0, pricket_len=6),
    ])
    add("item_get", 12, False, [
        Pose(dy=2, robe_h=6, legs=([(13, 23), (12, 25), (11, 27)], [(16, 23), (18, 24), (18, 27)]), cape="pool",
             hand=(20, 22), pricket_angle=10.0),
        Pose(legs=STAND_LEGS, arm=[(18, 18), (20, 15)], hand=(20, 14), pricket_angle=80.0, pricket_len=6, eye="up"),
        Pose(legs=STAND_LEGS, arm=[(18, 18), (19, 11)], hand=(19, 10), pricket_angle=90.0, pricket_len=7, eye="up"),
        Pose(dy=-1, legs=([(13, 23), (13, 29)], [(16, 23), (16, 29)]), arm=[(18, 17), (19, 10)], hand=(19, 9),
             pricket_angle=90.0, pricket_len=7, eye="up"),
    ])
    add("look_up", 12, False, [
        Pose(legs=STAND_LEGS, head=(0, 0), eye="up", hand=(20, 22), pricket_angle=60.0),
        Pose(legs=STAND_LEGS, head=(-1, 0), eye="up", lean=-1, hand=(20, 22), pricket_angle=60.0),
    ])
    add("look_down", 12, False, [
        Pose(legs=STAND_LEGS, eye="dn", hand=(20, 22), pricket_angle=60.0),
        Pose(legs=STAND_LEGS, head=(1, 1), eye="dn", lean=1, hand=(20, 22), pricket_angle=60.0),
    ])
    return anims


def build_vfx() -> list[Anim]:
    """parry_flash overlay (3 frames): warm F-ramp burst at the pricket tip (11 §2: parryable = warm)."""
    frames: list[list[str]] = []
    cx, cy = 25, 19
    for i, (r, core) in enumerate(((3, "j"), (5, "i"), (7, "h"))):
        g: list[list[str]] = [[T] * W for _ in range(H)]
        for k in range(8):
            ang: float = math.radians(k * 45 + (22.5 if i == 1 else 0))
            reach: int = r if k % 2 == 0 else r - 2
            for s in range(1 if i < 2 else 3, reach + 1):
                x, y = cx + round(math.cos(ang) * s), cy - round(math.sin(ang) * s)
                if 0 < x < W - 1 and 0 < y < H - 1:
                    g[y][x] = "j" if s <= 1 else ("i" if s <= reach - 1 else "h")
        if i < 2:
            for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
                g[cy + dy][cx + dx] = core
        frames.append(["".join(r_) for r_ in g])
    return [Anim("parry_flash", 24, False, frames, [None] * 3, tags="vfx, friendly, no_outline", asset_type="vfx")]


def anchors_header(wicks: list[tuple[int, int] | None]) -> str:
    return " ".join("-" if w is None else f"{w[0]},{w[1]}" for w in wicks)


def main() -> int:
    palette: Palette = Palette()
    OUT_SRC.mkdir(parents=True, exist_ok=True)
    for a in build_anims(palette) + build_vfx():
        extra: dict[str, str] = {"loop": "true" if a.loop else "false"}
        if any(w is not None for w in a.wicks):
            extra["anchor_flame"] = anchors_header(a.wicks)
        extra.update(a.extra)
        asset = PxtAsset(name=f"taper_{a.name}", width=W, height=H, palette_name=palette.name,
                         tags=[t.strip() for t in a.tags.split(",")], frames=a.frames,
                         asset_type=a.asset_type, fps=a.fps, extra_headers=extra)
        write_pxt(asset, OUT_SRC / f"taper_{a.name}.pxt")
        print(f"taper_{a.name}: {len(a.frames)} frames")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
