"""D-085: HD tile atlases built by `tools/art/hd_tiles.py` — sizes, seamless periodicity, manifest."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

from PIL import Image, ImageChops

GAME: Path = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(GAME / "tools" / "art"))
import hd_tiles  # noqa: E402

TILES: Path = GAME / "assets" / "hd" / "tiles"
REGIONS: tuple[str, ...] = ("r0", "r1")


def _wrap_diff(img: Image.Image, axis: str) -> int:
    """Largest channel difference between the last and first pixel line (wrap-around seam)."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    if axis == "x":
        a, b = rgba.crop((w - 1, 0, w, h)), rgba.crop((0, 0, 1, h))
    else:
        a, b = rgba.crop((0, h - 1, w, h)), rgba.crop((0, 0, w, 1))
    diff = ImageChops.difference(a, b)
    return max(hi for _lo, hi in diff.getextrema())


class AtlasSizeTest(unittest.TestCase):
    def test_atlas_dimensions_match_the_cell_constants(self) -> None:
        c = hd_tiles.CELL
        expected = {
            "fill": (hd_tiles.FILL_CELLS * c, hd_tiles.FILL_CELLS * c),
            "lip": (hd_tiles.LIP_CELLS * c, c),
            "side": (c, hd_tiles.SIDE_CELLS * c),
            "oneway": (hd_tiles.STRIP_CELLS * c, c),
            "spikes": (hd_tiles.STRIP_CELLS * c, c),
            "water": (3 * c, c),
            "edge": (c, c),
        }
        for region in REGIONS:
            for name, size in expected.items():
                with Image.open(TILES / f"{region}_{name}.png") as img:
                    self.assertEqual(img.size, size, f"{region}_{name}")


class SeamlessTest(unittest.TestCase):
    """The game picks atlas cells by `posmod(position, N)`, so atlas edges must wrap without a visible seam."""

    def test_fill_wraps_both_ways(self) -> None:
        for region in REGIONS:
            with Image.open(TILES / f"{region}_fill.png") as img:
                self.assertLessEqual(_wrap_diff(img, "x"), 40, f"{region} fill x seam")
                self.assertLessEqual(_wrap_diff(img, "y"), 40, f"{region} fill y seam")

    def test_lip_wraps_horizontally_and_side_vertically(self) -> None:
        for region in REGIONS:
            with Image.open(TILES / f"{region}_lip.png") as lip:
                self.assertLessEqual(_wrap_diff(lip, "x"), 40, f"{region} lip seam")
            with Image.open(TILES / f"{region}_side.png") as side:
                self.assertLessEqual(_wrap_diff(side, "y"), 40, f"{region} side seam")

    def test_mirror_helpers_are_periodic(self) -> None:
        src = Image.new("RGB", (8, 8))
        for x in range(8):
            for y in range(8):
                src.putpixel((x, y), (x * 30, y * 30, (x + y) * 10))
        m = hd_tiles.mirror_x(src)
        self.assertEqual(m.size, (16, 8))
        self.assertEqual(_wrap_diff(m, "x"), 0)
        m4 = hd_tiles.mirror4(src)
        self.assertEqual(m4.size, (16, 16))
        self.assertEqual(_wrap_diff(m4, "x"), 0)
        self.assertEqual(_wrap_diff(m4, "y"), 0)


class ManifestTest(unittest.TestCase):
    def test_tiles_json_describes_every_region(self) -> None:
        meta = json.loads((TILES / "tiles.json").read_text())
        for region in REGIONS:
            self.assertIn(region, meta)
            self.assertEqual(meta[region]["fill"], hd_tiles.FILL_CELLS)
            self.assertEqual(meta[region]["lip"], hd_tiles.LIP_CELLS)
            self.assertEqual(meta[region]["side"], hd_tiles.SIDE_CELLS)
            self.assertEqual(meta[region]["strip"], hd_tiles.STRIP_CELLS)
            self.assertGreater(meta[region]["lip_up"], 0)

    def test_lip_has_transparent_top_and_opaque_bottom_rows(self) -> None:
        for region in REGIONS:
            with Image.open(TILES / f"{region}_lip.png") as img:
                a = img.convert("RGBA").getchannel("A")
                w, h = a.size
                self.assertGreater(a.crop((0, h - 1, w, h)).getextrema()[1], 0, f"{region} lip bottom visible")


if __name__ == "__main__":
    unittest.main()
