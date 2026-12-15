"""The Throw into Dimensions! soundtrack (v0.3.1): real arrangements, rendered by tools/audio/score.py.

One original main theme ("the Throw": a rising leap, like a capsule thrown into the sky) is quoted by
every piece, each in its own colour:

  lobby        Primordial Plaza      116 BPM  F major   ukulele, marimba, pan flute, steel drums, trumpet,
                                                       ocarina and kalimba in the C section (2-minute loop)
  gym          Training Zone         128 BPM  D minor   power drums, slap bass, brass stabs, guitars
  lab          Capsule Lab           104 BPM  A minor   synth arpeggios, FM piano, vibraphone, pads
  sanctuary    Creature Sanctuary     80 BPM  F major   kalimba, nylon guitar, harp, ocarina, strings
  flight       Into the Dimension    150 BPM  D major   string ostinato, horns, trumpets, timpani, choir
  seas         Buccaneer Seas        104 BPM  D dorian  shanty: accordion, fiddle, tuba, crew choir, whistle
  reveal_build Odds counter          120 BPM  D minor   tremolo strings, timpani pulse, clock ticks
  cue_legendary / cue_mythic / cue_anomaly: one-shots timed to the reveal cinematics (Reveal.luau)

Every melody, chord progression and arrangement here is written for this game.
"""
from __future__ import annotations

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from score import (BONGO_HI, BONGO_LO, CHINA, CLAP, CONGA_HI, CONGA_LO, CONGA_MUTE, CRASH, CRASH2, HAT,  # noqa: E402
                   KICK, OHAT, RIDE, SHAKER, SNARE, SNARE2, SPLASH, STICK, TAMB, TOM_HI, TOM_HM, TOM_LO,
                   TOM_M, TOM_ML, TRIANGLE, WOOD_HI, Song, bass_note, fifth_of, m, pattern,
                   voicing)

MAJOR = [0, 2, 4, 5, 7, 9, 11]
MINOR = [0, 2, 3, 5, 7, 8, 10]
HARM = [0, 2, 3, 5, 7, 8, 11]


def deg(d: int, tonic: int, scale=MAJOR) -> int:
    i = d - 1
    return tonic + 12 * (i // 7) + scale[i % 7]


# ================================================================== the main theme, in scale degrees
# 1 = tonic. A: the "throw" (rising arpeggio to the octave, then a higher sequence). B: the answer.
THEME_A = [
    [(1, .5), (3, .5), (5, 1), (8, 1), (7, .5), (6, .5)],
    [(7, 1.5), (6, .5), (5, 1), (2, 1)],
    [(3, .5), (6, .5), (8, 1), (10, 1), (9, .5), (8, .5)],
    [(9, 1.5), (8, .5), (6, 2)],
    [(5, .5), (5, .5), (3, .5), (5, .5), (8, 1), (7, .5), (8, .5)],
    [(9, 1), (8, .5), (6, .5), (4, 1), (6, 1)],
    [(5, .5), (6, .5), (5, .5), (4, .5), (3, 1), (2, 1)],
    [(1, 2), (None, 2)],
]
THEME_B = [
    [(3, 1.5), (2, .5), (1, 1), (3, 1)],
    [(4, 1.5), (3, .5), (1, 2)],
    [(5, 1.5), (4, .5), (3, 1), (5, 1)],
    [(2, 3), (None, 1)],
    [(3, .5), (4, .5), (5, 1), (6, 1.5), (3, .5)],
    [(4, .5), (5, .5), (6, 1), (8, 1.5), (6, .5)],
    [(7, 1), (6, .5), (5, .5), (4, 1), (6, 1)],
    [(5, 2), (7, 1), (9, 1)],
]


def melody(part, bar0: int, bars, tonic: int, scale=MAJOR, vel: int = 92, octave: int = 0, legato: float = 0.92,
           aug: float = 1.0, bpb: int = 4, transpose: int = 0):
    """Writes theme bars starting at bar index bar0 (0-based). aug=2 doubles every duration."""
    beat = bar0 * bpb
    for bar in bars:
        b_in = 0.0
        for d, du in bar:
            dur = du * aug
            if d is not None:
                accent = 8 if abs(b_in % 2) < 1e-6 else (4 if abs(b_in % 1) < 1e-6 else 0)
                accent += 4 if du >= 1.5 else 0
                part.n(beat, deg(d, tonic, scale) + 12 * octave + transpose, dur * legato, vel + accent - 6)
            beat += dur
            b_in += dur


def harmony_line(part, bar0: int, bars, tonic: int, scale=MAJOR, below: int = 2, vel: int = 80, octave: int = 0, aug: float = 1.0):
    """A diatonic line a third (below=2 degrees) under the theme: horn/strings harmony."""
    shifted = [[(None if d is None else d - below, du) for d, du in bar] for bar in bars]
    melody(part, bar0, shifted, tonic, scale, vel, octave, 0.95, aug)


def expand(chords) -> list[tuple[float, float, str]]:
    """['F', ('Gm7','C'), ...] -> [(beat, dur, sym)] with 4/4 bars."""
    out = []
    for i, c in enumerate(chords):
        if isinstance(c, tuple):
            for k, s in enumerate(c):
                out.append((i * 4 + k * 4 / len(c), 4 / len(c), s))
        else:
            out.append((i * 4, 4, c))
    return out


def each(chords, bar0: int = 0):
    ex = expand(chords)
    for i, (b, d, s) in enumerate(ex):
        nxt = ex[(i + 1) % len(ex)][2]
        yield bar0 * 4 + b, d, s, nxt


def strum(part, chords, bar0, low, high, rhythm, vel=76, spread=0.014):
    for b, d, s, _ in each(chords, bar0):
        v = voicing(s, m(low), m(high))
        for t, kind in rhythm:
            if t >= d - 1e-6:
                continue
            notes = v if kind == "D" else list(reversed(v))
            part.chord(b + t, notes, 0.45 if kind != "L" else d - t, vel - (12 if kind == "U" else 0), spread)


def pad(part, chords, bar0, low, high, vel=60, gap=0.05):
    for b, d, s, _ in each(chords, bar0):
        part.chord(b, voicing(s, m(low), m(high)), d - gap, vel)


def bass_island(part, chords, bar0, vel=96):
    for b, d, s, nxt in each(chords, bar0):
        r = bass_note(s)
        if d >= 4:
            part.n(b, r, .7, vel)
            part.n(b + 1.5, r, .4, vel - 14)
            part.n(b + 2, fifth_of(s, r), .9, vel - 6)
            part.n(b + 3, r + 12, .4, vel - 16)
            nr = bass_note(nxt)
            part.n(b + 3.5, nr - 1 if nr != r else fifth_of(s, r), .4, vel - 12)
        else:
            part.n(b, r, .8, vel)
            part.n(b + 1, fifth_of(s, r), .8, vel - 10)


def arp(part, chords, bar0, low, high, step=0.25, shape=(0, 1, 2, 3, 2, 1), vel=72, dur=None, accent=12):
    for b, d, s, _ in each(chords, bar0):
        v = voicing(s, m(low), m(high))
        k = 0
        t = 0.0
        while t < d - 1e-6:
            idx = shape[k % len(shape)] % len(v)
            part.n(b + t, v[idx], dur or step * 0.9, vel + (accent if abs(t % 1) < 1e-6 else 0))
            t += step
            k += 1


def fill(part, beat, kind="tom", vel=96):
    if kind == "tom":
        for i, key in enumerate([TOM_HI, TOM_HI, TOM_HM, TOM_HM, TOM_M, TOM_ML, TOM_LO, TOM_LO]):
            part.n(beat + i * 0.25, key, 0.2, vel - 8 + i * 2)
    elif kind == "snare":
        for i in range(8):
            part.n(beat + i * 0.25, SNARE, 0.2, 60 + i * 7)
    elif kind == "roll":
        for i in range(16):
            part.n(beat + i * 0.125, SNARE, 0.1, 40 + i * 5)


# ================================================================== LOBBY: Primordial Plaza
# A second lobby tune: the "sunset" melody of the C section (stepwise and warm, the theme's opposite)
THEME_C = [
    [(4, 1.5), (5, .5), (6, 1), (4, 1)],
    [(5, 2), (3, 1), (2, 1)],
    [(3, 1.5), (2, .5), (3, 1), (5, 1)],
    [(6, 3), (None, 1)],
    [(2, 1.5), (4, .5), (6, 1), (5, 1)],
    [(5, 1.5), (4, .5), (3, 1), (2, 1)],
    [(3, 1), (5, 1), (8, 2)],
    [(5, 2), (None, 2)],
]


def lobby() -> Song:
    """Two-minute loop so the place where players spend most time repeats less:
    A A B A (the theme) - C C (sunset breakdown, then the band comes back) - B A (finale)."""
    s = Song("lobby", 116, 64, seed=11)
    s.reverb.update(room_size=0.5, level=0.8)
    T = m("F4")
    A = ["F", "C/E", "Dm", "Bb", "F/A", "Bb", ("Gm7", "C"), "F"]
    B = ["Dm", "Bb", "F", "C", "Dm", "Bb", "Gm7", ("Csus4", "C")]
    C = ["Bb", "C", "Am", "Dm", "Gm7", "C7", "F", ("Csus4", "C")]
    form = [(A, "light"), (A, "a"), (B, "b"), (A, "full"), (C, "break"), (C, "build"), (B, "b2"), (A, "full")]

    uke = s.part("ukulele", 24, bank=8, vol=0.5, pan=-0.35, verb=0.12, hp=120)
    mar = s.part("marimba", 12, vol=0.8, pan=0.35, verb=0.18)
    bass = s.part("bass", 32, vol=0.8, verb=0.04, lp=2500)
    dr = s.part("drums", 8, drum=True, vol=0.75, verb=0.07)
    perc = s.part("perc", 0, drum=True, vol=0.9, pan=0.25, verb=0.1)
    flute = s.part("panflute", 75, vol=1.4, pan=0.05, verb=0.25)
    xylo = s.part("xylophone", 13, vol=1.3, pan=-0.15, verb=0.2)
    clar = s.part("clarinet", 71, vol=1.2, pan=-0.1, verb=0.25)
    vln = s.part("violins", 49, bank=20, vol=1.4, pan=-0.25, verb=0.35)
    steel = s.part("steeldrums", 114, vol=0.9, pan=0.4, verb=0.18)
    strings = s.part("strings", 49, vol=0.45, verb=0.35, hp=150)
    tpt = s.part("trumpet", 56, vol=1.0, pan=0.1, verb=0.25)
    horn = s.part("horns", 60, vol=0.6, pan=-0.2, verb=0.3)
    glock = s.part("glock", 9, vol=0.9, pan=0.2, verb=0.3)
    kal = s.part("kalimba", 108, vol=0.85, pan=0.3, verb=0.3)
    oca = s.part("ocarina", 79, vol=0.9, pan=-0.05, verb=0.4)
    lead2 = s.part("steellead", 114, vol=1.1, pan=0.1, verb=0.25)

    ISLAND = [(0, "D"), (1, "D"), (1.5, "U"), (2.5, "U"), (3, "D"), (3.5, "U")]
    SOFT = [(0, "L"), (2.5, "U")]
    for sec, (ch, kind) in enumerate(form):
        b0 = sec * 8
        s.harmony += [(b, d, sym) for b, d, sym, _ in each(ch, b0)]
        light = kind == "light"
        brk = kind == "break"
        strum(uke, ch, b0, "G3", "A4", SOFT if brk else ISLAND, vel=60 if brk else (66 if light else 76))
        if brk:  # breakdown: kalimba ripples and long bass notes instead of the marimba groove
            arp(kal, ch, b0, "F4", "C6", .5, (0, 2, 4, 3, 5, 4, 2, 1), vel=66, dur=.8, accent=8)
            for b, d, sym, _ in each(ch, b0):
                bass.n(b, bass_note(sym), d * .9, 80)
        else:
            for b, d, sym, _ in each(ch, b0):  # marimba 3-3-2 figure on chord tones
                v = voicing(sym, m("F4"), m("F5"))
                for k, t in enumerate([0, .75, 1.5, 2, 2.75, 3.5]):
                    if t < d - 1e-6:
                        mar.n(b + t, v[[0, 2, 1, 3, 2, 1][k] % len(v)], .3, (72 if kind in ("b", "b2") else 84) - (8 if light else 0))
            bass_island(bass, ch, b0, vel=88 if light else 98)
        for bar in range(8):
            bb = (b0 + bar) * 4
            last = bar == 7
            if brk:
                pattern(perc, bb, SHAKER, "x.x.x.x.x.x.x.x.", 44, 10)
                pattern(perc, bb, CONGA_LO, "x.......x..x....", 56)
                if bar % 2 == 1:
                    pattern(perc, bb, CONGA_HI, "....x.x.....x...", 50)
                if bar % 4 == 0:
                    perc.n(bb, TRIANGLE, 2, 50)
            elif kind == "build":  # the band comes back, bar by bar
                pattern(dr, bb, KICK, "x...x...x...x...", 70 + bar * 3)
                pattern(dr, bb, SHAKER, "xoxoxoxoxoxoxoxo", 52, 8)
                if bar >= 2:
                    pattern(dr, bb, HAT, "..x...x...x...x.", 58 + bar * 2, 10)
                if bar >= 4:
                    pattern(dr, bb, STICK, "....x.......x...", 76)
                if last:
                    fill(dr, bb, "roll", 96)
            elif kind in ("b", "b2"):  # B: hand percussion groove, lighter kit
                pattern(perc, bb, CONGA_MUTE, "x.....x.....x...", 70)
                pattern(perc, bb, CONGA_HI, "...x.....x.x....", 74)
                pattern(perc, bb, CONGA_LO, ".......x.......x", 80)
                pattern(dr, bb, KICK, "x.......x.......", 84)
                pattern(dr, bb, SHAKER, "xoxoxoxoxoxoxoxo", 60, 10)
                if bar % 2 == 1:
                    pattern(dr, bb, RIDE, "x...x...x...x...", 50)
            else:
                pattern(dr, bb, KICK, "x.....x...x.....", 92 if not light else 84)
                pattern(dr, bb, SHAKER, "xoxoxoxoxoxoxoxo", 52, 8)
                if kind == "full":
                    pattern(dr, bb, SNARE, "....x.......x...", 92)
                    pattern(dr, bb, HAT, "x.x.x.x.x.x.x.x.", 66, 14)
                    if bar % 2 == 1 and not last:
                        pattern(dr, bb, OHAT, "..............x.", 64)
                else:
                    pattern(dr, bb, STICK, "....x.......x...", 82)
                    pattern(dr, bb, HAT, "x.o.x.o.x.o.x.o.", 60 if light else 66, 12)
                if kind == "a":
                    pattern(perc, bb, TAMB, "....x.......x...", 64)
                    pattern(perc, bb, BONGO_HI, "..x...x...x..x..", 56)
            if last and kind in ("light", "a", "b", "b2"):
                fill(dr, bb + 3, "snare", 90)
        if kind != "light":
            pad(strings, ch, b0, "A3", "C5", vel=62 if kind in ("b", "break") else 54)
        if kind == "full":
            dr.n(b0 * 4, CRASH, 2, 96)
    fill(dr, 31 * 4 + 2, "tom", 94)  # into the breakdown
    dr.n(32 * 4, SPLASH, 1, 70)
    dr.n(48 * 4, CRASH, 2, 92)  # the band is back
    fill(dr, 63 * 4 + 2, "tom", 98)  # back to the top of the loop
    dr.n(8 * 4, CRASH2, 2, 70)
    dr.n(16 * 4, SPLASH, 1, 76)

    # melodies
    melody(flute, 0, THEME_A, T, vel=92)                       # A1: pan flute
    melody(xylo, 8, THEME_A, T, vel=88, octave=1, legato=.5)   # A2: xylophone up an octave...
    melody(flute, 8, THEME_A, T, vel=88)                       # ...doubled by the pan flute
    melody(clar, 16, THEME_B, T, vel=90)                       # B: clarinet
    melody(vln, 20, THEME_B[4:], T, vel=74, octave=1)          # violins lift the second half
    for sec0 in (16, 48):                                      # steel drums answer on the off-beats
        for b, d, sym, _ in each(B, sec0):
            v = voicing(sym, m("A4"), m("F5"))
            for t in (0.5, 1.5, 1.75, 2.5, 3.5):
                if t < d:
                    steel.chord(b + t, v[-3:], .2, 70 if sec0 == 48 else 76)
    melody(tpt, 24, THEME_A, T, vel=96)                        # A3: trumpet takes the theme
    harmony_line(horn, 24, THEME_A, T, vel=78, octave=-1)      # horns a tenth below
    melody(glock, 24, THEME_A[:4], T, vel=70, octave=1, legato=.4)
    melody(oca, 32, THEME_C, T, vel=88)                        # C: the sunset tune on ocarina...
    melody(lead2, 40, THEME_C, T, vel=86, octave=1, legato=.6)  # ...then steel drums up high
    harmony_line(flute, 40, THEME_C, T, vel=70)                #    with the pan flute a third below
    melody(clar, 48, THEME_B, T, vel=84)                       # B again: clarinet and violins together
    melody(vln, 48, THEME_B, T, vel=70, octave=1)
    melody(tpt, 56, THEME_A, T, vel=96)                        # finale: trumpet and pan flute in octaves
    melody(flute, 56, THEME_A, T, vel=90, octave=1, legato=.8)
    harmony_line(horn, 56, THEME_A, T, vel=78, octave=-1)
    melody(glock, 60, THEME_A[4:], T, vel=70, octave=1, legato=.4)
    return s


# ================================================================== GYM: Training Zone
def gym() -> Song:
    s = Song("gym", 128, 24, seed=22)
    s.reverb.update(room_size=0.35, level=0.55)
    s.master_comp.update(threshold_db=-16, ratio=3)
    T = m("D4")
    A = ["Dm", "Bb", "C", "A"]
    Bc = ["Dm", "A/C#", "Bb", "Gm", "Dm/F", "Gm", ("Bb", "Dm/A"), "Dm"]  # the theme's own harmony, in minor
    C = ["Bb", "C", "Dm", "Dm", "Bb", "C", ("A", "Gm"), "A"]
    kit = s.part("drums", 16, drum=True, vol=0.8, verb=0.05, comp=True)
    perc = s.part("perc", 0, drum=True, vol=1.3, verb=0.08, pan=0.3)
    bass = s.part("slapbass", 36, vol=0.9, verb=0.02, comp=True)
    pm = s.part("palmmute", 28, vol=0.85, pan=-0.45, verb=0.05, hp=150)
    gtr = s.part("guitar", 29, vol=0.45, pan=0.45, verb=0.08, hp=150)
    brass = s.part("brass", 61, vol=0.75, pan=0.15, verb=0.15)
    tpt = s.part("trumpets", 56, vol=0.8, pan=-0.1, verb=0.2)
    sbr = s.part("synthbrass", 62, vol=0.8, pan=0.25, verb=0.15)
    taiko = s.part("taiko", 116, vol=0.8, verb=0.15)
    rev = s.part("riser", 119, vol=0.6, verb=0.2)
    bars = [A + A, Bc, C]
    # rhythm section
    for sec, ch in enumerate(bars):
        b0 = sec * 8
        s.harmony += [(b, d, sym) for b, d, sym, _ in each(ch, b0)]
        for b, d, sym, nxt in each(ch, b0):
            r = bass_note(sym, m("D1"), m("C#2"))
            for k in range(int(d * 2)):
                t = k * 0.5
                note = r + (12 if k % 4 == 3 else 0)
                if sec == 2 and (b // 4) % 8 < 4:
                    if k % 4 == 0:
                        bass.n(b + t, r, 1.5, 96)
                    continue
                bass.n(b + t, note, .32, 100 if k % 2 == 0 else 84)
            if sec != 2 or (b // 4) % 8 >= 4:
                pm.chord(b, [r + 24, r + 31], .2, 88)
                for k in range(1, int(d * 2)):
                    pm.chord(b + k * .5, [r + 24, r + 31], .2, 74)
            if sec == 1:
                gtr.chord(b, [r + 24, r + 31, r + 36], d - .1, 84)
        for bar in range(8):
            bb = (b0 + bar) * 4
            if sec == 2 and bar < 4:      # breakdown: half time, taiko
                pattern(kit, bb, KICK, "x.........x.....", 100)
                pattern(kit, bb, SNARE, "........x.......", 96)
                pattern(kit, bb, HAT, "x...x...x...x...", 70)
                taiko.n(bb, m("C2"), 1, 110)
                taiko.n(bb + 2.5, m("C2"), 1, 96)
                continue
            pattern(kit, bb, KICK, "x...x...x...x...", 108)
            pattern(kit, bb, SNARE, "....x.......x...", 104)
            pattern(kit, bb, CLAP, "....x.......x...", 90)
            pattern(kit, bb, HAT, "xoxoXoxoxoxoXoxo", 72, 18)
            pattern(kit, bb, OHAT, "..x...x...x...x.", 64)
            pattern(perc, bb, TAMB, "..x...x...x...x.", 60)
            if bar == 7 and sec < 2:
                fill(kit, bb + 3, "snare", 100)
        kit.n(b0 * 4, CRASH, 2, 110)
    # build to the top of the loop: snare roll and reverse cymbal over the last 2 bars
    fill(kit, 22 * 4, "roll", 100)
    fill(kit, 22 * 4 + 2, "roll", 104)
    fill(kit, 23 * 4, "snare", 106)
    fill(kit, 23 * 4 + 2, "roll", 110)
    rev.n(22 * 4, m("C4"), 8, 100)
    # brass stabs on the off-beats in the A section
    for b, d, sym, _ in each(A + A, 0):
        v = voicing(sym, m("F4"), m("D5"))
        for t in (0.5, 1.5, 2.5, 2.75):
            if t < d:
                brass.chord(b + t, v, .18, 98)
    # the theme in D harmonic minor: trumpets, synth brass an octave below
    melody(tpt, 8, THEME_A, T, HARM, vel=100, legato=.88)
    melody(sbr, 8, THEME_A, T, HARM, vel=88, octave=-1, legato=.88)
    # breakdown: the theme's B answer on brass, building
    melody(brass, 20, THEME_B[4:], T, HARM, vel=96, octave=0)
    for k in range(16):
        perc.n(16 * 4 + k * 2, TAMB, .2, 50)
    return s


# ================================================================== LAB: Capsule Lab
def lab() -> Song:
    s = Song("lab", 104, 24, swing=0.25, seed=33)
    s.reverb.update(room_size=0.65, level=0.85)
    A = ["Am", "F", "C", "G", "Am", "F", "Dm7", "E7"]
    B = ["C", "G/B", "Am", "F", "C/G", "F", ("Dm7", "G"), "C"]
    C = ["Am", "F", "C", "G", "Dm", "F", "Dm7", ("Esus4", "E7")]
    kit = s.part("drums", 24, drum=True, vol=0.7, verb=0.08)
    bass = s.part("synthbass", 39, vol=0.85, verb=0.03, lp=1800)
    arpp = s.part("arp", 90, vol=0.45, pan=0.3, verb=0.3, hp=200)
    arp2 = s.part("arp2", 98, vol=0.4, pan=-0.35, verb=0.4)
    ep = s.part("fmpiano", 5, vol=0.45, pan=-0.2, verb=0.25)
    padp = s.part("pad", 89, vol=0.5, verb=0.4, hp=150)
    vib = s.part("vibraphone", 11, vol=2.0, pan=0.05, verb=0.3)
    lead = s.part("lead", 81, vol=0.9, pan=0.1, verb=0.35, lp=4500)
    rain = s.part("icerain", 96, vol=0.8, pan=0.4, verb=0.45)
    form = [A, B, C]
    for sec, ch in enumerate(form):
        b0 = sec * 8
        s.harmony += [(b, d, sym) for b, d, sym, _ in each(ch, b0)]
        for b, d, sym, _ in each(ch, b0):
            r = bass_note(sym, m("A1"), m("G#2"))
            for k in range(int(d * 2)):
                bass.n(b + k * .5, r + (12 if k % 2 else 0), .35, 96 if k % 2 == 0 else 78)
        arp(arpp, ch, b0, "A3", "E5", .25, (0, 2, 4, 1, 3, 5, 2, 4), vel=70)
        if sec >= 1:
            arp(arp2, ch, b0, "E5", "E6", .5, (0, 2, 1, 3), vel=62)
        for b, d, sym, _ in each(ch, b0):
            v = voicing(sym, m("E3"), m("C5"))
            for t in (0.5, 2.0, 3.5):
                if t < d:
                    ep.chord(b + t, v, .4, 70)
        pad(padp, ch, b0, "A3", "E5", vel=58)
        for bar in range(8):
            bb = (b0 + bar) * 4
            pattern(kit, bb, KICK, "x.....x...x.....", 92)
            pattern(kit, bb, CLAP, "........x.......", 84)
            pattern(kit, bb, HAT, "xoxoxoxoxoxoxoxo", 58, 14)
            if sec == 2:
                pattern(kit, bb, SNARE2, "....x.......x..x", 70)
            if bar == 7:
                pattern(kit, bb, OHAT, "..............x.", 70)
        rain.n(b0 * 4, m("E5"), 3, 80)
        rain.n(b0 * 4 + 16, m("A5"), 3, 74)
    melody(vib, 8, THEME_A, m("C5"), vel=92, legato=.7)        # B: the theme on vibraphone, C major
    melody(lead, 16, THEME_B, m("A4"), MINOR, vel=82, legato=.9)  # C: the answer in A minor, soft lead
    return s


# ================================================================== SANCTUARY: Creature Sanctuary
def sanctuary() -> Song:
    s = Song("sanctuary", 80, 16, swing=0.2, seed=44)
    s.reverb.update(room_size=0.75, damping=0.55, level=1.0)
    s.master_comp.update(threshold_db=-18, ratio=1.8)
    T = m("F4")
    P = ["F", "Dm", "Bb", "F", "Dm", "F/A", "Bb", "Csus4"]
    Q = ["F/A", "Bb", "Gm7", "C", "Gm7", "Bb", ("Gm7", "C"), "F"]
    kal = s.part("kalimba", 108, vol=0.85, pan=0.3, verb=0.3)
    gtr = s.part("nylon", 24, vol=0.7, pan=-0.3, verb=0.25)
    harp = s.part("harp", 46, vol=0.55, pan=0.15, verb=0.4)
    oca = s.part("ocarina", 79, vol=0.8, pan=0.0, verb=0.4)
    flute = s.part("flute", 73, vol=1.3, pan=0.05, verb=0.4)
    strings = s.part("strings", 49, vol=0.35, verb=0.45, hp=120)
    oohs = s.part("oohs", 53, vol=0.6, verb=0.5, hp=200)
    bass = s.part("bass", 32, vol=0.9, verb=0.1, lp=1500)
    perc = s.part("perc", 0, drum=True, vol=0.8, pan=-0.2, verb=0.15)
    form = [P, Q]
    for sec, ch in enumerate(form):
        b0 = sec * 8
        s.harmony += [(b, d, sym) for b, d, sym, _ in each(ch, b0)]
        arp(kal, ch, b0, "F4", "C6", .5, (0, 2, 4, 3, 5, 4, 2, 1), vel=70, dur=.8, accent=8)
        for b, d, sym, _ in each(ch, b0):
            r = bass_note(sym, m("E2"), m("D#3"))
            v = voicing(sym, m("C3"), m("G4"))
            gtr.n(b, r, d * .95, 72)
            for k, t in enumerate([.5, 1, 1.5, 2.5, 3, 3.5]):
                if t < d:
                    gtr.n(b + t, v[(k * 2 + 1) % len(v)], .9, 58)
            bass.n(b, bass_note(sym), d * .9, 76)
        pad(strings, ch, b0, "A3", "C5", vel=52)
        if sec == 1:
            pad(oohs, ch, b0, "F4", "C5", vel=50)
            arp(harp, ch, b0, "F3", "F5", .25, (0, 1, 2, 3, 4, 5, 6, 7), vel=56, dur=1.2, accent=4)
        for bar in range(8):
            bb = (b0 + bar) * 4
            pattern(perc, bb, SHAKER, "x.x.x.x.x.x.x.x.", 46, 10)
            pattern(perc, bb, BONGO_LO, "x.......x..x....", 50)
            pattern(perc, bb, BONGO_HI, "....x.x.....x...", 44)
            if bar % 2 == 0:
                perc.n(bb, TRIANGLE, 2, 50)
    # the theme, slowed down (every note twice as long): ocarina then flute
    melody(oca, 0, THEME_A[:4], T, vel=88, aug=2)
    melody(flute, 8, THEME_A[4:], T, vel=84, aug=2)
    for k in range(6):  # harp glissando into the second half
        harp.n(7 * 4 + 2 + k * 0.12, deg(1 + k * 2, m("F4")), 1.5, 60 + k * 4)
    return s


# ================================================================== FLIGHT: Into the Dimension
def flight() -> Song:
    s = Song("flight", 150, 24, seed=55)
    s.reverb.update(room_size=0.7, level=0.85)
    s.master_comp.update(threshold_db=-16, ratio=2.5)
    T = m("D4")
    A = ["D", "A/C#", "Bm", "G", "D/F#", "G", ("Em7", "A"), "D"]
    Cb = ["Bm", "G", "D", "A", "Bm", "G", "Em7", ("Asus4", "A")]
    form = [A, A, Cb]
    kit = s.part("orchestra_perc", 48, drum=True, vol=0.8, verb=0.15)
    timp = s.part("timpani", 47, vol=0.85, verb=0.2)
    taiko = s.part("taiko", 116, vol=0.75, verb=0.2)
    celli = s.part("celli", 48, bank=40, vol=0.85, pan=0.25, verb=0.25)
    basses = s.part("basses", 48, bank=50, vol=0.8, pan=0.1, verb=0.2)
    vln = s.part("violins", 48, bank=20, vol=1.2, pan=-0.35, verb=0.3)
    vln2 = s.part("violins2", 48, bank=25, vol=0.55, pan=-0.15, verb=0.3)
    vla = s.part("violas", 48, bank=30, vol=0.8, pan=0.15, verb=0.3)
    horns = s.part("horns", 60, vol=0.9, pan=-0.1, verb=0.35)
    tpt = s.part("trumpets", 56, vol=0.85, pan=0.2, verb=0.3)
    trb = s.part("trombones", 57, vol=0.35, pan=0.3, verb=0.3)
    choir = s.part("choir", 52, vol=0.7, verb=0.45, hp=150)
    harp = s.part("harp", 46, vol=0.5, pan=-0.4, verb=0.4)
    for sec, ch in enumerate(form):
        b0 = sec * 8
        s.harmony += [(b, d, sym) for b, d, sym, _ in each(ch, b0)]
        for b, d, sym, _ in each(ch, b0):
            r = bass_note(sym, m("D2"), m("C#3"))
            fifth = fifth_of(sym, r)
            # celli: driving 3+3+2 ostinato in 8ths
            for k in range(int(d * 2)):
                t = k * .5
                acc = k % 8 in (0, 3, 6)
                celli.n(b + t, r if k % 8 not in (3, 7) else fifth, .4, 100 if acc else 76)
                basses.n(b + t, r - 12, .4, 96 if acc else 70)
            if sec != 1:  # violins: 16th-note ostinato on the chord (the second statement leaves room for the melody)
                vv = voicing(sym, m("D4"), m("A5"))
                for k in range(int(d * 4)):
                    vln.n(b + k * .25, vv[(0, 1, 2, 1, 3, 2, 1, 2)[k % 8] % len(vv)], .22, 84 if k % 4 == 0 else 70)
            for t in (0.5, 1.5, 2.5, 3.5):
                if t < d:
                    vla.chord(b + t, voicing(sym, m("F#3"), m("D4"))[-2:], .3, 78)
            if sec >= 1:
                trb.chord(b, voicing(sym, m("D3"), m("D4"))[:3], d - .1, 74)
                choir.chord(b, voicing(sym, m("F#4"), m("D5")), d - .05, 70)
            timp.n(b, r - 12 if r - 12 >= m("D2") else r, .5, 104)
            if d >= 4:
                timp.n(b + 2, fifth - 12 if fifth - 12 >= m("A1") else fifth, .5, 88)
        for bar in range(8):
            bb = (b0 + bar) * 4
            pattern(kit, bb, KICK, "x.......x.......", 96)
            pattern(kit, bb, SNARE, "....x..x....x.xx" if sec != 2 else "..x...x...x.x.x.", 84)
            if sec == 2:
                taiko.n(bb, m("C2"), 1, 104)
                taiko.n(bb + 1.5, m("C2"), 1, 90)
                taiko.n(bb + 3, m("C2"), 1, 96)
        kit.n(b0 * 4, CRASH, 3, 104)
    # melodies: horns state the theme, then trumpets and violins in octaves
    melody(horns, 0, THEME_A, T, vel=98, octave=-1)
    melody(tpt, 8, THEME_A, T, vel=102)
    melody(vln2, 8, THEME_A, T, vel=88, octave=1)
    harmony_line(horns, 8, THEME_A, T, vel=86, octave=-1)
    melody(horns, 16, THEME_B, T, vel=100, octave=-1)
    melody(vln2, 16, THEME_B, T, vel=86, octave=0)
    for k in range(10):  # harp glissando into the second statement
        harp.n(7 * 4 + 2 + k * .18, deg(1 + k, m("D4")), 1, 60 + k * 3)
    fill(kit, 23 * 4 + 2, "roll", 104)
    return s


# ================================================================== BUCCANEER SEAS: the shanty
# D dorian at 104 BPM: stomps and claps, an oom-pah tuba, accordion on the off-beats and a fiddle
# with the main theme; the B section is the crew singing the answer (choir "ahs" in octaves); the C
# section is a reel: the fiddle runs in 16ths while the accordion takes the theme an octave down.
DORIAN = [0, 2, 3, 5, 7, 9, 10]


def seas() -> Song:
    s = Song("seas", 104, 24, seed=77)
    s.reverb.update(room_size=0.5, level=0.7)
    s.master_comp.update(threshold_db=-15, ratio=2.4)
    T = m("D4")
    A = ["Dm", "Am", "G", "Em", "Dm", "G", ("Am", "Dm"), "Dm"]
    B = ["Dm", "G7", "F", "C", ("Dm", "G"), "G", ("Am", "G"), ("F", "Am")]
    form = [A, B, A]
    kit = s.part("kit", 0, drum=True, vol=0.85, verb=0.12)
    tuba = s.part("tuba", 58, vol=0.95, pan=0.05, verb=0.12)
    acc = s.part("accordion", 21, vol=0.75, pan=0.3, verb=0.25)
    acc_mel = s.part("accordion_melody", 21, vol=0.8, pan=0.2, verb=0.25)
    fid = s.part("fiddle", 110, vol=1.05, pan=-0.3, verb=0.3)
    fid2 = s.part("fiddle2", 40, vol=0.55, pan=-0.15, verb=0.3)
    crew = s.part("crew", 52, vol=0.85, verb=0.4, hp=120)
    crew_lo = s.part("crew_low", 53, vol=0.7, verb=0.4, hp=90)
    whistle = s.part("whistle", 72, vol=0.45, pan=0.4, verb=0.35)
    for sec, ch in enumerate(form):
        b0 = sec * 8
        s.harmony += [(b, d, sym) for b, d, sym, _ in each(ch, b0)]
        for b, d, sym, _ in each(ch, b0):
            r = bass_note(sym, m("D2"), m("C#3"))
            fifth = fifth_of(sym, r)
            # oom-pah: tuba on the beats, accordion chords on the off-beats
            for t in range(int(d)):
                tuba.n(b + t, r if t % 2 == 0 else fifth, .45, 100 if t % 2 == 0 else 84)
                acc.chord(b + t + .5, voicing(sym, m("A3"), m("F4")), .35, 74 if sec != 1 else 66)
            if sec == 1:
                crew_lo.chord(b, voicing(sym, m("D3"), m("A3")), d - .1, 62)
            if sec == 2:  # the reel: 16th-note runs over the chord
                vv = voicing(sym, m("D5"), m("D6"))
                for k in range(int(d * 4)):
                    note = vv[(0, 1, 2, 1, 3, 2, 1, 0)[k % 8] % len(vv)]
                    fid.n(b + k * .25, note, .22, 92 if k % 4 == 0 else 74)
        for bar in range(8):
            bb = (b0 + bar) * 4
            pattern(kit, bb, KICK, "x.......x.......", 104)  # stomp
            pattern(kit, bb, CLAP, "....x.......x...", 92)
            pattern(kit, bb, TAMB, "x.x.x.x.x.x.x.x.", 66, accent=10)
            if sec >= 1:  # a bodhran-like roll on the low tom
                pattern(kit, bb, TOM_LO, "x..x..x.x..x..x.", 70)
        kit.n(b0 * 4, CRASH, 2, 96)
    melody(fid, 0, THEME_A, T, DORIAN, vel=96, legato=0.85)
    melody(whistle, 0, THEME_A, T, DORIAN, vel=70, octave=1, legato=0.8)
    melody(crew, 8, THEME_B, T, DORIAN, vel=96, octave=-1, legato=0.9)
    melody(crew, 8, THEME_B, T, DORIAN, vel=84, legato=0.9)
    harmony_line(fid2, 8, THEME_B, T, DORIAN, vel=78)
    melody(acc_mel, 16, THEME_A, T, DORIAN, vel=96, octave=-1, legato=0.88)
    melody(whistle, 16, THEME_A, T, DORIAN, vel=72, octave=1, legato=0.8)
    fill(kit, 7 * 4 + 2, "tom", 100)
    fill(kit, 15 * 4 + 2, "tom", 100)
    fill(kit, 23 * 4 + 2, "snare", 96)
    return s


# ================================================================== reveal counter (loops while the odds climb)
def reveal_build() -> Song:
    s = Song("reveal_build", 120, 4, seed=66)
    s.reverb.update(room_size=0.6, level=0.7)
    ch = ["Dm", "Bb/D", "Gm/D", "A/D"]
    bt = s.part("basstrem", 44, bank=50, vol=0.8, verb=0.2)
    ct = s.part("cellotrem", 44, bank=40, vol=0.7, pan=0.2, verb=0.25)
    vt = s.part("violintrem", 44, bank=20, vol=0.5, pan=-0.3, verb=0.35)
    timp = s.part("timpani", 47, vol=0.8, verb=0.2)
    tick = s.part("ticks", 0, drum=True, vol=0.8, verb=0.1, pan=0.2)
    pizz = s.part("pizz", 45, vol=0.6, pan=-0.2, verb=0.25)
    for i, sym in enumerate(ch):
        b = i * 4
        bt.n(b, m("D2"), 3.95, 90)
        ct.chord(b, [m("D3"), m("A3")], 3.95, 82)
        vt.chord(b, voicing(sym, m("D5"), m("A5")), 3.95, 72)
        for k in range(8):
            timp.n(b + k * .5, m("D2") if k % 2 == 0 else m("A1"), .3, 96 if k % 4 == 0 else 74)
        pattern(tick, b, WOOD_HI, "xoxoxoxoxoxoxoxo", 66, 14)
        v = voicing(sym, m("D4"), m("D5"))
        for k in range(8):
            pizz.n(b + k * .5, v[k % len(v)], .3, 70 + k * 3)
    return s


# ================================================================== rarity cues (timed to Reveal.luau)
def cue_legendary() -> Song:
    # The creature bursts out ~1.6 s after the cue starts: at 112.5 BPM that is beat 3.
    s = Song("cue_legendary", 112.5, 6, seed=77)
    s.lufs = -11.0
    s.reverb.update(room_size=0.8, level=1.0)
    T = m("F4")
    timp = s.part("timpani", 47, vol=0.9, verb=0.3)
    trem = s.part("tremolo", 44, bank=0, vol=0.7, verb=0.4)
    harp = s.part("harp", 46, vol=0.6, pan=-0.3, verb=0.45)
    kit = s.part("kit", 48, drum=True, vol=0.85, verb=0.3)
    tpt = s.part("trumpets", 56, vol=0.95, pan=0.15, verb=0.35)
    horns = s.part("horns", 60, vol=0.85, pan=-0.15, verb=0.4)
    trb = s.part("trombones", 57, vol=0.45, pan=0.3, verb=0.35)
    tuba = s.part("tuba", 58, vol=0.6, verb=0.3)
    choir = s.part("choir", 52, vol=0.7, verb=0.5)
    strings = s.part("strings", 48, vol=0.6, verb=0.45)
    glock = s.part("glock", 9, vol=0.45, pan=0.35, verb=0.5)
    rev = s.part("revcym", 119, vol=0.7, verb=0.3)
    # 0-3: swell
    s.master_comp.update(ratio=1.5)
    for k in range(24):
        timp.n(k * .125, m("C2"), .12, 30 + k * 2)
    trem.chord(0, [m("C4"), m("F4"), m("A4")], 2.9, 80)
    trem.ramp(0, 2.9, 11, 30, 105)
    for k in range(14):
        harp.n(1.5 + k * .1, deg(1 + k, m("F3")), 1.5, 48 + k * 3)
    rev.n(0.2, m("C4"), 2.8, 80)
    # 3: the burst
    hit = 3
    kit.n(hit, CRASH, 4, 120)
    kit.n(hit, 35, 1, 120)
    timp.n(hit, m("F2"), 1, 124)
    # fanfare on the theme head (bars 1-2), then a cadence on the tonic
    fan = [[(1, .5), (3, .5), (5, 1), (8, 1.5), (7, .5)], [(6, .5), (7, .5), (8, 3)]]
    melody(tpt, 0, [[(None, hit)] + fan[0]] + [fan[1]], T, vel=112, legato=.92)
    melody(horns, 0, [[(None, hit)] + [(None if d is None else d - 2, du) for d, du in fan[0]]] +
           [[(d - 2, du) for d, du in fan[1]]], T, vel=100, octave=-1)
    for b, sym, d in ((hit, "F", 2), (hit + 2, "Bb", 2), (hit + 4, "C", 1), (hit + 5, "F", 10)):
        s.harmony.append((b, d, sym))
        trb.chord(b, voicing(sym, m("F2"), m("F3"))[:3], d - .1, 96)
        choir.chord(b, voicing(sym, m("F3"), m("C5")), d - .05, 100)
        strings.chord(b, [bass_note(sym, m("F2"), m("E3"))] + voicing(sym, m("C4"), m("F5")), d - .05, 96)
        tuba.n(b, bass_note(sym, m("F1"), m("E2")), d - .05, 100)
        timp.n(b, m("F2") if sym in ("F", "Bb") else m("C2"), .6, 110)
    kit.n(hit + 5, CRASH2, 4, 112)
    for k in range(12):
        glock.n(hit + 5 + k * .125, deg(1 + (k % 8), m("F5")), .5, 90 - k * 3)
    for k in range(16):
        timp.n(hit + 10 + k * .125, m("F2"), .12, 90 - k * 4)
    return s


def cue_mythic() -> Song:
    # Heartbeats at 0, 0.95, 1.65, 2.2 s; the slash and burst at ~4.0 s = beat 8 at 120 BPM.
    s = Song("cue_mythic", 120, 8, seed=88)
    s.lufs = -11.0
    s.master_comp.update(ratio=1.6)
    s.reverb.update(room_size=0.85, level=1.05)
    T = m("D4")
    kit = s.part("kit", 48, drum=True, vol=0.95, verb=0.3)
    timp = s.part("timpani", 47, vol=0.95, verb=0.3)
    taiko = s.part("taiko", 116, vol=0.85, verb=0.3)
    low = s.part("lowstrings", 44, bank=40, vol=0.8, verb=0.4)
    vtrem = s.part("violintrem", 44, bank=20, vol=0.7, pan=-0.2, verb=0.45)
    choir = s.part("choir", 52, bank=0, vol=0.85, verb=0.55)
    brass = s.part("brass", 61, vol=0.9, pan=0.1, verb=0.4)
    horns = s.part("horns", 60, vol=0.85, pan=-0.2, verb=0.45)
    tpt = s.part("trumpets", 56, vol=0.9, pan=0.2, verb=0.4)
    tuba = s.part("tuba", 58, vol=0.7, verb=0.35)
    harp = s.part("harp", 46, vol=0.55, pan=-0.35, verb=0.5)
    glock = s.part("glock", 9, vol=0.4, pan=0.35, verb=0.55)
    rev = s.part("revcym", 119, vol=0.75, verb=0.3)
    beat = lambda sec: sec * 2  # noqa: E731  (120 BPM: 2 beats per second)
    for k, t in enumerate((0, 0.95, 1.65, 2.2)):
        b = beat(t)
        kit.n(b, 35, .5, 112 + k * 4)
        kit.n(b + .36, 35, .5, 88 + k * 4)
        timp.n(b, m("D2"), .6, 104 + k * 5)
        taiko.n(b, m("C2"), .6, 96 + k * 6)
    low.chord(0, [m("D2"), m("A2"), m("D3")], 8, 96)
    low.ramp(0, 8, 11, 50, 127)
    # 2.2 s -> 4.0 s: rising tremolo, choir crescendo, snare roll, reverse cymbal into the slash
    for k in range(8):
        vtrem.n(beat(2.2) + k * .45, m("A4") + k, .5, 80 + k * 5)
    choir.chord(beat(2.2), [m("D4"), m("F4"), m("A4")], 8 - beat(2.2), 100)
    choir.ramp(beat(2.2), 8, 11, 40, 127)
    for k in range(28):
        kit.n(beat(2.6) + k * .125, SNARE, .1, 40 + k * 3)
    rev.n(beat(1.5), m("C4"), 8 - beat(1.5), 110)
    # 4.0 s: the burst. Minor statement of the theme head, then the Picardy turn to D major
    hit = 8
    kit.n(hit, CHINA, 4, 124)
    kit.n(hit, CRASH, 4, 124)
    kit.n(hit, 35, 1, 127)
    timp.n(hit, m("D2"), 1, 127)
    taiko.n(hit, m("C2"), 1, 127)
    seq = [("Dm", 2), ("Bb", 2), ("Gm", 2), ("A", 2), ("Dm", 1), ("Bb", 1), ("A", 2), ("D", 9)]
    b = hit
    for sym, d in seq:
        s.harmony.append((b, d, sym))
        brass.chord(b, voicing(sym, m("D3"), m("D4"))[:4], d - .05, 104)
        choir.chord(b, voicing(sym, m("F4"), m("D5")), d - .05, 108)
        tuba.n(b, bass_note(sym, m("A1"), m("G#2")) - 12 if sym != "D" else m("D1"), d - .05, 100)
        timp.n(b, m("D2") if sym in ("Dm", "D", "Bb") else m("A1"), .6, 112)
        b += d
    head = [[(1, .5), (3, .5), (5, 1), (8, 1.5), (7, .5), (6, .5), (7, .5), (5, 1)],
            [(8, 1), (7, .5), (6, .5), (5, 1), (4, 1), (5, 2), (None, 1)]]
    melody(tpt, 2, head, T, HARM, vel=112)
    melody(horns, 2, head, T, HARM, vel=104, octave=-1)
    final = hit + 12
    tpt.chord(final, [m("D5"), m("F#5"), m("A5")], 7, 112)
    horns.chord(final, [m("D4"), m("F#4"), m("A4")], 7, 104)
    kit.n(final, CRASH2, 4, 120)
    kit.n(final, CHINA, 4, 110)
    for k in range(16):
        harp.n(final - 1 + k * .07, deg(1 + k, m("D3")), 1.2, 60 + k * 3)
    for k in range(12):
        glock.n(final + k * .125, deg(8 - (k % 8), m("D6")), .6, 90 - k * 4)
    for k in range(20):
        timp.n(final + 4 + k * .125, m("D2"), .12, 96 - k * 3)
    return s


def cue_anomaly() -> Song:
    # Glitch until 1.8 s, then the creature appears off-centre: a deep hit and an eerie, detuned theme.
    s = Song("cue_anomaly", 100, 8, seed=99)
    s.lufs = -12.0
    s.reverb.update(room_size=0.9, damping=0.3, level=1.15)
    goblin = s.part("goblin", 101, vol=0.6, pan=-0.3, verb=0.4)
    sweep = s.part("sweep", 95, vol=0.6, pan=0.3, verb=0.45)
    kit = s.part("kit", 48, drum=True, vol=0.95, verb=0.35)
    timp = s.part("timpani", 47, vol=0.9, verb=0.3)
    space = s.part("space", 91, vol=0.35, verb=0.6)
    glass = s.part("glass", 92, vol=1.2, verb=0.6)
    box = s.part("musicbox", 10, vol=2.6, pan=0.15, verb=0.6)
    drops = s.part("echodrops", 102, vol=0.8, pan=-0.4, verb=0.6)
    celli = s.part("celli", 44, bank=40, vol=0.6, verb=0.4)
    hit = 3  # 1.8 s at 100 BPM
    goblin.chord(0, [m("C3"), m("C#3"), m("F#3")], hit, 90)
    sweep.chord(0, [m("B2"), m("F3")], hit, 84)
    for k in range(12):
        sweep.bends.append((k * .25, 8192 + int(3000 * np.sin(k * 2.1))))
    sweep.bends.append((hit, 8192))
    kit.n(hit, 35, 1, 127)
    kit.n(hit, CHINA, 4, 110)
    timp.n(hit, m("F1"), 1.5, 124)
    celli.chord(hit, [m("C2"), m("F#2")], 15, 80)
    space.chord(hit, [m("F#3"), m("C4"), m("E4")], 15, 90)
    glass.chord(hit + 2, [m("B4"), m("F5")], 13, 80)
    # the main theme on a music box, a tritone away and slowly detuning: something is wrong
    box_theme = [[(None, hit + 1)], THEME_A[0], THEME_A[1]]
    melody(box, 0, [box_theme[0] + box_theme[1]] + [box_theme[2]], m("B4"), MAJOR, vel=96, legato=.9)
    for k in range(32):
        box.bends.append((hit + 1 + k * .25, 8192 - int(k * 60)))
    for k in range(10):
        drops.n(hit + 1 + k * .9, m("E5") + (k * 5) % 12, 1, 70)
    return s


TRACKS = {
    "lobby": (lobby, "loop"),
    "gym": (gym, "loop"),
    "lab": (lab, "loop"),
    "sanctuary": (sanctuary, "loop"),
    "flight": (flight, "loop"),
    "seas": (seas, "loop"),
    "reveal_build": (reveal_build, "loop"),
    "cue_legendary": (cue_legendary, "oneshot"),
    "cue_mythic": (cue_mythic, "oneshot"),
    "cue_anomaly": (cue_anomaly, "oneshot"),
}
CUE_LENGTH = {"cue_legendary": 10.5, "cue_mythic": 14.5, "cue_anomaly": 11.5}


def render(name: str, debug: bool = False) -> np.ndarray:
    fn, mode = TRACKS[name]
    song = fn()
    song.debug = debug
    return song.render(mode, tail_sec=5.0, length_sec=CUE_LENGTH.get(name))


if __name__ == "__main__":
    from score import SR, write_wav
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    names = sys.argv[2:] or list(TRACKS)
    for n in names:
        x = render(n, debug=True)
        write_wav(os.path.join(out, n + ".wav"), x)
        print(f"{n:14s} {x.shape[1] / SR:6.2f} s")
