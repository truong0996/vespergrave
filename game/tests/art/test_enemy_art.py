"""M6 Task 3: enemy + boss strips (06 §2/§5-§7, 11 §4) validate, render, and agree with each `anims.json`."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

TOOLS_DIR: Path = Path(__file__).resolve().parents[2] / "tools" / "art"
ASSETS_ROOT: Path = Path(__file__).resolve().parents[2] / "assets"

sys.path.insert(0, str(TOOLS_DIR))
from build_assets import anim_entry, build  # noqa: E402
from palette_lib import Palette, parse_pxt  # noqa: E402
from validate_art import validate_path  # noqa: E402

# Strips the AI scripts of each creature ask EnemyAnim for (`<prefix>_<name>`); keep in sync with `_desired_anim()`.
ENEMY_STRIPS: dict[str, dict[str, int]] = {
    "gloam_crow": {"fly": 4, "telegraph": 2, "swoop": 1},
    "gloam_rat": {"run": 4},
    "pilgrim": {"walk": 4, "telegraph": 2, "slam": 2},
    "weeping_statue": {"dormant": 1, "crack": 3, "swipe": 2, "stalk": 4},
    "coffin_crawler": {"crawl": 4, "telegraph": 4, "charge": 2, "stunned": 2},
    "censer_bearer": {"idle": 4, "telegraph": 3, "throw": 2},
}
BOSS_STRIPS: dict[str, dict[str, int]] = {
    "sentinel": {
        "idle": 4, "slam_telegraph": 2, "slam": 2, "charge_telegraph": 2, "charge": 2,
        "leap_telegraph": 2, "leap": 2, "stagger": 2,
    },
    "snuffer": {"idle": 4, "swing_a": 3, "swing_b": 3, "dash": 2, "grab": 3, "parry_stance": 2, "stagger": 2},
    "gravewarden": {"idle": 4, "sweep": 3, "toss": 3, "crows": 2, "dig": 2, "emerge": 2, "graves": 2, "stagger": 2},
}
# Bosses whose dynamic flame/lantern Polygon2D is glued to `anchor_flame` every frame.
FLAME_BOSSES: tuple[str, ...] = ("sentinel", "gravewarden")


class EnemyArtTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.palette = Palette()

    def _cases(self) -> list[tuple[str, str, Path, Path]]:
        out: list[tuple[str, str, Path, Path]] = []
        for set_name, table in (("enemies", ENEMY_STRIPS), ("bosses", BOSS_STRIPS)):
            for prefix, strips in table.items():
                for strip in strips:
                    out.append((set_name, f"{prefix}_{strip}", ASSETS_ROOT / "_src" / set_name / f"{prefix}_{strip}.pxt", ASSETS_ROOT / set_name))
        return out

    def test_every_required_strip_exists_with_its_frame_count(self) -> None:
        for set_name, table in (("enemies", ENEMY_STRIPS), ("bosses", BOSS_STRIPS)):
            for prefix, strips in table.items():
                for strip, frames in strips.items():
                    src = ASSETS_ROOT / "_src" / set_name / f"{prefix}_{strip}.pxt"
                    self.assertTrue(src.exists(), f"missing {src.name}")
                    asset = parse_pxt(src, self.palette)
                    self.assertEqual(len(asset.frames), frames, f"{src.name} frame count")

    def test_no_orphan_sources(self) -> None:
        expected: set[str] = {name for _, name, _, _ in self._cases()}
        for set_name in ("enemies", "bosses"):
            found = {p.stem for p in (ASSETS_ROOT / "_src" / set_name).glob("*.pxt")}
            self.assertEqual(found - expected, set(), f"{set_name}: strips nobody plays")

    def test_every_source_validates(self) -> None:
        for _, name, src, _ in self._cases():
            result = validate_path(src, self.palette)
            self.assertTrue(result.passed, f"{name}: {result.errors}")

    def test_pngs_and_manifests_are_up_to_date(self) -> None:
        problems = [p for p in build(check_only=True) if "enemies" in p or "bosses" in p]
        self.assertEqual(problems, [], "run tools/art/build_assets.py")

    def test_manifest_matches_sources_and_every_strip_has_a_foot_anchor(self) -> None:
        for set_name, name, src, out_dir in self._cases():
            manifest = json.loads((out_dir / "anims.json").read_text(encoding="utf-8"))
            asset = parse_pxt(src, self.palette)
            self.assertEqual(manifest[name], anim_entry(asset, f"{name}.png"), name)
            self.assertEqual(len(manifest[name]["anchor_foot"]), len(asset.frames), f"{name}: anchor_foot per frame")

    def test_foot_is_the_same_point_for_every_strip_of_one_creature(self) -> None:
        for set_name, table in (("enemies", ENEMY_STRIPS), ("bosses", BOSS_STRIPS)):
            manifest = json.loads((ASSETS_ROOT / set_name / "anims.json").read_text(encoding="utf-8"))
            for prefix, strips in table.items():
                feet = {tuple(pt) for strip in strips for pt in manifest[f"{prefix}_{strip}"]["anchor_foot"]}
                self.assertEqual(len(feet), 1, f"{prefix}: strips would jump when the AI changes state ({feet})")

    def test_flame_bosses_carry_a_flame_anchor_on_every_strip(self) -> None:
        manifest = json.loads((ASSETS_ROOT / "bosses" / "anims.json").read_text(encoding="utf-8"))
        for prefix in FLAME_BOSSES:
            for strip in BOSS_STRIPS[prefix]:
                self.assertIn("anchor_flame", manifest[f"{prefix}_{strip}"], f"{prefix}_{strip}")

    def test_creatures_stay_inside_their_size_budget(self) -> None:
        # 11 §4: enemies <= 8 colours, bosses <= 12 (validator enforces); size sanity here.
        for set_name, name, src, _ in self._cases():
            asset = parse_pxt(src, self.palette)
            w, h = asset.width, asset.height
            if set_name == "enemies":
                self.assertLessEqual(max(w, h), 40, name)
            else:
                self.assertLessEqual(max(w, h), 96, name)


if __name__ == "__main__":
    unittest.main()
