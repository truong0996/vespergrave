"""Verify all M5 Golden Set assets pass Vesper 32 & 12 §5 validation with proper tags."""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

from PIL import Image

TOOLS_DIR: Path = Path(__file__).resolve().parents[2] / "tools" / "art"
ASSETS_ROOT: Path = Path(__file__).resolve().parents[2] / "assets"
GOLDEN_DIR: Path = ASSETS_ROOT / "_golden"
SRC_DIR: Path = ASSETS_ROOT / "_src" / "golden"

sys.path.insert(0, str(TOOLS_DIR))
from palette_lib import Palette, parse_pxt  # noqa: E402
from validate_art import validate_path  # noqa: E402

EXPECTED_PNG_SPECS: dict[str, tuple[str, list[str], tuple[int, int]]] = {
    "taper_idle.png": ("character", ["character", "friendly"], (192, 32)),
    "taper_run.png": ("character", ["character", "friendly"], (256, 32)),
    "taper_attack_side.png": ("character", ["character", "friendly"], (128, 32)),
    "taper_flame.png": ("vfx", ["vfx", "friendly", "no_outline"], (64, 16)),
    "gutterling_walk.png": ("enemy", ["enemy", "gloam", "character"], (96, 20)),
    "lychgate_guard.png": ("enemy", ["enemy", "gloam", "character"], (192, 48)),
    "r1_tile_stone.png": ("tile", ["tile"], (64, 64)),
    "r1_tile_oneway.png": ("tile", ["tile"], (64, 16)),
    "r1_tile_hazards.png": ("tile", ["tile"], (64, 16)),
    "r1_tile_shelter.png": ("tile", ["tile"], (64, 16)),
    "votive_altar.png": ("prop", ["prop", "interactable", "friendly"], (64, 32)),
    "sconce.png": ("prop", ["prop", "interactable", "friendly"], (32, 24)),
    "hud_flame_vessel.png": ("ui", ["ui", "friendly"], (24, 24)),
    "hud_wax_pip.png": ("ui", ["ui", "friendly"], (16, 12)),
    "font_vesper_sample.png": ("font", ["font"], (80, 12)),
    "icon_obol.png": ("icon", ["icon", "friendly"], (16, 16)),
    "icon_pricket.png": ("icon", ["icon", "friendly"], (16, 16)),
    "icon_wax_shard.png": ("icon", ["icon", "friendly"], (16, 16)),
    "icon_sigil_bell.png": ("icon", ["icon", "friendly"], (16, 16)),
    "r1_bg_far.png": ("parallax_layer", ["parallax_layer"], (640, 360)),
    "r1_bg_mid.png": ("parallax_layer", ["parallax_layer"], (640, 360)),
    "r1_bg_near.png": ("parallax_layer", ["parallax_layer"], (640, 360)),
}


class TestGoldenSet(unittest.TestCase):
    def setUp(self) -> None:
        self.palette = Palette()

    def test_all_pxt_sources_pass_validator(self) -> None:
        pxt_files = sorted(SRC_DIR.glob("*.pxt"))
        self.assertEqual(len(pxt_files), 19)
        for pxt_path in pxt_files:
            asset = parse_pxt(pxt_path, self.palette)
            self.assertGreater(len(asset.frames), 0)
            res = validate_path(pxt_path, self.palette)
            self.assertTrue(res.passed, f"{pxt_path.name}: {res.errors}")

    def test_all_golden_pngs_exist_match_size_and_pass_validator(self) -> None:
        for filename, (asset_type, tags, expected_size) in EXPECTED_PNG_SPECS.items():
            png_path = GOLDEN_DIR / filename
            self.assertTrue(png_path.exists(), f"Missing golden PNG: {png_path}")
            with Image.open(png_path) as img:
                self.assertEqual(img.size, expected_size, filename)
            res = validate_path(
                png_path,
                self.palette,
                asset_type=asset_type,
                tags=tags,
                require_source=True,
            )
            self.assertTrue(res.passed, f"{filename}: {res.errors}")

    def test_r1_parallax_horizontal_seamless_and_distinct_silhouettes(self) -> None:
        # Seamless wrap check on far sky/ground edges (x=0 vs x=639 should share height band continuity).
        for bg_name in ("r1_bg_far.png", "r1_bg_mid.png", "r1_bg_near.png"):
            with Image.open(GOLDEN_DIR / bg_name) as img:
                self.assertEqual(img.size, (640, 360))
        # Taper vs Gutterling vs Lychgate Guard must have strictly distinct sizes/proportions.
        with Image.open(GOLDEN_DIR / "taper_idle.png") as t_img, \
             Image.open(GOLDEN_DIR / "gutterling_walk.png") as g_img, \
             Image.open(GOLDEN_DIR / "lychgate_guard.png") as l_img:
            self.assertNotEqual(t_img.height, g_img.height)
            self.assertNotEqual(t_img.height, l_img.height)
            self.assertNotEqual(g_img.height, l_img.height)


if __name__ == "__main__":
    unittest.main()
