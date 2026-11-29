"""M6 Task 1: Taper's animation sources (07 §2) validate, render, and agree with `assets/taper/anims.json`."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

TOOLS_DIR: Path = Path(__file__).resolve().parents[2] / "tools" / "art"
ASSETS_ROOT: Path = Path(__file__).resolve().parents[2] / "assets"
SRC_DIR: Path = ASSETS_ROOT / "_src" / "taper"
OUT_DIR: Path = ASSETS_ROOT / "taper"

sys.path.insert(0, str(TOOLS_DIR))
from build_assets import anim_entry, build  # noqa: E402
from palette_lib import Palette, parse_pxt  # noqa: E402
from validate_art import validate_path  # noqa: E402

GOLDEN_SRC: Path = ASSETS_ROOT / "_src" / "golden"


class TaperAnimsTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.palette = Palette()
        cls.sources = sorted(SRC_DIR.glob("taper_*.pxt"))

    def test_every_source_validates(self) -> None:
        self.assertGreaterEqual(len(self.sources), 28)
        for src in self.sources:
            result = validate_path(src, self.palette)
            self.assertTrue(result.passed, f"{src.name}: {result.errors}")

    def test_pngs_and_manifest_are_up_to_date(self) -> None:
        problems = [p for p in build(check_only=True) if "taper" in p]
        self.assertEqual(problems, [], "run tools/art/build_assets.py")

    def test_manifest_matches_sources(self) -> None:
        manifest = json.loads((OUT_DIR / "anims.json").read_text(encoding="utf-8"))
        for src in self.sources:
            asset = parse_pxt(src, self.palette)
            self.assertIn(src.stem, manifest)
            self.assertEqual(manifest[src.stem], anim_entry(asset, f"{src.stem}.png"))

    def test_character_strips_are_32px_and_pin_the_flame_to_a_visible_wick(self) -> None:
        for src in self.sources:
            asset = parse_pxt(src, self.palette)
            self.assertEqual((asset.width, asset.height), (32, 32), src.name)
            if "character" not in asset.tags:
                continue
            points = asset.extra_headers.get("anchor_flame", "").split()
            self.assertEqual(len(points), len(asset.frames), f"{src.name}: one anchor per frame")
            for idx, token in enumerate(points):
                if token == "-":
                    continue
                x, y = (int(v) for v in token.split(","))
                self.assertEqual(asset.frames[idx][y][x], "0", f"{src.name} frame {idx}: anchor on the wick ink")

    def test_golden_poses_are_reused_verbatim(self) -> None:
        for golden, ours in (("taper_idle", "taper_idle"), ("taper_attack_side", "taper_attack_side_a")):
            g = parse_pxt(GOLDEN_SRC / f"{golden}.pxt", self.palette)
            o = parse_pxt(SRC_DIR / f"{ours}.pxt", self.palette)
            self.assertEqual(g.frames, o.frames, f"{ours} must match the approved Golden Set")

    def test_parry_flash_is_warm_and_not_gloam(self) -> None:
        asset = parse_pxt(SRC_DIR / "taper_parry_flash.pxt", self.palette)
        used = {ch for frame in asset.frames for row in frame for ch in row} - {"."}
        self.assertTrue(used <= set("fghij"), f"parry flash uses only ramp F (11 §2): {used}")


if __name__ == "__main__":
    unittest.main()
