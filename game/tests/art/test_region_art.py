"""M6 Task 2: R0 tileset + R0/R1 parallax layers (value study -> gradient map, 12 §4)."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

from PIL import Image

TOOLS_DIR: Path = Path(__file__).resolve().parents[2] / "tools" / "art"
ASSETS_ROOT: Path = Path(__file__).resolve().parents[2] / "assets"
TILES_SRC: Path = ASSETS_ROOT / "_src" / "tiles"
BG_SRC: Path = ASSETS_ROOT / "_src" / "backgrounds"
BG_OUT: Path = ASSETS_ROOT / "backgrounds"

sys.path.insert(0, str(TOOLS_DIR))
from build_assets import build, render_background  # noqa: E402
from palette_lib import Palette, parse_pxt  # noqa: E402
from validate_art import validate_path  # noqa: E402

LAYERS: tuple[str, ...] = ("far", "mid", "near")
TILE_SHEETS: tuple[str, ...] = ("stone", "oneway", "hazards", "shelter")
REGION_TILES: dict[str, Path] = {"r0": ASSETS_ROOT / "tiles", "r1": ASSETS_ROOT / "_golden"}


def _colors(img: Image.Image) -> set[tuple[int, int, int]]:
    return {px[:3] for px in img.convert("RGBA").getdata() if px[3] == 255}


class RegionArtTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.palette = Palette()

    def test_r0_tile_sources_validate_and_share_the_r1_atlas_layout(self) -> None:
        for sheet in TILE_SHEETS:
            ours = parse_pxt(TILES_SRC / f"r0_tile_{sheet}.pxt", self.palette)
            golden = parse_pxt(ASSETS_ROOT / "_src" / "golden" / f"r1_tile_{sheet}.pxt", self.palette)
            self.assertEqual((ours.width, ours.height), (golden.width, golden.height), sheet)
            result = validate_path(TILES_SRC / f"r0_tile_{sheet}.pxt", self.palette)
            self.assertTrue(result.passed, f"{sheet}: {result.errors}")

    def test_standable_tiles_have_a_light_top_edge(self) -> None:
        light = {"8", "y"}  # S4, or W2 near fire (11 §5)
        stone = parse_pxt(TILES_SRC / "r0_tile_stone.pxt", self.palette).frames[0]
        for cx in range(4):  # top-cap row of the stone atlas
            row = stone[0][cx * 16 + 2 : cx * 16 + 14]
            self.assertTrue(set(row) <= light, f"stone cap {cx}: {row}")
        for sheet in ("oneway", "shelter"):
            top = parse_pxt(TILES_SRC / f"r0_tile_{sheet}.pxt", self.palette).frames[0][0]
            for cx in range(4):
                self.assertTrue(set(top[cx * 16 + 2 : cx * 16 + 14]) <= light, f"{sheet} {cx}")

    def test_backgrounds_are_up_to_date_and_valid(self) -> None:
        problems = [p for p in build(check_only=True) if "bg_" in p]
        self.assertEqual(problems, [], "run tools/art/build_assets.py")
        for region in REGION_TILES:
            for layer in LAYERS:
                out = BG_OUT / f"{region}_bg_{layer}.png"
                result = validate_path(out, self.palette)
                self.assertTrue(result.passed, f"{out.name}: {result.errors}")
                self.assertLessEqual(result.color_count, 6, f"{out.name}: <=6 colors per layer (11 §4)")

    def test_value_study_sidecars_use_regional_ramps(self) -> None:
        forbidden = {"F", "G"}  # backgrounds are unlit and not Gloam (11 §2)
        for spec_path in sorted(BG_SRC.glob("*.json")):
            spec = json.loads(spec_path.read_text(encoding="utf-8"))
            self.assertLessEqual(len(spec["colors"]), 6, spec_path.name)
            ramps = {str(self.palette.by_id[c]["ramp"]).upper() for c in spec["colors"]}
            self.assertFalse(ramps & forbidden, f"{spec_path.name}: {ramps}")
            self.assertIn(spec.get("dither", "none"), ("none", "checker", "bayer4"))

    def test_layers_wrap_horizontally_without_a_seam(self) -> None:
        for study in sorted(BG_SRC.glob("*.png")):
            img = render_background(study, self.palette).convert("RGBA")
            px = img.load()
            w, h = img.size

            def col_diff(a: int, b: int) -> int:
                return sum(1 for y in range(h) if px[a, y] != px[b, y])

            # The wrap column must look like any interior column boundary (a picket at x=0 is fine, a
            # mismatched horizon or a cut shape is not).
            diffs = sorted(col_diff(x, x + 1) for x in range(w - 1))
            p98 = diffs[int(len(diffs) * 0.98)]
            seam = col_diff(w - 1, 0)
            self.assertLessEqual(seam, p98, f"{study.name}: seam {seam} vs 98th percentile {p98}")

    def test_far_layers_are_opaque_and_nearer_layers_show_through(self) -> None:
        for region in REGION_TILES:
            far = Image.open(BG_OUT / f"{region}_bg_far.png").convert("RGBA")
            self.assertEqual(far.getextrema()[3], (255, 255), f"{region} far layer is opaque")
            for layer in ("mid", "near"):
                img = Image.open(BG_OUT / f"{region}_bg_{layer}.png").convert("RGBA")
                self.assertEqual(img.getpixel((0, 0))[3], 0, f"{region} {layer}: transparent sky")

    def test_region_screen_stays_within_16_colors(self) -> None:
        for region, tile_dir in REGION_TILES.items():
            used: set[tuple[int, int, int]] = set()
            for layer in LAYERS:
                used |= _colors(Image.open(BG_OUT / f"{region}_bg_{layer}.png"))
            for sheet in TILE_SHEETS:
                used |= _colors(Image.open(tile_dir / f"{region}_tile_{sheet}.png"))
            self.assertLessEqual(len(used), 16, f"{region}: {len(used)} colors on one screen (11 §4)")


if __name__ == "__main__":
    unittest.main()
