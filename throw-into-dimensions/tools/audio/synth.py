"""Tiny original synthesizer for Throw into Dimensions! (numpy only, no samples from anyone).

Everything here is generated from oscillators and noise, so the audio is ours to use commercially.
Instruments are additive (sum of partials with their own decay), drums are shaped noise/sweeps,
reverb is an FFT convolution with a synthetic impulse response.
"""
from __future__ import annotations

import math
from fractions import Fraction

import numpy as np

SR = 44100
TAU = 2 * math.pi
_rng = np.random.default_rng(20261214)


def rng() -> np.random.Generator:
    return _rng


# ------------------------------------------------------------------ pitch helpers
NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(name: str | int) -> int:
    if isinstance(name, int):
        return name
    n = NOTE[name[0].upper()]
    i = 1
    while i < len(name) and name[i] in "#b":
        n += 1 if name[i] == "#" else -1
        i += 1
    return n + 12 * (int(name[i:]) + 1)


def freq(m: float) -> float:
    return 440.0 * 2 ** ((m - 69) / 12)


CHORD_SHAPES = {
    "": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11),
    "sus2": (0, 2, 7), "sus4": (0, 5, 7), "dim": (0, 3, 6), "aug": (0, 4, 8), "add9": (0, 4, 7, 14),
    "5": (0, 7, 12), "m9": (0, 3, 7, 10, 14),
}


def chord(sym: str, low: int = 55) -> tuple[int, list[int]]:
    """Returns (root pitch class, voiced notes >= low, close position)."""
    root = NOTE[sym[0]]
    i = 1
    if len(sym) > 1 and sym[1] in "#b":
        root += 1 if sym[1] == "#" else -1
        i = 2
    shape = CHORD_SHAPES[sym[i:]]
    notes = []
    for iv in shape:
        n = root + iv
        while n < low:
            n += 12
        while n >= low + 12 and iv < 12:
            n -= 12
        notes.append(n)
    return root % 12, sorted(notes)


def parse(seq: str) -> list[tuple[int | None, float]]:
    """'C5:1/2 E5:1/2 r:1 G5:3/2' -> [(midi|None, beats)]"""
    out = []
    for tok in seq.split():
        n, d = tok.split(":")
        out.append((None if n == "r" else midi(n), float(Fraction(d))))
    return out


def to_minor(m: int, tonic: int) -> int:
    """Map a major-key melody note to the parallel natural minor."""
    rel = (m - tonic) % 12
    return m - 1 if rel in (4, 9, 11) else m


# ------------------------------------------------------------------ dsp helpers
def env_ar(n: int, attack: float, release_at: int, release: float) -> np.ndarray:
    e = np.ones(n)
    a = max(1, int(attack * SR))
    e[:a] = np.linspace(0, 1, a) if a < n else np.linspace(0, 1, n)[:a]
    r = max(1, int(release * SR))
    if release_at < n:
        tail = np.exp(-np.arange(n - release_at) / (r / 5))
        e[release_at:] *= tail
    return e


def fft_filter(x: np.ndarray, lo: float | None = None, hi: float | None = None, order: int = 2) -> np.ndarray:
    X = np.fft.rfft(x, axis=-1)
    f = np.fft.rfftfreq(x.shape[-1], 1 / SR)
    g = np.ones_like(f)
    if hi:
        g = g / np.sqrt(1 + (f / hi) ** (2 * order))
    if lo:
        g = g / np.sqrt(1 + (lo / np.maximum(f, 1e-3)) ** (2 * order))
    return np.fft.irfft(X * g, x.shape[-1], axis=-1)


def band(x: np.ndarray, center: float, q: float = 2.0) -> np.ndarray:
    return fft_filter(x, lo=center / (1 + 1 / q), hi=center * (1 + 1 / q), order=2)


def noise(seconds: float) -> np.ndarray:
    return _rng.standard_normal(int(seconds * SR))


def normalize(x: np.ndarray, peak: float = 0.95) -> np.ndarray:
    m = np.max(np.abs(x))
    return x * (peak / m) if m > 0 else x


def fade(x: np.ndarray, fin: float = 0.002, fout: float = 0.01) -> np.ndarray:
    x = x.copy()
    a, b = int(fin * SR), int(fout * SR)
    n = x.shape[-1]
    if a:
        x[..., :a] *= np.linspace(0, 1, a)
    if b and b < n:
        x[..., n - b:] *= np.linspace(1, 0, b)
    return x


def additive(f: float, dur: float, partials, attack: float = 0.004, release: float = 0.08,
             vib: float = 0.0, vib_rate: float = 5.5, vib_delay: float = 0.18, glide_from: float | None = None,
             glide_time: float = 0.06) -> np.ndarray:
    """partials: iterable of (ratio, amp, decay_per_second). decay 0 = sustained."""
    n = int((dur + release) * SR)
    t = np.arange(n) / SR
    inst = np.full(n, f)
    if glide_from:
        g = np.clip(t / glide_time, 0, 1)
        inst = glide_from * (f / glide_from) ** g
    if vib:
        depth = vib * np.clip((t - vib_delay) / 0.25, 0, 1)
        inst = inst * 2 ** (depth * np.sin(TAU * vib_rate * t) / 12)
    phase = TAU * np.cumsum(inst) / SR
    out = np.zeros(n)
    for ratio, amp, decay in partials:
        if ratio * f > 17000 or amp <= 0:
            continue
        p = amp * np.sin(ratio * phase + _rng.uniform(0, TAU))
        if decay:
            p *= np.exp(-decay * t)
        out += p
    out *= env_ar(n, attack, int(dur * SR), release)
    return out


def saw_partials(count: int, bright_decay: float = 0.0, amp: float = 1.0):
    return [(k, amp / k, bright_decay * k ** 0.8) for k in range(1, count + 1)]


def square_partials(count: int, bright_decay: float = 0.0, amp: float = 1.0):
    return [(k, amp / k, bright_decay * k ** 0.8) for k in range(1, count + 1, 2)]


# ------------------------------------------------------------------ instruments (mono, return np.ndarray)
_cache: dict = {}


def _cached(key, fn):
    if key not in _cache:
        _cache[key] = fn()
    return _cache[key]


def inst(name: str, m: int, dur: float) -> np.ndarray:
    key = (name, m, round(dur, 3))
    return _cached(key, lambda: INSTRUMENTS[name](freq(m), dur))


def marimba(f, dur):
    s = additive(f, min(dur, 0.9), [(1, 1, 5), (3.93, 0.35, 22), (9.2, 0.12, 50), (2, 0.08, 9)], attack=0.002, release=0.25)
    click = fft_filter(noise(0.01), lo=2000) * 0.15
    s[: len(click)] += click
    return s


def kalimba(f, dur):
    return additive(f, min(dur, 1.4), [(1, 1, 3.2), (5.1, 0.22, 18), (2.0, 0.05, 6), (8.7, 0.06, 35)], attack=0.002, release=0.4)


def flute(f, dur):
    s = additive(f, dur, [(1, 1, 0), (2, 0.18, 0), (3, 0.07, 0), (4, 0.02, 0)], attack=0.045, release=0.12, vib=0.18, vib_rate=5.2)
    breath = band(_rng.standard_normal(len(s)), f * 2, 1.2) * 0.05 * env_ar(len(s), 0.03, int(dur * SR), 0.1)
    return s + breath


def pluck(f, dur):
    return additive(f, min(dur, 1.0), saw_partials(18, 4.5), attack=0.002, release=0.12)


def bass(f, dur):
    p = saw_partials(10, 1.8, 0.7) + [(1, 0.9, 0)]
    return additive(f, dur, p, attack=0.006, release=0.06)


def sub(f, dur):
    return additive(f, dur, [(1, 1, 0), (2, 0.15, 0)], attack=0.01, release=0.08)


def pad(f, dur):
    s = np.zeros(int((dur + 0.6) * SR))
    for det in (-0.09, 0.0, 0.08):
        ff = f * 2 ** (det / 12)
        p = [(k, 1 / k * (1 / (1 + (k * ff / 2200) ** 2)), 0) for k in range(1, 22)]
        v = additive(ff, dur, p, attack=0.35, release=0.6)
        s[: len(v)] += v[: len(s)]
    return s / 3


def lead(f, dur):
    p = square_partials(15, 0.6) + [(2, 0.2, 0.5)]
    return additive(f, dur, p, attack=0.01, release=0.1, vib=0.15, vib_rate=6)


def brass(f, dur):
    n = int((dur + 0.15) * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    phase = TAU * f * t
    for k in range(1, 18):
        if k * f > 15000:
            break
        rise = 1 - np.exp(-t / (0.012 * k ** 0.9))  # brighter as the note opens
        out += (1 / k) * rise * np.sin(k * phase + _rng.uniform(0, TAU))
    vib = 1 + 0.004 * np.sin(TAU * 5 * t) * np.clip((t - 0.2) / 0.3, 0, 1)
    out *= vib * env_ar(n, 0.02, int(dur * SR), 0.15)
    return out


def bell(f, dur):
    return additive(f, max(dur, 1.2), [(1, 1, 1.6), (2.76, 0.45, 3.0), (5.4, 0.25, 5.0), (8.93, 0.12, 8.0), (0.5, 0.08, 1.2)],
                    attack=0.001, release=0.6)


def glock(f, dur):
    return additive(f, 0.8, [(1, 1, 3.5), (3.0, 0.3, 9), (6.3, 0.1, 20)], attack=0.001, release=0.4)


def arp(f, dur):
    return additive(f, min(dur, 0.25), square_partials(13, 6.0, 0.8) + [(1, 0.4, 3)], attack=0.002, release=0.07)


def choir(f, dur):
    # vowel "ah" formants shape a rich harmonic series, several voices slightly detuned
    formants = [(700, 1.0, 110), (1150, 0.5, 120), (2600, 0.25, 160)]
    s = np.zeros(int((dur + 0.5) * SR))
    for det in (-0.12, 0.0, 0.11):
        ff = f * 2 ** (det / 12)
        p = []
        for k in range(1, 40):
            hk = k * ff
            if hk > 9000:
                break
            a = sum(amp * math.exp(-((hk - fc) / bw) ** 2 / 2) for fc, amp, bw in formants) + 0.02 / k
            p.append((k, a, 0))
        v = additive(ff, dur, p, attack=0.25, release=0.5, vib=0.12, vib_rate=4.8, vib_delay=0.3)
        s[: len(v)] += v[: len(s)]
    return s / 3


def strings(f, dur):
    s = np.zeros(int((dur + 0.4) * SR))
    for det in (-0.07, 0.06):
        ff = f * 2 ** (det / 12)
        p = [(k, 1 / k * (1 / (1 + (k * ff / 3500) ** 2)), 0) for k in range(1, 26)]
        v = additive(ff, dur, p, attack=0.12, release=0.35, vib=0.1, vib_rate=5.5, vib_delay=0.25)
        s[: len(v)] += v[: len(s)]
    return s / 2


def musicbox(f, dur):
    return additive(f, 1.2, [(1, 1, 2.6), (4.1, 0.3, 10), (2.0, 0.08, 4)], attack=0.001, release=0.5)


INSTRUMENTS = {
    "marimba": marimba, "kalimba": kalimba, "flute": flute, "pluck": pluck, "bass": bass, "sub": sub,
    "pad": pad, "lead": lead, "brass": brass, "bell": bell, "glock": glock, "arp": arp, "choir": choir,
    "strings": strings, "musicbox": musicbox,
}


# ------------------------------------------------------------------ drums
def kick(punch: float = 1.0) -> np.ndarray:
    def make():
        n = int(0.45 * SR)
        t = np.arange(n) / SR
        f = 45 + 110 * np.exp(-t * 28)
        ph = TAU * np.cumsum(f) / SR
        s = np.sin(ph) * np.exp(-t * 7)
        click = fft_filter(noise(0.006), lo=1500) * 0.4
        s[: len(click)] += click
        return s
    return _cached(("kick",), make) * punch


def snare() -> np.ndarray:
    def make():
        n = int(0.28 * SR)
        t = np.arange(n) / SR
        body = np.sin(TAU * 190 * t) * np.exp(-t * 30) * 0.5
        nz = fft_filter(noise(0.28), lo=1200, hi=9000) * np.exp(-t * 16) * 0.8
        return body + nz
    return _cached(("snare",), make)


def clap() -> np.ndarray:
    def make():
        n = int(0.3 * SR)
        t = np.arange(n) / SR
        e = np.zeros(n)
        for d in (0.0, 0.011, 0.022):
            e += np.where(t >= d, np.exp(-(t - d) * 120), 0)
        e += np.where(t >= 0.03, np.exp(-(t - 0.03) * 14) * 0.6, 0)
        return band(noise(0.3), 1400, 1.0) * e
    return _cached(("clap",), make)


def hat(open_: bool = False) -> np.ndarray:
    def make():
        dur = 0.35 if open_ else 0.06
        n = int(dur * SR)
        t = np.arange(n) / SR
        return fft_filter(noise(dur), lo=7000) * np.exp(-t * (9 if open_ else 70)) * 0.32
    return _cached(("hat", open_), make)


def shaker() -> np.ndarray:
    def make():
        n = int(0.09 * SR)
        t = np.arange(n) / SR
        e = np.sin(np.pi * np.clip(t / 0.09, 0, 1)) ** 2
        return fft_filter(noise(0.09), lo=5000) * e * 0.24
    return _cached(("shaker",), make)


def tom(pitch: float = 120) -> np.ndarray:
    def make():
        n = int(0.4 * SR)
        t = np.arange(n) / SR
        f = pitch * (1 + 0.6 * np.exp(-t * 20))
        return np.sin(TAU * np.cumsum(f) / SR) * np.exp(-t * 9)
    return _cached(("tom", pitch), make)


def crash(dur: float = 2.0) -> np.ndarray:
    def make():
        n = int(dur * SR)
        t = np.arange(n) / SR
        return fft_filter(noise(dur), lo=4000) * np.exp(-t * 2.2) * 0.45
    return _cached(("crash", dur), make)


def timpani(f: float = 73.4) -> np.ndarray:
    def make():
        n = int(1.4 * SR)
        t = np.arange(n) / SR
        s = np.sin(TAU * f * t) * np.exp(-t * 3) + 0.4 * np.sin(TAU * f * 1.5 * t) * np.exp(-t * 5)
        s += fft_filter(noise(1.4), hi=600) * np.exp(-t * 18) * 0.5
        return s
    return _cached(("timp", f), make)


def rim() -> np.ndarray:
    def make():
        n = int(0.05 * SR)
        t = np.arange(n) / SR
        return (np.sin(TAU * 1700 * t) * 0.6 + band(noise(0.05), 3000, 3) * 0.6) * np.exp(-t * 90)
    return _cached(("rim",), make)


# ------------------------------------------------------------------ reverb
def make_ir(rt60: float = 1.6, seconds: float = 2.4, predelay: float = 0.014, damp: float = 5000, seed: int = 7) -> np.ndarray:
    r = np.random.default_rng(seed)
    n = int(seconds * SR)
    t = np.arange(n) / SR
    ir = r.standard_normal((2, n)) * 10 ** (-3 * t / rt60)
    lo = fft_filter(ir, hi=damp)
    w = np.clip(t / seconds * 2, 0, 1)  # darker tail
    ir = ir * (1 - w) + lo * w
    ir[:, : int(predelay * SR)] = 0
    ir /= np.sqrt(np.sum(ir ** 2, axis=1, keepdims=True))
    return ir


def convolve(x: np.ndarray, ir: np.ndarray) -> np.ndarray:
    n = x.shape[-1]
    L = n + ir.shape[-1] - 1
    nfft = 1 << (L - 1).bit_length()
    y = np.fft.irfft(np.fft.rfft(x, nfft) * np.fft.rfft(ir, nfft), nfft)
    return y[..., :L]


# ------------------------------------------------------------------ mixer
class Mix:
    """Stereo buses; with loop=True the tail after `seconds` is folded back onto the start (seamless loop)."""

    def __init__(self, seconds: float, tail: float = 3.0, loop: bool = True):
        self.seconds = seconds
        self.loop = loop
        self.n = int((seconds + tail) * SR)
        self.buses: dict[str, np.ndarray] = {}
        self.kicks: list[float] = []

    def bus(self, name: str) -> np.ndarray:
        if name not in self.buses:
            self.buses[name] = np.zeros((2, self.n))
        return self.buses[name]

    def add(self, bus: str, sig: np.ndarray, t: float, pan: float = 0.0, gain: float = 1.0):
        i = int(round(t * SR))
        if i < 0:
            sig = sig[..., -i:]
            i = 0
        if i >= self.n:
            return
        b = self.bus(bus)
        if sig.ndim == 1:
            seg = sig[: self.n - i]
            a = (pan + 1) * math.pi / 4
            b[0, i: i + len(seg)] += seg * gain * math.cos(a)
            b[1, i: i + len(seg)] += seg * gain * math.sin(a)
        else:
            seg = sig[:, : self.n - i]
            b[:, i: i + seg.shape[1]] += seg * gain

    def render(self, sends: dict[str, float], gains: dict[str, float] | None = None, ir: np.ndarray | None = None,
               duck: dict[str, float] | None = None, drive: float = 1.15, target_rms: float = 0.105) -> np.ndarray:
        gains = gains or {}
        duck = duck or {}
        ir = ir if ir is not None else make_ir()
        dry = np.zeros((2, self.n))
        wet_in = np.zeros((2, self.n))
        side = None
        if any(duck.values()) and self.kicks:
            side = np.ones(self.n)
            dl = int(0.22 * SR)
            shape = 1 - np.exp(-np.arange(dl) / (0.06 * SR))
            for kt in self.kicks:
                i = int(kt * SR)
                if i < self.n:
                    j = min(self.n, i + dl)
                    side[i:j] = np.minimum(side[i:j], shape[: j - i])
        for name, b in self.buses.items():
            g = gains.get(name, 1.0)
            x = b * g
            if side is not None and duck.get(name):
                d = duck[name]
                x = x * (1 - d + d * side)
            dry += x
            if sends.get(name):
                wet_in += x * sends[name]
        wet = convolve(wet_in, ir)[:, : self.n]
        out = dry + wet
        if self.loop:
            loop_n = int(self.seconds * SR)
            tail = out[:, loop_n:]
            out = out[:, :loop_n].copy()
            m = min(tail.shape[1], loop_n)
            out[:, :m] += tail[:, :m]
        out = master(out, drive=drive, target_rms=target_rms)
        return out


def master(x: np.ndarray, drive: float = 1.4, target_rms: float = 0.17) -> np.ndarray:
    x = fft_filter(x, lo=28, order=2)  # remove sub rumble / DC
    rms = np.sqrt(np.mean(x ** 2)) + 1e-9
    x = x * (target_rms / rms)
    x = np.tanh(x * drive) / np.tanh(drive)
    return normalize(x, 0.93) if np.max(np.abs(x)) > 0.93 else x


def to_stereo(x: np.ndarray, pan: float = 0.0) -> np.ndarray:
    a = (pan + 1) * math.pi / 4
    return np.vstack([x * math.cos(a), x * math.sin(a)])
