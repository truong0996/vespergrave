#!/usr/bin/env python3
"""Procedural SFX for the slice (07 §5.2). Pure stdlib, deterministic (fixed seed).

    python3 game/tools/audio/synth_sfx.py [--out game/assets/audio/sfx] [--only name,...]

Writes 16-bit mono WAV files + `sfx_manifest.json` (name -> file, volume_db, pitch_jitter, bus).
The recipes are the source of truth: tweak a recipe here and re-run, never edit the WAV by hand.
Palette of sound: wax/cloth/stone/bell/breath. No sample from any existing game.
"""
from __future__ import annotations

import argparse
import json
import math
import random
import struct
import wave
from pathlib import Path

SR = 32000
TAU = math.pi * 2.0


# ---------------------------------------------------------------- primitives
def n_samples(sec: float) -> int:
    return max(1, int(sec * SR))


def silence(sec: float) -> list[float]:
    return [0.0] * n_samples(sec)


def env_exp(i: int, n: int, attack: float = 0.004, decay: float = 6.0) -> float:
    t = i / SR
    a = min(1.0, t / max(attack, 1e-5))
    return a * math.exp(-decay * (i / n))


def sine(freq: float, sec: float, phase: float = 0.0) -> list[float]:
    return [math.sin(TAU * freq * (i / SR) + phase) for i in range(n_samples(sec))]


def sweep(f0: float, f1: float, sec: float, curve: float = 1.0) -> list[float]:
    """Sine with an exponential-ish frequency glide from f0 to f1."""
    n = n_samples(sec)
    out, ph = [], 0.0
    for i in range(n):
        k = (i / n) ** curve
        f = f0 + (f1 - f0) * k
        ph += TAU * f / SR
        out.append(math.sin(ph))
    return out


def saw(freq: float, sec: float) -> list[float]:
    n = n_samples(sec)
    return [2.0 * ((freq * i / SR) % 1.0) - 1.0 for i in range(n)]


def square(freq: float, sec: float, duty: float = 0.5) -> list[float]:
    n = n_samples(sec)
    return [1.0 if ((freq * i / SR) % 1.0) < duty else -1.0 for i in range(n)]


def noise(sec: float, rng: random.Random) -> list[float]:
    return [rng.uniform(-1.0, 1.0) for _ in range(n_samples(sec))]


def lowpass(x: list[float], cutoff: float) -> list[float]:
    a = 1.0 - math.exp(-TAU * cutoff / SR)
    y, s = [], 0.0
    for v in x:
        s += a * (v - s)
        y.append(s)
    return y


def highpass(x: list[float], cutoff: float) -> list[float]:
    lp = lowpass(x, cutoff)
    return [v - l for v, l in zip(x, lp)]


def bandpass(x: list[float], lo: float, hi: float) -> list[float]:
    return highpass(lowpass(x, hi), lo)


def shape(x: list[float], decay: float = 6.0, attack: float = 0.004) -> list[float]:
    n = len(x)
    return [v * env_exp(i, n, attack, decay) for i, v in enumerate(x)]


def gain(x: list[float], g: float) -> list[float]:
    return [v * g for v in x]


def mix(*tracks: list[float]) -> list[float]:
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for t in tracks:
        for i, v in enumerate(t):
            out[i] += v
    return out


def delay(x: list[float], sec: float) -> list[float]:
    return silence(sec) + x


def bell(freq: float, sec: float, brightness: float = 1.0, decay: float = 5.0) -> list[float]:
    """Inharmonic partials with individual decays: a small hand bell / chime."""
    ratios = [(1.0, 1.0), (2.0, 0.6), (2.76, 0.5 * brightness), (5.4, 0.3 * brightness), (8.93, 0.15 * brightness)]
    n = n_samples(sec)
    out = [0.0] * n
    for k, (r, amp) in enumerate(ratios):
        d = decay * (1.0 + 0.9 * k)
        for i in range(n):
            out[i] += amp * math.sin(TAU * freq * r * i / SR) * math.exp(-d * i / n)
    return out


def thud(freq: float, sec: float, drop: float = 0.45) -> list[float]:
    return shape(sweep(freq, freq * drop, sec, 0.6), 7.0, 0.001)


def normalize(x: list[float], peak: float = 0.9) -> list[float]:
    m = max(abs(v) for v in x) or 1.0
    return [v / m * peak for v in x]


def make_loop(x: list[float], xfade_sec: float = 0.5) -> list[float]:
    """Seamless loop: the tail (extra `xfade_sec` generated past the loop end) is cross-faded into the head."""
    xf = n_samples(xfade_sec)
    n = len(x) - xf
    out = x[:n]
    for i in range(xf):
        k = i / xf
        out[i] = out[i] * k + x[n + i] * (1.0 - k)
    return out


def fade_out(x: list[float], sec: float = 0.01) -> list[float]:
    k = min(len(x), n_samples(sec))
    for i in range(k):
        x[len(x) - 1 - i] *= i / k
    return x


# ---------------------------------------------------------------- recipes
# Each recipe: (rng) -> samples. Manifest data lives in META.
def r_jump(rng):
    return mix(shape(lowpass(noise(0.12, rng), 1800), 9, 0.002), gain(shape(sweep(180, 360, 0.12), 8), 0.35))


def r_land(rng):
    return mix(thud(110, 0.14), gain(shape(lowpass(noise(0.08, rng), 700), 12, 0.001), 0.6))


def r_dash(rng):
    sw = bandpass(noise(0.22, rng), 500, 5200)
    n = len(sw)
    sw = [v * math.sin(math.pi * i / n) ** 1.5 for i, v in enumerate(sw)]  # swell in and out
    return mix(gain(sw, 0.9), gain(shape(sweep(260, 90, 0.22), 5), 0.25))


def r_slash_a(rng):
    s = bandpass(noise(0.16, rng), 900, 6500)
    n = len(s)
    s = [v * math.sin(math.pi * (i / n) ** 0.6) for i, v in enumerate(s)]
    return mix(s, gain(shape(sweep(900, 300, 0.1), 9), 0.2))


def r_slash_b(rng):
    s = bandpass(noise(0.18, rng), 700, 5200)
    n = len(s)
    s = [v * math.sin(math.pi * (i / n) ** 0.5) for i, v in enumerate(s)]
    return mix(s, gain(shape(sweep(700, 240, 0.12), 9), 0.25))


def r_hit_flesh(rng):
    """Taper's flame cuts wax/shade: soft wet thump + hiss."""
    return mix(thud(150, 0.12), gain(shape(bandpass(noise(0.16, rng), 1500, 5000), 11, 0.001), 0.5))


def r_hit_armor(rng):
    return mix(gain(shape(bandpass(noise(0.1, rng), 2500, 7000), 14, 0.0005), 0.7),
               gain(bell(1240, 0.28, 1.4, 8.0), 0.45), thud(200, 0.08))


def r_parry(rng):
    """Perfect parry: a bright bell 'ting' (bell leitmotif)."""
    return mix(bell(1568, 0.9, 1.1, 4.0), gain(bell(2349, 0.6, 0.8, 5.0), 0.4),
               gain(shape(bandpass(noise(0.05, rng), 3000, 9000), 20, 0.0005), 0.5))


def r_clash(rng):
    return mix(gain(bell(880, 0.35, 1.6, 9.0), 0.6), gain(shape(bandpass(noise(0.09, rng), 1800, 7500), 16, 0.0005), 0.8))


def r_pogo(rng):
    return mix(gain(shape(sweep(300, 640, 0.14), 7), 0.7), gain(bell(1100, 0.2, 1.0, 10.0), 0.3))


def r_hurt(rng):
    return mix(gain(thud(130, 0.22, 0.4), 0.9), gain(shape(sweep(420, 160, 0.2), 6), 0.45),
               gain(shape(bandpass(noise(0.15, rng), 800, 3500), 9, 0.001), 0.4))


def r_remelt(rng):
    """Heal: soft rising shimmer of wax melting back together."""
    base = shape(sweep(260, 520, 0.7, 1.4), 2.2, 0.08)
    shim = [v * (0.5 + 0.5 * math.sin(TAU * 7 * i / SR)) for i, v in enumerate(shape(lowpass(noise(0.7, rng), 3500), 2.5, 0.1))]
    return mix(base, gain(shim, 0.35), gain(delay(bell(1046, 0.5, 0.6, 5.0), 0.25), 0.3))


def r_cast(rng):
    return mix(gain(shape(sweep(200, 900, 0.3, 1.5), 3.5, 0.02), 0.6), gain(shape(highpass(noise(0.3, rng), 1500), 4, 0.02), 0.3))


def r_cast_release(rng):
    return mix(gain(shape(sweep(700, 220, 0.25), 6, 0.002), 0.7), gain(shape(bandpass(noise(0.2, rng), 600, 4000), 8, 0.001), 0.5))


def r_death(rng):
    return mix(gain(shape(sweep(240, 55, 1.4, 0.7), 2.2, 0.01), 0.9), gain(shape(lowpass(noise(1.0, rng), 500), 3, 0.02), 0.4),
               gain(delay(bell(330, 1.3, 0.3, 3.0), 0.1), 0.35))


def r_obol(rng):
    return mix(bell(2093, 0.28, 0.7, 9.0), gain(delay(bell(2794, 0.3, 0.7, 9.0), 0.05), 0.7))


def r_respawn(rng):
    notes = [(523, 0.0), (659, 0.12), (784, 0.24), (1046, 0.36)]
    return mix(*[gain(delay(bell(f, 0.8, 0.5, 4.0), t), 0.55) for f, t in notes])


def r_altar(rng):
    """Altar lit: low organ-ish swell + bell."""
    org = mix(*[gain(shape(sine(f, 1.4), 1.6, 0.25), a) for f, a in ((110, 0.5), (165, 0.3), (220, 0.25), (330, 0.12))])
    return mix(org, gain(delay(bell(784, 1.0, 0.6, 3.5), 0.15), 0.4))


def r_door(rng):
    return mix(gain(thud(70, 0.35, 0.6), 0.9), gain(shape(lowpass(noise(0.4, rng), 600), 5, 0.05), 0.5))


def r_lever(rng):
    return mix(gain(shape(square(95, 0.1, 0.3), 14, 0.001), 0.35), gain(shape(bandpass(noise(0.12, rng), 400, 2500), 12, 0.001), 0.6),
               gain(delay(thud(90, 0.18), 0.09), 0.8))


def r_pickup(rng):
    notes = [(784, 0.0), (988, 0.09), (1319, 0.18)]
    return mix(*[gain(delay(bell(f, 0.6, 0.6, 5.0), t), 0.6) for f, t in notes])


def r_ui_move(rng):
    return gain(shape(sine(880, 0.04), 20, 0.001), 0.6)


def r_ui_select(rng):
    return mix(gain(bell(1175, 0.18, 0.6, 10.0), 0.7), gain(delay(bell(1568, 0.2, 0.6, 10.0), 0.05), 0.5))


def r_ui_back(rng):
    return gain(shape(sweep(700, 420, 0.1), 12, 0.001), 0.7)


def r_buy(rng):
    return mix(gain(shape(bandpass(noise(0.07, rng), 2500, 8000), 16, 0.0005), 0.6),
               gain(delay(bell(1760, 0.3, 0.9, 8.0), 0.03), 0.6), gain(delay(bell(2349, 0.3, 0.9, 8.0), 0.09), 0.45))


def r_sigil(rng):
    return mix(gain(thud(180, 0.12), 0.6), gain(shape(bandpass(noise(0.25, rng), 3000, 9000), 7, 0.001), 0.35),
               gain(delay(bell(659, 0.8, 0.8, 4.0), 0.08), 0.5))


def r_telegraph(rng):
    """Enemy windup warning: rising, slightly dissonant, must cut through music."""
    return mix(gain(shape(sweep(420, 760, 0.22, 1.3), 2.0, 0.01), 0.6), gain(shape(sweep(445, 800, 0.22, 1.3), 2.0, 0.01), 0.5),
               gain(shape(highpass(noise(0.2, rng), 3000), 3, 0.02), 0.2))


def r_enemy_hit(rng):
    return mix(thud(170, 0.1), gain(shape(bandpass(noise(0.08, rng), 1200, 4500), 14, 0.001), 0.5))


def r_enemy_death(rng):
    return mix(gain(shape(sweep(300, 70, 0.5, 0.8), 4, 0.003), 0.8), gain(shape(lowpass(noise(0.45, rng), 1400), 5, 0.002), 0.5))


def r_boss_roar(rng):
    s = mix(gain(saw(70, 1.1), 0.5), gain(saw(73.5, 1.1), 0.4), gain(shape(lowpass(noise(1.1, rng), 700), 1.2, 0.1), 0.5))
    s = lowpass(s, 900)
    n = len(s)
    return [v * math.sin(math.pi * (i / n) ** 0.6) for i, v in enumerate(s)]


def r_boss_slam(rng):
    return mix(gain(thud(55, 0.6, 0.35), 1.0), gain(shape(lowpass(noise(0.5, rng), 500), 4, 0.001), 0.7))


def r_wall_break(rng):
    return mix(gain(thud(80, 0.4, 0.5), 0.8), gain(shape(bandpass(noise(0.5, rng), 300, 3000), 4, 0.001), 0.8))


def r_footstep(rng):
    return mix(gain(shape(lowpass(noise(0.07, rng), 900), 18, 0.001), 0.8), gain(thud(100, 0.06), 0.4))


def r_sconce(rng):
    return mix(gain(shape(bandpass(noise(0.35, rng), 1000, 4500), 4.5, 0.01), 0.5), gain(thud(120, 0.1), 0.3))


def r_ignite(rng):
    return mix(gain(shape(bandpass(noise(0.45, rng), 400, 3500), 3.5, 0.02), 0.7), gain(shape(sweep(120, 300, 0.4), 4, 0.02), 0.4))


def r_rain_loop(rng):
    """Steady rainfall on stone and cloth: hiss + low patter, 4 s seamless loop (bus Ambient)."""
    total = 4.0 + 0.5
    hiss = bandpass(noise(total, rng), 1800, 9000)
    patter = lowpass(noise(total, rng), 700)
    drops = silence(total)
    for _ in range(int(total * 70)):  # sparse close drops: tiny decaying pings
        start = rng.randrange(0, len(drops) - 400)
        amp = rng.uniform(0.1, 0.35)
        freq = rng.uniform(1800, 3200)
        for j in range(380):
            drops[start + j] += amp * math.sin(TAU * freq * j / SR) * math.exp(-j / 45.0)
    return make_loop(mix(gain(hiss, 0.7), gain(patter, 0.9), drops), 0.5)


# name -> (recipe, volume_db, pitch_jitter, bus[, loop])
META: dict[str, tuple] = {
    "jump": (r_jump, -8.0, 0.06, "SFX"), "land": (r_land, -7.0, 0.05, "SFX"),
    "dash": (r_dash, -6.0, 0.04, "SFX"), "slash_a": (r_slash_a, -6.0, 0.05, "SFX"),
    "slash_b": (r_slash_b, -6.0, 0.05, "SFX"), "hit_flesh": (r_hit_flesh, -4.0, 0.06, "SFX"),
    "hit_armor": (r_hit_armor, -4.0, 0.05, "SFX"), "parry": (r_parry, -2.0, 0.0, "SFX"),
    "clash": (r_clash, -4.0, 0.03, "SFX"), "pogo": (r_pogo, -6.0, 0.04, "SFX"),
    "hurt": (r_hurt, -3.0, 0.03, "SFX"), "remelt": (r_remelt, -6.0, 0.0, "SFX"),
    "cast": (r_cast, -7.0, 0.02, "SFX"), "cast_release": (r_cast_release, -6.0, 0.03, "SFX"),
    "death": (r_death, -3.0, 0.0, "SFX"), "obol": (r_obol, -9.0, 0.04, "SFX"),
    "respawn": (r_respawn, -7.0, 0.0, "SFX"), "altar": (r_altar, -6.0, 0.0, "SFX"),
    "door": (r_door, -6.0, 0.03, "SFX"), "lever": (r_lever, -6.0, 0.03, "SFX"),
    "pickup": (r_pickup, -6.0, 0.0, "SFX"), "ui_move": (r_ui_move, -14.0, 0.02, "SFX"),
    "ui_select": (r_ui_select, -9.0, 0.0, "SFX"), "ui_back": (r_ui_back, -11.0, 0.0, "SFX"),
    "buy": (r_buy, -8.0, 0.0, "SFX"), "sigil": (r_sigil, -6.0, 0.0, "SFX"),
    "telegraph": (r_telegraph, -2.0, 0.02, "SFX"), "enemy_hit": (r_enemy_hit, -5.0, 0.06, "SFX"),
    "enemy_death": (r_enemy_death, -4.0, 0.05, "SFX"), "boss_roar": (r_boss_roar, -3.0, 0.0, "SFX"),
    "boss_slam": (r_boss_slam, -2.0, 0.02, "SFX"), "wall_break": (r_wall_break, -3.0, 0.03, "SFX"),
    "footstep": (r_footstep, -12.0, 0.1, "SFX"), "sconce": (r_sconce, -9.0, 0.03, "SFX"),
    "ignite": (r_ignite, -5.0, 0.03, "SFX"),
    "rain_loop": (r_rain_loop, -14.0, 0.0, "Ambient", True),
}


def write_wav(path: Path, samples: list[float]) -> None:
    data = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, v)) * 32767)) for v in samples)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)


def build(out: Path, only: set[str] | None = None) -> dict:
    out.mkdir(parents=True, exist_ok=True)
    manifest: dict[str, dict] = {}
    for idx, (name, meta) in enumerate(META.items()):
        fn, vol_db, jitter, bus = meta[:4]
        loop = len(meta) > 4 and bool(meta[4])
        if only and name not in only:
            continue
        rng = random.Random(1000 + idx)  # per-sound seed: adding a sound never changes the others
        raw = fn(rng)
        samples = normalize(raw, 0.6) if loop else fade_out(normalize(raw, 0.9))
        write_wav(out / f"{name}.wav", samples)
        manifest[name] = {"file": f"{name}.wav", "volume_db": vol_db, "pitch_jitter": jitter, "bus": bus,
                          "length": round(len(samples) / SR, 3)}
        if loop:
            manifest[name]["loop"] = True
    return manifest


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=str(Path(__file__).resolve().parents[2] / "assets" / "audio" / "sfx"))
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    out = Path(a.out)
    only = {s for s in a.only.split(",") if s} or None
    manifest = build(out, only)
    if only is None:
        (out / "sfx_manifest.json").write_text(json.dumps(manifest, indent=2, sort_keys=True) + "\n")
    print(f"wrote {len(manifest)} sounds to {out}")


if __name__ == "__main__":
    main()
