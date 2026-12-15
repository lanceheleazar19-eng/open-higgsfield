"""Small score-to-audio engine for the Throw into Dimensions! soundtrack.

A Song holds Parts (one instrument each). Notes are written in beats. render() turns every part into
a MIDI file, renders it with FluidSynth through the MuseScore General SoundFont, then mixes the
stems like a studio session: filters, compression, panning, a shared reverb bus, a master bus
compressor and a limiter, and loudness normalization.

Seamless loops: the song is rendered three times in a row and the middle pass is kept, so the reverb
and release tails of the end of the loop are already sounding at its start, and notes humanized to
start a hair before the downbeat are complete at the end (exactly what the player
hears when Roblox jumps back to the loop start).

SoundFont licence (Debian package musescore-general-soundfont-lossless): MuseScore_General is MIT,
with parts in the public domain or CC0 (VSCO strings, VCSL, Splendid Grand piano). Music rendered
with it is ours to use commercially, Roblox included.
"""
from __future__ import annotations

import os
import random
import shutil
import subprocess
import tempfile
import wave

import mido
import numpy as np
import pedalboard as pb
import pyloudnorm

SR = 44100
SF2 = "/usr/share/sounds/sf2/MuseScore_General_Full.sf2"
TPB = 480

NOTE_INDEX = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def m(name: str | int) -> int:
    """'C4' -> 60, 'F#3' -> 54, 'Bb5' -> 82. Integers pass through."""
    if isinstance(name, int):
        return name
    n = NOTE_INDEX[name[0].upper()]
    i = 1
    while i < len(name) and name[i] in "#b":
        n += 1 if name[i] == "#" else -1
        i += 1
    return n + 12 * (int(name[i:]) + 1)


# ------------------------------------------------------------------ harmony helpers
QUALITY = {
    "": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10], "maj7": [0, 4, 7, 11], "m7": [0, 3, 7, 10],
    "sus4": [0, 5, 7], "sus2": [0, 2, 7], "dim": [0, 3, 6], "add9": [0, 4, 7, 14], "6": [0, 4, 7, 9],
    "m9": [0, 3, 7, 10, 14], "aug": [0, 4, 8], "5": [0, 7],
}


def chord_pcs(sym: str) -> tuple[int, list[int], int | None]:
    """'F' -> (5, [0,4,7], None); 'C/E' -> (0, [...], 4); 'Bbmaj7' -> (10, [...], None)."""
    bass = None
    if "/" in sym:
        sym, b = sym.split("/")
        bass = m(b + "0") % 12
    root = NOTE_INDEX[sym[0]]
    k = 1
    while k < len(sym) and sym[k] in "#b":
        root += 1 if sym[k] == "#" else -1
        k += 1
    return root % 12, QUALITY[sym[k:]], bass


def voicing(sym: str, low: int, high: int) -> list[int]:
    """All chord tones of sym between two MIDI notes (close, playable voicing)."""
    root, q, _ = chord_pcs(sym)
    pcs = {(root + i) % 12 for i in q}
    return [n for n in range(low, high + 1) if n % 12 in pcs]


def bass_note(sym: str, octave_low: int = m("E1"), octave_high: int = m("D#2")) -> int:
    root, _, b = chord_pcs(sym)
    pc = b if b is not None else root
    for n in range(octave_low, octave_high + 1):
        if n % 12 == pc:
            return n
    return octave_low + pc


def fifth_of(sym: str, base: int) -> int:
    root, q, _ = chord_pcs(sym)
    return base + 7 if 7 in q else base + 6


# ------------------------------------------------------------------ parts and songs
class Part:
    def __init__(self, song: "Song", name: str, program: int, bank: int = 0, drum: bool = False,
                 vol: float = 0.8, pan: float = 0.0, verb: float = 0.15, hp: float = 0, lp: float = 0,
                 comp: bool = False, gain_db: float = 0.0, humanize: float = 1.0, swing: float | None = None):
        self.song, self.name, self.program, self.bank, self.drum = song, name, program, bank, drum
        self.vol, self.pan, self.verb, self.hp, self.lp, self.comp, self.gain_db = vol, pan, verb, hp, lp, comp, gain_db
        self.humanize = humanize
        self.swing = song.swing if swing is None else swing
        self.notes: list[tuple[float, float, int, int]] = []
        self.ccs: list[tuple[float, int, int]] = []
        self.bends: list[tuple[float, int]] = []

    def n(self, beat: float, pitch, dur: float, vel: int = 90):
        self.notes.append((beat, dur, m(pitch), max(1, min(127, int(vel)))))
        return self

    def chord(self, beat: float, pitches, dur: float, vel: int = 80, strum: float = 0.0):
        for i, p in enumerate(pitches):
            self.n(beat + i * strum, p, dur, vel)
        return self

    def seq(self, beat: float, items, vel: int = 90, legato: float = 0.95):
        """items: list of (pitch or None, beats). Returns the beat after the last item."""
        for p, d in items:
            if p is not None:
                self.n(beat, p, d * legato, vel)
            beat += d
        return beat

    def cc(self, beat: float, number: int, value: int):
        self.ccs.append((beat, number, max(0, min(127, int(value)))))

    def ramp(self, b0: float, b1: float, number: int, v0: int, v1: int, steps: int = 24):
        for k in range(steps + 1):
            u = k / steps
            self.cc(b0 + (b1 - b0) * u, number, v0 + (v1 - v0) * u)


class Song:
    def __init__(self, name: str, bpm: float, bars: int, beats_per_bar: int = 4, swing: float = 0.0, seed: int = 1):
        self.name, self.bpm, self.bars, self.bpb, self.swing, self.seed = name, bpm, bars, beats_per_bar, swing, seed
        self.parts: list[Part] = []
        self.reverb = dict(room_size=0.55, damping=0.45, width=1.0, level=0.9)
        self.master_comp = dict(threshold_db=-14, ratio=2.2, attack_ms=25, release_ms=220)
        self.lufs = -15.0
        self.debug = False
        self.harmony: list[tuple[float, float, str]] = []  # (beat, beats, chord) for check_harmony()

    @property
    def beats(self) -> float:
        return self.bars * self.bpb

    def sec(self, beats: float) -> float:
        return beats * 60.0 / self.bpm

    def part(self, name: str, program: int, **kw) -> Part:
        p = Part(self, name, program, **kw)
        self.parts.append(p)
        return p

    # -------------------------------------------------------------- midi
    def _midi(self, part: Part, reps: int, tail_beats: float, path: str):
        rnd = random.Random(f"{self.seed}-{part.name}")
        mid = mido.MidiFile(ticks_per_beat=TPB)
        tr = mido.MidiTrack()
        mid.tracks.append(tr)
        ch = 9 if part.drum else 0
        ev: list[tuple[int, int, mido.Message]] = []  # (tick, order, msg)
        ev.append((0, 0, mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(self.bpm))))
        if not part.drum:
            ev.append((0, 1, mido.Message("control_change", channel=ch, control=0, value=part.bank)))
            ev.append((0, 1, mido.Message("control_change", channel=ch, control=32, value=0)))
        ev.append((0, 2, mido.Message("program_change", channel=ch, program=part.program)))
        ev.append((0, 2, mido.Message("control_change", channel=ch, control=7, value=110)))
        ev.append((0, 2, mido.Message("control_change", channel=ch, control=91, value=0)))
        ev.append((0, 2, mido.Message("control_change", channel=ch, control=93, value=0)))
        # humanize once, then repeat identically so both passes are the same
        notes = []
        for beat, dur, pitch, vel in part.notes:
            b = beat
            frac = b % 1.0
            if part.swing and abs(frac - 0.5) < 1e-6:
                b += part.swing * 0.5 * (1 / 3)
            jitter = rnd.gauss(0, 0.006) * part.humanize * self.bpm / 60.0
            v = vel + rnd.randint(-5, 5) * part.humanize
            notes.append((max(0.0, b + jitter), dur, pitch, int(max(1, min(127, v)))))
        for r in range(reps):
            off = r * self.beats
            for beat, dur, pitch, vel in notes:
                t0 = int((beat + off) * TPB)
                t1 = int((beat + off + max(dur, 0.02)) * TPB)
                ev.append((t0, 4, mido.Message("note_on", channel=ch, note=pitch, velocity=vel)))
                ev.append((t1, 3, mido.Message("note_off", channel=ch, note=pitch, velocity=0)))
            for beat, num, val in part.ccs:
                ev.append((int((beat + off) * TPB), 2, mido.Message("control_change", channel=ch, control=num, value=val)))
            for beat, val in part.bends:
                ev.append((int((beat + off) * TPB), 2, mido.Message("pitchwheel", channel=ch, pitch=max(-8192, min(8191, val - 8192)))))
        end = int((reps * self.beats + tail_beats) * TPB)
        ev.sort(key=lambda e: (e[0], e[1]))
        last = 0
        for t, _, msg in ev:
            msg.time = t - last
            tr.append(msg)
            last = t
        tr.append(mido.MetaMessage("end_of_track", time=max(0, end - last)))
        mid.save(path)

    @staticmethod
    def _render_midi(mid_path: str, wav_path: str):
        subprocess.run(["fluidsynth", "-ni", "-q", "-R", "0", "-C", "0", "-g", "0.6", "-r", str(SR),
                        "-o", "synth.polyphony=768", "-O", "float", "-T", "wav", "-F", wav_path, SF2, mid_path],
                       check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    @staticmethod
    def _read(path: str) -> np.ndarray:
        import soundfile  # pedalboard ships its own reader too, but soundfile handles float wav simply
        x, sr = soundfile.read(path, dtype="float32", always_2d=True)
        assert sr == SR
        return x.T.copy()

    # -------------------------------------------------------------- mix
    def render(self, mode: str = "loop", tail_sec: float = 4.0, length_sec: float | None = None) -> np.ndarray:
        """Returns a (2, n) float array. mode 'loop' = seamless loop; 'oneshot' = start to end + tail."""
        reps = 3 if mode == "loop" else 1  # loop: keep the middle pass, both edges are complete
        tail_beats = tail_sec * self.bpm / 60.0
        tmp = tempfile.mkdtemp(prefix="tid_")
        try:
            total = int(round((reps * self.beats + tail_beats) * 60 / self.bpm * SR)) + SR
            dry = np.zeros((2, total), np.float32)
            send = np.zeros((2, total), np.float32)
            for i, p in enumerate(self.parts):
                if not p.notes:
                    continue
                mp, wp = os.path.join(tmp, f"{i}.mid"), os.path.join(tmp, f"{i}.wav")
                self._midi(p, reps, tail_beats, mp)
                self._render_midi(mp, wp)
                x = self._read(wp)
                fx = []
                if p.hp:
                    fx.append(pb.HighpassFilter(cutoff_frequency_hz=p.hp))
                if p.lp:
                    fx.append(pb.LowpassFilter(cutoff_frequency_hz=p.lp))
                if p.comp:
                    fx.append(pb.Compressor(threshold_db=-18, ratio=3, attack_ms=8, release_ms=120))
                if fx:
                    x = pb.Pedalboard(fx)(x, SR)
                g = p.vol * (10 ** (p.gain_db / 20))
                ang = (p.pan + 1) * np.pi / 4  # constant-power balance
                x = x * g
                x[0] *= np.cos(ang) * np.sqrt(2)
                x[1] *= np.sin(ang) * np.sqrt(2)
                n = min(total, x.shape[1])
                if self.debug:
                    win = int(0.4 * SR)
                    nw = x.shape[1] // win
                    r = np.sqrt(np.mean(x[:, : nw * win].reshape(2, nw, win) ** 2, axis=(0, 2))) + 1e-12
                    act = r[r > 10 ** (-55 / 20)]
                    arms = 20 * np.log10(np.sqrt(np.mean(act ** 2))) if len(act) else -99
                    print(f"      {p.name:14s} active {arms:6.1f} dB  ({len(act) * 0.4:5.1f} s)  peak {float(np.abs(x).max()):.2f}")
                dry[:, :n] += x[:, :n]
                send[:, :n] += x[:, :n] * p.verb
            rv = self.reverb
            wet = pb.Pedalboard([
                pb.HighpassFilter(cutoff_frequency_hz=180),
                pb.Reverb(room_size=rv["room_size"], damping=rv["damping"], wet_level=1.0, dry_level=0.0, width=rv["width"]),
                pb.LowpassFilter(cutoff_frequency_hz=9000),
            ])(send, SR) * rv["level"]
            mix = dry + wet
            mc = self.master_comp
            mix = pb.Pedalboard([
                pb.HighpassFilter(cutoff_frequency_hz=28),
                pb.Compressor(threshold_db=mc["threshold_db"], ratio=mc["ratio"], attack_ms=mc["attack_ms"], release_ms=mc["release_ms"]),
            ])(mix, SR)
            # loudness: measure on the part the player hears, then limit
            L = int(round(self.beats * 60 / self.bpm * SR))
            if mode == "loop":
                seg = mix[:, L:2 * L]
            else:
                end = length_sec and int(length_sec * SR) or mix.shape[1]
                seg = mix[:, :end]
            meter = pyloudnorm.Meter(SR)
            mix = mix.astype(np.float32)
            g = 1.0
            for _ in range(3):  # normalize, limit, re-measure (limiting lowers loudness a little)
                lim = limit(mix * g)
                s0 = lim[:, L:2 * L] if mode == "loop" else lim[:, : seg.shape[1]]
                loud = meter.integrated_loudness(s0.T.astype(np.float64))
                if not np.isfinite(loud):
                    break
                g *= 10 ** ((self.lufs - loud) / 20)
            mix = limit(mix * g)
            if mode == "loop":
                out = mix[:, L:2 * L].copy()
                # FluidSynth quantizes events to 64-sample blocks, so passes are not sample-identical:
                # blend the end of the loop into what leads into its start in continuous playback
                f = int(0.025 * SR)
                w = np.linspace(0.0, 1.0, f, dtype=np.float32)
                out[:, -f:] = out[:, -f:] * (1 - w) + mix[:, L - f:L] * w
            else:
                out = mix[:, : (int(length_sec * SR) if length_sec else mix.shape[1])]
                out = trim_tail(out)
            return np.ascontiguousarray(out, dtype=np.float32)
        finally:
            shutil.rmtree(tmp, ignore_errors=True)


def limit(x: np.ndarray, ceiling_db: float = -1.0, window_ms: float = 12.0) -> np.ndarray:
    """Look-ahead peak limiter: the gain never lets a sample pass the ceiling (min filter + average)."""
    from scipy.ndimage import minimum_filter1d, uniform_filter1d
    ceil = 10 ** (ceiling_db / 20)
    env = np.abs(x).max(axis=0) + 1e-9
    target = np.minimum(1.0, ceil / env)
    w = max(3, int(window_ms / 1000 * SR))
    g = minimum_filter1d(target, size=2 * w + 1, mode="nearest")
    g = uniform_filter1d(g, size=w, mode="nearest")
    y = x * g[None, :]
    return np.clip(y, -ceil, ceil).astype(np.float32)


def trim_tail(x: np.ndarray, floor_db: float = -62, fade: float = 0.4) -> np.ndarray:
    env = np.abs(x).max(axis=0)
    thr = 10 ** (floor_db / 20)
    idx = np.nonzero(env > thr)[0]
    end = int(idx[-1]) + int(0.05 * SR) if len(idx) else x.shape[1]
    end = min(end, x.shape[1])
    y = x[:, :end].copy()
    f = min(int(fade * SR), y.shape[1])
    y[:, -f:] *= np.linspace(1, 0, f) ** 2
    return y


def write_wav(path: str, x: np.ndarray):
    x = np.clip(x, -1, 1)
    data = (x.T * 32767).astype("<i2").tobytes()
    with wave.open(path, "wb") as w:
        w.setnchannels(x.shape[0])
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)


# ------------------------------------------------------------------ drum kit (GM percussion keys)
KICK, STICK, SNARE, CLAP, SNARE2 = 36, 37, 38, 39, 40
HAT, PHAT, OHAT = 42, 44, 46
TOM_LO, TOM_ML, TOM_M, TOM_HM, TOM_HI = 41, 45, 47, 48, 50
CRASH, RIDE, CHINA, RIDEBELL, TAMB, SPLASH, COWBELL, CRASH2 = 49, 51, 52, 53, 54, 55, 56, 57
BONGO_HI, BONGO_LO, CONGA_MUTE, CONGA_HI, CONGA_LO = 60, 61, 62, 63, 64
TIMBALE_HI, TIMBALE_LO, AGOGO_HI, AGOGO_LO = 65, 66, 67, 68
CABASA, MARACAS, CLAVES, WOOD_HI, WOOD_LO = 69, 70, 75, 76, 77
SHAKER, TRIANGLE_MUTE, TRIANGLE = 82, 80, 81


def pattern(part: Part, bar_beat: float, key: int, grid: str, vel: int = 90, accent: int = 0, step: float = 0.25):
    """grid like 'x..x..x.x...x...' (x = hit, X = accented, o = soft)."""
    for i, ch in enumerate(grid):
        if ch == ".":
            continue
        v = vel + (accent if ch == "X" else 0) - (30 if ch == "o" else 0)
        part.n(bar_beat + i * step, key, step * 0.9, v)


def check_harmony(song: "Song", min_dur: float = 0.75) -> list[str]:
    """Long notes on strong beats that sit a semitone from a chord tone (b9-type clashes)."""
    issues = []
    for p in song.parts:
        if p.drum or p.program in (116, 117, 118, 119, 47):  # drums, taiko, toms, reverse cymbal, timpani
            continue
        for beat, dur, pitch, _ in p.notes:
            if dur < min_dur or abs(beat * 2 - round(beat * 2)) > 1e-6:
                continue
            for b, d, sym in song.harmony:
                if b - 1e-6 <= beat < b + d - 1e-6:
                    root, q, bass = chord_pcs(sym)
                    tones = {(root + i) % 12 for i in q} | ({bass} if bass is not None else set())
                    pc = pitch % 12
                    if pc not in tones and any((pc - t) % 12 == 1 for t in tones) and (pc - root) % 12 not in (2, 5, 9):
                        issues.append(f"{song.name}:{p.name} beat {beat:g} note {pitch} over {sym}")
                    break
    return issues


def have_tools() -> bool:
    return shutil.which("fluidsynth") is not None and os.path.exists(SF2)
