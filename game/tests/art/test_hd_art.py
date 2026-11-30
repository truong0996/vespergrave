"""D-071: HD art imported by `tools/art/hd_import.py` — keying, slicing and the generated manifests."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

from PIL import Image

GAME: Path = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(GAME / "tools" / "art"))
import hd_import  # noqa: E402

HD: Path = GAME / "assets" / "hd"


def _green_pixels(img: Image.Image) -> int:
    """Visible pixels that are still chroma green (G well above R and B)."""
    rgba = img.convert("RGBA")
    return sum(1 for r, g, b, a in rgba.getdata() if a > 64 and g > 120 and g - max(r, b) > 60)


class ChromaKeyTest(unittest.TestCase):
    def test_flat_green_becomes_transparent_and_ink_stays(self) -> None:
        img = Image.new("RGB", (40, 20), (12, 235, 14))
        for x in range(10, 30):
            for y in range(5, 15):
                img.putpixel((x, y), (20, 18, 30))  # ink
        img.putpixel((20, 10), (74, 90, 58))  # moss green inside the sprite survives
        out = hd_import.chroma_key(img)
        self.assertEqual(out.getpixel((2, 2))[3], 0)
        self.assertEqual(out.getpixel((20, 8))[3], 255)
        self.assertEqual(out.getpixel((20, 10))[:3], (74, 90, 58))

    def test_sheet_split_keeps_each_blob_with_its_cell(self) -> None:
        img = Image.new("RGB", (90, 30), (0, 255, 0))
        for i in range(3):
            for x in range(i * 30 + 8, i * 30 + 22):
                for y in range(6, 26):
                    img.putpixel((x, y), (30, 30, 40))
        # wisp of pose 0 crossing into cell 1 (centroid stays in cell 0)
        for x in range(20, 29):  # stays >8 px from pose b (components run on a 4 px block grid)
            img.putpixel((x, 4), (150, 130, 160))
        poses = hd_import.slice_poses(hd_import.chroma_key(img, erode=False), 3, 1, ["a", "b", "c"])
        self.assertEqual(set(poses), {"a", "b", "c"})
        crop_a, origin_a = poses["a"]
        self.assertGreaterEqual(origin_a[0] + crop_a.width, 29, "wisp crossing the cell border stays with pose a")
        self.assertEqual(poses["b"][1][0], 38)

    def test_tileable_wraps_without_seam(self) -> None:
        img = Image.linear_gradient("L").rotate(90, expand=True).resize((120, 10)).convert("RGB")
        out = hd_import.make_tileable(img, 100, 20)
        self.assertEqual(out.size, (100, 10))
        left, right = out.getpixel((0, 5))[0], out.getpixel((99, 5))[0]
        self.assertLess(abs(left - right), 6)


class GeneratedAssetsTest(unittest.TestCase):
    def test_manifests_match_strips(self) -> None:
        for sub in ("taper", "enemies", "bosses"):
            data = json.loads((HD / sub / "anims.json").read_text(encoding="utf-8"))
            self.assertTrue(data, sub)
            for key, e in data.items():
                img = Image.open(HD / sub / e["texture"])
                self.assertEqual(img.width % e["frames"], 0, key)
                fw = img.width // e["frames"]
                self.assertEqual(len(e["anchor_foot"]), e["frames"], key)
                self.assertEqual(e["anchor_foot"][0], [fw // 2, img.height - 1], f"{key}: foot at bottom-centre")
                self.assertAlmostEqual(e["scale"], 1 / 3, places=4)
                for pt in e.get("anchor_flame", []):
                    if pt is not None:
                        self.assertTrue(0 <= pt[0] < fw and 0 <= pt[1] < img.height, f"{key}: flame inside frame")

    def test_no_green_fringe_left(self) -> None:
        for path in sorted(HD.glob("*/*.png")):
            if path.parent.name == "review":
                continue
            with self.subTest(path=path.name):
                self.assertEqual(_green_pixels(Image.open(path)), 0)

    def test_backgrounds_are_one_1080p_screen(self) -> None:
        for path in sorted((HD / "backgrounds").glob("*.png")):
            self.assertEqual(Image.open(path).size, (1920, 1080), path.name)


if __name__ == "__main__":
    unittest.main()
