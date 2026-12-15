"""Original soundtrack, ambience and sound effects for Throw into Dimensions! (v0.3).

Run:  python3 tools/audio/compose.py
Writes:
  assets/audio/TID_Music.ogg   music loops + rarity cues + ambience loops, one file (stereo)
  assets/audio/TID_Sfx.ogg     every sound effect, one file (mono)
  assets/audio/preview/*.ogg   each piece on its own, to listen to
  src/shared/Generated/AudioMap.luau  where every piece starts in its file (Sound.PlaybackRegion)

Packing everything into two files keeps the number of uploads to Roblox minimal.
Music: arranged in soundtrack.py, rendered with the MIT/CC0 MuseScore General SoundFont (score.py).
Ambience and effects: synthesized here from scratch. No loops or melodies from anyone else.
"""
from __future__ import annotations

import math
import os
import subprocess
import sys
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import soundtrack  # noqa: E402
from synth import (SR, TAU, band, convolve, crash, fade, fft_filter, inst, kick, make_ir, master, midi, noise, normalize, rng, timpani, to_stereo)  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "audio")
PREVIEW = os.path.join(OUT, "preview")


# ================================================================== music
# The soundtrack (music loops and rarity cues) is arranged in tools/audio/soundtrack.py and rendered with
# real instrument samples by tools/audio/score.py. This file packs it with the ambience and effects.


# shared synth pieces used by several effects
def boom(dur: float = 2.0, f: float = 50) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    body = np.sin(TAU * np.cumsum(f * (1 + 1.5 * np.exp(-t * 6))) / SR) * np.exp(-t * 2.2)
    rumble = fft_filter(noise(dur), hi=300) * np.exp(-t * 2.5) * 1.2
    crack = fft_filter(noise(dur), lo=1500) * np.exp(-t * 14) * 0.6
    return body + rumble + crack


def glitch_burst(dur: float) -> np.ndarray:
    n = int(dur * SR)
    out = np.zeros(n)
    i = 0
    while i < n:
        seg = int(rng().uniform(0.008, 0.04) * SR)
        kind = rng().integers(0, 3)
        t = np.arange(seg) / SR
        if kind == 0:
            x = np.sign(np.sin(TAU * rng().uniform(200, 3000) * t))
        elif kind == 1:
            x = rng().standard_normal(seg)
        else:
            x = np.sin(TAU * rng().uniform(60, 400) * t)
        out[i: i + seg] = x[: n - i] * rng().uniform(0.3, 0.8)
        i += seg
    return np.round(out * 5) / 5 * 0.5


# ================================================================== ambience loops
def loopify(x: np.ndarray, seconds: float, xfade: float = 1.5) -> np.ndarray:
    """x must be at least seconds + xfade long; returns a seamless loop of `seconds`."""
    n, f = int(seconds * SR), int(xfade * SR)
    y = x[..., :n].copy()
    w = np.linspace(0, 1, f)
    y[..., :f] = x[..., :f] * w + x[..., n: n + f] * (1 - w)
    return y


def slow_lfo(seconds: float, rate: float, depth: float, base: float = 1.0, phase: float = 0.0) -> np.ndarray:
    t = np.arange(int(seconds * SR)) / SR
    return base + depth * np.sin(TAU * rate * t + phase)


def sampled_layer(total: float, events, program: int, lufs: float = -26.0, verb: float = 0.3, seed: int = 0) -> np.ndarray:
    """Real instrument samples (MuseScore General SoundFont) as a stereo ambience layer of `total` seconds.
    events: (seconds, midi_note, seconds_long, velocity, pan)."""
    import score
    song = score.Song(f"amb{program}-{seed}", 60, int(math.ceil(total / 4)) + 1, seed=seed)
    song.lufs = lufs
    song.reverb.update(room_size=0.7, level=0.8)
    song.master_comp.update(ratio=1.2)
    parts = {}
    for t, note, dur, vel, pan in events:
        key = round(pan, 1)
        if key not in parts:
            parts[key] = song.part(f"p{key}", program, pan=key, verb=verb, humanize=0)
        parts[key].n(t, note, dur, vel)
    x = song.render("oneshot", tail_sec=2.0, length_sec=total).astype(np.float64)
    if x.shape[1] < int(total * SR):
        x = np.pad(x, ((0, 0), (0, int(total * SR) - x.shape[1])))
    return x[:, : int(total * SR)]


def birds(total: float, count: int, seed: int, lufs: float = -27.0) -> np.ndarray:
    r = np.random.default_rng(seed)
    ev = []
    for _ in range(count):
        t = r.uniform(0, total - 1.5)
        pan = float(r.choice([-0.8, -0.4, 0.0, 0.4, 0.8]))
        base = int(r.integers(84, 96))
        for k in range(int(r.integers(1, 4))):  # little phrases of 1-3 calls
            ev.append((t + k * r.uniform(0.18, 0.35), base + int(r.integers(-2, 3)), r.uniform(0.25, 0.6), int(r.integers(60, 100)), pan))
    return sampled_layer(total, ev, 123, lufs, 0.3, seed)


def amb_lobby() -> np.ndarray:
    L, X = 24.0, 1.5
    total = L + X
    wind = np.vstack([band(noise(total), 500, 0.8) * slow_lfo(total, 1 / 12.5, 0.45, 0.8, p) for p in (0, 1.7)]) * 0.35
    water = np.vstack([fft_filter(noise(total), lo=300, hi=2500) for _ in range(2)]) * 0.06
    # sea waves on the beach (sampled), and real bird calls
    waves = sampled_layer(total, [(t, 60 + k % 3, 9.0, 70 + 8 * (k % 2), (-0.5, 0.5)[k % 2]) for k, t in enumerate(np.arange(0, total, 4.5))], 122, -30, 0.2, 7)
    out = wind * 0.7 + water * 0.5 + waves * 0.9 + birds(total, 9, 100) * 1.0
    return master(loopify(out, L, X), drive=1.0, target_rms=0.035)


def amb_sanctuary() -> np.ndarray:
    L, X = 24.0, 1.5
    total = L + X
    n = int(total * SR)
    t = np.arange(n) / SR
    insects = np.vstack([band(noise(total), 5200 + 300 * c, 6) * (0.5 + 0.5 * np.sin(TAU * 38 * t + c)) ** 4
                         * (0.6 + 0.4 * np.sin(TAU * t / 6 + c * 2)) for c in (0, 1)]) * 0.35
    stream = np.vstack([band(noise(total), 1200, 0.6) * (0.8 + 0.2 * np.abs(np.sin(TAU * 3.1 * t + c))) for c in (0, 1)]) * 0.07
    out = insects + stream
    for k in range(10):  # frogs
        t0 = int(rng().uniform(0, total - 0.5) * SR)
        d = 0.18
        tt = np.arange(int(d * SR)) / SR
        croak = np.sign(np.sin(TAU * 18 * tt)) * 0.5 + 0.5
        croak = band(croak * np.sin(TAU * rng().uniform(180, 260) * tt), 500, 1.5) * np.sin(np.pi * tt / d) * 0.6
        out[:, t0: t0 + len(croak)] += to_stereo(croak, rng().uniform(-0.9, 0.9))
    out = out + birds(total, 5, 300, -31)
    return master(loopify(out, L, X), drive=1.0, target_rms=0.035)


def amb_portal() -> np.ndarray:
    L, X = 16.0, 1.5
    total = L + X
    n = int(total * SR)
    t = np.arange(n) / SR
    hum = sum(np.sin(TAU * f * t) * a for f, a in ((55, 0.5), (55.4, 0.4), (110, 0.25), (165.3, 0.12), (220.2, 0.08)))
    hum *= 0.7 + 0.3 * np.sin(TAU * t / 4)
    shimmer = np.zeros(n)
    for k in range(12):
        t0 = rng().uniform(0, total - 2)
        f0 = rng().uniform(1200, 3000)
        d = 1.6
        tt = np.arange(int(d * SR)) / SR
        sh = np.sin(TAU * np.cumsum(f0 * (1 + 0.3 * tt / d)) / SR) * np.sin(np.pi * tt / d) ** 2 * 0.06
        i0 = int(t0 * SR)
        shimmer[i0: i0 + len(sh)] += sh[: n - i0]
    whoosh = band(noise(total), 900, 0.7) * (0.5 + 0.5 * np.sin(TAU * t / 2.0)) ** 2 * 0.12
    out = np.vstack([hum + shimmer + whoosh, hum + np.roll(shimmer, 9000) + np.roll(whoosh, 4000)])
    return master(loopify(out, L, X), drive=1.0, target_rms=0.035)


def wind_flight() -> np.ndarray:
    L, X = 6.0, 1.0
    total = L + X
    t = np.arange(int(total * SR)) / SR
    lo = fft_filter(noise(total), lo=80, hi=900)
    hi = fft_filter(noise(total), lo=1500, hi=6000)
    m = 0.5 + 0.5 * np.sin(TAU * t / 3.0)
    x = lo * (0.8 + 0.2 * m) + hi * 0.35 * m
    out = np.vstack([x, np.roll(x, 3000)])
    return master(loopify(out, L, X), drive=1.0, target_rms=0.05)


# ---- Buccaneer Seas: synth sea sounds (all made here from noise and sine waves)
def gull_call(seed: int, calls: int = 3) -> np.ndarray:
    """A gull: a falling, nasal 'kee-ow' a few times."""
    r = np.random.default_rng(seed)
    parts = []
    t0 = 0.0
    for _ in range(calls):
        d = r.uniform(0.22, 0.34)
        t = _t(d)
        f0 = r.uniform(1500, 1900)
        f = f0 * (1 - 0.35 * (t / d) ** 1.5) * (1 + 0.04 * np.sin(TAU * 32 * t))
        ph = TAU * np.cumsum(f) / SR
        voice = np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.3 * np.sin(3 * ph)
        env = np.sin(np.pi * np.clip(t / d, 0, 1)) ** 0.7
        parts.append((band(voice * env, 2200, 0.8) * 0.5, t0))
        t0 += d + r.uniform(0.05, 0.16)
    return mixdown(*parts)


def bubble_run(d: float, count: int, seed: int, lo: float = 500, hi: float = 1400) -> np.ndarray:
    """Bubbles: short sine blips whose pitch jumps up as they leave (the classic bubble shape)."""
    r = np.random.default_rng(seed)
    out = np.zeros(int(d * SR))
    for _ in range(count):
        bd = r.uniform(0.03, 0.09)
        t = _t(bd)
        f0 = r.uniform(lo, hi)
        f = f0 * (1 + 2.2 * t / bd)
        b = np.sin(TAU * np.cumsum(f) / SR) * np.exp(-t * 40) * r.uniform(0.3, 1)
        i = int(r.uniform(0, d - bd) * SR)
        out[i: i + len(b)] += b[: len(out) - i]
    return out


def waves_layer(total: float, every: float, seed: int) -> np.ndarray:
    """Waves rolling in and washing out: swells of low noise with a hiss on the crest."""
    r = np.random.default_rng(seed)
    n = int(total * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    k = 0.0
    while k < total:
        d = r.uniform(3.0, 4.6)
        i0 = int(k * SR)
        tt = np.arange(min(int(d * SR), n - i0)) / SR
        env = np.sin(np.pi * np.clip(tt / d, 0, 1)) ** 2 * (tt / d < 0.6) + np.exp(-(tt - 0.6 * d) * 2.2) * (tt / d >= 0.6) * (np.sin(np.pi * 0.6) ** 2)
        out[i0: i0 + len(tt)] += env * r.uniform(0.6, 1.0)
        k += every * r.uniform(0.8, 1.2)
    low = fft_filter(noise(total), lo=60, hi=700) * out
    hiss = fft_filter(noise(total), lo=1800, hi=7000) * out ** 3 * 0.35
    return (low + hiss) * (0.9 + 0.1 * np.sin(TAU * t / 9))


def amb_seas() -> np.ndarray:
    L, X = 24.0, 1.5
    total = L + X
    n = int(total * SR)
    waves = np.vstack([waves_layer(total, 4.2, 11), waves_layer(total, 4.9, 12)]) * 0.55
    wind = np.vstack([band(noise(total), 420, 0.8) * slow_lfo(total, 1 / 11, 0.4, 0.8, p) for p in (0, 2.1)]) * 0.18
    out = waves + wind
    r = np.random.default_rng(13)
    for k in range(6):  # gulls overhead
        g = gull_call(100 + k, int(r.integers(2, 4))) * 0.5
        i0 = int(r.uniform(0, total - 1.5) * SR)
        out[:, i0: i0 + len(g)] += to_stereo(g[: n - i0], float(r.uniform(-0.8, 0.8)))
    for k in range(3):  # a ship's timbers creaking
        c = creak(0.9, 200 + k) * 0.35
        i0 = int(r.uniform(0, total - 1.2) * SR)
        out[:, i0: i0 + len(c)] += to_stereo(c[: n - i0], float(r.uniform(-0.5, 0.5)))
    return master(loopify(out, L, X), drive=1.0, target_rms=0.035)


def creak(d: float, seed: int) -> np.ndarray:
    """Wood under strain: stick-slip clicks whose rate glides, through a woody resonance."""
    r = np.random.default_rng(seed)
    t = _t(d)
    rate = r.uniform(28, 45) * (1 + 0.6 * np.sin(np.pi * t / d))
    ph = np.cumsum(rate) / SR
    clicks = (np.diff(np.floor(ph), prepend=0) > 0).astype(float)
    x = band(clicks + noise(d) * 0.02, r.uniform(600, 900), 3) + band(clicks, 1700, 4) * 0.5
    return x * np.sin(np.pi * np.clip(t / d, 0, 1)) ** 0.5


# ================================================================== sound effects (mono)
def _t(d):
    return np.arange(int(d * SR)) / SR


def tone(f, d, decay=8.0, kind="sine"):
    t = _t(d)
    ph = TAU * f * t
    w = np.sin(ph) if kind == "sine" else (np.sign(np.sin(ph)) * 0.6 if kind == "square" else (2 * ((f * t) % 1) - 1) * 0.6)
    return w * np.exp(-t * decay)


def sweep(f0, f1, d, kind="sine", curve="exp"):
    t = _t(d)
    f = f0 * (f1 / f0) ** (t / d) if curve == "exp" else f0 + (f1 - f0) * t / d
    ph = TAU * np.cumsum(f) / SR
    return np.sin(ph) if kind == "sine" else np.sign(np.sin(ph)) * 0.6


def mixdown(*parts):
    n = max(int(off * SR) + len(p) for p, off in parts)
    out = np.zeros(n)
    for p, off in parts:
        i = int(off * SR)
        out[i: i + len(p)] += p[: n - i]
    return out


def plus(*xs):
    return mixdown(*[(x, 0) for x in xs])


def notes_seq(name, seq, step, dur=0.4, vel=1.0):
    parts = []
    for i, n in enumerate(seq):
        parts.append((inst(name, midi(n), dur) * vel, i * step))
    return mixdown(*parts)


def whoosh(d=0.6, f0=300, f1=3000):
    t = _t(d)
    x = noise(d)
    e = np.sin(np.pi * np.clip(t / d, 0, 1)) ** 2
    lo = fft_filter(x, lo=f0, hi=f0 * 2)
    hi = fft_filter(x, lo=f1 / 2, hi=f1)
    m = t / d
    return (lo * (1 - m) + hi * m) * e


def sfx_reverb(x, amount=0.25, rt=1.0):
    ir = make_ir(rt, rt * 1.4)[0:1]
    w = convolve(x[None, :], ir)[0]
    y = np.zeros(len(w))
    y[: len(x)] += x
    y += w * amount
    cut = len(y)
    while cut > len(x) and abs(y[cut - 1]) < 1e-3:
        cut -= 1
    return y[: max(cut, len(x))]


def build_sfx() -> dict[str, np.ndarray]:
    S: dict[str, np.ndarray] = {}
    # ---- UI
    S["ui_click"] = tone(1800, 0.05, 90) * 0.5 + tone(900, 0.05, 60) * 0.4
    S["ui_hover"] = tone(2400, 0.04, 120) * 0.25
    S["ui_open"] = sfx_reverb(mixdown((sweep(400, 900, 0.12) * np.exp(-_t(0.12) * 10), 0), (tone(1320, 0.2, 18) * 0.4, 0.06)), 0.2)
    S["ui_close"] = mixdown((sweep(900, 380, 0.12) * np.exp(-_t(0.12) * 10), 0))
    S["ui_tab"] = tone(1500, 0.06, 70) * 0.4 + tone(2250, 0.06, 90) * 0.2
    S["ui_error"] = mixdown((tone(220, 0.12, 12, "square") * 0.5, 0), (tone(185, 0.18, 10, "square") * 0.5, 0.12))
    S["buy"] = sfx_reverb(plus(notes_seq("glock", ["E6", "G6", "C7"], 0.06, 0.5), fft_filter(noise(0.08), lo=4000) * np.exp(-_t(0.08) * 40) * 0.4), 0.3)
    S["coin"] = notes_seq("glock", ["B6", "E7"], 0.07, 0.4, 0.7)
    S["ether_tick"] = plus(tone(2600, 0.08, 40) * 0.25, tone(3900, 0.06, 60) * 0.12)
    S["notify"] = sfx_reverb(notes_seq("marimba", ["G5", "C6"], 0.09, 0.4), 0.2)
    S["quest_done"] = sfx_reverb(mixdown((notes_seq("marimba", ["C5", "E5", "G5", "C6"], 0.08, 0.5), 0), (notes_seq("glock", ["E6", "G6", "C7"], 0.08, 0.5) * 0.5, 0.16)), 0.3)
    S["achievement"] = sfx_reverb(mixdown((notes_seq("brass", ["C5", "E5", "G5"], 0.11, 0.3, 0.6), 0),
                                          (sum(inst("brass", midi(n), 0.9) for n in ("C5", "E5", "G5", "C6")) * 0.35, 0.33),
                                          (crash(1.2) * 0.4, 0.33)), 0.35, 1.4)
    S["record"] = sfx_reverb(mixdown((notes_seq("lead", ["G5", "C6", "E6", "G6"], 0.07, 0.25, 0.5), 0), (crash(1.0) * 0.3, 0.28)), 0.3)
    S["key_unlock"] = sfx_reverb(mixdown((tone(300, 0.3, 10, "square") * 0.3, 0), (notes_seq("bell", ["C6", "G6", "C7"], 0.1, 1.0, 0.6), 0.1)), 0.4, 1.6)
    # ---- launch
    t = _t(1.0)
    hum = (np.sin(TAU * 110 * t) + 0.5 * np.sin(TAU * 220.5 * t) + 0.3 * np.sign(np.sin(TAU * 55 * t))) * (0.8 + 0.2 * np.sin(TAU * 12 * t))
    hum += band(noise(1.0), 2500, 2) * 0.3
    S["charge_loop"] = hum * 0.3  # looped by the game, pitch rises with power
    S["charge_full"] = sfx_reverb(tone(1760, 0.3, 10) * 0.5 + tone(2640, 0.3, 14) * 0.3, 0.3)
    S["perfect"] = sfx_reverb(mixdown((sum(inst("bell", midi(n), 0.8) for n in ("C6", "E6", "G6")) * 0.35, 0),
                                      (whoosh(0.35, 800, 6000) * 0.5, 0), (kick(1.2) * 0.6, 0)), 0.35, 1.2)
    S["good"] = plus(tone(1320, 0.15, 20) * 0.4, tone(1980, 0.12, 25) * 0.2)
    S["throw_swing"] = whoosh(0.32, 200, 2000) * 0.9
    S["launch"] = mixdown((boom(1.2, 60) * 0.7, 0), (whoosh(0.8, 300, 4000) * 0.8, 0.02))
    S["portal_enter"] = sfx_reverb(mixdown((sweep(80, 1600, 0.7) * np.linspace(0, 1, int(0.7 * SR)) ** 2 * 0.4, 0),
                                           (fft_filter(noise(0.7), lo=2000)[::-1] * np.linspace(0, 1, int(0.7 * SR)) ** 3 * 0.5, 0),
                                           (boom(1.4, 45) * 0.8, 0.7), (crash(1.2) * 0.4, 0.7)), 0.3, 1.5)
    S["zone_cross"] = sfx_reverb(mixdown((whoosh(0.4, 600, 5000) * 0.5, 0), (tone(880, 0.5, 6) * 0.35 + tone(1320, 0.5, 8) * 0.25, 0.25),
                                         (kick() * 0.5, 0.25)), 0.3)
    S["sonic_boom"] = mixdown((boom(1.5, 55) * 0.9, 0), (fft_filter(noise(0.05), lo=500) * 0.8, 0))
    S["land_ground"] = mixdown((boom(1.0, 55) * 0.8, 0), (fft_filter(noise(0.6), lo=200, hi=2000) * np.exp(-_t(0.6) * 6) * 0.5, 0.03))
    tt = _t(1.2)
    S["land_water"] = mixdown((fft_filter(noise(1.2), lo=400, hi=5000) * np.exp(-tt * 3.5) * (0.6 + 0.4 * np.sin(TAU * 7 * tt)) * 0.7, 0),
                              (kick() * 0.5, 0))
    S["barrier_crash"] = sfx_reverb(mixdown((boom(1.4, 70) * 0.8, 0), (sum(tone(f, 1.2, 3) for f in (523, 787, 1130, 1500)) * 0.18, 0),
                                            (crash(1.4) * 0.5, 0)), 0.35, 1.4)
    # ---- reveal
    S["count_tick"] = plus(tone(1600, 0.07, 45) * 0.45, tone(3200, 0.05, 70) * 0.15)  # game shifts the pitch per step
    S["tier_up"] = sfx_reverb(mixdown((kick(1.2) * 0.8, 0), (whoosh(0.25, 2000, 8000) * 0.4, 0),
                                      (sum(inst("glock", midi(n), 0.5) for n in ("C6", "G6")) * 0.35, 0)), 0.3)
    S["silhouette"] = whoosh(0.5, 150, 1500) * 0.8
    S["reveal_hit"] = sfx_reverb(mixdown((boom(1.6, 48) * 0.9, 0), (crash(1.6) * 0.6, 0), (fft_filter(noise(0.03), lo=300), 0)), 0.3, 1.4)
    S["stamp_Common"] = notes_seq("pluck", ["C5", "G5"], 0.08, 0.3, 0.6)
    S["stamp_Uncommon"] = sfx_reverb(notes_seq("marimba", ["C5", "E5", "G5", "C6"], 0.06, 0.5, 0.8), 0.25)
    S["stamp_Rare"] = sfx_reverb(mixdown((notes_seq("glock", ["E6", "B6", "E7"], 0.07, 0.6, 0.7), 0), (whoosh(0.4, 1000, 6000) * 0.3, 0)), 0.35, 1.2)
    S["stamp_Epic"] = sfx_reverb(mixdown((sum(inst("pad", midi(n), 0.9) for n in ("A4", "C5", "E5", "B5")) * 0.4, 0),
                                         (notes_seq("bell", ["E6", "A6", "B6", "E7"], 0.07, 0.8, 0.4), 0.05), (kick() * 0.5, 0)), 0.4, 1.6)
    S["stamp_Legendary"] = sfx_reverb(mixdown((sum(inst("brass", midi(n), 1.1) for n in ("D4", "A4", "D5", "F#5")) * 0.4, 0),
                                              (timpani(73.4) * 0.7, 0), (crash(1.6) * 0.5, 0)), 0.4, 1.8)
    S["stamp_Mythic"] = sfx_reverb(mixdown((sum(inst("choir", midi(n), 1.6) for n in ("C4", "G4", "C5", "E5")) * 0.5, 0),
                                           (boom(1.6, 42) * 0.7, 0), (notes_seq("bell", ["C6", "E6", "G6", "C7"], 0.09, 1.0, 0.4), 0.1)), 0.45, 2.2)
    S["stamp_Anomaly"] = mixdown((glitch_burst(0.4), 0), (sum(inst("musicbox", midi(n), 1.0) for n in ("C5", "F#5", "A#5")) * 0.4, 0.35),
                                 (boom(1.2, 36) * 0.6, 0.35))
    S["size_step"] = sfx_reverb(mixdown((kick(1.3) * 0.9, 0), (sweep(200, 600, 0.35) * np.exp(-_t(0.35) * 5) * 0.35, 0),
                                        (fft_filter(noise(0.3), lo=100, hi=1500) * np.exp(-_t(0.3) * 10) * 0.4, 0)), 0.25)
    S["mutation_spin"] = tone(2000, 0.04, 80) * 0.3 + tone(1000, 0.04, 60) * 0.2
    S["mutation_land"] = sfx_reverb(mixdown((sum(inst("bell", midi(n), 1.0) for n in ("C6", "E6", "G#6")) * 0.35, 0),
                                            (whoosh(0.6, 1500, 9000) * 0.35, 0)), 0.45, 1.6)
    S["beam_send"] = sfx_reverb(mixdown((sweep(400, 2400, 0.6) * np.exp(-_t(0.6) * 3) * 0.3, 0), (whoosh(0.6, 500, 6000) * 0.5, 0)), 0.3)
    S["glitch"] = glitch_burst(0.45)
    S["signal_lost"] = mixdown((glitch_burst(0.25), 0), (tone(1000, 0.6, 0.5, "sine") * 0.25, 0.25))
    # ---- training
    S["rep_good"] = mixdown((kick(0.9) * 0.5, 0), (tone(660, 0.12, 25, "square") * 0.2, 0))
    S["rep_perfect"] = sfx_reverb(mixdown((kick(1.1) * 0.7, 0), (tone(990, 0.2, 14) * 0.35 + tone(1485, 0.2, 18) * 0.2, 0),
                                          (fft_filter(noise(0.04), lo=3000) * 0.3, 0)), 0.2)
    S["rep_miss"] = mixdown((tone(180, 0.15, 18, "square") * 0.25, 0), (fft_filter(noise(0.08), hi=800) * 0.3, 0))
    S["combo_up"] = sfx_reverb(notes_seq("lead", ["C6", "G6"], 0.05, 0.15, 0.4), 0.2)
    S["frenzy"] = sfx_reverb(mixdown((notes_seq("brass", ["C5", "E5", "G5", "C6"], 0.06, 0.3, 0.5), 0), (crash(1.0) * 0.4, 0.24),
                                     (whoosh(0.5, 400, 7000) * 0.4, 0)), 0.3)
    S["flex"] = sfx_reverb(mixdown((boom(0.8, 70) * 0.6, 0), (sum(inst("brass", midi(n), 0.6) for n in ("G4", "D5", "G5")) * 0.35, 0.02)), 0.3)
    S["challenge"] = sfx_reverb(mixdown((tone(880, 0.12, 4, "square") * 0.25, 0), (tone(880, 0.12, 4, "square") * 0.25, 0.18),
                                        (tone(1320, 0.3, 4, "square") * 0.3, 0.36)), 0.2)
    S["plate_on"] = mixdown((tone(140, 0.25, 14) * 0.6, 0), (fft_filter(noise(0.06), lo=1500, hi=6000) * 0.4, 0))
    # ---- creatures (generic, pitched by size in game)
    tt = _t(0.9)
    growl = band(noise(0.9), 300, 1.2) * (0.6 + 0.4 * np.sin(TAU * 28 * tt)) + np.sin(TAU * np.cumsum(90 + 30 * np.sin(TAU * 2 * tt)) / SR) * 0.4
    S["creature_roar"] = sfx_reverb(np.tanh(growl * 2.0) * np.sin(np.pi * np.clip(tt / 0.9, 0, 1)) ** 0.6 * 0.6, 0.3, 1.2)
    S["creature_chirp"] = sweep(1200, 2200, 0.12) * np.sin(np.pi * _t(0.12) / 0.12) * 0.4
    S["creature_hop"] = sweep(220, 520, 0.14) * np.exp(-_t(0.14) * 12) * 0.5
    # ---- Buccaneer Seas
    tt = _t(1.6)
    S["cannon"] = sfx_reverb(mixdown((boom(1.6, 48) * 0.9, 0), (fft_filter(noise(0.08), lo=400, hi=4000) * np.exp(-_t(0.08) * 30), 0),
                                     (fft_filter(noise(1.2), lo=200, hi=1500) * np.exp(-_t(1.2) * 3) * 0.3, 0.05)), 0.4, 1.6)
    splash = fft_filter(noise(1.6), lo=250, hi=6500) * (np.minimum(tt / 0.03, 1) * np.exp(-tt * 2.4)) * (0.7 + 0.3 * np.sin(TAU * 6 * tt))
    S["splash_big"] = sfx_reverb(mixdown((splash * 0.8, 0), (kick(1.3) * 0.7, 0), (bubble_run(1.0, 14, 21, 700, 2000) * 0.25, 0.35)), 0.3, 1.2)
    S["bubbles"] = sfx_reverb(bubble_run(1.0, 26, 22), 0.35, 1.0)
    rumble = fft_filter(noise(3.0), lo=25, hi=220) * (np.minimum(_t(3.0) / 0.15, 1) * np.exp(-_t(3.0) * 1.1)) * (0.7 + 0.3 * np.sin(TAU * 3.3 * _t(3.0)))
    S["thunder"] = sfx_reverb(mixdown((fft_filter(noise(0.12), lo=1200) * np.exp(-_t(0.12) * 25) * 0.12, 0), (np.tanh(rumble * 0.6) * 2.2, 0.04)), 0.4, 2.0)
    tw = _t(2.2)
    swirl = np.zeros(len(tw))
    nz = noise(2.2)
    for k, f in enumerate((300, 500, 800)):  # three bands whose levels rotate
        swirl += band(nz, f, 1.5) * (0.5 + 0.5 * np.sin(TAU * 1.4 * tw + k * 2.1)) ** 2
    S["whirlpool"] = sfx_reverb((swirl + band(nz, 120, 1) * 0.6) * np.sin(np.pi * np.clip(tw / 2.2, 0, 1)) ** 0.8, 0.35, 1.5)
    S["gull"] = gull_call(31, 3)
    S["creak"] = creak(0.9, 41)
    tr = _t(1.6)
    S["sea_reveal"] = sfx_reverb(mixdown((fft_filter(noise(1.6), hi=500) * np.sin(np.pi * np.clip(tr / 1.6, 0, 1)) ** 2 * 0.8, 0),
                                         (bubble_run(1.4, 30, 23, 350, 1100) * 0.6, 0.1), (boom(1.4, 40) * 0.6, 0.9)), 0.45, 2.0)
    tws = _t(2.6)
    fws = 190 * (1 + 0.6 * np.sin(np.pi * np.clip(tws / 2.6, 0, 1)) - 0.25 * (tws / 2.6) ** 2) * (1 + 0.015 * np.sin(TAU * 5 * tws))
    phw = TAU * np.cumsum(fws) / SR
    S["whale_song"] = sfx_reverb((np.sin(phw) + 0.35 * np.sin(2 * phw) + 0.12 * np.sin(3.01 * phw)) * np.sin(np.pi * np.clip(tws / 2.6, 0, 1)) ** 0.6 * 0.5, 0.6, 2.5)
    for k, v in S.items():
        v = fade(np.asarray(v, dtype=float), 0.001, 0.01)
        S[k] = normalize(v, 0.9) * {"ui_hover": 0.5, "ether_tick": 0.5, "count_tick": 0.75, "mutation_spin": 0.6, "charge_loop": 0.7, "gull": 0.45, "creak": 0.7}.get(k, 1.0)
    return S



# ================================================================== musical effects with real instruments
# (program, bank, drum, [(seconds, note, seconds_long, velocity)], volume, pan) per layer
def sampled_sfx(layers, ref: np.ndarray | None = None, max_len: float = 2.5) -> np.ndarray:
    """Renders a short effect with the SoundFont and matches the peak of the synth version it replaces."""
    import score
    dur = max(t + d for _, _, _, notes, _, _ in layers for t, _, d, _ in notes)
    song = score.Song("sfx", 60, int(math.ceil((dur + 1) / 4)) + 1, seed=5)
    song.reverb.update(room_size=0.45, level=0.6)
    song.master_comp.update(ratio=1.3)
    song.lufs = -14
    for i, (prog, bank, drum, notes, vol, pan) in enumerate(layers):
        part = song.part(f"l{i}", prog, bank=bank, drum=drum, vol=vol, pan=pan, verb=0.18, humanize=0)
        for t, note, d, v in notes:
            part.n(t, note, d, v)
    x = song.render("oneshot", tail_sec=1.5).astype(np.float64).mean(axis=0)
    peak = float(np.abs(x).max()) + 1e-9
    # trim the quiet tail (-40 dB from the peak) with a short fade: effects stay short in the atlas
    w = int(0.02 * SR)
    env = np.array([np.abs(x[i:i + w]).max() for i in range(0, len(x) - w, w)])
    loud = np.nonzero(env > peak * 0.01)[0]
    end = min(len(x), (int(loud[-1]) + 2) * w) if len(loud) else len(x)
    end = min(end, int(max_len * SR))
    x = x[:end]
    f = min(int(0.15 * SR), len(x))
    x[-f:] *= np.linspace(1, 0, f) ** 2
    target = float(np.abs(ref).max()) if ref is not None else 0.8
    return x * (target / peak)


def arpeggio(notes, step, dur, vel, t0=0.0, dv=0):
    return [(t0 + i * step, n, dur, vel + i * dv) for i, n in enumerate(notes)]


def musical_sfx(S: dict[str, np.ndarray]) -> dict[str, np.ndarray]:
    from score import CHINA, CRASH, CRASH2, SHAKER, SNARE, SPLASH, TRIANGLE, WOOD_HI, m
    D = True
    out = {}
    lay = {
        "notify": [(12, 0, False, arpeggio([m("G5"), m("C6")], .09, .5, 96), 1.0, 0), (9, 0, False, [(.09, m("C7"), .6, 70)], .5, .2)],
        "quest_done": [(24, 8, False, [(0, n, .9, 92) for n in (m("C4"), m("E4"), m("G4"), m("C5"))], .9, -.2),
                       (9, 0, False, arpeggio([m("C6"), m("E6"), m("G6"), m("C7")], .07, .8, 92), .8, .2),
                       (0, 0, D, [(0, TRIANGLE, 1.2, 80)], .5, .3)],
        "achievement": [(56, 0, False, arpeggio([m("G4"), m("C5"), m("E5")], .1, .14, 104) + [(.3, m("G5"), .9, 112)], 1.0, .1),
                        (60, 0, False, arpeggio([m("E4"), m("G4"), m("C5")], .1, .14, 96) + [(.3, m("E5"), .9, 104)], .8, -.2),
                        (47, 0, False, [(0, m("C2"), .5, 100), (.3, m("G1"), .8, 112)], .8, 0),
                        (0, 0, D, [(.3, CRASH, 1.5, 104)], .6, 0),
                        (9, 0, False, arpeggio([m("C6"), m("E6"), m("G6"), m("C7")], .06, .6, 84, .32), .5, .3)],
        "record": [(55, 0, False, [(0, m("C4"), .6, 116)], .9, 0),
                   (61, 0, False, [(0, n, 1.2, 110) for n in (m("C4"), m("E4"), m("G4"), m("C5"))], .9, 0),
                   (56, 0, False, arpeggio([m("G5"), m("C6")], .12, .8, 110), .7, .2),
                   (0, 0, D, [(0, CRASH, 1.6, 112), (0, CRASH2, 1.6, 100)], .7, 0)],
        "key_unlock": [(8, 0, False, arpeggio([m("C5"), m("E5"), m("G5"), m("C6"), m("E6")], .07, .9, 90, 4), 1.0, .1),
                       (46, 0, False, arpeggio([m("C4") + k for k in (0, 2, 4, 7, 9, 12, 14, 16)], .04, 1.2, 80), .7, -.3),
                       (14, 0, False, [(.36, m("C5"), 2.0, 96)], .7, 0)],
        "stamp_Common": [(12, 0, False, [(0, m("C5"), .4, 100)], 1.0, 0), (0, 0, D, [(0, WOOD_HI, .2, 100)], .6, 0)],
        "stamp_Uncommon": [(12, 0, False, [(0, m("E5"), .5, 104), (0, m("A5"), .5, 96)], 1.0, -.1),
                           (108, 0, False, [(.05, m("A5"), .8, 96)], .8, .2), (0, 0, D, [(0, SHAKER, .3, 90)], .5, .3)],
        "stamp_Rare": [(11, 0, False, [(0, n, 1.2, 104) for n in (m("D5"), m("F#5"), m("A5"))], 1.0, 0),
                       (46, 0, False, arpeggio([m("D4"), m("A4"), m("D5"), m("F#5")], .03, 1.2, 92), .7, -.2),
                       (0, 0, D, [(0, TRIANGLE, 1.4, 90)], .5, .3)],
        "stamp_Epic": [(61, 0, False, [(0, n, .5, 116) for n in (m("D4"), m("F4"), m("A4"), m("E5"))], 1.0, 0),
                       (47, 0, False, [(0, m("D2"), .6, 116)], .9, 0), (0, 0, D, [(0, CRASH2, 1.2, 104)], .6, 0)],
        "stamp_Legendary": [(61, 0, False, [(0, n, 1.4, 120) for n in (m("F3"), m("C4"), m("F4"), m("A4"), m("C5"))], 1.0, 0),
                            (52, 0, False, [(0, n, 1.6, 110) for n in (m("F4"), m("A4"), m("C5"))], .8, 0),
                            (47, 0, False, [(0, m("F2"), .8, 124)], 1.0, 0),
                            (0, 0, D, [(0, CHINA, 2.0, 110), (0, CRASH, 2.0, 116)], .7, 0),
                            (9, 0, False, arpeggio([m("F6"), m("A6"), m("C7"), m("F7")], .05, .6, 90), .4, .3)],
        "stamp_Mythic": [(52, 0, False, [(0, n, 1.8, 116) for n in (m("D4"), m("F4"), m("A4"), m("D5"))], 1.0, 0),
                         (61, 0, False, [(0, n, .5, 120) for n in (m("D3"), m("A3"), m("D4"))] + [(.5, n, 1.4, 120) for n in (m("D3"), m("F#3"), m("A3"), m("D4"))], .9, 0),
                         (116, 0, False, [(0, m("C2"), 1, 127)], 1.0, 0),
                         (0, 0, D, [(0, CHINA, 2.2, 120), (.5, CRASH2, 1.8, 110)], .7, 0)],
        "combo_up": [(13, 0, False, arpeggio([m("C6"), m("E6"), m("G6")], .05, .25, 100), 1.0, 0)],
        "frenzy": [(61, 0, False, arpeggio([m("C4"), m("E4"), m("G4")], .07, .1, 110) + [(.21, n, .9, 120) for n in (m("C4"), m("G4"), m("C5"), m("E5"))], 1.0, 0),
                   (0, 0, D, [(k * .03, SNARE, .05, 60 + k * 6) for k in range(7)] + [(.21, CRASH, 1.5, 116)], .7, 0)],
        "challenge": [(116, 0, False, [(0, m("C2"), .5, 120), (.18, m("C2"), .5, 110), (.36, m("C2"), .8, 127)], 1.0, 0),
                      (61, 0, False, [(.36, n, .6, 118) for n in (m("D4"), m("A4"), m("D5"))], .9, 0)],
        "tier_up": [(9, 0, False, arpeggio([m("G5"), m("C6"), m("E6"), m("G6")], .045, .5, 96, 5), 1.0, .2),
                    (46, 0, False, arpeggio([m("C4") + k for k in (0, 4, 7, 12, 16, 19)], .03, .8, 84), .6, -.2),
                    (0, 0, D, [(.14, SPLASH, .8, 90)], .4, 0)],
        "perfect": [(11, 0, False, [(0, n, 1.0, 110) for n in (m("C6"), m("E6"), m("G6"))], 1.0, 0),
                    (9, 0, False, [(0, m("C7"), .8, 100)], .6, .2), (0, 0, D, [(0, SPLASH, 1.0, 96)], .5, 0)],
        "buy": [(9, 0, False, arpeggio([m("E6"), m("G6"), m("C7")], .06, .5, 100), 1.0, 0), (0, 0, D, [(.12, TRIANGLE, .8, 70)], .4, .2)],
        "coin": [(9, 0, False, arpeggio([m("B6"), m("E7")], .07, .4, 100), 1.0, 0)],
    }
    max_len = {"tier_up": 1.1, "combo_up": 0.6, "coin": 1.0, "buy": 1.2, "notify": 0.9, "perfect": 1.3,
               "stamp_Common": 0.7, "key_unlock": 2.4, "stamp_Rare": 1.8}
    for name, layers in lay.items():
        out[name] = sampled_sfx(layers, S.get(name), max_len.get(name, 2.5))
    return out


# ================================================================== packing
def write_wav(path: str, x: np.ndarray):
    x = np.clip(x, -1, 1)
    if x.ndim == 1:
        x = x[None, :]
    data = (x.T * 32767).astype("<i2").tobytes()
    with wave.open(path, "wb") as w:
        w.setnchannels(x.shape[0])
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)


def encode(wav: str, ogg: str, q: int = 5):
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", str(q), ogg], check=True)


def pack(pieces: list[tuple[str, np.ndarray, dict]], gap: float, channels: int):
    regions = {}
    chunks = []
    pos = 0
    g = np.zeros((channels, int(gap * SR)))
    for name, x, meta in pieces:
        if x.ndim == 1:
            x = np.vstack([x] * channels) if channels == 2 else x[None, :]
        elif channels == 1:
            x = x.mean(axis=0, keepdims=True)
        chunks.append(x)
        regions[name] = dict(meta, start=round(pos / SR, 4), length=round(x.shape[1] / SR, 4))
        pos += x.shape[1]
        chunks.append(g)
        pos += g.shape[1]
    return np.concatenate(chunks, axis=1), regions


def lua_value(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(round(v, 4))
    return '"' + str(v) + '"'


def main():
    os.makedirs(PREVIEW, exist_ok=True)
    tmp = os.path.join(OUT, "_tmp.wav")
    def song(name):
        return lambda: soundtrack.render(name).astype(np.float64)

    music = [
        ("lobby", song("lobby"), {"loop": True, "volume": 0.5}),
        ("gym", song("gym"), {"loop": True, "volume": 0.5}),
        ("lab", song("lab"), {"loop": True, "volume": 0.5}),
        ("sanctuary", song("sanctuary"), {"loop": True, "volume": 0.55}),
        ("flight", song("flight"), {"loop": True, "volume": 0.5}),
        ("reveal_build", song("reveal_build"), {"loop": True, "volume": 0.5}),
        ("cue_legendary", song("cue_legendary"), {"loop": False, "volume": 0.75}),
        ("cue_mythic", song("cue_mythic"), {"loop": False, "volume": 0.8}),
        ("cue_anomaly", song("cue_anomaly"), {"loop": False, "volume": 0.8}),
        ("amb_lobby", amb_lobby, {"loop": True, "volume": 0.4, "group": "Ambience"}),
        ("amb_sanctuary", amb_sanctuary, {"loop": True, "volume": 0.4, "group": "Ambience"}),
        ("amb_portal", amb_portal, {"loop": True, "volume": 0.45, "group": "Ambience"}),
        ("wind_flight", wind_flight, {"loop": True, "volume": 0.35, "group": "Ambience"}),
        ("seas", song("seas"), {"loop": True, "volume": 0.5}),
        ("amb_seas", amb_seas, {"loop": True, "volume": 0.4, "group": "Ambience"}),
    ]
    pieces = []
    for name, fn, meta in music:
        x = fn()
        print(f"  {name:15s} {x.shape[1] / SR:6.2f} s")
        pieces.append((name, x, meta))
        write_wav(tmp, x)
        encode(tmp, os.path.join(PREVIEW, name + ".ogg"), 3)
    allm, mregions = pack(pieces, 0.3, 2)
    write_wav(tmp, allm)
    encode(tmp, os.path.join(OUT, "TID_Music.ogg"), 4)
    print(f"TID_Music.ogg {allm.shape[1] / SR:.1f} s")

    sfx = build_sfx()
    sfx.update(musical_sfx(sfx))  # same names, same order in the file: real instruments for the musical ones
    spieces = [(k, v, {}) for k, v in sfx.items()]
    alls, sregions = pack(spieces, 0.12, 1)
    write_wav(tmp, alls)
    encode(tmp, os.path.join(OUT, "TID_Sfx.ogg"), 5)
    # one listening file with every effect separated by short silences
    os.replace(tmp, os.path.join(PREVIEW, "_all_sfx.wav")) if False else os.remove(tmp)
    print(f"TID_Sfx.ogg {alls.shape[1] / SR:.1f} s, {len(sfx)} effects")

    lines = ["-- GENERATED by tools/audio/compose.py. Do not edit by hand.",
             "-- Where each sound starts inside its packed file (seconds), for Sound.PlaybackRegion / LoopRegion.",
             "return {", "\tmusic = {"]
    for name, r in mregions.items():
        lines.append(f'\t\t["{name}"] = {{ ' + ", ".join(f"{k} = {lua_value(v)}" for k, v in sorted(r.items())) + " },")
    lines += ["\t},", "\tsfx = {"]
    for name, r in sregions.items():
        lines.append(f'\t\t["{name}"] = {{ start = {lua_value(r["start"])}, length = {lua_value(r["length"])} }},')
    lines += ["\t},", "}", ""]
    with open(os.path.join(ROOT, "src", "shared", "Generated", "AudioMap.luau"), "w") as f:
        f.write("\n".join(lines))
    print("AudioMap.luau written")


if __name__ == "__main__":
    main()
