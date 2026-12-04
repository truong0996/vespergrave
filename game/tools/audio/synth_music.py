#!/usr/bin/env python3
"""Vespergrave procedural music (M6-5, 07 §5.1, D-079).

Pure-stdlib additive synthesis (no numpy). Four seamless loops written to
`game/assets/audio/music/<id>.ogg` (via ffmpeg/libvorbis) + `music_manifest.json`:

  title  — organ drone + choir + the Dawn Bell motif (one note short of resolving)
  hub    — R0 Lychgate: quiet organ, cello, sparse celesta (Taper motif)
  r1     — R1 Sunken Rows: cold, rain-damp drone, choir clusters, low bell strokes
  boss   — 90 BPM (belfry tempo): cello ostinato, organ stabs, timpani, bell motif

Instruments are hand-modelled (bell = inharmonic partials, organ = drawbars, cello = bowed harmonics
with vibrato, choir = formant-shaped detuned harmonics, celesta, timpani). Loops are seamless: every
note is mixed into a circular buffer and the reverb runs over two periods.

    python3 game/tools/audio/synth_music.py            # all tracks
    python3 game/tools/audio/synth_music.py boss       # one track
"""
from __future__ import annotations

import array
import functools
import json
import math
import random
import shutil
import subprocess
import sys
import wave
from pathlib import Path

SR = 22050
OUT = Path(__file__).resolve().parents[2] / "assets" / "audio" / "music"
TAU = math.tau


def hz(midi: float) -> float:
    return 440.0 * 2.0 ** ((midi - 69.0) / 12.0)


# ---------------------------------------------------------------------------------------------
# Circular buffer helpers
# ---------------------------------------------------------------------------------------------
class Loop:
    """Mono circular mix buffer for one loop of `bars` bars at `bpm`."""

    def __init__(self, bpm: float, bars: int, beats_per_bar: int = 4) -> None:
        self.bpm = bpm
        self.beat = 60.0 / bpm
        self.n = int(round(bars * beats_per_bar * self.beat * SR))
        self.buf = [0.0] * self.n

    def t(self, beat: float) -> int:
        return int(round(beat * self.beat * SR))

    def add(self, start_beat: float, samples: list[float], gain: float = 1.0) -> None:
        i = self.t(start_beat) % self.n
        buf, n = self.buf, self.n
        for s in samples:
            buf[i] += s * gain
            i += 1
            if i == n:
                i = 0


def env_ads(n: int, attack: float, release: float) -> list[float]:
    """Linear attack, flat sustain, cosine release over `n` samples (times in seconds)."""
    a = max(1, int(attack * SR))
    r = max(1, int(release * SR))
    out = [1.0] * n
    for i in range(min(a, n)):
        out[i] = i / a
    for i in range(min(r, n)):
        out[n - 1 - i] *= 0.5 - 0.5 * math.cos(math.pi * i / r) if i < r else 1.0
    return out


# ---------------------------------------------------------------------------------------------
# Instruments — each returns a list of samples
# ---------------------------------------------------------------------------------------------
@functools.lru_cache(maxsize=None)
def bell(midi: float, length: float = 6.0) -> list[float]:
    f0 = hz(midi)
    # Church-bell partial ratios (hum, prime, minor third, fifth, nominal ...), longer decay for low ones.
    partials = [(0.5, 0.55, 1.00), (1.0, 1.0, 0.95), (1.19, 0.65, 0.80), (1.5, 0.35, 0.60),
                (2.0, 0.55, 0.55), (2.51, 0.30, 0.40), (3.0, 0.22, 0.30), (4.1, 0.14, 0.2)]
    n = int(length * SR)
    out = [0.0] * n
    for ratio, amp, dec in partials:
        f = f0 * ratio
        if f > 9000:
            continue
        k = 1.0 / (length * 0.33 * dec)  # decay rate (1/s)
        w = TAU * f / SR
        for i in range(n):
            out[i] += amp * math.sin(w * i) * math.exp(-k * i / SR)
    # strike transient
    for i in range(int(0.02 * SR)):
        out[i] += 0.25 * (random.random() * 2 - 1) * (1 - i / (0.02 * SR))
    return out


@functools.lru_cache(maxsize=None)
def organ(midi: float, length: float, attack: float = 0.35, release: float = 0.8, mix: float = 1.0) -> list[float]:
    f0 = hz(midi)
    drawbars = [(1, 1.0), (2, 0.55), (3, 0.35), (4, 0.28), (6, 0.14), (8, 0.08)]
    n = int((length + release) * SR)
    env = env_ads(n, attack, release)
    out = [0.0] * n
    trem = 0.06
    for det in (-0.0035, 0.0035):
        for h, amp in drawbars:
            f = f0 * h * (1 + det)
            if f > 8000:
                continue
            w = TAU * f / SR
            ph = random.random() * TAU
            for i in range(n):
                out[i] += amp * math.sin(w * i + ph)
    for i in range(n):
        out[i] *= env[i] * mix * 0.12 * (1 + trem * math.sin(TAU * 4.7 * i / SR))
    return out


@functools.lru_cache(maxsize=None)
def cello(midi: float, length: float, attack: float = 0.25, release: float = 0.5, bright: float = 1.0) -> list[float]:
    f0 = hz(midi)
    n = int((length + release) * SR)
    env = env_ads(n, attack, release)
    nh = max(4, min(14, int(3200 * bright / f0)))
    out = [0.0] * n
    vib_rate = 5.2 + random.random() * 0.4
    ph = [random.random() * TAU for _ in range(nh)]
    for i in range(n):
        tt = i / SR
        vib_depth = min(1.0, tt / 0.6) * 0.0045
        f = f0 * (1 + vib_depth * math.sin(TAU * vib_rate * tt))
        w = TAU * f * tt
        s = 0.0
        for h in range(1, nh + 1):
            s += math.sin(h * w + ph[h - 1]) / (h ** 1.1)
        out[i] = s * env[i] * 0.2
    return out


@functools.lru_cache(maxsize=None)
def choir(midi: float, length: float, attack: float = 1.4, release: float = 1.8, vowel: str = "ah") -> list[float]:
    formants = {"ah": ((700, 1.0), (1150, 0.55), (2600, 0.2)),
                "oh": ((450, 1.0), (800, 0.45), (2500, 0.1)),
                "oo": ((320, 1.0), (800, 0.25), (2400, 0.08))}[vowel]
    f0 = hz(midi)
    n = int((length + release) * SR)
    env = env_ads(n, attack, release)
    out = [0.0] * n
    for det in (-0.006, 0.007):
        f = f0 * (1 + det)
        nh = max(2, min(16, int(3000 / f)))
        amps = []
        for h in range(1, nh + 1):
            hf = f * h
            a = sum(g * math.exp(-((hf - fc) / (0.35 * fc)) ** 2) for fc, g in formants) / (h ** 0.6)
            amps.append(a)
        ph = [random.random() * TAU for _ in range(nh)]
        drift = 0.2 + random.random() * 0.15
        for i in range(n):
            tt = i / SR
            w = TAU * f * tt * (1 + 0.0025 * math.sin(TAU * drift * tt))
            s = 0.0
            for h in range(nh):
                s += amps[h] * math.sin((h + 1) * w + ph[h])
            out[i] += s
    for i in range(n):
        out[i] *= env[i] * 0.07
    return out


@functools.lru_cache(maxsize=None)
def celesta(midi: float, length: float = 2.5) -> list[float]:
    f0 = hz(midi)
    n = int(length * SR)
    out = [0.0] * n
    for ratio, amp, k in ((1, 1.0, 2.2), (2, 0.35, 3.5), (4.0, 0.18, 6.0), (5.4, 0.08, 9.0)):
        w = TAU * f0 * ratio / SR
        for i in range(n):
            out[i] += amp * math.sin(w * i) * math.exp(-k * i / SR)
    for i in range(min(40, n)):
        out[i] *= i / 40
    return [s * 0.5 for s in out]


@functools.lru_cache(maxsize=None)
def timpani(midi: float = 38.0, length: float = 1.4) -> list[float]:
    f_end = hz(midi)
    n = int(length * SR)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        tt = i / SR
        f = f_end * (1 + 1.1 * math.exp(-tt * 18))
        ph += TAU * f / SR
        s = math.sin(ph) * math.exp(-tt * 3.2) + 0.45 * math.sin(ph * 1.5) * math.exp(-tt * 6)
        if i < 0.015 * SR:
            s += 0.5 * (random.random() * 2 - 1) * (1 - i / (0.015 * SR))
        out[i] = s * 0.8
    return out


def rain_pluck(midi: float) -> list[float]:
    """Very soft high droplet used as 'rain' texture in the R1 track."""
    return [s * 0.45 for s in celesta(midi, 1.4)]


# ---------------------------------------------------------------------------------------------
# Reverb (circular: processes two periods, keeps the second) — Schroeder, stereo via different delays
# ---------------------------------------------------------------------------------------------
def reverb(mono: list[float], wet: float, size: float = 1.0, damp: float = 0.35) -> tuple[list[float], list[float]]:
    n = len(mono)
    src = mono + mono

    def run(delays: list[int]) -> list[float]:
        outs = [0.0] * len(src)
        for d in delays:
            d = int(d * size)
            line = [0.0] * d
            lp = 0.0
            idx = 0
            fb = 0.82
            for i, x in enumerate(src):
                y = line[idx]
                lp = y * (1 - damp) + lp * damp
                line[idx] = x + lp * fb
                idx += 1
                if idx == d:
                    idx = 0
                outs[i] += y
        # two allpass diffusers
        for d, g in ((int(0.0061 * SR), 0.6), (int(0.0021 * SR), 0.6)):
            line = [0.0] * d
            idx = 0
            for i, x in enumerate(outs):
                y = line[idx]
                v = x + y * g
                line[idx] = v
                outs[i] = y - v * g
                idx += 1
                if idx == d:
                    idx = 0
        return outs[n:]

    left = run([1553, 1867, 2251, 2549])
    right = run([1601, 1931, 2311, 2609])
    scale = wet * 0.28
    return ([m + scale * w for m, w in zip(mono, left)], [m + scale * w for m, w in zip(mono, right)])


def write_ogg(name: str, left: list[float], right: list[float], peak: float = 0.8) -> Path:
    OUT.mkdir(parents=True, exist_ok=True)
    top = max(max(abs(x) for x in left), max(abs(x) for x in right)) or 1.0
    g = peak / top
    pcm = array.array("h")
    for l, r in zip(left, right):
        pcm.append(int(max(-1, min(1, l * g)) * 32767))
        pcm.append(int(max(-1, min(1, r * g)) * 32767))
    wav_path = OUT / f"{name}.wav"
    with wave.open(str(wav_path), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    ogg_path = OUT / f"{name}.ogg"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav_path), "-c:a", "libvorbis", "-q:a", "4",
                    str(ogg_path)], check=True)
    wav_path.unlink()
    return ogg_path


# ---------------------------------------------------------------------------------------------
# Musical material (key of D minor / dorian)
# ---------------------------------------------------------------------------------------------
D, E, F, G, A, B, C = 2, 4, 5, 7, 9, 11, 0  # pitch classes (octave given separately)


def n(pc: int, octave: int) -> int:
    return 12 * (octave + 1) + pc


# Dawn Bell leitmotif: D F A C ... and the fifth note (E) never comes. 07 §5.1.
BELL_MOTIF = [n(D, 5), n(F, 5), n(A, 5), n(C, 6)]
# Taper motif (celesta): small, rising then returning home.
TAPER_MOTIF = [(0.0, n(D, 5)), (1.0, n(E, 5)), (2.0, n(F, 5)), (3.0, n(E, 5)), (4.0, n(D, 5)), (6.0, n(A, 4))]

# Chords as (root midi, [chord tones midi]) per bar
Dm = (n(D, 2), [n(D, 3), n(F, 3), n(A, 3)])
Bb = (n(11, 1) - 1, [n(11, 2) - 1, n(D, 3), n(F, 3)])  # Bb1 root (34)
Gm = (n(G, 1), [n(G, 2), n(11, 2) - 1, n(D, 3)])
Asus = (n(A, 1), [n(A, 2), n(E, 3), n(D, 3)])
Am = (n(A, 1), [n(A, 2), n(C, 3), n(E, 3)])
Cmaj = (n(0, 2), [n(0, 3), n(E, 3), n(G, 3)])
Fmaj = (n(F, 1), [n(F, 2), n(A, 2), n(0, 3)])
Dm9 = (n(D, 2), [n(D, 3), n(A, 3), n(E, 4)])


def place_chords(loop: Loop, prog: list[tuple], bars_per_chord: int, *, organ_gain: float, choir_gain: float,
                 cello_gain: float, vowel: str = "ah", choir_lift: int = 0) -> None:
    bar = 4.0
    for ci, (root, tones) in enumerate(prog):
        start = ci * bars_per_chord * bar
        length = bars_per_chord * bar * loop.beat
        if organ_gain:
            loop.add(start, organ(root, length, 0.5, 1.2), organ_gain)
            loop.add(start, organ(root + 12, length, 0.8, 1.2, 0.6), organ_gain)
        if choir_gain:
            for tn in tones:
                loop.add(start, choir(tn + 12 + choir_lift, length * 0.95, 1.8, 2.2, vowel), choir_gain)
        if cello_gain:
            loop.add(start, cello(root + 12, length * 0.9, 0.9, 1.0, 0.6), cello_gain)


def track_title(seed: int = 71) -> tuple[Loop, dict]:
    random.seed(seed)
    lp = Loop(bpm=60, bars=16)
    prog = [Dm, Bb, Gm, Asus] * 1
    prog = prog + [Dm, Gm, Bb, Asus]
    place_chords(lp, prog, 2, organ_gain=0.9, choir_gain=0.55, cello_gain=0.7)
    # Dawn Bell motif at bar 1 and bar 9 — four strokes, the fifth is missing (silence + reverb tail).
    for start in (2.0, 34.0 - 0.0):
        for k, m in enumerate(BELL_MOTIF):
            lp.add(start + k * 2.0, bell(m - 12, 7.0), 0.5)
    # Taper celesta, late in the loop only.
    for off in (48.0, 56.0):
        for b, m in TAPER_MOTIF:
            lp.add(off + b, celesta(m), 0.55)
    return lp, {"wet": 1.15, "size": 1.25}


def track_hub(seed: int = 72) -> tuple[Loop, dict]:
    random.seed(seed)
    lp = Loop(bpm=66, bars=16)
    prog = [Dm, Fmaj, Cmaj, Am, Dm, Gm, Asus, Dm]
    place_chords(lp, prog, 2, organ_gain=0.55, choir_gain=0.0, cello_gain=0.8)
    for off in (6.0, 38.0):
        for b, m in TAPER_MOTIF:
            lp.add(off + b, celesta(m), 0.6)
    # a distant bell, low, once per half-loop
    lp.add(24.0, bell(n(D, 4), 8.0), 0.45)
    lp.add(56.0, bell(n(A, 3), 8.0), 0.45)
    return lp, {"wet": 1.0, "size": 1.15}


def track_r1(seed: int = 73) -> tuple[Loop, dict]:
    random.seed(seed)
    lp = Loop(bpm=54, bars=16)
    # Cold drone with a minor-second smear (Eb against D) — damp, unresolved.
    lp.add(0.0, organ(n(D, 1), 16 * 4 * lp.beat + 0.0, 4.0, 4.0, 1.0), 0.9)
    lp.add(0.0, organ(n(A, 1), 16 * 4 * lp.beat, 5.0, 5.0, 0.7), 0.7)
    prog = [Dm, Dm, Gm, Dm, Bb, Asus, Gm, Dm]
    place_chords(lp, prog, 2, organ_gain=0.0, choir_gain=0.5, cello_gain=0.55, vowel="oo", choir_lift=0)
    for off, tn in ((12.0, n(3, 4)), (44.0, n(1, 4))):  # Eb / Db clusters
        lp.add(off, choir(tn, 10 * lp.beat, 3.0, 3.5, "oo"), 0.35)
    # low bell strokes
    for off, m in ((8.0, n(D, 3)), (30.0, n(A, 2)), (52.0, n(G, 2))):
        lp.add(off, bell(m, 9.0), 0.55)
    # rain-like droplets (seeded, sparse)
    scale = [n(D, 6), n(F, 6), n(A, 5), n(C, 6), n(E, 6), n(G, 5)]
    total_beats = 16 * 4
    b = 1.5
    while b < total_beats:
        lp.add(b, rain_pluck(random.choice(scale)), 0.22 + random.random() * 0.12)
        b += 2.0 + random.random() * 4.0
    return lp, {"wet": 1.3, "size": 1.35, "damp": 0.55}


def track_boss(seed: int = 74) -> tuple[Loop, dict]:
    random.seed(seed)
    lp = Loop(bpm=90, bars=16)
    prog = [Dm, Dm, Bb, Asus, Dm, Gm, Bb, Asus]
    place_chords(lp, prog, 2, organ_gain=0.45, choir_gain=0.5, cello_gain=0.0, vowel="ah")
    # Cello ostinato: driving eighths on the root with an upper-fifth turn every 4th beat
    pattern = [0, 0, 7, 0, 0, 0, 7, 10]
    cache: dict[int, list[float]] = {}
    for ci, (root, _tones) in enumerate(prog):
        for bar in range(2):
            base = (ci * 2 + bar) * 4.0
            for k, off in enumerate(pattern):
                m = root + off
                if m not in cache:
                    cache[m] = cello(m, 0.28 * lp.beat, 0.02, 0.18, 1.3)
                lp.add(base + k * 0.5, cache[m], 0.85)
    # Timpani on 1 and 3, with a push before bar lines
    tim_hi, tim_lo = timpani(n(D, 2)), timpani(n(A, 1))
    for bar in range(16):
        base = bar * 4.0
        lp.add(base, tim_hi, 0.9)
        lp.add(base + 2.0, tim_lo, 0.7)
        if bar % 2 == 1:
            lp.add(base + 3.5, tim_lo, 0.6)
    # Dawn Bell motif falling out of tune with itself: bars 5-8 and 13-16, last note withheld.
    for start in (16.0, 48.0):
        for k, m in enumerate(BELL_MOTIF):
            lp.add(start + k * 1.0 + 0.0, bell(m, 4.5), 0.5)
    return lp, {"wet": 0.7, "size": 0.8, "damp": 0.3}


TRACKS = {
    "title": (track_title, "Title screen / menus"),
    "hub": (track_hub, "R0 Lychgate hub"),
    "r1": (track_r1, "R1 Sunken Rows"),
    "boss": (track_boss, "Boss encounters"),
}


BPM = {"title": 60, "hub": 66, "r1": 54, "boss": 90}
VOLUME_DB = {"title": -4.0, "hub": -7.0, "r1": -7.0, "boss": -4.0}  # in-game gain per track (Music bus slider on top)


def render(name: str) -> Path:
    fn, _desc = TRACKS[name]
    lp, rv = fn()
    left, right = reverb(lp.buf, rv.get("wet", 1.0), rv.get("size", 1.0), rv.get("damp", 0.35))
    path = write_ogg(name, left, right)
    return path


def main(argv: list[str]) -> None:
    if shutil.which("ffmpeg") is None:
        sys.exit("ffmpeg is required to encode .ogg")
    names = argv or list(TRACKS)
    manifest = {}
    for name in names:
        p = render(name)
        print("wrote", p)
    for name, (_fn, desc) in TRACKS.items():
        manifest[name] = {"file": f"{name}.ogg", "desc": desc, "bpm": BPM[name], "volume_db": VOLUME_DB[name]}
    (OUT / "music_manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main(sys.argv[1:])
