"""Unit and CLI tests for game/tools/art/ pipeline tools."""

from __future__ import annotations

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from PIL import Image

TOOLS_DIR: Path = Path(__file__).resolve().parents[2] / "tools" / "art"
sys.path.insert(0, str(TOOLS_DIR))

from palette_lib import Palette, parse_pxt  # noqa: E402
from validate_art import validate_path  # noqa: E402


def _run_tool(script_name: str, *args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [sys.executable, str(TOOLS_DIR / script_name), *args],
        capture_output=True,
        text=True,
        check=False,
    )


class TestArtTools(unittest.TestCase):
    def setUp(self) -> None:
        self.palette = Palette()

    def test_pxt2png_strip_frames_scale_and_tiling(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            tmp_dir = Path(tmp)
            pxt_path = tmp_dir / "sample_tile.pxt"
            pxt_path.write_text(
                "\n".join(
                    [
                        "# asset: sample_tile",
                        "# size: 16x16",
                        "# palette: vesper32",
                        "# tags: tile",
                        "# frames: 2",
                        "--- frame 0 ---",
                        *(["8" * 16] + ["5" * 16] * 15),
                        "--- frame 1 ---",
                        *(["9" * 16] + ["4" * 16] * 15),
                    ]
                )
                + "\n",
                encoding="utf-8",
            )

            strip_png = tmp_dir / "strip.png"
            proc = _run_tool("pxt2png.py", str(pxt_path), "-o", str(strip_png), "--scale", "2")
            self.assertEqual(proc.returncode, 0, proc.stderr)
            with Image.open(strip_png) as img:
                self.assertEqual(img.size, (64, 32))
                s4_rgb = self.palette.by_id["S4"]["rgb_tuple"]
                s5_rgb = self.palette.by_id["S5"]["rgb_tuple"]
                self.assertEqual(img.getpixel((0, 0)), (*s4_rgb, 255))
                self.assertEqual(img.getpixel((32, 0)), (*s5_rgb, 255))

            frames_dir = tmp_dir / "frames"
            proc_f = _run_tool(
                "pxt2png.py", str(pxt_path), "-o", str(frames_dir), "--layout", "frames"
            )
            self.assertEqual(proc_f.returncode, 0, proc_f.stderr)
            self.assertTrue((frames_dir / "sample_tile_0.png").exists())
            self.assertTrue((frames_dir / "sample_tile_1.png").exists())

            tile_png = tmp_dir / "tile_3x3.png"
            proc_t = _run_tool("pxt2png.py", str(pxt_path), "--tiling", "-o", str(tile_png))
            self.assertEqual(proc_t.returncode, 0, proc_t.stderr)
            with Image.open(tile_png) as timg:
                self.assertEqual(timg.size, (48, 48))
                self.assertEqual(timg.getpixel((16, 16)), (*self.palette.by_id["S4"]["rgb_tuple"], 255))

    def test_png2pxt_oklab_quantize_limits_faction_lint_and_roundtrip(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            tmp_dir = Path(tmp)
            # 16x16 source upscaled 2x (32x32) with non-palette colors, semi-alpha, and 1px orphan speck.
            src = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
            px = src.load()
            # Main gloam body in center 4..11 x 4..11 (at 1x -> 8..23 at 2x)
            for y in range(8, 24):
                for x in range(8, 24):
                    if x in (8, 23) or y in (8, 23):
                        px[x, y] = (10, 10, 18, 255)  # near N0
                    elif x < 16:
                        px[x, y] = (255, 140, 20, 255)  # bright orange -> forbidden ramp F for enemy!
                    else:
                        px[x, y] = (120, 90, 130, 255)  # near G2
            # Semi-transparent pixel (<128 -> transparent)
            px[2, 2] = (200, 200, 200, 64)
            # Orphan opaque speck at (1,1) -> (2,2)-(3,3) in 2x
            for y in range(2, 4):
                for x in range(2, 4):
                    px[x, y] = (240, 230, 210, 255)

            in_png = tmp_dir / "raw_enemy.png"
            src.save(in_png)

            out_pxt = tmp_dir / "gutterling_test.pxt"
            out_png = tmp_dir / "gutterling_test.png"
            proc = _run_tool(
                "png2pxt.py",
                str(in_png),
                "-o",
                str(out_pxt),
                "--width",
                "16",
                "--height",
                "16",
                "--tags",
                "enemy,gloam",
                "--max-colors",
                "6",
                "--lint",
                "--out-png",
                str(out_png),
            )
            self.assertEqual(proc.returncode, 0, proc.stderr)

            asset = parse_pxt(out_pxt, self.palette)
            self.assertEqual((asset.width, asset.height), (16, 16))
            # Orphan pixel at (1, 1) should be removed by --lint.
            self.assertEqual(asset.frames[0][1][1], ".")
            # No ramp F symbols allowed for enemy,gloam.
            flame_syms = set(self.palette.ramps["F"]["symbols"])
            used_syms = {ch for row in asset.frames[0] for ch in row if ch != "."}
            self.assertTrue(used_syms.isdisjoint(flame_syms))
            self.assertLessEqual(len(used_syms), 6)

            # Output PNG must pass validate_art cleanly.
            res = validate_path(out_png, self.palette, tags=["enemy", "gloam"])
            self.assertTrue(res.passed, res.errors)

            # Roundtrip pxt2png matches out_png pixel-for-pixel.
            rt_png = tmp_dir / "roundtrip.png"
            proc_rt = _run_tool("pxt2png.py", str(out_pxt), "-o", str(rt_png))
            self.assertEqual(proc_rt.returncode, 0, proc_rt.stderr)
            with Image.open(out_png) as img_a, Image.open(rt_png) as img_b:
                self.assertEqual(list(img_a.getdata()), list(img_b.getdata()))

    def test_png2pxt_outline_stays_within_color_limit(self) -> None:
        from png2pxt import convert_png_to_pxt

        # 8 distinct non-outline palette colors in an opaque block surrounded by transparency.
        colors = [c for c in self.palette.colors if c["id"] != self.palette.outline_id][:8]
        img = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
        for i, c in enumerate(colors):
            img.putpixel((2 + i, 6), (*c["rgb"], 255))
            img.putpixel((2 + i, 5), (*c["rgb"], 255))
        asset = convert_png_to_pxt(img, self.palette, name="limit_probe", tags=["character"], max_colors=8, outline=True)
        used = {ch for frame in asset.frames for row in frame for ch in row if ch != self.palette.transparent_symbol}
        self.assertLessEqual(len(used), 8, "N0 outline must count toward the color limit")
        self.assertIn(self.palette.outline_symbol, used)

    def test_validate_art_passes_valid_and_catches_all_violations(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            tmp_dir = Path(tmp)

            # 1. Valid character with N0 + selective light outline (S4).
            char_pxt = tmp_dir / "taper_idle.pxt"
            char_pxt.write_text(
                "\n".join(
                    [
                        "# asset: taper_idle",
                        "# size: 4x4",
                        "# palette: vesper32",
                        "# tags: character,friendly",
                        "# frames: 1",
                        "--- frame 0 ---",
                        ".88.",
                        "0zz0",
                        "0yy0",
                        ".00.",
                    ]
                )
                + "\n",
                encoding="utf-8",
            )
            self.assertTrue(validate_path(char_pxt, self.palette).passed)

            # 2. Character with bad intermediate outline (W0 on outer edge).
            bad_outline = tmp_dir / "bad_outline.pxt"
            bad_outline.write_text(
                "\n".join(
                    [
                        "# asset: bad_outline",
                        "# size: 4x4",
                        "# palette: vesper32",
                        "# tags: character",
                        "# frames: 1",
                        "--- frame 0 ---",
                        ".w0.",
                        "0zz0",
                        "0yy0",
                        ".00.",
                    ]
                )
                + "\n",
                encoding="utf-8",
            )
            res_outline = validate_path(bad_outline, self.palette)
            self.assertFalse(res_outline.passed)
            self.assertTrue(any("outline" in e.lower() for e in res_outline.errors))

            # 3. Friendly asset using Gloam ramp (G).
            bad_friendly = tmp_dir / "bad_npc.pxt"
            bad_friendly.write_text(
                "\n".join(
                    [
                        "# asset: bad_npc",
                        "# size: 3x3",
                        "# palette: vesper32",
                        "# tags: npc,friendly",
                        "# frames: 1",
                        "--- frame 0 ---",
                        "000",
                        "0p0",
                        "000",
                    ]
                )
                + "\n",
                encoding="utf-8",
            )
            res_friendly = validate_path(bad_friendly, self.palette)
            self.assertFalse(res_friendly.passed)
            self.assertTrue(any("forbidden" in e.lower() for e in res_friendly.errors))

            # 4. Enemy asset using Flame ramp (F).
            bad_enemy = tmp_dir / "bad_enemy.pxt"
            bad_enemy.write_text(
                "\n".join(
                    [
                        "# asset: bad_enemy",
                        "# size: 3x3",
                        "# palette: vesper32",
                        "# tags: enemy,gloam",
                        "# frames: 1",
                        "--- frame 0 ---",
                        "000",
                        "0h0",
                        "000",
                    ]
                )
                + "\n",
                encoding="utf-8",
            )
            res_enemy = validate_path(bad_enemy, self.palette)
            self.assertFalse(res_enemy.passed)
            self.assertTrue(any("forbidden" in e.lower() for e in res_enemy.errors))

            # 5. Tile exceeding 6 colors and bad size (15x16).
            bad_tile = tmp_dir / "bad_tile.pxt"
            bad_tile.write_text(
                "\n".join(
                    [
                        "# asset: bad_tile",
                        "# size: 15x16",
                        "# palette: vesper32",
                        "# tags: tile",
                        "# frames: 1",
                        "--- frame 0 ---",
                        "0123456789.....",
                        *(["4" * 15] * 15),
                    ]
                )
                + "\n",
                encoding="utf-8",
            )
            res_tile = validate_path(bad_tile, self.palette)
            self.assertFalse(res_tile.passed)
            self.assertTrue(any("multiple of 16" in e for e in res_tile.errors))
            self.assertTrue(any("limit 6" in e for e in res_tile.errors))

            # 6. PNG violations: non-snake_case, non-binary alpha, off-palette color, missing source.
            bad_png = tmp_dir / "BadName.png"
            img = Image.new("RGBA", (8, 8), (12, 34, 56, 200))
            img.save(bad_png)
            res_png = validate_path(bad_png, self.palette, require_source=True)
            self.assertFalse(res_png.passed)
            joined = "\n".join(res_png.errors)
            self.assertIn("snake_case", joined)
            self.assertIn("Missing source", joined)
            self.assertIn("non-binary alpha", joined)

            off_pal = tmp_dir / "off_palette.png"
            Image.new("RGBA", (8, 8), (1, 2, 3, 255)).save(off_pal)
            res_off = validate_path(off_pal, self.palette)
            self.assertFalse(res_off.passed)
            self.assertTrue(any("non-Vesper32" in e for e in res_off.errors))

    def test_contact_sheet_builds_1x_4x_and_silhouette(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            tmp_dir = Path(tmp)
            pxt_path = tmp_dir / "hero_test.pxt"
            pxt_path.write_text(
                "\n".join(
                    [
                        "# asset: hero_test",
                        "# size: 4x4",
                        "# palette: vesper32",
                        "# tags: character",
                        "# frames: 1",
                        "--- frame 0 ---",
                        ".00.",
                        "0zz0",
                        "0yy0",
                        ".00.",
                    ]
                )
                + "\n",
                encoding="utf-8",
            )
            png_path = tmp_dir / "prop_test.png"
            w3_rgb = self.palette.by_id["W3"]["rgb_tuple"]
            Image.new("RGBA", (8, 8), (*w3_rgb, 255)).save(png_path)

            sheet_path = tmp_dir / "contact_sheet.png"
            proc = _run_tool(
                "contact_sheet.py",
                str(pxt_path),
                str(png_path),
                "-o",
                str(sheet_path),
                "--scales",
                "1,4",
                "--silhouette",
                "--golden",
                str(png_path),
                "--title",
                "Golden Check",
            )
            self.assertEqual(proc.returncode, 0, proc.stderr)
            self.assertTrue(sheet_path.exists())
            with Image.open(sheet_path) as sheet:
                self.assertGreater(sheet.width, 64)
                self.assertGreater(sheet.height, 48)
                n1_rgb = self.palette.by_id["N1"]["rgb_tuple"]
                self.assertEqual(sheet.getpixel((0, 0)), (*n1_rgb, 255))

    def test_gradient_map_r1_bayer4_and_woodcut_hatch(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            tmp_dir = Path(tmp)
            grad = Image.new("RGBA", (64, 64), (0, 0, 0, 255))
            px = grad.load()
            for y in range(64):
                val = int((y / 63.0) * 255)
                for x in range(64):
                    px[x, y] = (val, val, val, 255)
            in_path = tmp_dir / "r1_value_study.png"
            grad.save(in_path)

            out_path = tmp_dir / "r1_bg_layer.png"
            proc = _run_tool(
                "gradient_map.py",
                str(in_path),
                "-o",
                str(out_path),
                "--region",
                "r1",
                "--dither",
                "bayer4",
                "--hatch",
            )
            self.assertEqual(proc.returncode, 0, proc.stderr)

            res = validate_path(out_path, self.palette, asset_type="parallax_layer", require_source=False)  # temp file, no record
            self.assertTrue(res.passed, res.errors)
            self.assertLessEqual(res.color_count, 6)

            # Verify woodcut horizontal hatching brightened some pixels in the deep shadow band on even rows.
            with Image.open(out_path) as out_img:
                n0_rgb = self.palette.by_id["N0"]["rgb_tuple"]
                n1_rgb = self.palette.by_id["N1"]["rgb_tuple"]
                row0 = {out_img.getpixel((x, 0))[:3] for x in range(64)}
                row1 = {out_img.getpixel((x, 1))[:3] for x in range(64)}
                self.assertIn(n1_rgb, row0)
                self.assertIn(n0_rgb, row1)


if __name__ == "__main__":
    unittest.main()
