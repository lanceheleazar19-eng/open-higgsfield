"""Lobby architecture, second pass: one shared building language for the lobby facilities.

Warm sandstone blocks laid in courses, dark timber frames, moss on every top, and a glowing rune in
each facility's colour (Training orange, Capsule Lab violet and cyan, Sanctuary green). The colours
and shapes follow the ChatGPT lobby reference (referencias-visuales/06-lobby-bases-tienda). Voxel style
as in the rest of the game. Authoring axes as in tools/voxel/vox.py: x right, y up, z forward; the front
of every building is -z.
"""

from __future__ import annotations

import math
import os
import random
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "voxel"))

from vox import GLASS, METAL, NEON, Model  # noqa: E402

SANDSTONE = ("#D9BE8E", "Sandstone")
SANDSTONE2 = ("#C6A673", "Sandstone")
SANDDARK = ("#9C7E57", "Sandstone")
TIMBER = ("#6B4425", "Wood")
PLANK = ("#A0703F", "WoodPlanks")
MOSS = ("#5DAE3F", "LeafyGrass")
MOSS2 = ("#7BC84E", "LeafyGrass")
PLASTER = ("#EBDDBF", "Plaster")
WARM = "#FFD27A"


def _stone_paints(m: Model):
    m.paint("st", SANDSTONE[0], mat=SANDSTONE[1], speckle=0.08)
    m.paint("st2", SANDSTONE2[0], mat=SANDSTONE2[1], speckle=0.08)
    m.paint("std", SANDDARK[0], mat=SANDDARK[1])
    m.paint("tim", TIMBER[0], mat=TIMBER[1])
    m.paint("plank", PLANK[0], mat=PLANK[1])
    m.paint("moss", MOSS[0], mat=MOSS[1])
    m.paint("moss2", MOSS2[0], mat=MOSS2[1])


def column(m: Model, x0, x1, z0, z1, y0, y1, course=3, plinth=True, cap=True, moss_seed=None):
    """A sandstone column laid in courses (alternating tones), with plinth, cap and a mossy top."""
    if plinth:
        m.box(x0 - 1, x1 + 1, y0, y0 + 1, z0 - 1, z1 + 1, "std")
        y0 += 2
    k = 0
    y = y0
    while y <= y1:
        m.box(x0, x1, y, min(y + course - 1, y1), z0, z1, "st" if k % 2 == 0 else "st2")
        y += course
        k += 1
    if cap:
        m.box(x0 - 1, x1 + 1, y1 + 1, y1 + 1, z0 - 1, z1 + 1, "std")
    if moss_seed is not None:
        r = random.Random(moss_seed)
        top = y1 + (2 if cap else 1)
        for x in range(x0 - 1, x1 + 2):
            for z in range(z0 - 1, z1 + 2):
                if r.random() < 0.55:
                    m.box(x, x, top, top, z, z, "moss" if r.random() < 0.6 else "moss2")
        for _ in range(3):  # moss hanging over the edge
            x = r.choice((x0 - 1, x1 + 1))
            z = r.randint(z0, z1)
            m.box(x, x, top - r.randint(2, 4), top - 1, z, z, "moss")


def rune(m: Model, x, y, z, key, face_z=True):
    """A small glowing glyph (5 voxels tall) on a front face."""
    pts = [(0, 0), (0, 1), (0, 2), (0, 3), (0, 4), (-1, 3), (1, 3), (-1, 1), (1, 0)]
    for (dx, dy) in pts:
        if face_z:
            m.box(x + dx, x + dx, y + dy, y + dy, z, z, key)
        else:
            m.box(x, x, y + dy, y + dy, z + dx, z + dx, key)


# ------------------------------------------------------------------ lantern (reference: stone and timber lantern)
def lantern() -> Model:
    m = Model("Lantern", voxel=0.5, seed=5400)
    m.paint("s", SANDDARK[0], mat=SANDDARK[1])
    m.paint("s2", SANDSTONE2[0], mat=SANDSTONE2[1])
    m.paint("w", TIMBER[0], mat=TIMBER[1])
    m.paint("l", WARM, mat=NEON)
    m.paint("roof", "#4A3426", mat=TIMBER[1])
    m.paint("gold", "#FFC93C", mat=METAL)
    m.box(-2, 2, 0, 0, -2, 2, "s")
    m.box(-1, 1, 1, 2, -1, 1, "s2")
    m.box(0, 0, 3, 12, 0, 0, "w")
    m.box(-2, 2, 13, 13, -2, 2, "w")
    for x in (-2, 2):
        for z in (-2, 2):
            m.box(x, x, 14, 17, z, z, "w")
    m.box(-1, 1, 14, 17, -1, 1, "l")
    m.box(-3, 3, 18, 18, -3, 3, "roof")
    m.box(-2, 2, 19, 19, -2, 2, "roof")
    m.box(0, 0, 20, 20, 0, 0, "gold")
    return m


# ------------------------------------------------------------------ Training Zone gate
def _disc_x(m, cy, cz, r, x0, x1, p):
    for dy in range(-int(r), int(r) + 1):
        w = int(math.sqrt(max(0.0, r * r - dy * dy)))
        m.box(x0, x1, cy + dy, cy + dy, cz - w, cz + w, p)


def training_gate() -> Model:
    """Sandstone pillars with orange runes and fire braziers, timber beams, and a giant bone-and-stone
    dumbbell on top. Same opening as before (the sign hangs between the pillars above the low beam)."""
    m = Model("TrainingGate", voxel=1.0, seed=7100)
    _stone_paints(m)
    m.paint("rune", "#FF9F1C", mat=NEON)
    m.paint("fire", "#FF7A12", mat=NEON)
    m.paint("fire2", "#FFD24A", mat=NEON)
    m.paint("iron", "#3A3335", mat=METAL)
    m.paint("bone", "#EFE3C4", mat="Marble")
    m.paint("plate", "#7E8590", mat="Slate")
    m.paint("plate2", "#5E646E", mat="Slate")
    m.paint("rope", "#D9B77A", mat="Fabric")
    m.paint("cloth", "#D9342B", mat="Fabric")
    for side in (-1, 1):
        x0 = side * 19
        column(m, x0 - 2, x0 + 2, -2, 2, 0, 26, course=3, moss_seed=11 + side)
        rune(m, x0, 8, -3, "rune")
        rune(m, x0, 17, -3, "rune")
        # fire brazier on top of each pillar
        m.box(x0 - 2, x0 + 2, 29, 29, -2, 2, "iron")
        m.box(x0 - 1, x0 + 1, 30, 31, -1, 1, "fire")
        m.box(x0, x0, 32, 33, 0, 0, "fire2")
        m.box(x0 - 1, x0 - 1, 32, 32, 1, 1, "fire2")
    # low timber beam with rope bindings (the sign hangs just above it)
    m.box(-17, 17, 15, 16, -1, 1, "tim")
    for x in (-15, -9, 9, 15):
        m.box(x, x, 15, 16, -2, 2, "rope")
    # red cloth strips hanging from the beam
    for x in (-13, -7, 7, 13):
        m.box(x - 1, x + 1, 9, 14, -1, -1, "cloth")
        m.box(x, x, 8, 8, -1, -1, "cloth")
    # crown beam over the pillars
    m.box(-23, 23, 27, 28, -2, 2, "tim")
    m.box(-23, 23, 27, 27, -3, -3, "plank")
    # giant dumbbell: bone bar and stone plates with an orange rim
    m.box(-12, 12, 33, 35, -1, 1, "bone")
    m.box(-13, 13, 34, 34, 0, 0, "bone")
    for side in (-1, 1):
        _disc_x(m, 34, 0, 5.4, side * 12, side * 13, "plate")
        _disc_x(m, 34, 0, 4.4, side * 14, side * 15, "plate2")
        m.box(side * 12, side * 13, 39, 39, -2, 2, "rune")
        m.box(side * 16, side * 16, 33, 35, -1, 1, "bone")
        m.box(side * 8, side * 8, 29, 32, -1, 1, "tim")  # cradle posts
    return m


def training_dummy(seed=1) -> Model:
    """Log training dummy with straw stuffing and a red target (Training Zone decoration)."""
    m = Model(f"TrainingDummy{seed}", voxel=0.5, seed=7120 + seed)
    m.paint("log", TIMBER[0], mat=TIMBER[1])
    m.paint("straw", "#E8C66A", mat="Fabric")
    m.paint("rope", "#B88A4A", mat="Fabric")
    m.paint("red", "#D9342B", mat="Fabric")
    m.paint("white", "#F4EBD2", mat="Fabric")
    m.paint("s", SANDDARK[0], mat=SANDDARK[1])
    m.box(-3, 3, 0, 1, -3, 3, "s")
    m.box(-1, 1, 2, 16, -1, 1, "log")
    m.box(-2, 2, 10, 15, -2, 2, "straw")
    m.box(-2, 2, 12, 12, -2, 2, "rope")
    m.box(-6, 6, 13, 13, 0, 0, "log")  # arms
    m.box(-1, 1, 17, 19, -1, 1, "straw")
    m.box(-1, 1, 12, 14, -3, -3, "red")
    m.box(0, 0, 13, 13, -3, -3, "white")
    m.box(-6, -6, 12, 14, 0, 0, "straw")
    m.box(6, 6, 12, 14, 0, 0, "straw")
    return m


def stone_weights() -> Model:
    """A pile of round training stones with bone handles (Training Zone decoration)."""
    m = Model("StoneWeights", voxel=0.5, seed=7130)
    m.paint("a", "#8E939C", mat="Slate")
    m.paint("b", "#6F747D", mat="Slate")
    m.paint("bone", "#EFE3C4", mat="Marble")
    m.paint("moss", MOSS[0], mat=MOSS[1])
    m.ellipsoid(-3, 2, 0, 3, 2.2, 3, "a")
    m.ellipsoid(3, 2, 1, 2.5, 2, 2.5, "b")
    m.ellipsoid(0, 5, 0, 2.2, 1.6, 2.2, "b")
    m.box(-1, 1, 7, 7, 0, 0, "bone")
    m.box(-1, -1, 6, 7, 0, 0, "bone")
    m.box(1, 1, 6, 7, 0, 0, "bone")
    m.box(-4, -2, 4, 4, -1, 1, "moss")
    return m


# ------------------------------------------------------------------ Capsule Lab (reference: shop with awning and orb)
def lab_building() -> Model:
    """Timber-framed workshop on a sandstone base: plaster walls, violet clay-tile roof, a striped
    awning, warm windows, a crystal chimney and the big capsule orb in a brass stand with a glowing ring.
    Same footprint, counter and front line as the v0.3 lab (W=18, D=12)."""
    m = Model("CapsuleLab", voxel=1.0, seed=5900)
    _stone_paints(m)
    m.paint("plaster", PLASTER[0], mat=PLASTER[1])
    m.paint("roof", "#5B3FA0", mat="ClayRoofTiles")
    m.paint("roof2", "#4A3388", mat="ClayRoofTiles")
    m.paint("ridge", "#C99A3C", mat=METAL)
    m.paint("aw", "#8A4DFF", mat="Fabric")
    m.paint("aw2", "#F4EBD2", mat="Fabric")
    m.paint("orb", "#B04DFF", mat=GLASS, transparency=0.2)
    m.paint("orbcore", "#FF7BF2", mat=NEON)
    m.paint("brass", "#C99A3C", mat=METAL)
    m.paint("glow", "#39E6FF", mat=NEON)
    m.paint("win", WARM, mat=NEON)
    m.paint("shut", "#6A4BB5", mat=PLANK[1])
    m.paint("gold", "#FFC93C", mat=METAL)
    m.paint("cry", "#39E6FF", mat=GLASS, transparency=0.15)
    m.paint("flw", "#FF7BB5")
    m.paint("flw2", "#FFD24A")
    W, D, H = 18, 12, 14
    # sandstone base and front steps
    m.box(-W - 1, W + 1, 0, 1, -D - 1, D + 1, "st2")
    m.box(-W - 1, W + 1, 1, 1, -D - 1, -D - 1, "std")
    m.box(-9, 9, 0, 0, -D - 3, -D - 2, "st")
    # walls: plaster infill inside a dark timber frame
    m.box(-W, W, 2, H, D - 1, D, "plaster")
    for side in (-1, 1):
        m.box(side * W, side * (W - 1), 2, H, -D, D, "plaster")
    for x in range(-W, W + 1, 6):
        m.box(x, x, 2, H, D + 1, D + 1, "tim")
    for z in range(-D, D + 1, 6):
        for side in (-1, 1):
            m.box(side * (W + 1), side * (W + 1), 2, H, z, z, "tim")
    for y in (2, 8, H):
        m.box(-W - 1, W + 1, y, y, D + 1, D + 1, "tim")
        for side in (-1, 1):
            m.box(side * (W + 1), side * (W + 1), y, y, -D, D, "tim")
    # warm windows with violet shutters on the side walls
    for side in (-1, 1):
        for z in (-3, 3):
            m.box(side * (W + 1), side * (W + 1), 9, 12, z - 1, z + 1, "win")
            m.box(side * (W + 2), side * (W + 2), 9, 12, z - 2, z - 2, "shut")
            m.box(side * (W + 2), side * (W + 2), 9, 12, z + 2, z + 2, "shut")
    # open shopfront: thick corner posts, counter with a gold top, header beam
    for side in (-1, 1):
        m.box(side * (W - 1), side * W, 2, H, -D - 1, -D, "tim")
    m.box(-W, W, 2, 5, -D + 2, -D + 3, "plank")
    m.box(-W, W, 6, 6, -D + 1, -D + 4, "gold")
    m.box(-W, W, H - 3, H, -D, -D, "plank")
    m.box(-W - 1, W + 1, H - 3, H - 3, -D - 1, -D - 1, "tim")
    # roof: overhanging clay tiles in alternating rows, ridge in brass
    for i in range(8):
        m.box(-W - 2, W + 2, H + 1 + i, H + 1 + i, -D - 2 + 2 * i, D + 2 - 2 * i, "roof" if i % 2 == 0 else "roof2")
    m.box(-W - 2, W + 2, H + 8, H + 8, -1, 1, "ridge")
    # gable ends: plaster with a timber post
    for side in (-1, 1):
        for i in range(7):
            m.box(side * (W + 1), side * (W + 1), H + 1 + i, H + 1 + i, -D + 2 * i, D - 2 * i, "plaster")
        m.box(side * (W + 2), side * (W + 2), H + 1, H + 7, 0, 0, "tim")
    # crystal chimney
    m.box(W - 7, W - 4, H + 2, H + 11, 4, 7, "st")
    m.box(W - 8, W - 3, H + 12, H + 12, 3, 8, "std")
    m.box(W - 6, W - 5, H + 13, H + 15, 5, 6, "cry")
    m.box(W - 6, W - 6, H + 16, H + 16, 5, 5, "glow")
    # striped awning, sloping out, with a scalloped edge
    for x in range(-W - 1, W + 2):
        k = "aw" if (x // 3) % 2 == 0 else "aw2"
        m.box(x, x, H - 3, H - 3, -D - 3, -D - 1, k)
        m.box(x, x, H - 4, H - 4, -D - 5, -D - 4, k)
        if x % 3 != 1:
            m.box(x, x, H - 5, H - 5, -D - 6, -D - 6, k)
    for side in (-1, 1):
        m.box(side * (W + 1), side * (W + 1), 2, H - 5, -D - 6, -D - 6, "tim")
    for x in (-9, 0, 9):  # little lamps under the awning
        m.box(x, x, H - 6, H - 6, -D - 3, -D - 3, "win")
    # shelves of glowing capsules on the back wall, seen through the shopfront
    for y in (7, 11):
        m.box(-W + 2, W - 2, y, y, D - 3, D - 2, "plank")
        for x in range(-W + 4, W - 2, 5):
            m.box(x, x + 1, y + 1, y + 2, D - 3, D - 3, "glow" if (x // 5) % 2 == 0 else "orbcore")
    # flower planters either side of the steps
    for side in (-1, 1):
        m.box(side * 11, side * 16, 2, 2, -D - 4, -D - 2, "plank")
        for x in range(11, 17, 2):
            m.box(side * x, side * x, 3, 3, -D - 3, -D - 3, "moss")
            m.box(side * x, side * x, 4, 4, -D - 3, -D - 3, "flw" if x % 4 == 1 else "flw2")
    # the capsule orb in a brass stand, with a glowing ring
    m.box(-3, 3, H + 9, H + 9, -3, 3, "brass")
    m.box(-2, 2, H + 10, H + 10, -2, 2, "brass")
    m.ellipsoid(0, H + 15, 0, 4.5, 4.5, 4.5, "orb")
    m.ellipsoid(0, H + 15, 0, 2, 2, 2, "orbcore")
    m.cylinder(0, 0, 6.6, H + 15, H + 15, "glow", hollow_r=5.7)
    for side in (-1, 1):
        m.box(side * 5, side * 5, H + 9, H + 14, 0, 0, "brass")
    # cyan rune strip along the base
    m.box(-W, W, 1, 1, -D - 2, -D - 2, "glow")
    return m


def lab_pedestal() -> Model:
    """Round sandstone pedestal with a glowing gold rim (reference: creature/capsule pedestals).
    Top surface at 3.5 studs."""
    m = Model("LabPedestal", voxel=0.5, seed=5950)
    _stone_paints(m)
    m.paint("rim", "#FFC93C", mat=NEON)
    m.paint("top", "#E8DCC4", mat="Marble")
    m.cylinder(0, 0, 5.6, 0, 1, "std")
    m.cylinder(0, 0, 4.6, 2, 4, "st")
    m.cylinder(0, 0, 5.2, 5, 5, "rim", hollow_r=4.3)
    m.cylinder(0, 0, 4.4, 5, 6, "top")
    return m


# ------------------------------------------------------------------ Creature Sanctuary
def sanctuary_arch() -> Model:
    """Sandstone arch of wedge blocks with a green rune keystone, moss and flowering vines
    (reference: stone arch with a glowing rune)."""
    m = Model("SanctuaryArch", voxel=1.0, seed=7300)
    _stone_paints(m)
    m.paint("emb", "#6BFF7A", mat=NEON)
    m.paint("key", "#7E8590", mat="Slate")
    m.paint("flower", "#FF7BB5")
    m.paint("flower2", "#FFFFFF")
    for side in (-1, 1):
        column(m, side * 11 - 1, side * 11 + 1, -1, 1, 0, 12, course=3, cap=False)
    cy = 13
    for x in range(-12, 13):
        for y in range(cy, cy + 13):
            r = math.hypot(x, y - cy)
            if 9.5 <= r <= 12.5:
                seg = int(math.degrees(math.atan2(y - cy, x)) // 15)
                m.box(x, x, y, y, -1, 1, "st" if seg % 2 == 0 else "st2")
    # keystone with the green rune
    m.box(-1, 1, cy + 10, cy + 13, -2, 1, "key")
    m.box(0, 0, cy + 10, cy + 13, -3, -3, "emb")
    m.box(-1, 1, cy + 12, cy + 12, -3, -3, "emb")
    rng = random.Random(4)
    for x in range(-12, 13):
        top = max((y for y in range(cy, cy + 14) if 9.5 <= math.hypot(x, y - cy) <= 12.5), default=None)
        if top is None or abs(x) <= 1:
            continue
        if rng.random() < 0.7:
            m.box(x, x, top + 1, top + 1, -1, 1, "moss" if rng.random() < 0.6 else "moss2")
        if rng.random() < 0.3:  # vines hanging over the front face
            h = rng.randint(2, 5)
            m.box(x, x, top - h, top, -2, -2, "moss")
            if rng.random() < 0.6:
                m.box(x, x, top - h - 1, top - h - 1, -2, -2, "flower" if rng.random() < 0.6 else "flower2")
    return m


def plot_gate() -> Model:
    """Plot entrance: two short sandstone pillars with warm lamps and a timber lintel."""
    m = Model("PlotGate", voxel=1.0, seed=6100)
    _stone_paints(m)
    m.paint("glow", "#39E6FF", mat=NEON)
    m.paint("lamp", WARM, mat=NEON)
    for side in (-1, 1):
        column(m, side * 8 - 1, side * 8 + 1, -1, 1, 0, 9, course=3, moss_seed=40 + side)
        m.box(side * 8, side * 8, 5, 6, -2, -2, "glow")
        m.box(side * 8, side * 8, 12, 13, 0, 0, "lamp")
    m.box(-10, 10, 11, 11, -1, 1, "tim")
    m.box(-10, 10, 11, 11, -2, -2, "plank")
    return m
