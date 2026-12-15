"""D2 Buccaneer Seas creatures (GDD 6.7, C11-C20) in voxels. NOT wired into the game yet.

Same conventions as creatures.py: x right, y up, z forward (head at +z), voxel = 0.25 studs,
groups are rig parts animated procedurally in Luau. Palette from the GDD (5.2): turquoise, white
sand, gold and wood. Rarer creatures are bigger and get glowing (NEON) details.
"""

import math

from creatures import base_paints, eyes
from vox import GLASS, NEON, Model

GOLD = "#FFC93C"
WOOD = "#8A5A35"


# ---------------------------------------------------------------- C11 Barnacrab (Common, sideways crab)
def barnacrab() -> Model:
    m = Model("Barnacrab", voxel=0.25, seed=201)
    base_paints(m)
    m.paint("r", "#E8553A", speckle=0.2, spread=0.08)
    m.paint("rd", "#B83A28", speckle=0.1)
    m.paint("barn", "#E9E2CF", speckle=0.3, spread=0.1)
    m.group("body", (0, 5, 0))
    for s, x in (("R", 7), ("L", -7)):
        m.group("claw" + s, (x, 6, 3), "body")
        m.group("legF" + s, (x - (1 if x > 0 else -1), 4, 1), "body")
        m.group("legB" + s, (x - (1 if x > 0 else -1), 4, -2), "body")
    m.box(-6, 6, 3, 8, -4, 4, "r")
    m.box(-5, 5, 9, 9, -3, 3, "r")
    m.recolor(-6, 6, 3, 3, -4, 4, "rd")
    for (x, z) in ((-3, -2), (2, -1), (0, 1), (4, 2), (-4, 2)):  # grumpy barnacles on the shell
        m.box(x, x + 1, 10, 11, z, z + 1, "barn")
        m.recolor(x, x, 11, 11, z, z, "rd")
    for z0, g in ((1, "legF#"), (-2, "legB#")):
        m.sym(6, 9, 3, 3, z0, z0, "rd", g)
        m.sym(9, 9, 0, 2, z0, z0, "rd", g)
    m.sym(7, 8, 5, 7, 3, 5, "r", "claw#")
    m.sym(7, 10, 6, 9, 6, 9, "r", "claw#")
    m.carve(7, 10, 7, 7, 8, 9, mirror=True)  # open pincer
    m.sym(2, 2, 9, 12, 3, 3, "rd")  # eye stalks
    m.sym(1, 3, 12, 14, 2, 4, "eye")
    m.recolor(3, 3, 13, 13, 4, 4, "shine", mirror=True)
    m.box(-2, 2, 5, 5, 5, 5, "mouth")
    return m


# ---------------------------------------------------------------- C12 Puffcannon (Common, floating pufferfish)
def puffcannon() -> Model:
    m = Model("Puffcannon", voxel=0.25, seed=202)
    base_paints(m)
    m.paint("y", "#F2C94C", speckle=0.2)
    m.paint("spike", "#5A4A3A")
    m.paint("iron", "#3A3F4A", speckle=0.15)
    m.group("body", (0, 8, 0))
    m.group("tail", (0, 8, -6), "body")
    m.ellipsoid(0, 8, 0, 6, 6, 6, "y")
    m.ellipsoid(0, 6, 1, 5, 3.5, 5, "cream")
    m.ellipsoid(0, 9, 0, 6.2, 5, 6.2, "y")
    for (x, y, z) in ((0, 15, 0), (6, 9, 2), (-6, 9, 2), (4, 13, -3), (-4, 13, -3), (0, 11, -6), (5, 5, -2), (-5, 5, -2)):
        m.box(x, x, y, y, z, z, "spike")
    m.box(-2, 2, 6, 10, 6, 7, "iron")  # cannon-mouth rim
    m.box(-1, 1, 7, 9, 7, 7, "eye")
    eyes(m, 5, 9, 11, 2, 4, 4, (10, 11))
    m.box(-1, 1, 7, 10, -8, -7, "y", "tail")
    m.box(-2, 2, 6, 11, -9, -9, "y", "tail")
    return m


# ---------------------------------------------------------------- C13 Gullbeard (Uncommon, flying gull thief)
def gullbeard() -> Model:
    m = Model("Gullbeard", voxel=0.25, seed=203)
    base_paints(m)
    m.paint("w", "#F7F7F2", speckle=0.12)
    m.paint("grey", "#9AA3AE", speckle=0.15)
    m.paint("beak", "#F2A33A")
    m.paint("beard", "#D9D4C7", speckle=0.25)
    m.paint("coin", GOLD)
    m.group("body", (0, 8, 0))
    m.group("head", (0, 12, 4), "body")
    m.group("wingR", (3, 10, 0), "body")
    m.group("wingL", (-3, 10, 0), "body")
    m.box(-3, 3, 6, 11, -5, 4, "w")
    m.box(-2, 2, 5, 5, -3, 3, "grey")
    m.box(-2, 2, 7, 10, -8, -6, "grey")
    m.box(-3, 3, 11, 16, 3, 8, "w", "head")
    m.box(-1, 1, 12, 13, 9, 12, "beak", "head")
    m.box(-2, 2, 9, 11, 6, 9, "beard", "head")  # the feather "beard"
    m.box(-1, 1, 8, 8, 7, 8, "beard", "head")
    eyes(m, 3, 14, 15, 6, 7, 7, (15, 15))
    m.box(4, 12, 9, 10, -3, 3, "grey", "wingR")
    m.box(10, 12, 9, 10, -4, -1, "eye", "wingR")
    m.box(-12, -4, 9, 10, -3, 3, "grey", "wingL")
    m.box(-12, -10, 9, 10, -4, -1, "eye", "wingL")
    m.sym(1, 2, 2, 5, 0, 1, "beak")
    m.box(-1, 1, 12, 12, 13, 13, "coin", "head")  # a stolen gold coin in the beak
    return m


# ---------------------------------------------------------------- C14 Sharkhook (Uncommon, swimmer)
def sharkhook() -> Model:
    m = Model("Sharkhook", voxel=0.25, seed=204)
    base_paints(m)
    m.paint("s", "#5C7FA3", speckle=0.18)
    m.paint("sd", "#3E5C7E", speckle=0.1)
    m.paint("hook", "#C9D2DC")
    m.group("body", (0, 6, 0))
    m.group("tail", (0, 6, -8), "body")
    m.box(-3, 3, 3, 9, -7, 7, "s")
    m.box(-2, 2, 4, 8, 8, 11, "s")
    m.box(-2, 2, 2, 4, -6, 10, "cream")
    m.box(-2, 2, 4, 4, 9, 11, "mouth")
    for z in (9, 10, 11):
        m.box(-2, 2, 5, 5, z, z, "tooth" if z % 2 else "mouth")
    eyes(m, 3, 7, 8, 7, 8, 8, (8, 8))
    m.box(-1, 1, 10, 13, 0, 3, "sd")  # dorsal fin...
    m.box(-1, 1, 14, 15, 2, 4, "hook")  # ...that ends in a pirate hook
    m.box(-1, 1, 13, 13, 4, 5, "hook")
    m.sym(4, 7, 3, 4, 2, 4, "sd")
    m.box(-2, 2, 4, 8, -11, -8, "s", "tail")
    m.box(-1, 1, 2, 11, -13, -12, "sd", "tail")
    return m


# ---------------------------------------------------------------- C15 Lanternjelly (Rare, floating jellyfish)
def lanternjelly() -> Model:
    m = Model("Lanternjelly", voxel=0.25, seed=205)
    base_paints(m)
    m.paint("bell", "#9FE8FF", mat=GLASS, transparency=0.35)
    m.paint("glow", "#FFE27A", mat=NEON)
    m.paint("tent", "#7FD3F0", speckle=0.2)
    m.paint("brass", "#C99A3C")
    m.group("body", (0, 12, 0))
    for i in range(4):
        m.group(f"tent{i}", (0, 9, 0), "body")
    m.ellipsoid(0, 14, 0, 6, 5, 6, "bell")
    m.carve(-6, 6, 9, 11, -6, 6)
    m.ellipsoid(0, 13, 0, 2.5, 2.5, 2.5, "glow")  # the lantern inside
    m.box(-1, 1, 19, 20, -1, 1, "brass")
    m.box(-2, 2, 21, 21, 0, 0, "brass")  # lantern handle
    eyes(m, 6, 14, 15, -1, 0, 0, (15, 15))
    for i, (x, z) in enumerate(((3, 3), (-3, 3), (3, -3), (-3, -3))):
        for k in range(8):
            m.box(x + (k % 2), x + (k % 2), 11 - k, 11 - k, z, z, "tent", f"tent{i}")
        m.box(x, x, 3, 3, z, z, "glow", f"tent{i}")
    return m


# ---------------------------------------------------------------- C16 Anchor Turtle (Rare, quadruped)
def anchorturtle() -> Model:
    m = Model("Anchor Turtle", voxel=0.25, seed=206)
    base_paints(m)
    m.paint("skin", "#6FBF7A", speckle=0.2)
    m.paint("shell", "#2E8C8C", speckle=0.2)
    m.paint("iron", "#4A505C", speckle=0.12)
    m.paint("rope", "#C8A46A", speckle=0.2)
    m.group("body", (0, 5, 0))
    m.group("head", (0, 6, 8), "body")
    for s, x in (("R", 5), ("L", -5)):
        m.group("legF" + s, (x, 4, 4), "body")
        m.group("legB" + s, (x, 4, -4), "body")
    m.box(-6, 6, 4, 9, -7, 7, "shell")
    m.box(-5, 5, 10, 11, -5, 5, "shell")
    m.box(-6, 6, 3, 3, -6, 6, "cream")
    # the wise anchor emblem on the shell
    m.box(-1, 1, 12, 17, 0, 0, "iron")
    m.box(-3, 3, 16, 16, 0, 0, "iron")
    m.box(-4, 4, 12, 12, 0, 0, "iron")
    m.sym(4, 4, 13, 13, 0, 0, "iron")
    m.box(-1, 1, 18, 19, -1, 1, "rope")
    for z0, g in ((3, "legF#"), (-5, "legB#")):
        m.sym(4, 7, 0, 3, z0, z0 + 2, "skin", g)
    m.box(-2, 2, 4, 8, 8, 12, "skin", "head")
    m.box(-2, 2, 9, 9, 9, 11, "skin", "head")
    m.box(-1, 1, 5, 5, 12, 12, "mouth", "head")
    eyes(m, 2, 7, 8, 10, 11, 11, (8, 8))
    m.box(-2, 2, 9, 9, 7, 8, "rope", "head")  # tiny beard of rope
    return m


# ---------------------------------------------------------------- C17 Sirenfish (Epic, singing eel)
def sirenfish() -> Model:
    m = Model("Sirenfish", voxel=0.25, seed=207)
    base_paints(m)
    m.paint("e", "#7A5CFF", speckle=0.2)
    m.paint("veil", "#FF7BF2", mat=GLASS, transparency=0.3)
    m.paint("note", "#9FFFF0", mat=NEON)
    m.group("body", (0, 8, 0))
    segs = [(0, 8, 8), (1, 9, 4), (2, 8, 0), (1, 7, -4), (-1, 7, -8), (-2, 8, -12), (-1, 9, -16)]
    for i, (x, y, z) in enumerate(segs):
        g = "body" if i < 2 else f"seg{i}"
        if i >= 2:
            m.group(g, (x, y, z + 2), "body" if i == 2 else f"seg{i - 1}")
        r = 3 if i < 4 else 2
        m.box(x - r, x + r, y - r, y + r, z - 2, z + 1, "e", g)
        m.box(x, x, y + r + 1, y + r + 3, z - 2, z + 1, "veil", g)  # veil fin
        m.box(x, x, y - r - 2, y - r - 1, z - 2, z, "veil", g)
    m.box(-2, 2, 6, 10, 10, 13, "e")
    m.box(-1, 1, 7, 8, 13, 14, "mouth")  # open, singing
    eyes(m, 2, 9, 10, 11, 12, 12, (10, 10))
    for (x, y, z) in ((3, 15, 12), (5, 17, 9), (-3, 16, 6)):  # floating music notes
        m.box(x, x + 1, y, y + 1, z, z, "note")
        m.box(x + 1, x + 1, y + 2, y + 4, z, z, "note")
    return m


# ---------------------------------------------------------------- C18 Bonewhale (Epic, ghost skeleton whale)
def bonewhale() -> Model:
    m = Model("Bonewhale", voxel=0.25, seed=208)
    base_paints(m)
    m.paint("ghost", "#9FD8FF", mat=GLASS, transparency=0.55)
    m.paint("bone", "#F2EEDF", speckle=0.15)
    m.paint("soul", "#7DFFE0", mat=NEON)
    m.group("body", (0, 10, 0))
    m.group("tail", (0, 10, -14), "body")
    m.group("jaw", (0, 8, 10), "body")
    m.ellipsoid(0, 10, 0, 7, 6, 15, "ghost")
    for z in range(-10, 9, 3):  # ribs
        m.box(-6, 6, 10, 10, z, z, "bone")
        m.sym(6, 6, 6, 10, z, z, "bone")
    m.box(0, 0, 15, 15, -12, 10, "bone")  # spine
    m.box(-4, 4, 9, 13, 11, 16, "bone")  # skull
    m.box(-3, 3, 6, 7, 11, 16, "bone", "jaw")
    m.carve(-3, 3, 8, 8, 12, 16)
    eyes(m, 4, 11, 12, 13, 14, 14, (12, 12))
    m.recolor(-4, 4, 11, 12, 13, 14, "soul", only="eye")  # glowing soul eyes
    m.box(-1, 1, 9, 11, -18, -14, "bone", "tail")
    m.box(-7, 7, 10, 10, -21, -19, "ghost", "tail")
    m.sym(7, 11, 7, 8, 2, 5, "bone")
    m.box(-1, 1, 12, 13, -2, 2, "soul")  # ghost heart
    return m


# ---------------------------------------------------------------- C19 Inkmaw (Legendary, theatrical kraken)
def inkmaw() -> Model:
    m = Model("Inkmaw", voxel=0.25, seed=209)
    m.speckle_scale = 0.4  # big surfaces: less speckle keeps it under ~400 Parts
    base_paints(m)
    m.paint("k", "#C2185B", speckle=0.22, spread=0.1)
    m.paint("kd", "#7B1040", speckle=0.12)
    m.paint("ink", "#20103A", speckle=0.2)
    m.paint("sucker", "#FFB3D1")
    m.paint("crown", GOLD, mat=NEON)
    m.group("body", (0, 16, 0))
    m.ellipsoid(0, 22, -2, 8, 10, 8, "k")
    m.ellipsoid(0, 15, 0, 9, 6, 9, "k")
    m.recolor(-9, 9, 26, 32, -10, 6, "kd")
    eyes(m, 8, 16, 19, 3, 6, 6, (18, 19))
    m.box(-3, 3, 12, 13, 8, 9, "mouth")
    # a pirate captain's crown, slightly tilted: theatrical
    m.box(-4, 4, 32, 33, -4, 2, "crown")
    for x in (-4, 0, 4):
        m.box(x, x, 34, 35, -1, -1, "crown")
    # eight ink tentacles, each its own rig group
    for i in range(8):
        a = i / 8 * 2 * math.pi
        g = f"tent{i}"
        m.group(g, (round(math.cos(a) * 6), 11, round(math.sin(a) * 6)), "body")
        for k in range(10):
            r = 6 + k * 1.1
            x, z = round(math.cos(a) * r), round(math.sin(a) * r)
            y = 10 - k + (2 if k > 7 else 0)
            w = 1 if k < 6 else 0
            m.box(x - w, x + w, y, y + 1, z - w, z + w, "ink" if k > 6 else "k", g)
            if k % 2 == 0 and k < 8:
                m.box(x, x, y - 1, y - 1, z, z, "sucker", g)
    return m


# ---------------------------------------------------------------- C20 Maelstrom Serpent (Mythic, whirlpool leviathan)
def maelstromserpent() -> Model:
    m = Model("Maelstrom Serpent", voxel=0.25, seed=210)
    m.speckle_scale = 0.15  # the coil is all surface: ~250 Parts instead of ~950
    base_paints(m)
    m.paint("t", "#1FB5C9", speckle=0.22, spread=0.1)
    m.paint("td", "#0E6E86", speckle=0.12)
    m.paint("foam", "#E9FBFF", speckle=0.3)
    m.paint("storm", "#7DF9FF", mat=NEON)
    m.paint("gold", GOLD, mat=NEON)
    m.group("body", (0, 6, 0))
    # the body coils upward like a whirlpool: a rising spiral of segments
    prev = "body"
    for i in range(16):
        a = i * 0.9
        r = 14 - i * 0.55
        x, z, y = round(math.cos(a) * r), round(math.sin(a) * r), 3 + i * 2.1
        g = "body" if i < 3 else f"coil{i // 3}"
        if i % 3 == 0 and i >= 3:
            m.group(g, (x, round(y), z), prev)
            prev = g
        s = 3 if i < 12 else 2
        m.box(x - s, x + s, round(y) - s, round(y) + s, z - s, z + s, "t", g)
        m.recolor(x - s, x + s, round(y) + s, round(y) + s, z - s, z + s, "td")
        if i % 3 == 0:
            m.box(x, x, round(y) + s + 1, round(y) + s + 2, z, z, "storm", g)  # glowing back fins
    # head at the top of the spiral
    hx, hz, hy = round(math.cos(16 * 0.9) * 5), round(math.sin(16 * 0.9) * 5), 38
    m.group("head", (hx, hy, hz), prev)
    m.box(hx - 4, hx + 4, hy - 3, hy + 3, hz - 4, hz + 6, "t", "head")
    m.box(hx - 3, hx + 3, hy - 4, hy - 3, hz, hz + 7, "cream", "head")
    m.box(hx - 3, hx + 3, hy - 2, hy - 2, hz + 5, hz + 7, "mouth", "head")
    m.recolor(hx - 4, hx + 4, hy + 1, hy + 2, hz + 2, hz + 3, "eye", only="t")
    m.recolor(hx - 4, hx + 4, hy + 2, hy + 2, hz + 3, hz + 3, "storm", only="eye")
    for sx in (-3, 3):  # golden horns
        m.box(hx + sx, hx + sx, hy + 4, hy + 7, hz - 2, hz - 2, "gold", "head")
    # foam ring at the base: the maelstrom
    for k in range(20):
        a = k / 20 * 2 * math.pi
        m.box(round(math.cos(a) * 17), round(math.cos(a) * 17), 0, 1, round(math.sin(a) * 17), round(math.sin(a) * 17), "foam")
    return m


ALL_D2 = {
    "Barnacrab": barnacrab,
    "Puffcannon": puffcannon,
    "Gullbeard": gullbeard,
    "Sharkhook": sharkhook,
    "Lanternjelly": lanternjelly,
    "Anchor Turtle": anchorturtle,
    "Sirenfish": sirenfish,
    "Bonewhale": bonewhale,
    "Inkmaw": inkmaw,
    "Maelstrom Serpent": maelstromserpent,
}
