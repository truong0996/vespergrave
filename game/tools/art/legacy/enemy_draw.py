"""Tiny pixel-drawing toolkit shared by the M6-3 enemy/boss bootstrap scripts.

A `Cv` is a character grid in the `.pxt` alphabet (`.` = transparent). Shapes are filled with a palette
symbol; `outline()` finally adds the 4-neighbour N0 outline (11 §6) and checks nothing touches the border.
"""

from __future__ import annotations

import math
from pathlib import Path

T: str = "."
INK: str = "0"


class Cv:
    def __init__(self, w: int, h: int) -> None:
        self.w: int = w
        self.h: int = h
        self.g: list[list[str]] = [[T] * w for _ in range(h)]

    # --- primitives ------------------------------------------------------------------------------
    def px(self, x: int, y: int, c: str) -> None:
        if 0 <= x < self.w and 0 <= y < self.h:
            self.g[y][x] = c

    def get(self, x: int, y: int) -> str:
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.g[y][x]
        return T

    def rect(self, x0: int, y0: int, x1: int, y1: int, c: str) -> None:
        """Inclusive rectangle."""
        for y in range(min(y0, y1), max(y0, y1) + 1):
            for x in range(min(x0, x1), max(x0, x1) + 1):
                self.px(x, y, c)

    def ell(self, cx: float, cy: float, rx: float, ry: float, c: str) -> None:
        for y in range(int(cy - ry - 1), int(cy + ry + 2)):
            for x in range(int(cx - rx - 1), int(cx + rx + 2)):
                if ((x - cx) / max(rx, 0.1)) ** 2 + ((y - cy) / max(ry, 0.1)) ** 2 <= 1.0:
                    self.px(x, y, c)

    def poly(self, pts: list[tuple[float, float]], c: str) -> None:
        """Even-odd scanline fill sampled at pixel centres."""
        ys: list[float] = [p[1] for p in pts]
        for y in range(int(math.floor(min(ys))), int(math.ceil(max(ys))) + 1):
            sy: float = y + 0.5
            xs: list[float] = []
            for i in range(len(pts)):
                x0, y0 = pts[i]
                x1, y1 = pts[(i + 1) % len(pts)]
                if (y0 <= sy < y1) or (y1 <= sy < y0):
                    xs.append(x0 + (sy - y0) * (x1 - x0) / (y1 - y0))
            xs.sort()
            for i in range(0, len(xs) - 1, 2):
                for x in range(int(math.floor(xs[i] + 0.5)), int(math.floor(xs[i + 1] + 0.5))):
                    self.px(x, y, c)

    def line(self, x0: int, y0: int, x1: int, y1: int, c: str, th: int = 1) -> None:
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx: int = 1 if x0 < x1 else -1
        sy: int = 1 if y0 < y1 else -1
        err: int = dx + dy
        while True:
            for ox in range(th):
                for oy in range(th):
                    self.px(x0 + ox, y0 + oy, c)
            if x0 == x1 and y0 == y1:
                break
            e2: int = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def stamp(self, rows: list[str], x: int, y: int) -> None:
        """Paste an ASCII patch (`.` = skip)."""
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch != T:
                    self.px(x + i, y + j, ch)

    # --- finishing ---------------------------------------------------------------------------------
    def outline(self) -> "Cv":
        add: list[tuple[int, int]] = []
        for y in range(self.h):
            for x in range(self.w):
                if self.g[y][x] != T:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if self.get(x + dx, y + dy) not in (T, INK):
                        add.append((x, y))
                        break
        for x, y in add:
            self.g[y][x] = INK
        for x in range(self.w):
            for y in (0, self.h - 1):
                assert self.g[y][x] in (T, INK), f"sprite touches border at {x},{y}"
        for y in range(self.h):
            for x in (0, self.w - 1):
                assert self.g[y][x] in (T, INK), f"sprite touches border at {x},{y}"
        return self

    def rows(self) -> list[str]:
        return ["".join(r) for r in self.g]


def auto_foot(cv: Cv) -> tuple[int, int]:
    """Centre x of the opaque bounding box, lowest opaque row (the outline under the feet)."""
    pts: list[tuple[int, int]] = [(x, y) for y in range(cv.h) for x in range(cv.w) if cv.g[y][x] != T]
    xs: list[int] = [p[0] for p in pts]
    return ((min(xs) + max(xs) + 1) // 2, max(p[1] for p in pts))


def write_strip(
    path: Path,
    name: str,
    size: tuple[int, int],
    frames: list[Cv],
    *,
    asset_type: str,
    tags: str,
    fps: int,
    loop: bool,
    anchors: dict[str, list[tuple[int, int] | None]] | None = None,
    foot: tuple[int, int] | None = None,
) -> None:
    """`foot` = pixel that the game pins to the body's bottom-centre (`anchor_foot`, same point every frame).

    Default: x = centre of frame 0's opaque bounding box, y = lowest opaque row (the outline under the feet)."""
    if foot is None:
        foot = auto_foot(frames[0])
    anchors = dict(anchors or {})
    anchors["foot"] = [foot] * len(frames)
    lines: list[str] = [
        f"# asset: {name}",
        f"# size: {size[0]}x{size[1]}",
        "# palette: vesper32",
        f"# type: {asset_type}",
        f"# tags: {tags}",
        f"# frames: {len(frames)}",
        f"# fps: {fps}",
        f"# loop: {'true' if loop else 'false'}",
    ]
    for key, pts in anchors.items():
        lines.append(f"# anchor_{key}: " + " ".join("-" if p is None else f"{p[0]},{p[1]}" for p in pts))
    for i, cv in enumerate(frames):
        assert (cv.w, cv.h) == size, f"{name} frame {i}: {cv.w}x{cv.h} != {size}"
        lines.append(f"--- frame {i} ---")
        lines.extend(cv.rows())
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")
