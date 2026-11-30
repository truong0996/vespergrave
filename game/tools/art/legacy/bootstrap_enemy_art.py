"""ONE-OFF bootstrap for M6 Task 3 (part 1): the six slice enemies without Golden art.

Draws Gloam Crow, Reliquary Pilgrim, Weeping Statue, Coffin Crawler, Censer Bearer and Gloam Rat as
`.pxt` animation strips in `assets/_src/enemies/` (Gutterling + Lychgate Guard keep their Golden strips).
All sprites face RIGHT (the game flips `visual.scale.x` with `facing`), feet on row H-3, N0 outline added
by `Cv.outline()`.

After the first run the `.pxt` files are the source of truth (D-062): edit by hand, then run
`tools/art/build_assets.py`. Re-running this script OVERWRITES hand edits (it refuses without --force).

    python3 game/tools/art/legacy/bootstrap_enemy_art.py [--force]
"""

from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from enemy_draw import Cv, auto_foot, write_strip  # noqa: E402

GAME_ROOT: Path = Path(__file__).resolve().parents[3]
OUT: Path = GAME_ROOT / "assets" / "_src" / "enemies"
TAGS: str = "enemy, gloam, character"


# ---------------------------------------------------------------------------------------------------
# Gloam Crow 20x16  (colors: 0 p q r s x)
# ---------------------------------------------------------------------------------------------------
def crow(wing: str = "mid", puffed: bool = False, dive: bool = False, dy: int = 0) -> Cv:
    c = Cv(22, 16)
    by: int = 8 + dy
    if dive:
        c.poly([(1, by - 3), (7, by), (7, by + 3), (3, by + 1)], "p")  # tail up-left
        c.ell(10, by + 1, 5.5, 3.0, "q")
        c.ell(15, by + 2, 2.6, 2.4, "q")
        c.poly([(17.5, by + 1.5), (21, by + 3.5), (17.5, by + 4.5)], "x")
        c.px(15, by + 1, "s")
        c.poly([(9, by - 1), (13, by - 1), (3, by - 4), (2, by - 2)], "r")  # swept-back wing
        c.px(10, by - 2, "q")
        return c.outline()
    c.poly([(2, by + 1), (7, by - 1), (7, by + 3), (3, by + 3)], "p")  # tail
    rx, ry = (6.0, 4.2) if puffed else (5.5, 3.4)
    c.ell(10, by, rx, ry, "q")
    c.ell(10, by - 1, rx - 1.2, ry - 1.6, "r")
    c.ell(15, by - 2, 2.8, 2.6, "q")
    c.poly([(17.5, by - 2.5), (21, by - 1), (17.5, by)], "x")
    c.px(15, by - 3, "s")
    if puffed:
        for x in (6, 8, 10, 12):  # ruffled neck/back feathers
            c.px(x, by - 5, "r")
            c.px(x, by - 6, "r" if x % 4 == 0 else "q")
    tips: dict[str, tuple[int, int]] = {"up": (9, 2), "mid": (4, by - 3), "down": (6, 14)}
    tx, ty = tips.get(wing, tips["mid"])
    c.poly([(7, by - 2), (13, by - 2), (tx + 2, ty), (tx - 2, ty + (1 if wing != "down" else -1))], "r")
    c.line(8, by - 2, tx, ty, "q")
    c.px(12, by + 3, "x")  # claw
    c.px(9, by + 4, "x")
    return c.outline()


# ---------------------------------------------------------------------------------------------------
# Reliquary Pilgrim 28x32  (colors: 0 q s w x c d y)
# ---------------------------------------------------------------------------------------------------
def pilgrim(phase: int = 0, box: str = "front", lean: int = 0) -> Cv:
    c = Cv(28, 32)
    bob: int = 1 if phase in (-1, 1) else 0
    # feet
    c.rect(8 + phase, 28, 11 + phase, 29, "w")
    c.rect(13 - phase, 28, 16 - phase, 29, "w")
    # robe
    top: int = 13 + bob
    c.poly([(8 + lean, top), (17 + lean, top), (19, 28), (6, 28)], "x")
    c.poly([(6, 28), (9 + lean, top), (11 + lean, top), (10, 28)], "w")
    for fx in (12, 15):
        c.line(fx, top + 5, fx - 1, 27, "w")
    c.rect(7, 27, 18, 28, "w")
    # hood + face void + gloam flame
    hx: int = 12 + lean
    c.ell(hx, 9 + bob, 4.2, 4.6, "q")
    c.ell(hx + 1.5, 9.5 + bob, 2.2, 2.6, "0")
    c.px(hx + 2, 9 + bob, "s")
    c.px(hx, 4 + bob, "q")
    c.stamp([".s.", "sqs", ".q."], hx - 1, 1 + bob)
    # reliquary box (the shield)
    if box == "front":
        bx, by = 16 + lean, 13 + bob
    elif box == "raised":
        bx, by = 15, 4
    else:  # slam
        bx, by = 18, 20
    c.poly([(bx - 0.5, by), (bx + 3, by - 3), (bx + 6.5, by)], "d")
    c.rect(bx, by, bx + 6, by + 10, "c")
    c.rect(bx, by, bx + 6, by, "d")
    c.rect(bx, by, bx, by + 10, "d")
    c.rect(bx + 2, by + 3, bx + 4, by + 7, "y")
    c.rect(bx + 3, by + 3, bx + 3, by + 7, "w")
    c.rect(bx, by + 10, bx + 6, by + 10, "w")
    # arm
    if box == "raised":
        c.line(14, 14 + bob, bx + 2, by + 10, "x")
        c.line(15, 15 + bob, bx + 4, by + 10, "w")
    elif box == "slam":
        c.line(15 + lean, 15, bx + 1, by + 3, "x")
    else:
        c.line(14, 16 + bob, bx + 1, by + 4, "x")
    return c.outline()


# ---------------------------------------------------------------------------------------------------
# Weeping Statue 24x32  (colors: 0 4 5 6 7 8 s m)
# ---------------------------------------------------------------------------------------------------
def statue(mode: str = "dormant", cracks: int = 0, step: int = 0) -> Cv:
    c = Cv(26, 32)
    feet_y: int = 29
    if mode in ("dormant", "crack"):
        c.rect(5, 28, 20, 29, "4")  # plinth
        c.rect(5, 28, 20, 28, "5")
        c.poly([(8, 12), (16, 12), (18, 28), (6, 28)], "6")
        c.poly([(6, 28), (9, 12), (11, 12), (9, 28)], "5")
        c.poly([(16, 12), (17, 12), (18, 28), (16, 28)], "7")
        c.ell(12, 8, 4.6, 5.2, "6")  # hood
        c.ell(12, 8, 4.6, 5.2, "6")
        c.rect(9, 5, 15, 6, "7")
        # hands over the face
        c.poly([(8, 13), (11, 6), (13, 7), (11, 14)], "7")
        c.poly([(16, 13), (13, 6), (11, 7), (13, 14)], "6")
        c.line(9, 14, 11, 8, "8")
        for ty in range(14, 22):
            if ty % 2 == 0:
                c.px(11, ty, "s")  # tear tracks
        for mx, my in ((7, 27), (8, 27), (17, 27), (13, 11)):
            c.px(mx, my, "m")
        if mode == "crack":
            if cracks >= 1:
                c.line(12, 14, 14, 20, "0")
                c.px(11, 9, "s")
            if cracks >= 2:
                c.line(9, 18, 7, 24, "0")
                c.line(14, 20, 16, 25, "0")
                c.px(13, 9, "s")
            if cracks >= 3:
                c.px(11, 8, "s")
                c.px(13, 8, "s")
                c.line(12, 3, 12, 6, "0")
        return c.outline()
    # awake: head up, arms free
    lean: int = 2 if mode == "swipe_wind" else 0
    c.rect(8 + step, 28, 11 + step, 29, "5")
    c.rect(13 - step, 28, 16 - step, 29, "5")
    c.poly([(8 + lean, 11), (17 + lean, 11), (19, 28), (6, 28)], "6")
    c.poly([(6, 28), (9 + lean, 11), (11 + lean, 11), (9, 28)], "5")
    c.ell(12 + lean, 7, 4.2, 4.6, "6")
    c.rect(9 + lean, 4, 15 + lean, 5, "7")
    c.ell(13 + lean, 8, 2.0, 2.4, "5")
    c.px(14 + lean, 8, "s")
    c.px(13 + lean, 8, "s")
    for ty in range(11, 17, 2):
        c.px(14 + lean, ty, "s")
    if mode == "swipe_wind":
        c.line(14, 13, 8, 5, "7", 2)  # arm raised back
    elif mode == "swipe":
        c.line(14, 14, 22, 15, "7", 2)  # arm lashes forward
        c.rect(20, 14, 22, 17, "8")
    else:  # stalk: arms hang and swing
        c.line(15, 13, 17 + step, 22, "7", 2)
        c.line(9, 13, 8 - step, 21, "5", 2)
    for mx, my in ((7, 27), (17, 26)):
        c.px(mx, my, "m")
    return c.outline()


# ---------------------------------------------------------------------------------------------------
# Coffin Crawler 32x20  (colors: 0 w x y c d q s)
# ---------------------------------------------------------------------------------------------------
def crawler(mode: str = "crawl", phase: int = 0, shake: int = 0) -> Cv:
    c = Cv(34, 22)
    ox: int = shake
    ly: int = 17
    legs: list[int] = [8, 13, 20, 25]
    for i, lx in enumerate(legs):
        off: int = phase if i % 2 == 0 else -phase
        if mode == "stunned":
            c.line(lx + ox, 16, lx + ox + (3 if i % 2 else -3), 19, "c")
        else:
            c.line(lx + ox, 16, lx + ox + off, ly + 2, "c")
            c.px(lx + ox + off, ly + 2, "d")
    body = [(5, 6), (29, 6), (30, 16), (4, 16)]
    if mode == "charge":
        body = [(6, 7), (31, 8), (32, 16), (5, 16)]
    c.poly([(x + ox, y) for x, y in body], "x")
    c.rect(4 + ox, 14, 30 + ox, 16, "w")  # shadowed underside
    for px_ in (10, 17, 24):
        c.line(px_ + ox, 8, px_ + ox, 13, "w")
    c.rect(14 + ox, 10, 16 + ox, 11, "d")  # brass handle
    c.rect(20 + ox, 9, 20 + ox, 12, "c")  # cross
    c.rect(19 + ox, 10, 21 + ox, 10, "c")
    if mode in ("crawl", "charge"):
        c.poly([(4 + ox, 6), (8 + ox, 2), (26 + ox, 2), (30 + ox, 6)], "y")
        c.rect(8 + ox, 2, 26 + ox, 2, "y")
        c.px(27 + ox, 9, "s")
        c.px(28 + ox, 9, "q")
    elif mode == "ajar":
        c.poly([(4 + ox, 6), (8 + ox, 2), (26 + ox, 2), (30 + ox, 6)], "y")
        c.rect(6 + ox, 6, 30 + ox, 7, "q")  # gap
        c.px(24 + ox, 6, "s")
        c.px(26 + ox, 6, "s")
        c.px(28 + ox, 6, "s")
    elif mode == "stunned":
        c.rect(5 + ox, 6, 29 + ox, 8, "q")  # open interior
        c.px(22 + ox, 7, "s")
        c.px(26 + ox, 7, "s")
        c.poly([(5 + ox, 6), (3 + ox, 2), (7 + ox, 1), (9 + ox, 5)], "y")  # lid popped up at the back
        c.line(4 + ox, 3, 8 + ox, 2, "x")
    return c.outline()


# ---------------------------------------------------------------------------------------------------
# Censer Bearer 24x32  (colors: 0 q r x y c d s)
# ---------------------------------------------------------------------------------------------------
def censer(censer_xy: tuple[int, int], arm: str = "hold", smoke: int = 0, trail: bool = False) -> Cv:
    c = Cv(28, 32)
    # legs/robe
    c.rect(7, 28, 10, 29, "q")
    c.rect(12, 28, 15, 29, "q")
    c.poly([(7, 11), (13, 11), (16, 28), (5, 28)], "q")
    c.poly([(11, 11), (13, 11), (16, 28), (13, 28)], "r")
    c.line(8, 17, 7, 27, "0")
    # hood and face
    c.ell(10, 8, 4.0, 4.6, "r")
    c.ell(11.5, 8.5, 2.0, 2.4, "0")
    c.px(12, 8, "s")
    c.rect(7, 12, 13, 13, "r")
    # arm + chain + censer
    cx, cy = censer_xy
    if arm == "hold":
        hand = (15, 17)
    elif arm == "back":
        hand = (5, 14)
    else:  # throw
        hand = (19, 12)
    c.line(12, 14, hand[0], hand[1], "y", 2)
    c.line(hand[0], hand[1], cx, cy - 2, "c")
    c.ell(cx, cy + 1, 3.2, 3.0, "d")
    c.rect(cx - 2, cy - 1, cx + 2, cy - 1, "c")
    c.px(cx - 1, cy + 1, "q")
    c.px(cx + 1, cy + 2, "q")
    c.px(cx, cy + 1, "s")
    if smoke:
        c.px(cx, cy - 4, "s")
        c.px(cx + (1 if smoke == 1 else -1), cy - 6, "s")
    if trail:
        c.px(cx - 3, cy + 1, "s")
        c.px(cx - 5, cy + 2, "q")
    return c.outline()


# ---------------------------------------------------------------------------------------------------
# Gloam Rat 18x12  (colors: 0 p q r s)
# ---------------------------------------------------------------------------------------------------
def rat(phase: int = 0) -> Cv:
    c = Cv(18, 12)
    stretch: int = 1 if phase in (1, 2) else 0
    c.line(1, 7 - stretch, 5, 8, "p")  # tail
    c.ell(8, 7, 4.2 + stretch * 0.6, 2.8, "q")
    c.ell(8, 6, 3.0, 1.4, "r")
    c.ell(13, 7, 2.4, 2.0, "q")
    c.px(16, 8, "r")
    c.px(12, 4, "r")
    c.px(14, 4, "r")
    c.px(14, 6, "s")
    for lx, foot in ((6, phase), (11, -phase)):
        c.line(lx, 9, lx + foot, 10, "p")
    return c.outline()


# ---------------------------------------------------------------------------------------------------
def build(force: bool) -> None:
    jobs: list[tuple[str, tuple[int, int], list[Cv], int, bool]] = []

    def add(name: str, frames: list[Cv], fps: int, loop: bool) -> None:
        jobs.append((name, (frames[0].w, frames[0].h), frames, fps, loop))

    add("gloam_crow_fly", [crow("up"), crow("mid"), crow("down"), crow("mid")], 10, True)
    add("gloam_crow_telegraph", [crow("mid", puffed=True), crow("mid", puffed=True, dy=1)], 12, True)
    add("gloam_crow_swoop", [crow(dive=True)], 12, True)

    add("pilgrim_walk", [pilgrim(p) for p in (0, 1, 0, -1)], 8, True)
    add("pilgrim_telegraph", [pilgrim(0, "raised", -1), pilgrim(0, "raised", -1)], 8, True)
    add("pilgrim_slam", [pilgrim(0, "slam", 2), pilgrim(0, "slam", 2)], 8, False)

    add("weeping_statue_dormant", [statue("dormant")], 6, True)
    add("weeping_statue_crack", [statue("crack", 1), statue("crack", 2), statue("crack", 3)], 8, False)
    add("weeping_statue_swipe", [statue("swipe_wind"), statue("swipe")], 10, False)
    add("weeping_statue_stalk", [statue("stalk", step=s) for s in (0, 2, 0, -2)], 6, True)

    add("coffin_crawler_crawl", [crawler("crawl", p) for p in (0, 2, 0, -2)], 8, True)
    add("coffin_crawler_telegraph", [crawler("ajar", 0, s) for s in (0, 1, 0, -1)], 14, True)
    add("coffin_crawler_charge", [crawler("charge", p) for p in (2, -2)], 16, True)
    add("coffin_crawler_stunned", [crawler("stunned", 0, 0), crawler("stunned", 0, 1)], 6, True)

    add("censer_bearer_idle", [censer(xy, "hold", sm) for xy, sm in (((17, 24), 1), ((18, 23), 2), ((17, 24), 1), ((16, 23), 2))], 5, True)
    add("censer_bearer_telegraph", [censer((13, 22), "hold"), censer((6, 22), "back"), censer((5, 16), "back")], 8, False)
    add("censer_bearer_throw", [censer((22, 14), "throw", trail=True), censer((20, 17), "hold")], 12, False)

    add("gloam_rat_run", [rat(p) for p in (0, 1, 0, -1)], 12, True)

    feet: dict[str, tuple[int, int]] = {}  # one foot per enemy (first strip's first frame) so strips line up
    for name, size, frames, fps, loop in jobs:
        key: str = name.rsplit("_", 1)[0]
        feet.setdefault(key, auto_foot(frames[0]))
        path: Path = OUT / f"{name}.pxt"
        if path.exists() and not force:
            print(f"skip (exists): {path.name}")
            continue
        write_strip(path, name, size, frames, asset_type="enemy", tags=TAGS, fps=fps, loop=loop, foot=feet[key])
        print(f"wrote {path.name} ({len(frames)} frames, {size[0]}x{size[1]})")


if __name__ == "__main__":
    build("--force" in sys.argv)
