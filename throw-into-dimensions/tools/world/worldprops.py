"""Voxel props for the v0.2 world: the Primordial Isle course and the lobby.

Authoring axes as in tools/voxel/vox.py (x right, y up, z forward; exported facing -Z).
Materials are Roblox built-in materials (free): Grass, Sand, Slate, Rock, Basalt, WoodPlanks, Wood,
Cobblestone, Brick, Fabric, Marble, Pebble, Neon, Glass, Metal, SmoothPlastic. Built-in material
textures give the blocks surface detail, so the world does not read as plain plastic cubes.
"""

from __future__ import annotations

import math
import os
import random
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "voxel"))

from vox import GLASS, METAL, NEON, Model  # noqa: E402
import props as oldprops  # noqa: E402
import lobbyarch as arch  # noqa: E402

LEAF = "LeafyGrass"
WOOD = "Wood"
PLANK = "WoodPlanks"
ROCK = "Slate"
SAND = "Sand"


def _rng(seed):
    return random.Random(seed)


# ------------------------------------------------------------------ trees
def palm(h=14, lean=1, seed=1) -> Model:
    m = Model(f"Palm{h}_{seed}", voxel=1.0, seed=3000 + seed)
    m.paint("trunk", "#A0703F", mat=WOOD, speckle=0.3)
    m.paint("ring", "#7A5230", mat=WOOD)
    m.paint("leaf", "#4DBF3A", mat=LEAF)
    m.paint("leafd", "#2F9A2C", mat=LEAF)
    m.paint("coco", "#6B4A2B")
    x = 0
    for y in range(h):
        if y and y % 4 == 0:
            x += lean
        m.box(x, x, y, y, 0, 0, "ring" if y % 3 == 0 else "trunk")
    top = h
    m.box(x - 1, x + 1, top, top + 1, -1, 1, "leaf")
    r = _rng(seed)
    for k in range(7):
        a = k * (2 * math.pi / 7) + r.uniform(-0.2, 0.2)
        L = r.randint(5, 7)
        pts = []
        for i in range(L + 1):
            yy = top + 1 - (i * i) // 7
            pts.append((x + round(math.cos(a) * i), yy, round(math.sin(a) * i)))
        m.line(pts, "leaf" if k % 2 else "leafd")
        m.line([(p[0], p[1] - 1, p[2]) for p in pts[2:-1]], "leafd")
    m.box(x, x + 1, top - 1, top - 1, 0, 1, "coco")
    m.box(x - 1, x - 1, top - 1, top - 1, -1, -1, "coco")
    return m


def broadleaf(seed=1, h=9) -> Model:
    """Round-canopy tree (lobby, river banks)."""
    m = Model(f"Broadleaf{seed}", voxel=1.0, seed=3100 + seed)
    r = _rng(seed)
    m.paint("trunk", "#6E4B2E", mat=WOOD)
    m.paint("leaf", ["#3FAE3C", "#4FBF46", "#2F9A3A"][seed % 3], mat=LEAF)
    m.paint("leafl", "#7BD65A", mat=LEAF)
    m.box(0, 1, 0, h, 0, 1, "trunk")
    m.box(-1, 2, 0, 0, -1, 2, "trunk")
    m.ellipsoid(0.5, h + 2, 0.5, 5, 3.6, 5, "leaf")
    for _ in range(3):
        m.ellipsoid(r.uniform(-3, 4), h + r.uniform(0, 3), r.uniform(-3, 4), 3, 2.6, 3, "leaf")
    m.ellipsoid(0.5, h + 4, 0.5, 3.4, 1.6, 3.4, "leafl")
    return m


def araucaria(h=22, seed=1) -> Model:
    """Tall prehistoric conifer with flat layered branches (monkey-puzzle silhouette)."""
    m = Model(f"Araucaria{h}_{seed}", voxel=1.0, seed=3200 + seed)
    m.paint("trunk", "#7A5534", mat=WOOD)
    m.paint("leaf", "#2E7D32", mat=LEAF)
    m.paint("leafl", "#4C9F3A", mat=LEAF)
    m.box(0, 0, 0, h, 0, 0, "trunk")
    m.box(-1, 1, 0, 1, -1, 1, "trunk")
    y = h // 2
    while y <= h:
        rr = max(2, round((h - y) * 0.45) + 2)
        for a in range(0, 360, 60):
            ang = math.radians(a + (y * 17) % 60)
            pts = [(0, y, 0), (round(math.cos(ang) * rr), y - 1, round(math.sin(ang) * rr))]
            m.line(pts, "leaf")
        m.box(-1, 1, y, y, -1, 1, "leafl")
        y += 3
    m.box(-1, 1, h + 1, h + 2, -1, 1, "leaf")
    return m


def tree_fern(h=8, seed=1) -> Model:
    m = Model(f"TreeFern{h}_{seed}", voxel=1.0, seed=3300 + seed)
    m.paint("trunk", "#5B4030", mat=WOOD)
    m.paint("f", "#3FB24A", mat=LEAF)
    m.paint("fd", "#2A8A36", mat=LEAF)
    m.box(0, 0, 0, h, 0, 0, "trunk")
    for k, (dx, dz) in enumerate(((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1))):
        pts = [(dx * i, h + 1 - (i * i) // 5, dz * i) for i in range(0, 5)]
        m.line(pts, "f" if k % 2 else "fd")
    return m


def cycad(seed=1) -> Model:
    m = Model(f"Cycad{seed}", voxel=1.0, seed=3400 + seed)
    m.paint("trunk", "#8C6A3E", mat=WOOD, speckle=0.4)
    m.paint("f", "#5DBB3A", mat=LEAF)
    m.paint("cone", "#E0A43A")
    m.box(-1, 1, 0, 3, -1, 1, "trunk")
    for k in range(8):
        a = k * math.pi / 4
        pts = [(0, 4, 0), (round(math.cos(a) * 3), 6, round(math.sin(a) * 3)), (round(math.cos(a) * 5), 5, round(math.sin(a) * 5))]
        m.line(pts, "f")
    m.box(0, 0, 4, 5, 0, 0, "cone")
    return m


def bush(seed=1) -> Model:
    m = Model(f"Bush{seed}", voxel=1.0, seed=3500 + seed)
    r = _rng(seed)
    m.paint("b", ["#3E9E3A", "#4FB648", "#2F8A3A"][seed % 3], mat=LEAF)
    m.paint("berry", ["#FF4D6D", "#FFD24A", "#B04DFF"][seed % 3])
    m.ellipsoid(0, 1.5, 0, 3, 2, 2.5, "b")
    m.ellipsoid(r.choice((-2, 2)), 1, 1, 2, 1.5, 2, "b")
    for _ in range(3):
        x, z = r.randint(-2, 2), r.randint(-2, 2)
        m.box(x, x, 3, 3, z, z, "berry")
    return m


def charred(seed=1) -> Model:
    m = Model(f"Charred{seed}", voxel=1.0, seed=3600 + seed)
    m.paint("t", "#2B2522", mat=WOOD)
    m.paint("ember", "#FF6A1A", mat=NEON)
    h = 9 + seed % 4
    m.box(0, 0, 0, h, 0, 0, "t")
    m.line([(0, h - 3, 0), (3, h, 1), (4, h + 1, 1)], "t")
    m.line([(0, h - 5, 0), (-3, h - 2, -1)], "t")
    m.box(0, 0, 2, 2, 0, 0, "ember")
    return m


# ------------------------------------------------------------------ rocks and landmarks
def mossy_boulder(seed=1, s=3) -> Model:
    m = Model(f"Mossy{seed}_{s}", voxel=1.0, seed=3700 + seed)
    m.paint("r", "#8E939C", mat=ROCK, speckle=0.3, spread=0.12)
    m.paint("moss", "#5CB848", mat="Grass")
    m.ellipsoid(0, s * 0.7, 0, s + 0.5, s * 0.8, s, "r")
    m.recolor(-s - 1, s + 1, int(s * 1.2), s * 3, -s - 1, s + 1, "moss")
    return m


def sea_stack(h=18, seed=1) -> Model:
    m = Model(f"SeaStack{h}_{seed}", voxel=2.0, seed=3800 + seed)
    r = _rng(seed)
    m.paint("r", "#8A8F99", mat=ROCK, speckle=0.25)
    m.paint("r2", "#767C87", mat=ROCK)
    m.paint("g", "#5CC447", mat="Grass")
    w = 3
    for y in range(h // 2):
        k = "r" if (y // 2) % 2 == 0 else "r2"
        m.box(-w, w, y, y, -w + 1, w - 1, k)
        if y % 3 == 2 and w > 2 and r.random() < 0.5:
            w -= 1
    top = h // 2
    m.box(-w, w, top, top, -w + 1, w - 1, "g")
    return m


def rock_arch() -> Model:
    m = Model("RockArch", voxel=2.0, seed=3900)
    m.paint("r", "#9097A1", mat=ROCK, speckle=0.25)
    m.paint("r2", "#7E8590", mat=ROCK)
    m.paint("g", "#5CC447", mat="Grass")
    for side in (-1, 1):
        m.box(side * 9, side * 6, 0, 12, -2, 2, "r")
    for x in range(-9, 10):
        y = 12 + round(3 * math.cos(x / 9 * math.pi / 2))
        m.box(x, x, y - 3, y, -2, 2, "r" if x % 3 else "r2")
        m.box(x, x, y + 1, y + 1, -2, 2, "g")
    m.carve(-5, 5, 0, 9, -2, 2)
    return m


def basalt_columns(seed=1) -> Model:
    m = Model(f"BasaltCols{seed}", voxel=1.0, seed=4000 + seed)
    r = _rng(seed)
    m.paint("b", "#3E3A44", mat="Basalt")
    m.paint("b2", "#4F4A56", mat="Basalt")
    for i in range(7):
        x, z = r.randint(-4, 4), r.randint(-4, 4)
        h = r.randint(3, 12)
        m.box(x, x + 1, 0, h, z, z + 1, "b" if i % 2 else "b2")
    return m


def obsidian_spike(h=10, seed=1) -> Model:
    m = Model(f"Obsidian{h}_{seed}", voxel=1.0, seed=4100 + seed)
    m.paint("o", "#1E1A2B", mat=GLASS)
    m.paint("g", "#FF5A1F", mat=NEON)
    w = 2
    for y in range(h):
        m.box(-w, w, y, y, -w, w, "o")
        if y % 3 == 2 and w > 0:
            w -= 1
    m.box(0, 0, 1, h // 2, w + 2, w + 2, "g")
    return m


# ------------------------------------------------------------------ fossils and ruins
def ammonite() -> Model:
    m = Model("Ammonite", voxel=0.5, seed=4200)
    m.paint("s", "#E9D7B0", speckle=0.2)
    m.paint("d", "#B89B6A")
    for t in range(0, 40):
        a = t * 0.45
        rr = 0.6 + t * 0.12
        x, y = round(math.cos(a) * rr), round(math.sin(a) * rr) + 6
        m.box(x, x, y, y, -1, 1, "s" if t % 4 else "d")
    return m


def bone_arch() -> Model:
    """Two giant tusks forming an arch (lobby reference: bone arches)."""
    m = Model("BoneArch", voxel=1.0, seed=4300)
    m.paint("b", "#EFE3C4", mat="Marble", speckle=0.2)
    m.paint("d", "#CDBE98", mat="Marble")
    for side in (-1, 1):
        pts = [(side * 9, 0, 0), (side * 10, 6, 0), (side * 9, 12, 0), (side * 6, 16, 0), (side * 2, 18, 0)]
        for dx in (0, side):
            for dz in (-1, 0, 1):
                m.line([(p[0] + dx, p[1], p[2] + dz) for p in pts], "b")
        m.box(side * 8, side * 11, 0, 1, -2, 2, "d")
    return m


def ruin_pillar(h=12, glyph="#6BFF7A", seed=1) -> Model:
    m = Model(f"RuinPillar{h}_{seed}", voxel=1.0, seed=4400 + seed)
    m.paint("s", "#9AA0A8", mat="Cobblestone", speckle=0.2)
    m.paint("s2", "#80868F", mat=ROCK)
    m.paint("moss", "#4FAF3E", mat="Grass")
    m.paint("g", glyph, mat=NEON)
    m.box(-2, 2, 0, 1, -2, 2, "s2")
    m.box(-1, 1, 2, h, -1, 1, "s")
    m.box(-2, 2, h + 1, h + 1, -2, 2, "s2")
    m.box(0, 0, h // 2 - 1, h // 2 + 1, -2, -2, "g")
    m.box(-1, 1, h // 2, h // 2, -2, -2, "g")
    m.recolor(-2, 2, 0, 3, -2, 2, "moss", only="s2")
    if seed % 2:
        m.carve(0, 2, h - 2, h + 1, -2, 0)
    return m


def ruin_arch(span=16, h=22) -> Model:
    """Ancient jungle gate the capsule flies through (Fern Jungle)."""
    m = Model("RuinArch", voxel=2.0, seed=4500)
    m.paint("s", "#9AA0A8", mat="Cobblestone", speckle=0.2)
    m.paint("s2", "#7A808A", mat=ROCK)
    m.paint("moss", "#4FAF3E", mat="Grass")
    m.paint("vine", "#3DAA48", mat=LEAF)
    m.paint("g", "#6BFF7A", mat=NEON)
    W = span // 2
    for side in (-1, 1):
        m.box(side * W, side * (W + 2), 0, h // 2, -1, 1, "s")
        m.box(side * (W - 1), side * (W + 3), 0, 1, -2, 2, "s2")
        m.box(side * (W + 1), side * (W + 1), 3, 4, -2, -2, "g")
    m.box(-W - 3, W + 3, h // 2 + 1, h // 2 + 2, -2, 2, "s2")
    m.box(-W - 2, W + 2, h // 2 + 3, h // 2 + 3, -1, 1, "moss")
    m.box(-1, 1, h // 2 + 1, h // 2 + 2, -2, -2, "g")
    for x in (-W + 1, -2, 3, W - 2):
        m.box(x, x, h // 2 - 3, h // 2, -1, -1, "vine")
    m.carve(W, W + 2, h // 2 - 2, h // 2, -1, 1)
    return m


def totem(color="#FFB02E", seed=1) -> Model:
    """Zone gate totem: stone pillar with the zone crystal on top."""
    m = Model(f"Totem{seed}", voxel=1.0, seed=4600 + seed)
    m.paint("s", "#8A8F99", mat=ROCK, speckle=0.2)
    m.paint("s2", "#6A707B", mat=ROCK)
    m.paint("c", color, mat=NEON)
    m.paint("cg", color, mat=GLASS, transparency=0.25)
    m.box(-3, 3, 0, 2, -3, 3, "s2")
    m.box(-2, 2, 3, 22, -2, 2, "s")
    for y in (7, 13, 19):
        m.box(-3, 3, y, y, -3, 3, "s2")
        m.box(-1, 1, y - 2, y - 1, -3, -3, "c")
    m.box(-3, 3, 23, 23, -3, 3, "s2")
    m.ellipsoid(0, 27, 0, 2.2, 3.2, 2.2, "cg")
    m.box(0, 0, 25, 29, 0, 0, "c")
    return m


def skull_big() -> Model:
    m = oldprops.skull()
    m.name = "SkullBig"
    m.paints["bone"].mat = "Marble"
    return m


def ribs_big() -> Model:
    m = oldprops.ribs()
    m.name = "RibsBig"
    m.paints["bone"].mat = "Marble"
    return m


def spine_tail() -> Model:
    m = Model("SpineTail", voxel=1.0, seed=4700)
    m.paint("bone", "#EFE3C4", mat="Marble", speckle=0.2)
    for i in range(26):
        z = -i
        y = 3 + round(3 * math.sin(i / 8))
        m.box(-1, 1, y - 1, y, z, z, "bone")
        if i % 2 == 0:
            m.box(0, 0, y + 1, y + 2 + (i < 10), z, z, "bone")
    return m


# ------------------------------------------------------------------ small beach and river props
def shell(seed=1) -> Model:
    m = Model(f"Shell{seed}", voxel=0.5, seed=4800 + seed)
    m.paint("s", ["#FFB7A0", "#FFE3B0", "#F7C6E8"][seed % 3])
    m.paint("d", "#E08A6A")
    m.box(-2, 2, 0, 0, -1, 2, "s")
    m.box(-1, 1, 1, 1, -1, 1, "s")
    m.box(0, 0, 0, 1, -1, 2, "d")
    return m


def starfish() -> Model:
    m = Model("Starfish", voxel=0.5, seed=4900)
    m.paint("s", "#FF7A3D")
    m.box(-3, 3, 0, 0, 0, 0, "s")
    m.box(0, 0, 0, 0, -3, 2, "s")
    m.box(-1, 1, 0, 0, -1, 1, "s")
    return m


def driftwood() -> Model:
    m = Model("Driftwood", voxel=1.0, seed=5000)
    m.paint("w", "#B8A58A", mat=WOOD)
    m.line([(-5, 0, 0), (0, 0, 1), (5, 1, 0)], "w")
    m.line([(2, 0, 1), (4, 0, 3)], "w")
    return m


def reeds(seed=1) -> Model:
    m = Model(f"Reeds{seed}", voxel=0.5, seed=5100 + seed)
    r = _rng(seed)
    m.paint("g", "#6DBE45", mat=LEAF)
    m.paint("t", "#8A5A2E")
    for _ in range(7):
        x, z = r.randint(-3, 3), r.randint(-3, 3)
        h = r.randint(4, 8)
        m.box(x, x, 0, h, z, z, "g")
        if r.random() < 0.5:
            m.box(x, x, h + 1, h + 2, z, z, "t")
    return m


def amber_cluster(seed=1) -> Model:
    m = Model(f"Amber{seed}", voxel=1.0, seed=5200 + seed)
    m.paint("a", "#FFB02E", mat=GLASS, transparency=0.15)
    m.paint("g", "#FFE08A", mat=NEON)
    m.paint("r", "#8E939C", mat=ROCK)
    m.box(-2, 2, 0, 0, -2, 2, "r")
    m.box(-1, 0, 1, 4, -1, 0, "a")
    m.box(1, 1, 1, 3, 0, 1, "a")
    m.box(-2, -2, 1, 2, 1, 1, "a")
    m.box(-1, -1, 5, 5, -1, -1, "g")
    m.box(0, 0, 2, 2, -1, -1, "g")
    return m


def crystal_cluster(color="#A64DFF", glow="#E7A6FF", h=8, seed=1) -> Model:
    m = Model(f"Crystals{h}_{seed}", voxel=1.0, seed=5300 + seed)
    r = _rng(seed)
    m.paint("c", color, mat=GLASS, transparency=0.15)
    m.paint("g", glow, mat=NEON)
    m.paint("r", "#4A3F5E", mat=ROCK)
    m.box(-3, 3, 0, 0, -3, 3, "r")
    for i in range(5):
        x, z = r.randint(-2, 2), r.randint(-2, 2)
        hh = h if i == 0 else r.randint(h // 3, h * 2 // 3)
        lean = r.choice((-1, 0, 1))
        for y in range(1, hh + 1):
            xx = x + (lean * y) // 4
            m.box(xx, xx + (1 if y < hh - 1 else 0), y, y, z, z + (1 if y < hh - 1 else 0), "c")
        m.box(x + (lean * hh) // 4, x + (lean * hh) // 4, hh + 1, hh + 1, z, z, "g")
    return m


# ------------------------------------------------------------------ lobby furniture

def bench() -> Model:
    m = Model("Bench", voxel=0.5, seed=5500)
    m.paint("w", "#A0703F", mat=PLANK)
    m.paint("s", "#6F747D", mat=ROCK)
    m.box(-6, -5, 0, 2, -1, 1, "s")
    m.box(5, 6, 0, 2, -1, 1, "s")
    m.box(-7, 7, 3, 3, -2, 2, "w")
    m.box(-7, 7, 4, 7, 2, 2, "w")
    return m


def pullup_frame() -> Model:
    m = Model("PullupBar", voxel=0.5, seed=5600)
    m.paint("post", "#6B4425", mat=WOOD)
    m.paint("bar", "#EFE3C4", mat="Marble")
    m.paint("pad", "#FF9F1C", mat="Fabric")
    m.paint("base", "#9C7E57", mat="Sandstone")
    # the bar (y 7.5-8 studs) sits where BodyPose hangs the avatar: marker attrs barH/barF/barW
    for side in (-1, 1):
        m.box(side * 6, side * 7, 0, 15, -1, 0, "post")
        m.box(side * 5, side * 8, 0, 0, -3, 2, "base")
        m.box(side * 6, side * 7, 8, 9, -1, 0, "pad")
        m.box(side * 6, side * 7, 16, 16, -1, 0, "pad")
    m.box(-5, 5, 15, 15, -1, -1, "bar")
    return m


def kettlebell_station() -> Model:
    m = Model("KettlebellStation", voxel=0.5, seed=5700)
    m.paint("mat", "#A87A45", mat="Fabric")
    m.paint("line", "#FF9F1C", mat="Fabric")
    m.paint("bone", "#EFE3C4", mat="Marble", speckle=0.2)
    m.paint("dark", "#6B5A44")
    m.box(-6, 6, 0, 0, -6, 6, "mat")
    m.box(-6, 6, 0, 0, -6, -6, "line")
    m.box(-6, 6, 0, 0, 6, 6, "line")
    # bone kettlebell resting at the side of the mat
    m.ellipsoid(5, 3, 4, 2.2, 2.2, 2.2, "bone")
    m.box(4, 6, 6, 6, 4, 4, "dark")
    m.box(4, 4, 5, 6, 4, 4, "dark")
    m.box(6, 6, 5, 6, 4, 4, "dark")
    return m


def kettlebell_held() -> Model:
    """The bone kettlebell the avatar swings (attached to the hand at runtime)."""
    m = Model("KettlebellHeld", voxel=0.25, seed=5710)
    m.paint("bone", "#EFE3C4", speckle=0.2)
    m.paint("dark", "#6B5A44")
    m.ellipsoid(0, 3, 0, 3, 3, 3, "bone")
    m.box(-2, 2, 7, 7, 0, 0, "dark")
    m.box(-2, -2, 6, 7, 0, 0, "dark")
    m.box(2, 2, 6, 7, 0, 0, "dark")
    return m


def locked_station(kind: str) -> Model:
    """Display models of the equipment from later dimensions (locked in this build)."""
    m = Model(f"Station{kind}", voxel=1.0, seed=5800 + len(kind))
    m.paint("base", "#3A3F4E", mat=METAL)
    m.paint("glow", "#39E6FF", mat=NEON)
    m.paint("stone", "#9AA0A8", mat=ROCK)
    m.paint("gold", "#FFC93C", mat=METAL)
    m.paint("rope", "#C9A46A", mat="Fabric")
    m.paint("egg", "#FF7A3D", speckle=0.2)
    m.paint("egg2", "#FFD24A")
    m.paint("marble", "#EDEFF3", mat="Marble")
    m.paint("rune", "#B04DFF", mat=NEON)
    m.paint("ring", "#6B4CFF", mat=NEON)
    m.cylinder(0, 0, 4.5, 0, 0, "base")
    m.cylinder(0, 0, 4.5, 1, 1, "glow", hollow_r=3.6)
    if kind == "Anchor":
        # hoist gantry: you hang from the beam (barH 9.5), the anchor rests on the deck in front
        m.box(-3, 3, 9, 9, 0, 0, "base")
        m.box(-3, -3, 1, 9, 0, 0, "base")
        m.box(3, 3, 1, 9, 0, 0, "base")
        m.box(-3, -3, 7, 8, 1, 1, "rope")
        m.box(3, 3, 7, 8, 1, 1, "rope")
        m.box(0, 0, 1, 3, 3, 3, "stone")
        m.box(-1, 1, 1, 1, 3, 3, "stone")
        m.box(0, 0, 4, 4, 3, 3, "rope")
    elif kind == "Egg":
        m.ellipsoid(0, 5, 0, 3, 4, 3, "egg")
        m.recolor(-4, 4, 4, 5, -4, 4, "egg2")
    elif kind == "Obelisk":
        # twin obelisks joined by a rune beam you hang from (barH 9.5)
        for side in (-1, 1):
            m.box(side * 3, side * 4, 1, 10, -1, 0, "stone")
            m.box(side * 3, side * 4, 11, 11, -1, -1, "stone")
            m.box(side * 4, side * 4, 3, 8, -1, -1, "rune")
        m.box(-2, 2, 9, 9, 0, 0, "rune")
    elif kind == "Column":
        m.box(-2, 2, 1, 1, -2, 2, "marble")
        m.box(-1, 1, 2, 9, -1, 1, "marble")
        m.box(-2, 2, 10, 10, -2, 2, "gold")
    else:  # Ring
        for a in range(0, 360, 15):
            x, y = round(math.cos(math.radians(a)) * 4), round(math.sin(math.radians(a)) * 4) + 6
            m.box(x, x, y, y, 0, 0, "ring")
        m.box(0, 0, 1, 2, 0, 0, "base")
    return m



def board_frame() -> Model:
    m = Model("BoardFrame", voxel=1.0, seed=6000)
    arch._stone_paints(m)
    m.paint("wood", "#6E4B2E", mat=PLANK)
    m.paint("gold", "#FFC93C", mat=METAL)
    for side in (-1, 1):  # v0.4: sandstone columns in the lobby's shared style
        arch.column(m, side * 12 - 1, side * 12, -1, 1, 0, 25, course=3, moss_seed=60 + side)
    m.box(-13, 13, 27, 28, -1, 1, "wood")
    # gold trophy on top (reference: stone leaderboard with a trophy)
    m.box(-3, 3, 29, 29, -2, 2, "wood")
    m.box(-1, 1, 30, 31, -1, 1, "gold")
    m.box(0, 0, 32, 33, 0, 0, "gold")
    m.box(-3, 3, 34, 38, -2, 2, "gold")
    m.carve(-2, 2, 36, 38, -1, 1)
    for side in (-1, 1):
        m.box(side * 4, side * 5, 35, 37, 0, 0, "gold")
    return m



def flower_bed(seed=1) -> Model:
    m = Model(f"FlowerBed{seed}", voxel=0.5, seed=6200 + seed)
    r = _rng(seed)
    m.paint("soil", "#6B4A2B", mat="Ground")
    m.paint("g", "#3FAE3C", mat=LEAF)
    cols = ["#FF3D4A", "#FFD24A", "#FF7BF2", "#FFFFFF", "#7C4DFF"]
    for i, c in enumerate(cols):
        m.paint(f"p{i}", c)
    m.box(-4, 4, 0, 0, -2, 2, "soil")
    for x in range(-3, 4, 2):
        for z in (-1, 1):
            h = r.randint(1, 3)
            m.box(x, x, 1, h, z, z, "g")
            m.box(x, x, h + 1, h + 1, z, z, f"p{r.randint(0, 4)}")
    return m


def hibiscus() -> Model:
    m = Model("Hibiscus", voxel=0.5, seed=6300)
    m.paint("g", "#2E9E3A", mat=LEAF)
    m.paint("p", "#FF2D55")
    m.paint("y", "#FFD24A")
    for k in range(6):
        a = k * math.pi / 3
        m.line([(0, 0, 0), (round(math.cos(a) * 4), 2, round(math.sin(a) * 4))], "g")
    m.box(-1, 1, 2, 2, -1, 1, "p")
    m.box(0, 0, 3, 3, 0, 0, "y")
    m.box(-2, 2, 2, 2, 0, 0, "p")
    m.box(0, 0, 2, 2, -2, 2, "p")
    return m


def launch_pad_lite() -> Model:
    """Launch pad (capsule/launch reference): stone base, cyan rings, two curved arms. 1-stud voxels."""
    m = Model("LaunchPadLite", voxel=1.0, seed=6400)
    m.paint("stone", "#C6A673", mat="Sandstone")  # v0.4: warm stone and brass, same language as the lobby
    m.paint("dark", "#8A6A3A", mat=METAL)
    m.paint("orange", "#FF9F1C")
    m.paint("cyan", "#39E6FF", mat=NEON)
    m.cylinder(0, 0, 8.2, 0, 0, "stone")
    m.cylinder(0, 0, 6.6, 1, 1, "dark")
    m.cylinder(0, 0, 5.6, 2, 2, "cyan", hollow_r=4.6)
    m.cylinder(0, 0, 4.6, 2, 2, "dark")
    m.cylinder(0, 0, 2.4, 2, 2, "cyan", hollow_r=1.4)
    for side in (-1, 1):
        pts = [(side * 7, 1, 0), (side * 8, 5, 0), (side * 8, 9, 0), (side * 6, 12, 0), (side * 4, 13, 0)]
        m.line(pts, "dark")
        m.line([(p[0], p[1], 1) for p in pts], "dark")
        m.box(side * 4, side * 5, 13, 13, 0, 1, "orange")
        m.box(side * 8, side * 8, 4, 6, -1, -1, "cyan")
    m.box(-3, 3, 1, 3, 7, 8, "dark")
    m.box(-2, 2, 3, 3, 9, 9, "cyan")
    return m



# ------------------------------------------------------------------ v0.3 lobby identity (ChatGPT lobby references)

def crystal_monument() -> Model:
    """Plaza centrepiece: stepped stone pedestal, a giant purple crystal with smaller shards and a
    floating gold ring (lobby reference: purple crystal monument)."""
    m = Model("CrystalMonument", voxel=1.0, seed=7000)
    m.paint("stone", "#8E939C", mat="Cobblestone", speckle=0.2)
    m.paint("stone2", "#6F747D", mat="Slate")
    m.paint("gold", "#FFC93C", mat=METAL)
    m.paint("c", "#8F3DF0", mat=GLASS, transparency=0.12)
    m.paint("c2", "#B26BFF", mat=GLASS, transparency=0.1)
    m.paint("g", "#F0B8FF", mat=NEON)
    m.paint("glow", "#C77DFF", mat=NEON)
    m.cylinder(0, 0, 9.5, 0, 1, "stone2")
    m.cylinder(0, 0, 7.5, 2, 3, "stone")
    m.cylinder(0, 0, 5.5, 4, 5, "stone2")
    m.cylinder(0, 0, 9.6, 1, 1, "gold", hollow_r=8.8)
    m.cylinder(0, 0, 5.6, 5, 5, "glow", hollow_r=4.8)
    # the big crystal: a tapering square column, turned 45 degrees by its shape
    for y in range(6, 27):
        w = 3 if y < 19 else (2 if y < 23 else (1 if y < 26 else 0))
        for dx in range(-w, w + 1):
            dz = w - abs(dx)
            m.box(dx, dx, y, y, -dz, dz, "c" if (y + dx) % 5 else "c2")
    m.box(0, 0, 8, 22, 0, 0, "g")
    # side shards leaning out
    r = _rng(7)
    for k in range(6):
        a = k * math.pi / 3 + 0.3
        h = r.randint(5, 9)
        for i in range(h):
            x = round(math.cos(a) * (3 + i * 0.35))
            z = round(math.sin(a) * (3 + i * 0.35))
            m.box(x, x + (1 if i < h - 2 else 0), 6 + i, 6 + i, z, z + (1 if i < h - 2 else 0), "c2")
        m.box(round(math.cos(a) * (3 + h * 0.35)), round(math.cos(a) * (3 + h * 0.35)), 6 + h, 6 + h,
              round(math.sin(a) * (3 + h * 0.35)), round(math.sin(a) * (3 + h * 0.35)), "g")
    # floating ring
    m.cylinder(0, 0, 7.5, 17, 17, "gold", hollow_r=6.6)
    return m



def lab_tube(liquid="#39E6FF", seed=1) -> Model:
    """Glass tube with glowing liquid and bubbles (reference: Capsule Lab glass tubes)."""
    m = Model(f"LabTube{seed}", voxel=0.5, seed=7200 + seed)
    m.paint("metal", "#3A3F6E", mat=METAL)
    m.paint("trim", "#B04DFF", mat=NEON)
    m.paint("glass", "#CFE9FF", mat=GLASS, transparency=0.55)
    m.paint("liq", liquid, mat=NEON)
    m.paint("bub", "#FFFFFF", mat=NEON)
    m.cylinder(0, 0, 4.5, 0, 3, "metal")
    m.cylinder(0, 0, 4.6, 3, 3, "trim", hollow_r=3.8)
    m.cylinder(0, 0, 3.6, 4, 26, "glass", hollow_r=2.8)
    m.cylinder(0, 0, 2.6, 4, 20, "liq")
    r = _rng(seed)
    for _ in range(5):
        m.box(r.randint(-1, 1), r.randint(-1, 1), r.randint(21, 25), r.randint(21, 25), r.randint(-1, 1), r.randint(-1, 1), "bub")
    m.cylinder(0, 0, 4.5, 27, 29, "metal")
    m.cylinder(0, 0, 4.6, 28, 28, "trim", hollow_r=3.8)
    m.box(-1, 1, 30, 33, -1, 1, "metal")
    return m



def banner(cloth="#E8402A", trim="#FF9F1C", emblem="#FFD24A", name="BannerRed") -> Model:
    """Pole banner in a facility's colours."""
    m = Model(name, voxel=0.5, seed=7400 + len(name))
    m.paint("pole", "#3A3F4E", mat=METAL)
    m.paint("gold", "#FFC93C", mat=METAL)
    m.paint("cloth", cloth, mat="Fabric")
    m.paint("trim", trim, mat="Fabric")
    m.paint("emb", emblem, mat=NEON)
    m.paint("base", "#6F747D", mat=ROCK)
    m.box(-2, 2, 0, 1, -2, 2, "base")
    m.box(0, 0, 2, 33, 0, 0, "pole")
    m.box(-5, 5, 31, 31, 0, 0, "pole")
    m.box(0, 0, 34, 34, 0, 0, "gold")
    m.box(-4, 4, 12, 30, -1, -1, "cloth")
    m.box(-4, 4, 12, 13, -1, -1, "trim")
    m.box(-4, 4, 29, 30, -1, -1, "trim")
    for x in (-4, -2, 0, 2, 4):
        m.box(x, x, 11, 11, -1, -1, "trim")
    m.box(-1, 1, 19, 23, -2, -2, "emb")
    m.box(-2, 2, 20, 22, -2, -2, "emb")
    return m


def cherry(seed=1, h=8) -> Model:
    """Cherry blossom tree (lobby reference)."""
    m = Model(f"Cherry{seed}", voxel=1.0, seed=7500 + seed)
    r = _rng(seed + 40)
    m.paint("trunk", "#5A3A2A", mat=WOOD)
    m.paint("p1", "#FFB7D5", mat=LEAF)
    m.paint("p2", "#FF8FC0", mat=LEAF)
    m.paint("p3", "#FFE0EE", mat=LEAF)
    m.box(0, 1, 0, h, 0, 1, "trunk")
    m.box(-1, 2, 0, 0, -1, 2, "trunk")
    m.line([(1, h - 2, 1), (4, h + 1, 2)], "trunk")
    m.line([(0, h - 1, 0), (-3, h + 1, -2)], "trunk")
    m.ellipsoid(0.5, h + 2, 0.5, 5, 3.2, 5, "p1")
    for _ in range(4):
        m.ellipsoid(r.uniform(-3, 4), h + r.uniform(0, 3), r.uniform(-3, 4), 3, 2.4, 3, "p2" if r.random() < 0.5 else "p1")
    m.ellipsoid(0.5, h + 4, 0.5, 3, 1.4, 3, "p3")
    return m


def title_frame() -> Model:
    """Two tall sandstone columns with violet runes and a timber beam that hold the game title over the
    portal (v0.4: same building language as the rest of the lobby)."""
    m = Model("TitleFrame", voxel=1.0, seed=7600)
    arch._stone_paints(m)
    m.paint("gold", "#FFC93C", mat=METAL)
    m.paint("glow", "#C77DFF", mat=NEON)
    for side in (-1, 1):
        x0 = side * 35
        arch.column(m, x0 - 2, x0 + 2, -2, 2, 0, 57, course=4, moss_seed=70 + side)
        for y in (10, 24, 38):
            arch.rune(m, x0, y, -3, "glow")
        m.box(x0 - 1, x0 + 1, 61, 61, -1, 1, "gold")
        m.box(x0, x0, 62, 63, 0, 0, "glow")
    m.box(-34, 34, 46, 47, -1, 1, "tim")
    m.box(-34, 34, 45, 45, -2, -2, "gold")
    return m

PROPS = {
    "LaunchPadLite": launch_pad_lite,
    # trees and plants
    "Palm14": lambda: palm(14, 1, 1),
    "Palm17": lambda: palm(17, -1, 2),
    "Palm11": lambda: palm(11, 1, 3),
    "Jungle14a": lambda: oldprops.jungle_tree(14, 1),
    "Jungle18b": lambda: oldprops.jungle_tree(18, 2),
    "Broadleaf1": lambda: broadleaf(1, 9),
    "Broadleaf2": lambda: broadleaf(2, 11),
    "Broadleaf3": lambda: broadleaf(3, 7),
    "Araucaria22": lambda: araucaria(22, 1),
    "Araucaria28": lambda: araucaria(28, 2),
    "TreeFern8": lambda: tree_fern(8, 1),
    "TreeFern11": lambda: tree_fern(11, 2),
    "Cycad1": lambda: cycad(1),
    "Bush1": lambda: bush(1),
    "Bush2": lambda: bush(2),
    "Bush3": lambda: bush(3),
    "Fern1": lambda: oldprops.fern(1),
    "Mushroom": lambda: oldprops.mushroom(1),
    "Flower": lambda: oldprops.flower(1),
    "Hibiscus": hibiscus,
    "Reeds1": lambda: reeds(1),
    "Reeds2": lambda: reeds(2),
    "Charred1": lambda: charred(1),
    "Charred2": lambda: charred(2),
    # rocks and landmarks
    "Rock2": lambda: oldprops.rock(1, 2),
    "Rock3": lambda: oldprops.rock(2, 3),
    "Mossy3": lambda: mossy_boulder(1, 3),
    "Mossy5": lambda: mossy_boulder(2, 5),
    "SeaStack18": lambda: sea_stack(18, 1),
    "SeaStack26": lambda: sea_stack(26, 2),
    "RockArch": rock_arch,
    "Basalt3": lambda: oldprops.boulder_dark(1, 3),
    "BasaltCols1": lambda: basalt_columns(1),
    "BasaltCols2": lambda: basalt_columns(2),
    "Obsidian10": lambda: obsidian_spike(10, 1),
    "Obsidian14": lambda: obsidian_spike(14, 2),
    # fossils, ruins, crystals
    "Ammonite": ammonite,
    "BoneArch": bone_arch,
    "FossilRibs": lambda: ribs_big(),
    "FossilSkull": lambda: skull_big(),
    "SpineTail": spine_tail,
    "RuinPillar12": lambda: ruin_pillar(12, "#6BFF7A", 1),
    "RuinPillar16": lambda: ruin_pillar(16, "#C77DFF", 2),
    "RuinArch": ruin_arch,
    "TotemAmber": lambda: totem("#FFB02E", 1),
    "TotemFern": lambda: totem("#6BFF7A", 2),
    "TotemSteam": lambda: totem("#5FE6FF", 3),
    "TotemLava": lambda: totem("#FF5A1F", 4),
    "TotemCrater": lambda: totem("#C77DFF", 5),
    "Amber1": lambda: amber_cluster(1),
    "Amber2": lambda: amber_cluster(2),
    "Crystals8": lambda: crystal_cluster("#A64DFF", "#E7A6FF", 8, 1),
    "Crystals14": lambda: crystal_cluster("#8F3DF0", "#F0B8FF", 14, 2),
    "Crystals5": lambda: crystal_cluster("#C77DFF", "#FFFFFF", 5, 3),
    "CrystalsCyan": lambda: crystal_cluster("#39E6FF", "#C8FBFF", 7, 4),
    "Shell1": lambda: shell(1),
    "Shell2": lambda: shell(2),
    "Starfish": starfish,
    "Driftwood": driftwood,
    "Shipwreck": oldprops.shipwreck,
    # lobby
    "Lantern": arch.lantern,
    "Bench": bench,
    "PullupBar": pullup_frame,
    "KettlebellStation": kettlebell_station,
    "StationAnchor": lambda: locked_station("Anchor"),
    "StationEgg": lambda: locked_station("Egg"),
    "StationObelisk": lambda: locked_station("Obelisk"),
    "StationColumn": lambda: locked_station("Column"),
    "StationRing": lambda: locked_station("Ring"),
    "CapsuleLab": arch.lab_building,
    "LabPedestal": arch.lab_pedestal,
    "BoardFrame": board_frame,
    "PlotGate": arch.plot_gate,
    "FlowerBed1": lambda: flower_bed(1),
    "FlowerBed2": lambda: flower_bed(2),
    "LaunchPad": oldprops.launch_pad,
    "PortalRing": oldprops.portal,
    # v0.3 lobby identity
    "CrystalMonument": crystal_monument,
    "TrainingGate": arch.training_gate,
    "TrainingDummy1": lambda: arch.training_dummy(1),
    "StoneWeights": arch.stone_weights,
    "LabTube1": lambda: lab_tube("#39E6FF", 1),
    "LabTube2": lambda: lab_tube("#C77DFF", 2),
    "SanctuaryArch": arch.sanctuary_arch,
    "BannerRed": lambda: banner("#E8402A", "#FF9F1C", "#FFD24A", "BannerRed"),
    "BannerBlue": lambda: banner("#3A5BFF", "#9B5CFF", "#39E6FF", "BannerBlue"),
    "BannerGreen": lambda: banner("#3FAE3C", "#B8F06A", "#6BFF7A", "BannerGreen"),
    "BannerPurple": lambda: banner("#7A2FE0", "#FFC93C", "#F0B8FF", "BannerPurple"),
    "Cherry1": lambda: cherry(1, 8),
    "Cherry2": lambda: cherry(2, 10),
    "TitleFrame": title_frame,
}
