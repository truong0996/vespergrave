"""ONE-OFF bootstrap for M6 Task 3 (part 2): Lychgate Sentinel, Snuffer #1, Gravewarden.

Each boss is a posable figure drawn from shapes (`Cv`), exported as animation strips into
`assets/_src/bosses/` (boss limit: 12 colours, 12 §4). All sprites face RIGHT; feet bottom row = H-4.
Strips with a flame/lantern carry `# anchor_flame:` (centre of the Gloam lantern flame per frame) so the
game can place the phase-2 flame overlay.

After the first run the `.pxt` files are the source of truth (D-062): edit by hand, then run
`tools/art/build_assets.py`. Re-running this script OVERWRITES hand edits (it refuses without --force).

    python3 game/tools/art/legacy/bootstrap_boss_art.py [--force]
"""

from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from enemy_draw import Cv, write_strip  # noqa: E402

GAME_ROOT: Path = Path(__file__).resolve().parents[3]
OUT: Path = GAME_ROOT / "assets" / "_src" / "bosses"
TAGS: str = "boss, gloam, character"

Anchor = tuple[int, int] | None


def mace_head(c: Cv, mx: int, my: int, flame: bool) -> None:
    """Lantern-mace head: iron cage, dark glass, Gloam flame, spikes (Sentinel)."""
    c.rect(mx - 3, my - 4, mx + 3, my + 4, "c")
    c.rect(mx - 2, my - 3, mx + 2, my + 3, "p")
    for yy in (my - 4, my + 4):
        c.rect(mx - 3, yy, mx + 3, yy, "d")
    c.rect(mx, my - 3, mx, my + 3, "b")
    if flame:
        c.px(mx, my + 1, "s")
        c.px(mx - 1, my + 1, "r")
        c.px(mx + 1, my + 1, "r")
        c.px(mx, my, "s")
        c.px(mx, my - 1, "r")
    for sx, sy in ((mx - 4, my - 5), (mx + 4, my - 5), (mx - 4, my + 5), (mx + 4, my + 5), (mx, my - 6), (mx, my + 6)):
        c.px(sx, sy, "d")


# ---------------------------------------------------------------------------------------------------
# Lychgate Sentinel 72x64  (colors: 0 4 5 6 7 8 b c d p r s)
# ---------------------------------------------------------------------------------------------------
SENT_CX: int = 26
SENT_GROUND: int = 60


def sentinel(
    *,
    lean: int = 0,
    crouch: int = 0,
    spread: int = 2,
    lift: int = 0,
    dy: int = 0,
    mace: tuple[tuple[int, int], tuple[int, int]] = ((SENT_CX + 11, 38), (SENT_CX + 22, 55)),
    shield: str = "back",
    flame: bool = True,
    head_drop: int = 0,
    dust: bool = False,
) -> tuple[Cv, Anchor]:
    c = Cv(72, 64)
    cx: int = SENT_CX
    top: int = 29 + crouch + dy  # shoulder line
    hip: int = 46 + crouch + dy
    g: int = SENT_GROUND - lift
    # legs (stone-iron greaves) + boots
    for side, base in ((-1, cx - 6 - spread), (1, cx + 6 + spread)):
        bend: int = crouch // 2 * (1 if side > 0 else 0) + (lean if lift == 0 else 0) // 2
        c.poly([(base - 3, hip), (base + 3, hip), (base + 3 + bend, g - 2), (base - 3 + bend, g - 2)], "5" if side < 0 else "6")
        c.rect(base - 4 + bend, g - 2, base + 4 + bend + 1, g, "c")
        c.rect(base - 4 + bend, g - 2, base + 4 + bend + 1, g - 2, "d")
    # shield (rear arm side)
    if shield == "back":
        c.poly([(cx - 20, top + 3), (cx - 10, top + 1), (cx - 10, min(hip + 4, g - 3)), (cx - 15, min(hip + 10, g - 1)), (cx - 20, min(hip + 4, g - 3))], "5")
        c.line(cx - 19, top + 4, cx - 19, min(hip + 3, g - 4), "4")
        c.rect(cx - 17, top + 8, cx - 13, top + 10, "c")
    # torso: breastplate with shoulder pauldrons
    tl: int = lean
    c.poly([(cx - 12 + tl, top), (cx + 12 + tl, top), (cx + 8 + tl, hip + 2), (cx - 8 + tl, hip + 2)], "5")
    c.poly([(cx + 2 + tl, top), (cx + 12 + tl, top), (cx + 8 + tl, hip + 2), (cx + 2 + tl, hip + 2)], "6")
    c.line(cx + tl, top + 3, cx + tl, hip, "4")
    c.rect(cx - 8 + tl, hip - 1, cx + 8 + tl, hip + 2, "b")  # belt
    c.rect(cx - 2 + tl, hip - 1, cx + 2 + tl, hip + 2, "d")
    c.ell(cx - 12 + tl, top + 2, 4.5, 4.0, "6")
    c.ell(cx + 12 + tl, top + 2, 4.5, 4.0, "7")
    c.rect(cx + 9 + tl, top - 1, cx + 14 + tl, top - 1, "8")
    # head: lantern cage with lancet roof (gloam-lit)
    hx: int = cx + tl + head_drop
    hy: int = top - 6 + (head_drop // 2)
    c.rect(hx - 3, top - 3, hx + 3, top - 1, "5")  # gorget
    c.rect(hx - 4, hy - 4, hx + 4, hy + 3, "c")
    c.rect(hx - 3, hy - 3, hx + 3, hy + 2, "p")
    for bx in (hx - 1, hx + 1):
        c.rect(bx, hy - 3, bx, hy + 2, "b")
    c.rect(hx - 4, hy - 4, hx + 4, hy - 4, "d")
    c.rect(hx - 4, hy + 3, hx + 4, hy + 3, "d")
    c.poly([(hx - 5, hy - 4), (hx, hy - 12), (hx + 5, hy - 4)], "c")
    c.line(hx - 4, hy - 5, hx, hy - 11, "d")
    c.px(hx, hy - 13, "d")
    if flame:
        c.px(hx, hy, "s")
        c.px(hx + 1, hy - 1, "s")
        c.px(hx - 1, hy, "r")
        c.px(hx, hy - 1, "r")
        c.px(hx, hy + 1, "r")
    anchor: Anchor = (hx, hy - 1)
    # mace arm + haft
    (hx0, hy0), (mx, my) = mace
    hx0 += lean
    c.line(cx + 10 + tl, top + 3, hx0, hy0, "6", 3)
    c.line(hx0, hy0, mx, my, "b", 2)
    c.line(hx0 + 1, hy0, mx + 1, my, "c")
    c.rect(hx0 - 2, hy0 - 2, hx0 + 2, hy0 + 2, "7")  # gauntlet
    mace_head(c, mx, my, flame)
    # front shield (charge)
    if shield == "front":
        sx: int = cx + 12 + lean
        c.poly([(sx, top + 2), (sx + 8, top + 6), (sx + 8, min(hip + 6, g - 4)), (sx + 3, min(hip + 12, g - 1)), (sx, min(hip + 6, g - 4))], "6")
        c.line(sx + 1, top + 4, sx + 1, min(hip + 6, g - 4), "8")
        c.rect(sx + 3, top + 10, sx + 6, top + 13, "d")
        c.px(sx + 4, top + 11, "p")
    if dust:
        for dx_, dy_ in ((-14, g), (-18, g - 2), (-22, g - 1), (-12, g - 3)):
            c.px(cx + dx_, dy_, "7")
            c.px(cx + dx_ - 1, dy_ + 0, "6")
    return c.outline(), anchor


# ---------------------------------------------------------------------------------------------------
# Snuffer #1  72x44  (colors: 0 1 2 3 y z c d e s q)
# ---------------------------------------------------------------------------------------------------
SN_CX: int = 18
SN_GROUND: int = 40


def snuffer(
    *,
    lean: int = 0,
    crouch: int = 0,
    spread: int = 2,
    dy: int = 0,
    pole: tuple[tuple[int, int], tuple[int, int]] = ((SN_CX + 9, 26), (SN_CX + 9, 6)),
    cone_dir: str = "down",
    coat_flare: int = 0,
    glow: bool = False,
) -> Cv:
    c = Cv(72, 44)
    cx: int = SN_CX
    top: int = 15 + crouch + dy
    hem: int = 36
    g: int = SN_GROUND
    # legs
    for base in (cx - 3 - spread, cx + 3 + spread):
        c.rect(base - 1, hem - 1, base + 1, g - 1, "1")
        c.rect(base - 1, g - 1, base + 3, g, "2")
    # coat (long, lancet silhouette) + flare
    tl: int = lean
    c.poly([(cx - 5 + tl, top), (cx + 5 + tl, top), (cx + 8 + coat_flare, hem), (cx - 9 - coat_flare, hem)], "2")
    c.poly([(cx + 1 + tl, top), (cx + 5 + tl, top), (cx + 8 + coat_flare, hem), (cx + 2, hem)], "3")
    c.poly([(cx - 9 - coat_flare, hem), (cx - 5 + tl, top), (cx - 3 + tl, top), (cx - 5, hem)], "1")
    c.rect(cx - 3 + tl, top + 6, cx + 3 + tl, top + 6, "q")  # sash
    # hood + face
    hx: int = cx + 1 + tl
    hy: int = top - 5
    c.ell(hx, hy, 4.0, 4.6, "1")
    c.poly([(hx - 2, hy - 3), (hx, hy - 8), (hx + 2, hy - 3)], "1")
    c.ell(hx + 2, hy + 0.5, 2.0, 2.4, "0")
    c.px(hx + 3, hy, "s")
    c.rect(hx - 1, hy + 3, hx + 3, hy + 4, "y")  # chin/collar
    # arm and pole
    (px0, py0), (px1, py1) = pole
    px0 += lean
    c.line(cx + 4 + tl, top + 3, px0, py0, "2", 2)
    c.rect(px0 - 1, py0 - 1, px0 + 1, py0 + 1, "z")  # hand
    c.line(px0, py0, px1, py1, "c", 2)
    # the snuffer: bell-shaped cone on the pole end
    if cone_dir == "down":
        c.poly([(px1 - 4, px1 * 0 + py1 + 8), (px1 + 5, py1 + 8), (px1 + 2, py1 - 1), (px1 - 1, py1 - 1)], "d")
        c.rect(px1 - 3, py1 + 6, px1 + 4, py1 + 8, "e")
        c.rect(px1 - 2, py1 + 8, px1 + 3, py1 + 8, "0")
        if glow:
            c.rect(px1 - 1, py1 + 5, px1 + 2, py1 + 6, "s")
    elif cone_dir == "forward":
        c.poly([(px1 - 1, py1 - 4), (px1 - 1, py1 + 5), (px1 + 8, py1 + 3), (px1 + 8, py1 - 2)], "d")
        c.rect(px1 + 6, py1 - 3, px1 + 8, py1 + 4, "e")
        c.line(px1, py1 - 3, px1 + 6, py1 - 1, "e")
    else:  # "up" (wound back behind)
        c.poly([(px1 - 4, py1 - 8), (px1 + 5, py1 - 8), (px1 + 2, py1 + 1), (px1 - 1, py1 + 1)], "d")
        c.rect(px1 - 3, py1 - 8, px1 + 4, py1 - 6, "e")
    return c.outline()


# ---------------------------------------------------------------------------------------------------
# The Gravewarden 96x72  (colors: 0 2 3 4 w x c d 8 s r y)
# ---------------------------------------------------------------------------------------------------
GW_CX: int = 30
GW_GROUND: int = 66


def gravewarden(
    *,
    lean: int = 0,
    crouch: int = 0,
    dy: int = 0,
    sink: int = 0,
    shovel: tuple[tuple[int, int], tuple[int, int]] = ((GW_CX + 12, 46), (GW_CX + 24, 62)),
    lantern: str = "hip",
    clump: tuple[int, int] | None = None,
    stagger: bool = False,
) -> tuple[Cv, Anchor]:
    c = Cv(96, 72)
    cx: int = GW_CX
    g: int = GW_GROUND
    top: int = 28 + crouch + dy  # shoulders
    hip: int = 50 + crouch // 2 + dy
    tl: int = lean
    # legs (heavy, muddy boots)
    for base in (cx - 7, cx + 7):
        c.rect(base - 4, hip, base + 4, g - 2, "4")
        c.rect(base - 5, g - 4, base + 6, g, "w")
        c.rect(base - 5, g - 4, base + 6, g - 4, "x")
    # coat: wide shoulders, hunched
    c.poly([(cx - 15 + tl, top + 2), (cx - 6 + tl, top - 2), (cx + 12 + tl, top), (cx + 15 + tl, top + 4), (cx + 12, hip + 4), (cx - 12, hip + 4)], "2")
    c.poly([(cx + 4 + tl, top), (cx + 12 + tl, top), (cx + 15 + tl, top + 4), (cx + 12, hip + 4), (cx + 4, hip + 4)], "3")
    c.poly([(cx - 15 + tl, top + 2), (cx - 12, hip + 4), (cx - 8, hip + 4), (cx - 9 + tl, top)], "0")
    c.rect(cx - 12, hip, cx + 12, hip + 2, "w")  # belt
    c.rect(cx - 2, hip, cx + 2, hip + 2, "d")
    for fy in (top + 8, top + 14):
        c.line(cx - 10, fy, cx - 4, fy + 3, "0")
    # head: wide-brim hat, void face, Gloam eye
    hx: int = cx + 4 + tl
    hy: int = top - 7
    c.ell(hx, hy + 1, 5.0, 5.0, "3")
    c.ell(hx + 2, hy + 2, 3.2, 3.2, "0")
    c.px(hx + 3, hy + 1, "s")
    c.rect(hx - 10, hy - 3, hx + 11, hy - 2, "2")  # brim
    c.rect(hx - 10, hy - 3, hx + 11, hy - 3, "3")
    c.rect(hx - 4, hy - 8, hx + 4, hy - 3, "2")  # crown
    c.rect(hx - 4, hy - 4, hx + 4, hy - 4, "w")
    c.px(hx + 6, hy - 1, "2")
    # storm lantern
    lx, ly = (cx - 15, hip + 6) if lantern == "hip" else (cx + 14 + tl, top - 18)
    if lantern == "raised":
        c.line(cx + 10 + tl, top + 2, lx, ly + 6, "3", 3)
    c.rect(lx - 3, ly - 4, lx + 3, ly + 5, "d")
    c.rect(lx - 2, ly - 3, lx + 2, ly + 4, "r")
    c.rect(lx - 1, ly - 1, lx + 1, ly + 3, "s")
    c.px(lx, ly - 5, "d")
    c.rect(lx - 2, ly - 5, lx + 2, ly - 5, "c")
    anchor: Anchor = (lx, ly + 1)
    # shovel arm + shovel
    (sx0, sy0), (sx1, sy1) = shovel
    sx0 += lean
    if lantern != "raised":
        c.line(cx + 11 + tl, top + 3, sx0, sy0, "2", 4)
    c.line(sx0, sy0, sx1, sy1, "c", 2)
    c.line(sx0 + 1, sy0, sx1 + 1, sy1, "d")
    c.rect(sx0 - 2, sy0 - 2, sx0 + 2, sy0 + 2, "x")  # gloved hand
    # blade: perpendicular-ish diamond at the haft end
    c.poly([(sx1 - 4, sy1 - 2), (sx1 + 6, sy1 - 3), (sx1 + 7, sy1 + 3), (sx1 - 3, sy1 + 5)], "8")
    c.line(sx1 - 3, sy1 + 4, sx1 + 6, sy1 + 3, "4")
    c.line(sx1 - 3, sy1 - 1, sx1 + 5, sy1 - 2, "y")
    if clump is not None:
        cx2, cy2 = clump
        c.ell(cx2, cy2, 4, 3, "w")
        c.px(cx2 - 1, cy2 - 1, "x")
        c.px(cx2 + 2, cy2 + 1, "0")
    if stagger:
        for ex, ey in ((hx - 6, hy - 10), (hx + 4, hy - 11)):
            c.px(ex, ey, "s")
    if sink:
        for yy in range(g - sink, g + 1):
            for xx in range(0, c.w):
                if c.g[yy][xx] != ".":
                    c.g[yy][xx] = "."
        c.rect(cx - 18, g - sink, cx + 18, g - sink + 2, "w")
        c.rect(cx - 14, g - sink - 1, cx + 14, g - sink - 1, "x")
    return c.outline(), anchor


# ---------------------------------------------------------------------------------------------------
# Pixel pinned to the body's bottom-centre per boss: (cx, ground row + 1 = outline row under the feet).
FOOT: dict[str, tuple[int, int]] = {
    "sentinel": (SENT_CX, SENT_GROUND + 1),
    "snuffer": (18, SN_GROUND + 1),
    "gravewarden": (GW_CX, GW_GROUND + 1),
}


def build(force: bool) -> None:
    S_CX, SG = SENT_CX, SENT_GROUND
    jobs: list[tuple[str, tuple[int, int], list[Cv], int, bool, list[Anchor] | None]] = []

    def add(name: str, frames_anchors: list[tuple[Cv, Anchor]] | list[Cv], fps: int, loop: bool) -> None:
        frames: list[Cv] = []
        anchors: list[Anchor] = []
        has_anchor: bool = False
        for item in frames_anchors:
            if isinstance(item, tuple):
                frames.append(item[0])
                anchors.append(item[1])
                has_anchor = True
            else:
                frames.append(item)
        jobs.append((name, (frames[0].w, frames[0].h), frames, fps, loop, anchors if has_anchor else None))

    # --- Sentinel ---
    add("sentinel_idle", [sentinel(dy=d) for d in (0, 0, 1, 1)], 5, True)
    add("sentinel_slam_telegraph", [
        sentinel(lean=-2, crouch=2, mace=((S_CX + 6, 30), (S_CX + 4, 10))),
        sentinel(lean=-3, crouch=3, mace=((S_CX + 6, 28), (S_CX + 3, 8))),
    ], 8, False)
    add("sentinel_slam", [
        sentinel(lean=3, crouch=3, mace=((S_CX + 13, 38), (S_CX + 32, 52))),
        sentinel(lean=3, crouch=4, mace=((S_CX + 14, 40), (S_CX + 36, 55))),
    ], 12, False)
    add("sentinel_charge_telegraph", [
        sentinel(lean=2, crouch=6, spread=3, shield="front", mace=((S_CX - 6, 42), (S_CX - 18, 53)), dust=d)
        for d in (False, True)
    ], 10, True)
    add("sentinel_charge", [
        sentinel(lean=5, crouch=3, spread=s, shield="front", mace=((S_CX - 6, 40), (S_CX - 19, 52)), dust=True)
        for s in (5, 1)
    ], 14, True)
    add("sentinel_leap_telegraph", [
        sentinel(lean=-3, crouch=8, spread=3, mace=((S_CX - 4, 34), (S_CX - 14, 22))),
        sentinel(lean=-4, crouch=9, spread=3, mace=((S_CX - 4, 35), (S_CX - 15, 23))),
    ], 10, False)
    add("sentinel_leap", [
        sentinel(lean=0, crouch=-2, lift=12, spread=0, mace=((S_CX + 6, 28), (S_CX + 8, 9))),
        sentinel(lean=3, crouch=0, lift=6, spread=2, mace=((S_CX + 10, 34), (S_CX + 18, 50))),
    ], 8, False)
    add("sentinel_stagger", [
        sentinel(lean=-4, crouch=5, head_drop=-3, flame=False, mace=((S_CX + 10, 44), (S_CX + 24, 54))),
        sentinel(lean=-5, crouch=6, head_drop=-4, flame=False, mace=((S_CX + 10, 45), (S_CX + 25, 54))),
    ], 6, True)

    # --- Snuffer ---
    add("snuffer_idle", [snuffer(dy=d) for d in (0, 0, 1, 0)], 6, True)
    add("snuffer_dash", [
        snuffer(lean=6, crouch=4, spread=6, coat_flare=6, pole=((SN_CX + 8, 28), (SN_CX - 10, 24)), cone_dir="up"),
        snuffer(lean=6, crouch=5, spread=3, coat_flare=7, pole=((SN_CX + 8, 28), (SN_CX - 10, 25)), cone_dir="up"),
    ], 14, True)
    add("snuffer_swing_a", [
        snuffer(lean=-2, crouch=2, pole=((SN_CX + 6, 24), (SN_CX - 4, 12)), cone_dir="up"),
        snuffer(lean=4, crouch=3, spread=4, pole=((SN_CX + 14, 24), (SN_CX + 42, 24)), cone_dir="forward"),
        snuffer(lean=3, crouch=3, spread=4, pole=((SN_CX + 14, 25), (SN_CX + 40, 27)), cone_dir="forward"),
    ], 16, False)
    add("snuffer_swing_b", [
        snuffer(lean=-2, crouch=1, pole=((SN_CX + 8, 20), (SN_CX + 8, 11)), cone_dir="up"),
        snuffer(lean=4, crouch=5, spread=4, pole=((SN_CX + 14, 26), (SN_CX + 36, 31)), cone_dir="down"),
        snuffer(lean=3, crouch=5, spread=4, pole=((SN_CX + 14, 27), (SN_CX + 34, 31)), cone_dir="down"),
    ], 16, False)
    add("snuffer_parry_stance", [
        snuffer(lean=-1, crouch=4, spread=3, pole=((SN_CX + 8, 28), (SN_CX + 10, 10)), cone_dir="down", glow=g_)
        for g_ in (False, True)
    ], 8, True)
    add("snuffer_grab", [
        snuffer(lean=-2, crouch=2, pole=((SN_CX + 8, 22), (SN_CX + 6, 6)), cone_dir="down"),
        snuffer(lean=6, crouch=6, spread=4, pole=((SN_CX + 16, 28), (SN_CX + 44, 31)), cone_dir="down", glow=True),
        snuffer(lean=5, crouch=6, spread=4, pole=((SN_CX + 16, 29), (SN_CX + 42, 31)), cone_dir="down", glow=True),
    ], 10, False)
    add("snuffer_stagger", [
        snuffer(lean=-4, crouch=4, spread=1, pole=((SN_CX + 6, 30), (SN_CX + 16, 30)), cone_dir="down"),
        snuffer(lean=-5, crouch=5, spread=1, pole=((SN_CX + 6, 31), (SN_CX + 17, 31)), cone_dir="down"),
    ], 6, True)

    # --- Gravewarden ---
    G_CX = GW_CX
    add("gravewarden_idle", [gravewarden(dy=d) for d in (0, 0, 1, 1)], 5, True)
    add("gravewarden_sweep", [
        gravewarden(lean=-3, crouch=3, shovel=((G_CX - 4, 44), (G_CX - 22, 38))),
        gravewarden(lean=5, crouch=5, shovel=((G_CX + 16, 46), (G_CX + 42, 48))),
        gravewarden(lean=4, crouch=5, shovel=((G_CX + 16, 47), (G_CX + 40, 50))),
    ], 12, False)
    add("gravewarden_toss", [
        gravewarden(lean=2, crouch=6, shovel=((G_CX + 12, 48), (G_CX + 26, 62)), clump=(G_CX + 34, 61)),
        gravewarden(lean=0, crouch=2, shovel=((G_CX + 12, 40), (G_CX + 30, 40)), clump=(G_CX + 36, 36)),
        gravewarden(lean=5, crouch=3, shovel=((G_CX + 16, 40), (G_CX + 36, 28))),
    ], 12, False)
    add("gravewarden_crows", [
        gravewarden(lean=-1, lantern="raised", shovel=((G_CX - 8, 48), (G_CX - 18, 62))),
        gravewarden(lean=-1, dy=-1, lantern="raised", shovel=((G_CX - 8, 48), (G_CX - 18, 62))),
    ], 8, True)
    add("gravewarden_dig", [
        gravewarden(lean=2, crouch=8, shovel=((G_CX + 12, 40), (G_CX + 20, 58))),
        gravewarden(lean=2, crouch=14, shovel=((G_CX + 12, 50), (G_CX + 20, 63)), sink=12),
    ], 8, False)
    add("gravewarden_emerge", [
        gravewarden(lean=2, crouch=10, sink=6, shovel=((G_CX + 12, 44), (G_CX + 20, 60))),
        gravewarden(lean=-2, crouch=0, shovel=((G_CX + 10, 34), (G_CX + 16, 14))),
    ], 8, False)
    add("gravewarden_graves", [
        gravewarden(lean=-3, crouch=1, shovel=((G_CX + 6, 32), (G_CX + 8, 10))),
        gravewarden(lean=4, crouch=7, shovel=((G_CX + 12, 46), (G_CX + 22, 62))),
    ], 8, False)
    add("gravewarden_stagger", [
        gravewarden(lean=-4, crouch=7, shovel=((G_CX + 10, 52), (G_CX + 22, 62)), stagger=True),
        gravewarden(lean=-5, crouch=8, shovel=((G_CX + 10, 53), (G_CX + 23, 62)), stagger=True),
    ], 6, True)

    for name, size, frames, fps, loop, anchors in jobs:
        path: Path = OUT / f"{name}.pxt"
        if path.exists() and not force:
            print(f"skip (exists): {path.name}")
            continue
        write_strip(
            path, name, size, frames, asset_type="boss", tags=TAGS, fps=fps, loop=loop,
            anchors={"flame": anchors} if anchors is not None else None,
            foot=FOOT[name.split("_")[0]],
        )
        print(f"wrote {path.name} ({len(frames)} frames, {size[0]}x{size[1]})")


if __name__ == "__main__":
    build("--force" in sys.argv)
