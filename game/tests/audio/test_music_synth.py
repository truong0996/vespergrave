"""M6-5: procedural music (`tools/audio/synth_music.py`) — committed loops are sane and match the manifest."""

from __future__ import annotations

import array
import json
import math
import shutil
import subprocess
import sys
import unittest
from pathlib import Path

GAME: Path = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(GAME / "tools" / "audio"))
import synth_music  # noqa: E402

MUSIC_DIR: Path = GAME / "assets" / "audio" / "music"
IDS: set[str] = {"title", "hub", "r1", "boss"}


def decode(path: Path) -> list[int]:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-f", "s16le", "-ac", "1", "-ar", str(synth_music.SR), "-"],
                         capture_output=True, check=True).stdout
    a = array.array("h")
    a.frombytes(raw)
    return list(a)


@unittest.skipUnless(shutil.which("ffmpeg"), "ffmpeg needed to decode .ogg")
class CommittedMusic(unittest.TestCase):
    def test_manifest_lists_every_track_and_file_exists(self) -> None:
        manifest = json.loads((MUSIC_DIR / "music_manifest.json").read_text(encoding="utf-8"))
        self.assertEqual(set(manifest), IDS)
        for key, info in manifest.items():
            self.assertTrue((MUSIC_DIR / info["file"]).exists(), key)
            self.assertLessEqual(info["volume_db"], 0.0)

    def test_loop_length_is_a_whole_number_of_bars(self) -> None:
        manifest = json.loads((MUSIC_DIR / "music_manifest.json").read_text(encoding="utf-8"))
        for key, info in manifest.items():
            samples = decode(MUSIC_DIR / info["file"])
            seconds = len(samples) / synth_music.SR
            bar = 4 * 60.0 / info["bpm"]
            bars = seconds / bar
            self.assertAlmostEqual(bars, round(bars), delta=0.02, msg=f"{key}: {bars:.3f} bars")

    def test_levels_are_audible_unclipped_and_vary_over_time(self) -> None:
        for key in IDS:
            s = decode(MUSIC_DIR / f"{key}.ogg")
            peak = max(abs(x) for x in s) / 32767
            rms = math.sqrt(sum(x * x for x in s) / len(s)) / 32767
            self.assertGreater(peak, 0.3, key)
            self.assertLess(peak, 0.98, f"{key} clips")
            self.assertGreater(rms, 0.03, f"{key} too quiet")
            win = 4 * synth_music.SR
            rms_win = [math.sqrt(sum(x * x for x in s[i:i + win]) / win) for i in range(0, len(s) - win, win)]
            self.assertGreater(max(rms_win) / max(min(rms_win), 1e-6), 1.15, f"{key} is flat, no dynamics")


class Helpers(unittest.TestCase):
    def test_hz_reference_pitch(self) -> None:
        self.assertAlmostEqual(synth_music.hz(69), 440.0)
        self.assertAlmostEqual(synth_music.hz(57), 220.0)

    def test_dawn_bell_motif_stops_one_note_short(self) -> None:
        # D F A C ... the resolving E (07 §5.1: "thiếu nốt cuối") must never be part of the motif.
        names = [m % 12 for m in synth_music.BELL_MOTIF]
        self.assertEqual(names, [2, 5, 9, 0])
        self.assertNotIn(4, names)

    def test_loop_wraps_notes_past_the_end(self) -> None:
        lp = synth_music.Loop(bpm=60, bars=1)
        lp.add(3.5, [1.0] * (lp.n // 2))
        self.assertEqual(len(lp.buf), lp.n)
        self.assertEqual(lp.buf[0], 1.0, "tail wrapped to the start")
        self.assertEqual(lp.buf[lp.t(3.5) - 1], 0.0)

    def test_instruments_are_finite_and_nonsilent(self) -> None:
        for fn, args in ((synth_music.bell, (62, 1.0)), (synth_music.organ, (50, 0.5)), (synth_music.cello, (50, 0.5)),
                         (synth_music.choir, (62, 0.5)), (synth_music.celesta, (74, 0.5)), (synth_music.timpani, (38, 0.5))):
            s = fn(*args)
            self.assertTrue(all(math.isfinite(x) for x in s), fn.__name__)
            self.assertGreater(max(abs(x) for x in s), 0.01, fn.__name__)


if __name__ == "__main__":
    unittest.main()
