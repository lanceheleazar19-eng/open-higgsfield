"""Original soundtrack, ambience and sound effects for Throw into Dimensions! (v0.3).

Run:  python3 tools/audio/compose.py
Writes:
  assets/audio/TID_Music.ogg   music loops + rarity cues + ambience loops, one file (stereo)
  assets/audio/TID_Sfx.ogg     every sound effect, one file (mono)
  assets/audio/preview/*.ogg   each piece on its own, to listen to
  src/shared/Generated/AudioMap.luau  where every piece starts in its file (Sound.PlaybackRegion)

Packing everything into two files keeps the number of uploads to Roblox minimal.
All sounds are synthesized here from scratch: no samples, loops or melodies from anyone else.
"""
from __future__ import annotations

import math
import os
import subprocess
import sys
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from synth import (SR, TAU, Mix, additive, band, bell, chord, clap, convolve, crash, fade, fft_filter, hat, inst,  # noqa: E402
                   kick, make_ir, master, midi, noise, normalize, parse, rim, rng, shaker, snare, tom, timpani,
                   to_minor, to_stereo, freq, choir, brass)

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "audio")
PREVIEW = os.path.join(OUT, "preview")


# ================================================================== the main theme (leitmotif)
# 8 bars in C major. Every track quotes it so the game has one recognisable tune.
THEME = [
    "C5:1/2 E5:1/2 G5:1 A5:1/2 G5:1/2 E5:1",
    "F5:1/2 E5:1/2 D5:1/2 E5:1/2 C5:2",
    "C5:1/2 E5:1/2 G5:1 A5:1/2 C6:1/2 B5:1",
    "A5:1/2 G5:1/2 F5:1/2 D5:1/2 G5:2",
    "A5:1 G5:1/2 E5:1/2 F5:1 E5:1/2 C5:1/2",
    "D5:1/2 E5:1/2 F5:1/2 A5:1/2 G5:2",
    "C6:1/2 B5:1/2 A5:1/2 G5:1/2 F5:1/2 E5:1/2 D5:1/2 E5:1/2",
    "C5:3 r:1",
]
THEME_CHORDS = [["C"], ["F"], ["C"], ["G"], ["Am"], ["F"], ["Dm", "G"], ["C"]]

B_MEL = [
    "E5:3/2 A5:1/2 C6:1 B5:1",
    "A5:1/2 G5:1/2 F5:1 C5:2",
    "E5:1/2 G5:1/2 C6:1 B5:1/2 A5:1/2 G5:1",
    "D5:1/2 G5:1/2 B5:1 A5:1 G5:1",
    "E5:3/2 A5:1/2 C6:1 E6:1",
    "D6:1/2 C6:1/2 A5:1 F5:2",
    "F5:1/2 A5:1/2 D6:1 C6:1/2 A5:1/2 F5:1",
    "G5:1/2 A5:1/2 B5:1/2 D6:1/2 G5:2",
]
B_CHORDS = [["Am"], ["F"], ["C"], ["G"], ["Am"], ["F"], ["Dm"], ["G"]]

SHARP = {0: "C", 1: "C#", 2: "D", 3: "Eb", 4: "E", 5: "F", 6: "F#", 7: "G", 8: "Ab", 9: "A", 10: "Bb", 11: "B"}


def transpose_sym(sym: str, semis: int, minor_of: int | None = None) -> str:
    """Transpose a chord symbol; with minor_of, turn the major key's I/IV/V into the parallel minor's i/iv/v."""
    root = midi(sym[0] + ("#" if len(sym) > 1 and sym[1] == "#" else "") + "4") % 12
    qual = sym[1:].lstrip("#b")
    r = (root + semis) % 12
    if minor_of is not None:
        deg = (r - minor_of) % 12
        if deg == 4:      # iii -> bIII  (major)
            r, qual = (r - 1) % 12, ""
        elif deg == 9:    # vi -> bVI (major)
            r, qual = (r - 1) % 12, ""
        elif deg == 11:   # vii -> bVII (major)
            r, qual = (r - 1) % 12, ""
        elif deg in (0, 5) and qual == "":  # I, IV -> i, iv
            qual = "m"
        elif deg == 7:    # V stays major (harmonic minor) for drive
            qual = qual if qual in ("", "7") else ""
        elif deg == 2 and qual == "m":  # ii -> ii dim, use sus for a friendlier sound
            qual = "sus4"
    return SHARP[r] + qual


class Song:
    def __init__(self, bpm: float, bars: int, tail: float = 3.0, loop: bool = True):
        self.bpm = bpm
        self.spb = 60.0 / bpm
        self.bars = bars
        self.mix = Mix(bars * 4 * self.spb, tail, loop)

    def t(self, beat: float) -> float:
        return beat * self.spb

    def note(self, name: str, m: int, beat: float, beats: float, vel: float = 1.0, pan: float = 0.0, bus: str = "music",
             human: float = 0.005):
        sig = inst(name, m, beats * self.spb)
        self.mix.add(bus, sig, self.t(beat) + rng().uniform(-human, human), pan, vel * rng().uniform(0.92, 1.0))

    def hit(self, sig: np.ndarray, beat: float, vel: float = 1.0, pan: float = 0.0, bus: str = "drums", is_kick: bool = False):
        self.mix.add(bus, sig, self.t(beat), pan, vel * rng().uniform(0.94, 1.0))
        if is_kick:
            self.mix.kicks.append(self.t(beat))

    def melody(self, name: str, bars: list[str], start_bar: int, semis: int = 0, vel: float = 1.0, pan: float = 0.0,
               bus: str = "lead", minor_tonic: int | None = None, octave: int = 0, legato: float = 0.95, only_first: bool = False):
        for bi, bar in enumerate(bars):
            beat = (start_bar + bi) * 4
            for k, (m, d) in enumerate(parse(bar)):
                if m is not None and (not only_first or k == 0):
                    mm = m + semis
                    if minor_tonic is not None:
                        mm = to_minor(mm, minor_tonic)
                    self.note(name, mm + 12 * octave, beat, (d if not only_first else min(d * 2, 2)) * legato, vel, pan, bus)
                beat += d

    def chords_of(self, progression: list[list[str]], start_bar: int):
        """yields (beat, beats, symbol) for a list of bars, each bar 1 or 2 chords"""
        for bi, bar in enumerate(progression):
            each = 4 / len(bar)
            for ci, sym in enumerate(bar):
                yield (start_bar + bi) * 4 + ci * each, each, sym


def map_prog(prog, semis=0, minor_of=None):
    return [[transpose_sym(s, semis, minor_of) for s in bar] for bar in prog]


# ================================================================== music tracks
def track_lobby() -> np.ndarray:
    s = Song(112, 32)
    A = THEME_CHORDS
    sections = [(0, A), (8, B_CHORDS), (16, A), (24, A)]
    for start, prog in sections:
        for beat, beats, sym in s.chords_of(prog, start):
            root, notes = chord(sym, 55)
            bass_root = 36 + root if root < 8 else 24 + root
            sec = start // 8
            # bass
            if sec != 3 or beat >= 28 * 4:
                s.note("bass", bass_root, beat, 0.9, 0.85, 0, "bass")
                s.note("bass", bass_root + 7, beat + 2, 0.45, 0.6, 0, "bass")
                s.note("bass", bass_root + 12, beat + 3, 0.4, 0.55, 0, "bass")
                if beats == 4:
                    s.note("bass", bass_root, beat + 3.5, 0.4, 0.5, 0, "bass")
            # pad
            if sec in (1, 2, 3):
                for n in notes:
                    s.note("pad", n, beat, beats, 0.22, (n % 5 - 2) * 0.2, "pad")
            # marimba comp (broken chords, 8ths)
            if sec in (0, 2):
                pattern = [0, 2, 1, 2, 0, 2, 1, 2]
                for i in range(int(beats * 2)):
                    n = notes[pattern[i % 8] % len(notes)] + (12 if i % 4 == 3 else 0)
                    s.note("marimba", n, beat + i * 0.5, 0.5, 0.42 if i % 2 else 0.55, -0.35, "music")
            if sec == 3:
                for i in range(int(beats)):
                    s.note("kalimba", notes[i % len(notes)] + 12, beat + i, 1, 0.35, 0.3, "music")
    # melodies
    s.melody("flute", THEME, 0, vel=0.62, pan=0.1)
    s.melody("marimba", B_MEL, 8, vel=0.75, pan=0.15)
    s.melody("flute", THEME, 16, vel=0.62, pan=0.1)
    s.melody("glock", THEME, 16, vel=0.22, pan=-0.2, octave=1)
    s.melody("kalimba", THEME, 24, vel=0.55, pan=-0.1, only_first=True)
    for b in range(8, 16, 2):
        s.note("glock", midi("E6") if b % 4 == 0 else midi("G6"), b * 4, 1, 0.25, 0.4, "music")
    # drums
    for bar in range(32):
        b0 = bar * 4
        sec = bar // 8
        if sec == 3 and bar < 28:
            for e in range(8):
                s.hit(shaker(), b0 + e * 0.5, 0.5 if e % 2 else 0.8, 0.3)
            continue
        s.hit(kick(), b0, 0.9, is_kick=True)
        s.hit(kick(), b0 + 2, 0.8, is_kick=True)
        if sec >= 1 and bar % 2 == 1:
            s.hit(kick(), b0 + 2.5, 0.55, is_kick=True)
        for beat in (1, 3):
            s.hit(rim() if sec == 0 else clap(), b0 + beat, 0.6 if sec == 0 else 0.7, 0.05)
        for e in range(8):
            if sec == 0:
                s.hit(shaker(), b0 + e * 0.5, 0.45 if e % 2 else 0.7, 0.3)
            else:
                s.hit(hat(sec == 2 and e % 2 == 1), b0 + e * 0.5, 0.35 if e % 2 else 0.5, 0.25)
        if bar in (8, 16):
            s.hit(crash(), b0, 0.5, -0.3)
    # fill into the loop point
    for i in range(8):
        s.hit(snare(), 31 * 4 + 2 + i * 0.25, 0.3 + i * 0.07, 0.1)
    return s.mix.render(sends={"lead": 0.28, "music": 0.25, "pad": 0.35, "drums": 0.08, "bass": 0.0},
                        gains={"lead": 0.9, "music": 0.9, "pad": 0.8, "drums": 0.8, "bass": 0.9}, ir=make_ir(1.6))


def track_gym() -> np.ndarray:
    s = Song(124, 24)
    loop_prog = [["Am"], ["F"], ["C"], ["G"]] * 2
    theme_prog = map_prog(THEME_CHORDS, -3, 9)
    sections = [(0, loop_prog), (8, theme_prog), (16, loop_prog)]
    for start, prog in sections:
        for beat, beats, sym in s.chords_of(prog, start):
            root, notes = chord(sym, 57)
            br = 33 + root if root < 9 else 21 + root
            for i in range(int(beats * 2)):  # pumping octave bass
                s.note("bass", br + (12 if i % 2 else 0), beat + i * 0.5, 0.42, 0.8, 0, "bass")
            for n in notes:
                s.note("pad", n, beat, beats, 0.16, 0, "pad")
            sec = start // 8
            if sec in (0, 2):  # brass stabs
                for off in ((0, 0.5), (1.5, 0.4), (3, 0.4)) if beats == 4 else ((0, 0.5),):
                    for n in notes:
                        s.note("brass", n, beat + off[0], off[1], 0.32, (n % 3 - 1) * 0.3, "music")
            if sec in (0, 2):  # pluck arpeggio 16ths
                seq = notes + [notes[0] + 12]
                for i in range(int(beats * 4)):
                    s.note("pluck", seq[[0, 1, 2, 3, 2, 1][i % 6] % len(seq)] + 12, beat + i * 0.25, 0.25, 0.28, 0.4, "music")
    s.melody("lead", THEME, 8, semis=-3, minor_tonic=9, vel=0.5, pan=0.0)
    s.melody("brass", THEME, 8, semis=-15, minor_tonic=9, vel=0.22, pan=-0.2)
    for bar in range(24):
        b0 = bar * 4
        for beat in range(4):
            s.hit(kick(1.1), b0 + beat, 0.95, is_kick=True)
            s.hit(hat(True), b0 + beat + 0.5, 0.32, 0.25)
        s.hit(clap(), b0 + 1, 0.8)
        s.hit(clap(), b0 + 3, 0.8)
        if bar >= 8:
            for e in range(16):
                s.hit(hat(), b0 + e * 0.25, 0.22 if e % 2 else 0.32, -0.25)
        if bar % 8 == 0:
            s.hit(crash(), b0, 0.55)
    # riser + fill at the end
    r = fft_filter(noise(s.t(8)), lo=800) * np.linspace(0, 1, int(s.t(8) * SR)) ** 2 * 0.25
    s.mix.add("fx", r, s.t(22 * 4))
    for i in range(16):
        s.hit(snare(), 23 * 4 + i * 0.25, 0.25 + i * 0.04)
    return s.mix.render(sends={"lead": 0.2, "music": 0.15, "pad": 0.3, "drums": 0.05, "fx": 0.3},
                        gains={"lead": 0.85, "music": 0.8, "pad": 0.7, "drums": 0.9, "bass": 0.95, "fx": 0.7},
                        duck={"music": 0.5, "pad": 0.6, "bass": 0.55}, ir=make_ir(1.2), drive=1.35)


def track_lab() -> np.ndarray:
    s = Song(100, 24)
    prog = [["Dm7"], ["G"], ["Bbmaj7"], ["C"]] * 6
    for beat, beats, sym in s.chords_of(prog, 0):
        root, notes = chord(sym, 50)
        bar = int(beat // 4)
        seq = notes + [n + 12 for n in notes] + [notes[0] + 24]
        updown = seq + seq[-2:0:-1]
        for i in range(16):
            s.note("arp", updown[i % len(updown)] + 12, beat + i * 0.25, 0.25, 0.3 if i % 4 else 0.42, math.sin(i / 3) * 0.5, "music")
        for n in notes:
            s.note("pad", n + 12, beat, 4, 0.18, 0, "pad")
        br = 26 + root if root < 10 else 14 + root
        if bar >= 8:
            for off, d in ((0, 1.4), (1.5, 0.4), (2.5, 1.2)):
                s.note("bass", br, beat + off, d, 0.65, 0, "bass")
    motif = ["D5:1/2 F5:1/2 A5:1 B5:1/2 A5:1/2 F5:1", "G5:1/2 F5:1/2 E5:1/2 F5:1/2 D5:2"]
    for b in (8, 12, 16, 20):
        s.melody("bell", motif, b, vel=0.45, pan=0.2)
        s.melody("glock", motif, b + 2, vel=0.25, pan=-0.3, octave=1)
    for bar in range(24):
        b0 = bar * 4
        if bar >= 4:
            s.hit(kick(0.8), b0, 0.8, is_kick=True)
            s.hit(kick(0.8), b0 + 2.5, 0.6, is_kick=True)
            s.hit(rim(), b0 + 1, 0.5)
            s.hit(rim(), b0 + 3, 0.5)
            for e in range(8):
                s.hit(hat(), b0 + e * 0.5, 0.25 if e % 2 else 0.35, 0.3)
        if bar % 8 == 0:
            s.hit(crash(2.5), b0, 0.3)
    return s.mix.render(sends={"lead": 0.4, "music": 0.3, "pad": 0.45, "drums": 0.1},
                        gains={"music": 0.75, "pad": 0.8, "drums": 0.8, "bass": 0.9, "lead": 0.9},
                        duck={"pad": 0.3}, ir=make_ir(2.2))


def track_sanctuary() -> np.ndarray:
    s = Song(84, 16)
    prog = map_prog(THEME_CHORDS, 5) * 2
    for beat, beats, sym in s.chords_of(prog, 0):
        root, notes = chord(sym, 53)
        for i in range(int(beats * 2)):
            n = (notes + [notes[0] + 12, notes[1] + 12])[[0, 1, 2, 3, 4, 3, 2, 1][i % 8] % 5]
            s.note("kalimba", n + 12, beat + i * 0.5, 0.5, 0.4 if i % 2 else 0.5, math.sin(i) * 0.4, "music")
        for n in notes:
            s.note("pad", n, beat, beats, 0.2, 0, "pad")
        br = 29 + root if root < 8 else 17 + root
        s.note("sub", br, beat, beats * 0.9, 0.5, 0, "bass")
    s.melody("flute", THEME, 8, semis=5, vel=0.55, pan=0.1, octave=-1)
    for bar in range(16):
        for e in range(8):
            s.hit(shaker(), bar * 4 + e * 0.5, 0.2 if e % 2 else 0.32, 0.4)
        if bar % 4 == 0:
            for k, nn in enumerate(("C7", "A6", "F6", "D7")):
                s.note("bell", midi(nn), bar * 4 + 2 + k * 0.17, 1, 0.12, 0.5 - k * 0.3, "music")
    return s.mix.render(sends={"lead": 0.4, "music": 0.35, "pad": 0.5, "drums": 0.2},
                        gains={"music": 0.85, "pad": 0.7, "drums": 0.6, "bass": 0.8, "lead": 0.9}, ir=make_ir(2.4), drive=1.0,
                        target_rms=0.09)


def track_flight() -> np.ndarray:
    s = Song(144, 16)
    prog = map_prog(THEME_CHORDS, 4, 4) * 2
    for beat, beats, sym in s.chords_of(prog, 0):
        root, notes = chord(sym, 52)
        br = 28 + root if root < 8 else 16 + root
        for i in range(int(beats * 4)):  # galloping 16th bass
            if i % 4 != 1:
                s.note("bass", br + (12 if i % 8 == 6 else 0), beat + i * 0.25, 0.22, 0.75, 0, "bass")
        for n in notes:
            s.note("strings", n, beat, beats, 0.3, (n % 3 - 1) * 0.4, "pad")
        if beat < 32:
            seq = notes + [notes[0] + 12]
            for i in range(int(beats * 4)):
                s.note("arp", seq[[0, 2, 1, 3][i % 4] % len(seq)] + 12, beat + i * 0.25, 0.25, 0.25, 0.35, "music")
    s.melody("brass", THEME, 8, semis=4, minor_tonic=4, vel=0.45, pan=-0.1, octave=-1)
    s.melody("lead", THEME, 8, semis=4, minor_tonic=4, vel=0.32, pan=0.15)
    for bar in range(16):
        b0 = bar * 4
        for beat in (0, 0.75, 1.5, 2, 2.75, 3.5):
            s.hit(kick(1.1), b0 + beat, 0.9 if beat in (0, 2) else 0.6, is_kick=True)
        s.hit(snare(), b0 + 1, 0.8)
        s.hit(snare(), b0 + 3, 0.8)
        for e in range(8):
            s.hit(hat(), b0 + e * 0.5, 0.3, -0.3)
        if bar % 4 == 0:
            s.hit(crash(), b0, 0.5)
    for i, p in enumerate((180, 160, 140, 120, 100, 90, 80, 70)):
        s.hit(tom(p), 15 * 4 + 2 + i * 0.25, 0.7)
    return s.mix.render(sends={"lead": 0.22, "music": 0.15, "pad": 0.3, "drums": 0.06},
                        gains={"lead": 0.85, "music": 0.75, "pad": 0.75, "drums": 0.9, "bass": 0.9},
                        duck={"pad": 0.4, "music": 0.3}, ir=make_ir(1.5), drive=1.35)


def track_reveal_build() -> np.ndarray:
    """4 bars at 140 BPM; the game raises its PlaybackSpeed as the odds counter climbs."""
    s = Song(140, 4)
    chords = ["Em", "C", "Am", "B"]
    for bar, sym in enumerate(chords):
        root, notes = chord(sym, 52)
        seq = notes + [notes[0] + 12]
        for i in range(16):
            s.note("arp", seq[i % len(seq)] + 12 + (12 if bar >= 2 and i % 4 == 3 else 0), bar * 4 + i * 0.25, 0.25,
                   0.3 + 0.05 * bar, math.sin(i) * 0.4, "music")
        s.note("sub", 28 + root if root < 8 else 16 + root, bar * 4, 3.8, 0.7, 0, "bass")
        for n in notes:
            s.note("strings", n, bar * 4, 4, 0.22, 0, "pad")
        s.hit(kick(), bar * 4, 1.0, is_kick=True)
        s.hit(kick(), bar * 4 + 0.5, 0.6, is_kick=True)  # heartbeat
        s.hit(kick(), bar * 4 + 2, 0.9, is_kick=True)
        s.hit(kick(), bar * 4 + 2.5, 0.5, is_kick=True)
        for e in range(16):
            s.hit(hat(), bar * 4 + e * 0.25, 0.18 + 0.02 * bar, 0.2)
    return s.mix.render(sends={"music": 0.2, "pad": 0.3, "drums": 0.05}, gains={"music": 0.8, "pad": 0.6, "drums": 0.9},
                        duck={"music": 0.4, "pad": 0.5}, ir=make_ir(1.4), drive=1.6)


# ================================================================== rarity cues (one-shot, played while the music is ducked)
def cue_legendary() -> np.ndarray:
    s = Song(120, 4, tail=2.5, loop=False)  # 8 s window
    # timpani roll crescendo into the hit
    for i in range(14):
        s.hit(timpani(73.4), i * 0.125, 0.15 + i * 0.05)
    s.hit(crash(2.5), 2, 0.8)
    s.hit(timpani(73.4), 2, 1.0)
    head = ["D5:1/2 F#5:1/2 A5:1 B5:1/2 A5:1/2 F#5:1", "G5:1/2 F#5:1/2 E5:1/2 F#5:1/2 D5:4"]
    for bi, bar in enumerate(head):
        beat = 2 + bi * 4
        for m, d in parse(bar):
            for o in (0, -12):
                s.note("brass", m + o, beat, d * 0.95, 0.5 if o == 0 else 0.35, -0.15 if o else 0.15, "lead")
            beat += d
    for beat, sym, d in ((2, "D", 2), (4, "G", 2), (6, "A", 1.5), (7.5, "A7", 0.5), (8, "D", 6)):
        root, notes = chord(sym, 50)
        for n in notes:
            s.note("choir", n + 12, beat, d, 0.35, 0, "pad")
            s.note("strings", n, beat, d, 0.3, (n % 3 - 1) * 0.4, "pad")
        s.note("sub", 26 + root if root < 10 else 14 + root, beat, d, 0.6, 0, "bass")
    for k in range(10):
        s.note("bell", midi("D6") + [0, 4, 7, 12, 16][k % 5], 8 + k * 0.25, 1, 0.18, -0.6 + k * 0.13, "music")
    s.hit(crash(3), 8, 0.6)
    s.hit(timpani(73.4), 8, 0.9)
    return s.mix.render(sends={"lead": 0.3, "pad": 0.4, "music": 0.5, "drums": 0.15}, ir=make_ir(2.4), drive=1.3, target_rms=0.14)


def zap(f0: float, f1: float, dur: float) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = f0 * (f1 / f0) ** (t / dur)
    s = np.sign(np.sin(TAU * np.cumsum(f) / SR)) * 0.5 + np.sin(TAU * np.cumsum(f * 1.01) / SR) * 0.5
    return fft_filter(s, hi=6000) * np.exp(-t * 4) * 0.5


def boom(dur: float = 2.0, f: float = 50) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    body = np.sin(TAU * np.cumsum(f * (1 + 1.5 * np.exp(-t * 6))) / SR) * np.exp(-t * 2.2)
    rumble = fft_filter(noise(dur), hi=300) * np.exp(-t * 2.5) * 1.2
    crack = fft_filter(noise(dur), lo=1500) * np.exp(-t * 14) * 0.6
    return body + rumble + crack


def cue_mythic() -> np.ndarray:
    s = Song(100, 5, tail=2.5, loop=False)  # 12 s window
    T = s.t
    # eclipse drone
    for n, v in ((24, 0.6), (31, 0.35), (36, 0.3), (39, 0.2)):
        s.mix.add("pad", inst("strings", n + 12, 5.0), 0, 0, v)
    s.mix.add("pad", inst("choir", 48, 4.6), 0.2, 0, 0.35)
    # heartbeat, accelerating
    for tt in (0.0, 0.95, 1.65, 2.2, 2.6, 2.9, 3.15, 3.35):
        s.mix.add("drums", kick(1.3), tt, 0, 0.9)
        s.mix.add("drums", kick(1.0), tt + 0.18, 0, 0.5)
    # braam
    br = np.zeros(int(3.0 * SR))
    for m in (36, 43, 48, 51):
        v = brass(freq(m), 2.3)
        br[: len(v)] += v[: len(br)]
    br = np.tanh(br * 2.5) * 0.5
    s.mix.add("lead", br, 3.6, 0, 0.9)
    s.mix.add("drums", boom(2.5, 45), 3.6, 0, 0.8)
    s.mix.add("drums", crash(2.5), 3.6, 0, 0.6)
    for i in range(6):  # lasers
        s.mix.add("music", zap(2400 - i * 200, 300, 0.5), 4.0 + i * 0.22, (-1) ** i * 0.6, 0.35)
    # silence, then the white-flash hit and the triumph
    hit = 5.75
    s.mix.add("drums", boom(3.0, 40), hit, 0, 1.0)
    s.mix.add("drums", crash(3.5), hit, 0, 0.8)
    s.mix.add("drums", timpani(65.4), hit, 0, 1.0)
    beat0 = hit / s.spb
    head = ["C5:1/2 E5:1/2 G5:1 A5:1/2 G5:1/2 E5:1", "F5:1/2 E5:1/2 D5:1/2 B4:1/2 C5:4"]
    for bi, bar in enumerate(head):
        beat = beat0 + bi * 4
        for m, d in parse(bar):
            for o in (0, -12):
                s.note("brass", m + o, beat, d * 0.95, 0.45, 0, "lead", human=0)
            s.note("bell", m + 12, beat, d, 0.2, 0.3, "music", human=0)
            beat += d
    for off, sym, d in ((0, "C", 2), (2, "Am", 2), (4, "F", 2), (6, "G", 2), (8, "C", 4)):
        root, notes = chord(sym, 48)
        for n in notes:
            s.note("choir", n + 12, beat0 + off, d, 0.4, 0, "pad", human=0)
            s.note("strings", n, beat0 + off, d, 0.3, (n % 3 - 1) * 0.5, "pad", human=0)
    out = s.mix.render(sends={"lead": 0.35, "pad": 0.45, "music": 0.5, "drums": 0.2}, ir=make_ir(2.8), drive=1.4, target_rms=0.14)
    # true silence before the hit (the contrast is part of the effect)
    a, b = int((hit - 0.32) * SR), int((hit - 0.02) * SR)
    out[:, a:b] *= np.linspace(1, 0, b - a) ** 3
    return out


def cue_anomaly() -> np.ndarray:
    total = 11.5
    out = np.zeros((2, int(total * SR)))
    # 1) innocent music box quoting the theme
    s = Song(112, 2, tail=1.0, loop=False)
    s.melody("musicbox", THEME[:2], 0, vel=0.7, pan=0.0, bus="music")
    s.melody("bell", THEME[:2], 0, vel=0.15, octave=1, bus="music")
    box = s.mix.render(sends={"music": 0.4}, ir=make_ir(1.8), drive=1.0, target_rms=0.12)
    cut = int(2.6 * SR)
    out[:, :cut] += box[:, :cut]
    # 2) stutter: repeat an 80 ms chunk, then a tape stop
    chunk = box[:, cut - int(0.08 * SR): cut]
    pos = cut
    for k in range(7):
        out[:, pos: pos + chunk.shape[1]] += chunk * (1 - k * 0.06)
        pos += chunk.shape[1]
    tape = box[:, cut: cut + int(1.0 * SR)]
    idx = np.cumsum(np.linspace(1, 0.05, int(0.7 * SR)))
    idx = idx[idx < tape.shape[1] - 1].astype(int)
    stop = tape[:, idx] * np.linspace(1, 0, len(idx))
    out[:, pos: pos + stop.shape[1]] += stop
    pos += stop.shape[1]
    # 3) dead air, then static bursts
    pos += int(0.45 * SR)
    for k in range(5):
        d = rng().uniform(0.05, 0.18)
        burst = fft_filter(noise(d), lo=800) * 0.35
        burst = np.round(burst * 6) / 6  # bit-crush
        st = pos + int(k * 0.21 * SR)
        out[:, st: st + len(burst)] += to_stereo(burst, rng().uniform(-0.8, 0.8))
    pos += int(1.1 * SR)
    # 4) the theme again, wrong: whole-tone, detuned, slower, with a reversed choir swell
    s2 = Song(76, 3, tail=2.0, loop=False)
    wt = ["C5:1/2 E5:1/2 F#5:1 G#5:1/2 F#5:1/2 E5:1", "F#5:1/2 E5:1/2 D5:1/2 E5:1/2 C5:2", "C4:4"]
    s2.melody("musicbox", wt, 0, vel=0.6, bus="music")
    s2.melody("musicbox", wt, 0, vel=0.3, semis=0, bus="music2")
    for n in (48, 52, 54, 58):
        s2.note("choir", n, 0, 7, 0.3, 0, "pad")
    eerie = s2.mix.render(sends={"music": 0.6, "music2": 0.6, "pad": 0.5}, gains={"music2": 0.6},
                          ir=make_ir(3.0), drive=1.0, target_rms=0.12)
    # detune: resample one copy slightly
    n_e = min(eerie.shape[1], out.shape[1] - pos)
    det_idx = np.clip((np.arange(n_e) * 0.985).astype(int), 0, eerie.shape[1] - 1)
    out[:, pos: pos + n_e] += eerie[:, :n_e] * 0.8 + eerie[:, det_idx] * 0.35
    rev = choir(freq(57), 2.5)[::-1] * 0.25
    rs = pos + int(1.5 * SR)
    out[:, rs: rs + len(rev)] += to_stereo(rev[: out.shape[1] - rs])
    # 5) sub boom + glitch at the reveal
    bt = int(9.0 * SR)
    b = boom(2.4, 38)
    out[:, bt: bt + len(b)] += to_stereo(b[: out.shape[1] - bt], 0) * 0.9
    g = glitch_burst(0.35)
    out[:, bt: bt + len(g)] += to_stereo(g, 0.0) * 0.6
    out = master(out, drive=1.1, target_rms=0.12)
    return fade(out, 0.002, 0.8)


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


def bird(seed: int) -> np.ndarray:
    r = np.random.default_rng(seed)
    out = []
    for _ in range(r.integers(2, 5)):
        d = r.uniform(0.05, 0.14)
        n = int(d * SR)
        t = np.arange(n) / SR
        f0, f1 = r.uniform(2200, 3200), r.uniform(3000, 4800)
        f = f0 + (f1 - f0) * np.sin(np.pi * t / d)
        s = np.sin(TAU * np.cumsum(f) / SR) * np.sin(np.pi * t / d) ** 2
        s *= 1 + 0.3 * np.sin(TAU * 60 * t)
        out.append(s)
        out.append(np.zeros(int(r.uniform(0.03, 0.09) * SR)))
    return np.concatenate(out) * 0.25


def amb_lobby() -> np.ndarray:
    L, X = 24.0, 1.5
    total = L + X
    n = int(total * SR)
    wind = np.vstack([band(noise(total), 500, 0.8) * slow_lfo(total, 1 / 12.5, 0.45, 0.8, p) for p in (0, 1.7)]) * 0.35
    water = np.vstack([fft_filter(noise(total), lo=300, hi=2500) for _ in range(2)]) * 0.06
    out = wind + water
    for k in range(9):
        t0 = int(rng().uniform(0, total - 1) * SR)
        b = bird(100 + k)
        out[:, t0: t0 + len(b)] += to_stereo(b[: n - t0], rng().uniform(-0.8, 0.8))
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
    for k in range(5):
        t0 = int(rng().uniform(0, total - 1) * SR)
        b = bird(300 + k)
        out[:, t0: t0 + len(b)] += to_stereo(b[: n - t0], rng().uniform(-0.8, 0.8)) * 0.7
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
    for k, v in S.items():
        v = fade(np.asarray(v, dtype=float), 0.001, 0.01)
        S[k] = normalize(v, 0.9) * {"ui_hover": 0.5, "ether_tick": 0.5, "count_tick": 0.75, "mutation_spin": 0.6, "charge_loop": 0.7}.get(k, 1.0)
    return S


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
    music = [
        ("lobby", track_lobby, {"loop": True, "volume": 0.55}),
        ("gym", track_gym, {"loop": True, "volume": 0.5}),
        ("lab", track_lab, {"loop": True, "volume": 0.5}),
        ("sanctuary", track_sanctuary, {"loop": True, "volume": 0.55}),
        ("flight", track_flight, {"loop": True, "volume": 0.5}),
        ("reveal_build", track_reveal_build, {"loop": True, "volume": 0.5}),
        ("cue_legendary", cue_legendary, {"loop": False, "volume": 0.75}),
        ("cue_mythic", cue_mythic, {"loop": False, "volume": 0.8}),
        ("cue_anomaly", cue_anomaly, {"loop": False, "volume": 0.8}),
        ("amb_lobby", amb_lobby, {"loop": True, "volume": 0.4, "group": "Ambience"}),
        ("amb_sanctuary", amb_sanctuary, {"loop": True, "volume": 0.4, "group": "Ambience"}),
        ("amb_portal", amb_portal, {"loop": True, "volume": 0.45, "group": "Ambience"}),
        ("wind_flight", wind_flight, {"loop": True, "volume": 0.35, "group": "Ambience"}),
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
