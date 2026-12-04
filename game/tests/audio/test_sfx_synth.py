"""M6-5: procedural SFX (`tools/audio/synth_sfx.py`) — sane, deterministic, matches the committed files."""

from __future__ import annotations

import json
import sys
import tempfile
import unittest
import wave
from pathlib import Path

GAME: Path = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(GAME / "tools" / "audio"))
import synth_sfx  # noqa: E402

SFX_DIR: Path = GAME / "assets" / "audio" / "sfx"
REQUIRED: set[str] = {
    # 07 §5.2 minimum set
    "jump", "land", "dash", "slash_a", "slash_b", "hit_flesh", "hit_armor", "parry", "clash", "pogo",
    "hurt", "remelt", "cast", "death", "obol", "respawn", "altar", "door", "lever", "pickup",
    "ui_move", "ui_select", "ui_back", "buy", "sigil", "telegraph", "enemy_hit", "enemy_death", "rain_loop",
}


def read_wav(path: Path) -> tuple[int, list[int]]:
    with wave.open(str(path), "rb") as w:
        assert w.getnchannels() == 1 and w.getsampwidth() == 2
        raw = w.readframes(w.getnframes())
        rate = w.getframerate()
    return rate, [int.from_bytes(raw[i:i + 2], "little", signed=True) for i in range(0, len(raw), 2)]


class SfxSynthTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls._tmp = tempfile.TemporaryDirectory()
        cls.out = Path(cls._tmp.name)
        cls.manifest = synth_sfx.build(cls.out)

    @classmethod
    def tearDownClass(cls) -> None:
        cls._tmp.cleanup()

    def test_required_sounds_exist(self) -> None:
        self.assertTrue(REQUIRED <= set(self.manifest), REQUIRED - set(self.manifest))

    def test_every_sound_is_audible_unclipped_and_short(self) -> None:
        for name, info in self.manifest.items():
            rate, data = read_wav(self.out / info["file"])
            self.assertEqual(rate, synth_sfx.SR)
            peak = max(abs(v) for v in data)
            rms = (sum(v * v for v in data) / len(data)) ** 0.5
            self.assertGreater(peak, 12000 if info.get("loop") else 20000, f"{name} too quiet (peak {peak})")
            self.assertLess(peak, 32767, f"{name} clips")
            self.assertGreater(rms, 600, f"{name} nearly silent (rms {rms:.0f})")
            self.assertLess(len(data) / rate, 5.0 if info.get("loop") else 2.0, f"{name} too long")
            if info.get("loop"):
                self.assertGreater(len(data) / rate, 2.0, f"{name} loop too short")
                self.assertLess(abs(data[0] - data[-1]), 14000, f"{name} loop seam jumps")
            else:
                self.assertLessEqual(abs(data[-1]), 400, f"{name} does not fade out (click at the end)")

    def test_build_is_deterministic(self) -> None:
        with tempfile.TemporaryDirectory() as other:
            synth_sfx.build(Path(other), {"parry", "dash", "hurt"})
            for name in ("parry", "dash", "hurt"):
                self.assertEqual((self.out / f"{name}.wav").read_bytes(), (Path(other) / f"{name}.wav").read_bytes())

    def test_adding_a_sound_does_not_change_the_others(self) -> None:
        # per-sound seeds: building a subset must give identical bytes to the full build
        with tempfile.TemporaryDirectory() as other:
            synth_sfx.build(Path(other), {"obol"})
            self.assertEqual((self.out / "obol.wav").read_bytes(), (Path(other) / "obol.wav").read_bytes())

    def test_committed_manifest_matches_the_recipes(self) -> None:
        committed = json.loads((SFX_DIR / "sfx_manifest.json").read_text())
        self.assertEqual(set(committed), set(self.manifest), "re-run tools/audio/synth_sfx.py")
        for name, info in committed.items():
            self.assertEqual(info, self.manifest[name], name)
            self.assertEqual((SFX_DIR / info["file"]).read_bytes(), (self.out / info["file"]).read_bytes(),
                             f"{name}.wav is stale: re-run tools/audio/synth_sfx.py")

    def test_buses_are_known(self) -> None:
        for name, info in self.manifest.items():
            self.assertIn(info["bus"], {"SFX", "Music", "Ambient"}, name)


if __name__ == "__main__":
    unittest.main()
