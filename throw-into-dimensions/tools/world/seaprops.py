"""Voxel props for the Buccaneer Seas course (dimension 2).

Same conventions as worldprops.py (x right, y up, z forward; exported facing -Z). Everything is
original: a classic voxel pirate kit (ships, wrecks, a fort, treasure, coral and storm rocks) in
the GDD palette of turquoise, white sand, gold and wood.
"""

from __future__ import annotations

import math
import os
import random
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "voxel"))

from vox import GLASS, METAL, NEON, Model  # noqa: E402

WOOD = "Wood"
PLANK = "WoodPlanks"
ROCK = "Slate"


def _rng(seed):
    return random.Random(seed)


# ------------------------------------------------------------------ ships
def galleon(ghost: bool = False) -> Model:
    """A three-masted pirate ship, 40 studs long. The ghost version is translucent and glows."""
    m = Model("GhostShip" if ghost else "Galleon", voxel=1.0, seed=5100 + int(ghost))
    if ghost:
        m.paint("hull", "#2C6F78", mat=GLASS, transparency=0.45)
        m.paint("hulld", "#1D4C55", mat=GLASS, transparency=0.4)
        m.paint("deck", "#3F8C8C", mat=GLASS, transparency=0.5)
        m.paint("trim", "#7DFFD8", mat=NEON)
        m.paint("sail", "#9FFFE8", mat=GLASS, transparency=0.55)
        m.paint("sail2", "#7FE0D0", mat=GLASS, transparency=0.6)
        m.paint("mast", "#2C5F66", mat=GLASS, transparency=0.4)
        m.paint("flag", "#7DFFD8", mat=NEON)
        m.paint("port", "#0E2A2E", mat=GLASS, transparency=0.3)
        m.paint("lamp", "#9DFF7A", mat=NEON)
    else:
        m.paint("hull", "#8A5A35", mat=PLANK, speckle=0.25)
        m.paint("hulld", "#6B4426", mat=PLANK, speckle=0.15)
        m.paint("deck", "#C49A63", mat=PLANK, speckle=0.2)
        m.paint("trim", "#FFC93C")
        m.paint("sail", "#F4EEDC", speckle=0.15)
        m.paint("sail2", "#E3D7BB", speckle=0.1)
        m.paint("mast", "#7A5230", mat=WOOD)
        m.paint("flag", "#1B1B22")
        m.paint("port", "#2B1D14")
        m.paint("lamp", "#FFD27A", mat=NEON)

    def half(z, y):
        w = 6 if z < 6 else max(1, round(6 - (z - 6) * 0.42))
        if z < -14:
            w = 6 - (-14 - z)
        if y < 2:
            w -= 2
        elif y < 4:
            w -= 1
        return w

    for z in range(-18, 20):
        for y in range(0, 9):
            w = half(z, y)
            if w >= 1:
                m.box(-w, w, y, y, z, z, "hull" if y > 2 else "hulld")
    for z in range(-17, 18):  # deck one step inside the rails
        w = half(z, 8) - 1
        if w >= 1:
            m.box(-w, w, 8, 8, z, z, "deck")
    m.recolor(-7, 7, 7, 7, -20, 20, "trim")  # gold rail stripe
    for z in range(-12, 8, 4):  # cannon ports along both sides
        m.recolor(-7, 7, 5, 5, z, z, "port")
    # stern castle with lanterns
    m.box(-5, 5, 9, 12, -18, -11, "hull")
    m.box(-4, 4, 13, 13, -17, -12, "deck")
    m.recolor(-5, 5, 12, 12, -18, -11, "trim")
    m.box(-3, 3, 10, 10, -19, -19, "lamp")
    # bowsprit
    m.line([(0, 9, 18), (0, 12, 25)], "mast")
    # masts, yards and sails (the sails billow forward a step)
    for (z, hgt, sw) in ((-6, 26, 7), (4, 30, 8), (13, 22, 6)):
        m.box(0, 0, 9, 9 + hgt, z, z, "mast")
        for k, (y0, y1) in enumerate(((13, 19), (21, 9 + hgt - 4))):
            if y1 <= y0:
                continue
            m.box(-sw - 1, sw + 1, y1 + 1, y1 + 1, z, z, "mast")
            for y in range(y0, y1 + 1):
                bulge = 1 if (y0 + 1 < y < y1 - 1) else 0
                m.box(-sw + (1 if k else 0), sw - (1 if k else 0), y, y, z + bulge, z + bulge, "sail" if (y + k) % 4 else "sail2")
        m.box(1, 4, 9 + hgt - 2, 9 + hgt - 1, z, z, "flag")  # pennant
    m.box(-2, 2, 34, 34, 4, 4, "mast")  # crow's nest
    m.box(-2, 2, 35, 35, 3, 5, "deck")
    return m


def wreck_bow() -> Model:
    """The front half of a broken ship, nose up out of the water, ribs showing at the break."""
    m = Model("WreckBow", voxel=1.0, seed=5110)
    m.paint("hull", "#6E4A2E", mat=PLANK, speckle=0.3)
    m.paint("hulld", "#4F3420", mat=PLANK, speckle=0.2)
    m.paint("moss", "#4FA36A", speckle=0.3)
    m.paint("barn", "#E6E0CC", speckle=0.3)
    for z in range(0, 18):
        tilt = z // 2  # rises toward the bow
        w = 5 if z < 8 else max(1, round(5 - (z - 8) * 0.5))
        for y in range(0, 7):
            ww = w - (1 if y < 2 else 0)
            if ww < 1:
                continue
            if z < 3 and (y + z) % 2 == 0:  # the broken edge: ribs, not planks
                m.box(-ww, -ww, y + tilt, y + tilt, z, z, "hulld")
                m.box(ww, ww, y + tilt, y + tilt, z, z, "hulld")
                continue
            m.box(-ww, ww, y + tilt, y + tilt, z, z, "hull" if y > 1 else "hulld")
    m.recolor(-6, 6, 0, 4, 0, 18, "moss")
    for (x, y, z) in ((-5, 6, 6), (5, 7, 9), (-4, 9, 12), (3, 11, 14)):
        m.recolor(x, x, y, y, z, z, "barn")
    m.box(0, 0, 10, 22, 7, 7, "hulld")  # snapped mast
    m.box(-4, 3, 19, 19, 7, 7, "hulld")
    return m


def broken_mast(seed=1) -> Model:
    m = Model(f"BrokenMast{seed}", voxel=1.0, seed=5120 + seed)
    m.paint("mast", "#6E4A2E", mat=WOOD)
    m.paint("sail", "#D9CDB0", speckle=0.2)
    m.paint("rope", "#BFA073")
    r = _rng(seed)
    lean = r.choice((-1, 1))
    for y in range(0, 20):
        x = (y // 6) * lean
        m.box(x, x, y, y, 0, 0, "mast")
    m.box(-5 + 3 * lean, 5 + 3 * lean, 15, 15, 0, 0, "mast")
    for y in range(9, 15):  # a torn sail hanging off the yard
        w = 4 - (14 - y) // 2
        if r.random() < 0.85:
            m.box(-w + 3 * lean, w + 3 * lean - (y % 3 == 0), y, y, 1, 1, "sail")
    m.line([(3 * lean, 19, 0), (8 * lean, 0, 0)], "rope")
    return m


def rowboat() -> Model:
    m = Model("Rowboat", voxel=0.5, seed=5130)
    m.paint("hull", "#9C6B3E", mat=PLANK, speckle=0.2)
    m.paint("in", "#C49A63", mat=PLANK)
    m.paint("oar", "#7A5230", mat=WOOD)
    for z in range(-7, 8):
        w = 3 if abs(z) < 4 else 3 - (abs(z) - 3)
        if w < 1:
            continue
        m.box(-w, w, 0, 2, z, z, "hull")
        if w > 1:
            m.box(-w + 1, w - 1, 2, 2, z, z, "in")
    m.box(-3, 3, 3, 3, 0, 0, "in")
    m.line([(2, 3, -1), (7, 1, -3)], "oar")
    m.line([(-2, 3, 1), (-7, 1, 3)], "oar")
    return m


# ------------------------------------------------------------------ treasure and pirate kit
def chest(open_: bool = True) -> Model:
    m = Model("ChestOpen" if open_ else "Chest", voxel=0.5, seed=5140)
    m.paint("wood", "#8A5A35", mat=PLANK, speckle=0.2)
    m.paint("band", "#FFC93C", mat=METAL)
    m.paint("gold", "#FFD23C", mat=NEON)
    m.paint("gem", "#39E6FF", mat=NEON)
    m.paint("gem2", "#FF5AA8", mat=NEON)
    m.box(-4, 4, 0, 4, -3, 3, "wood")
    for x in (-4, 0, 4):
        m.recolor(x, x, 0, 4, -3, 3, "band")
    if open_:
        m.box(-4, 4, 5, 9, -4, -4, "wood")  # the lid stands open at the back
        m.box(-4, 4, 9, 9, -4, -4, "band")
        m.box(-3, 3, 5, 5, -2, 2, "gold")
        m.box(-2, 2, 6, 6, -1, 1, "gold")
        m.box(1, 1, 6, 6, 0, 0, "gem")
        m.box(-2, -2, 6, 6, 1, 1, "gem2")
    else:
        m.box(-4, 4, 5, 6, -3, 3, "wood")
        m.box(-4, 4, 6, 6, -3, 3, "band")
    m.box(-1, 1, 3, 4, 4, 4, "band")
    return m


def gold_pile(seed=1) -> Model:
    m = Model(f"GoldPile{seed}", voxel=0.5, seed=5150 + seed)
    m.paint("g", "#F2B42E")
    m.paint("g2", "#FFD23C", mat=NEON)
    r = _rng(seed)
    for y in range(0, 4):
        rad = 5 - y * 1.2
        for x in range(-5, 6):
            for z in range(-5, 6):
                if x * x + z * z <= rad * rad:
                    m.box(x, x, y, y, z, z, "g2" if (y == 3 or r.random() < 0.05) else "g")
    return m


def barrel() -> Model:
    m = Model("Barrel", voxel=0.5, seed=5160)
    m.paint("w", "#9C6B3E", mat=PLANK)
    m.paint("band", "#5A5F6A", mat=METAL)
    m.box(-2, 2, 0, 6, -2, 2, "w")
    m.box(-3, 3, 1, 5, -1, 1, "w")
    m.box(-1, 1, 1, 5, -3, 3, "w")
    m.recolor(-3, 3, 1, 1, -3, 3, "band")
    m.recolor(-3, 3, 5, 5, -3, 3, "band")
    return m


def cannon() -> Model:
    m = Model("Cannon", voxel=0.5, seed=5170)
    m.paint("iron", "#3A3F4A", mat=METAL)
    m.paint("wood", "#7A5230", mat=PLANK)
    m.box(-3, 3, 0, 2, -4, 3, "wood")
    for s in (-3, 3):
        m.box(s, s, 0, 1, -4, -4, "iron")
        m.box(s, s, 0, 1, 3, 3, "iron")
    m.box(-1, 1, 3, 5, -5, 8, "iron")
    m.box(-2, 2, 2, 6, -6, -4, "iron")
    m.box(0, 0, 4, 4, 9, 9, "iron")
    return m


def fort_tower() -> Model:
    m = Model("FortTower", voxel=1.0, seed=5180)
    m.paint("s", "#C9BFA8", mat=ROCK, speckle=0.3)
    m.paint("s2", "#ADA28A", mat=ROCK, speckle=0.2)
    m.paint("door", "#6B4426", mat=PLANK)
    m.paint("flag", "#1B1B22")
    m.paint("emb", "#FFC93C")
    m.paint("pole", "#7A5230", mat=WOOD)
    m.paint("roof", "#B5482E", speckle=0.15)
    m.cylinder(0, 0, 6.5, 0, 20, "s", hollow_r=4.5)
    for y in range(0, 21, 5):
        m.recolor(-7, 7, y, y, -7, 7, "s2")
    m.cylinder(0, 0, 4.6, 18, 18, "s2")
    for k in range(12):  # crenellations
        if k % 2 == 0:
            a = k / 12 * 2 * math.pi
            x, z = round(math.cos(a) * 6), round(math.sin(a) * 6)
            m.box(x, x, 21, 22, z, z, "s")
    m.box(-1, 1, 0, 4, 6, 6, "door")
    m.carve(-1, 1, 10, 12, 6, 6)  # windows
    m.carve(6, 6, 12, 14, -1, 1)
    m.box(0, 0, 19, 32, 0, 0, "pole")
    m.box(1, 7, 28, 32, 0, 0, "flag")
    m.box(3, 5, 29, 31, 0, 0, "emb")  # a gold anchor badge
    m.box(4, 4, 28, 32, 0, 0, "emb")
    return m


def fort_wall() -> Model:
    m = Model("FortWall", voxel=1.0, seed=5190)
    m.paint("s", "#C9BFA8", mat=ROCK, speckle=0.3)
    m.paint("s2", "#ADA28A", mat=ROCK, speckle=0.2)
    m.paint("iron", "#3A3F4A", mat=METAL)
    m.box(-12, 12, 0, 9, -2, 2, "s")
    for y in (3, 7):
        m.recolor(-12, 12, y, y, -2, 2, "s2")
    for x in range(-12, 13, 3):
        m.box(x, x + 1, 10, 11, -2, 2, "s")
    for x in (-7, 0, 7):  # cannons poking out of embrasures
        m.carve(x - 1, x + 1, 6, 7, 2, 2)
        m.box(x, x, 6, 6, 2, 5, "iron")
    return m


def lighthouse() -> Model:
    m = Model("Lighthouse", voxel=1.0, seed=5200)
    m.paint("w", "#F4F1E6", speckle=0.15)
    m.paint("r", "#D9364A", speckle=0.1)
    m.paint("s", "#8F9AAB", mat=ROCK, speckle=0.3)
    m.paint("lamp", "#FFE27A", mat=NEON)
    m.paint("roof", "#3A3F4A", mat=METAL)
    m.cylinder(0, 0, 6, 0, 3, "s")
    for y in range(4, 28):
        r = 4.5 - y * 0.06
        m.cylinder(0, 0, r, y, y, "r" if (y // 4) % 2 else "w", hollow_r=r - 1.5)
    m.cylinder(0, 0, 4.2, 28, 28, "s")
    m.cylinder(0, 0, 2.2, 29, 31, "lamp")
    m.cylinder(0, 0, 3, 32, 32, "roof")
    m.cylinder(0, 0, 1.5, 33, 34, "roof")
    m.carve(-6, -2, 20, 27, -6, -1)  # broken: a bite out of the top on one side
    return m


def dock() -> Model:
    m = Model("Dock", voxel=1.0, seed=5210)
    m.paint("p", "#B08458", mat=PLANK, speckle=0.25)
    m.paint("post", "#6B4426", mat=WOOD)
    m.paint("rope", "#D9C08A")
    for z in range(0, 26):
        m.box(-2, 2, 6, 6, z, z, "p" if z % 3 else "post")
    for z in (0, 8, 16, 24):
        for x in (-2, 2):
            m.box(x, x, 0, 8, z, z, "post")
            m.box(x, x, 8, 8, z, z, "rope")
    return m


def buoy() -> Model:
    m = Model("Buoy", voxel=0.5, seed=5220)
    m.paint("r", "#E8352E")
    m.paint("w", "#F4F1E6")
    m.paint("lamp", "#7DFF9A", mat=NEON)
    for y in range(0, 6):
        m.cylinder(0, 0, 2.6 - y * 0.25, y, y, "r" if y % 2 == 0 else "w")
    m.box(0, 0, 6, 9, 0, 0, "w")
    m.box(-1, 1, 10, 11, -1, 1, "lamp")
    return m


def ghost_lantern() -> Model:
    m = Model("GhostLantern", voxel=0.5, seed=5230)
    m.paint("post", "#3A3F4A", mat=METAL)
    m.paint("glow", "#9DFF7A", mat=NEON)
    m.paint("glass", "#C8FFE0", mat=GLASS, transparency=0.4)
    m.box(0, 0, 0, 14, 0, 0, "post")
    m.box(0, 3, 14, 14, 0, 0, "post")
    m.box(2, 4, 10, 13, -1, 1, "glass")
    m.box(3, 3, 11, 12, 0, 0, "glow")
    return m


# ------------------------------------------------------------------ the sea floor
def coral(kind: str, color: str, color2: str, seed=1) -> Model:
    m = Model(f"Coral{kind}{seed}", voxel=0.5, seed=5300 + seed)
    m.paint("c", color, speckle=0.2)
    m.paint("c2", color2)
    r = _rng(seed)
    if kind == "Fan":
        for x in range(-6, 7):
            top = 10 - abs(x) // 2
            m.box(x, x, 1, top, 0, 0, "c")
            if r.random() < 0.5:
                m.box(x, x, top, top, 0, 0, "c2")
        for (x, y) in ((-3, 5), (2, 7), (4, 3), (-1, 3)):
            m.carve(x, x, y, y, 0, 0)
        m.box(-1, 1, 0, 1, -1, 1, "c2")
    elif kind == "Brain":
        for y in range(0, 5):
            rad = 4.5 - y * 0.8
            for x in range(-5, 6):
                for z in range(-5, 6):
                    if x * x + z * z <= rad * rad:
                        m.box(x, x, y, y, z, z, "c2" if (y >= 3 and (x + z) % 3 == 0) else "c")
    else:  # Tube
        for k in range(5):
            x, z = r.randint(-3, 3), r.randint(-3, 3)
            h = r.randint(4, 10)
            m.box(x, x + 1, 0, h, z, z + 1, "c")
            m.box(x, x + 1, h, h, z, z + 1, "c2")
    return m


def seaweed(h=10, seed=1) -> Model:
    m = Model(f"Seaweed{h}", voxel=0.5, seed=5320 + seed)
    m.paint("g", "#3DBF6A")
    m.paint("g2", "#2E9A55")
    r = _rng(seed)
    for k in range(3):
        x, z = r.randint(-3, 3), r.randint(-3, 3)
        hh = h + r.randint(-3, 3)
        for y0 in range(0, hh, 3):
            dx = 1 if (y0 // 3 + k) % 2 else 0
            m.box(x + dx, x + dx, y0, min(hh, y0 + 2), z, z, "g" if k % 2 else "g2")
    return m


def storm_rock(h=20, seed=1) -> Model:
    m = Model(f"StormRock{h}", voxel=2.0, seed=5340 + seed)
    m.paint("r", "#4A5160", mat=ROCK, speckle=0.25)
    m.paint("r2", "#363C48", mat=ROCK)
    m.paint("foam", "#E9FBFF")
    r = _rng(seed)
    w = 3
    x = 0
    for y in range(h // 2):
        if y % 3 == 2:
            x += r.choice((-1, 0, 1))
            if w > 1 and r.random() < 0.55:
                w -= 1
        m.box(x - w, x + w, y, y, -w, w, "r" if (y // 2) % 2 else "r2")
    m.box(-4, 4, 0, 0, -4, 4, "foam")
    m.carve(-3, 3, 0, 0, -3, 3)
    return m


def sunken_statue() -> Model:
    """A toppled, coral-grown stone head of an old sea king (original design)."""
    m = Model("SunkenStatue", voxel=1.0, seed=5360)
    m.paint("s", "#8FA6A0", mat=ROCK, speckle=0.3)
    m.paint("s2", "#6F8780", mat=ROCK, speckle=0.2)
    m.paint("gold", "#FFC93C")
    m.paint("coral", "#FF7A8A")
    m.paint("eye", "#39E6FF", mat=NEON)
    m.box(-5, 5, 0, 10, -5, 5, "s")
    m.box(-4, 4, 1, 3, 6, 6, "s2")  # beard
    m.box(-1, 1, 5, 7, 6, 7, "s2")  # nose
    for x in (-3, 3):
        m.box(x, x, 7, 7, 6, 6, "eye")
    for x in range(-5, 6, 2):  # crown
        m.box(x, x, 11, 13, -5, 5, "gold")
    m.box(-5, 5, 11, 11, -5, 5, "gold")
    m.box(4, 6, 3, 6, -3, -1, "coral")
    m.box(-6, -5, 8, 10, 1, 3, "coral")
    return m


# ------------------------------------------------------------------ the sea portal
def sea_portal() -> Model:
    """The way into the Buccaneer Seas: a giant ship's wheel grown over with coral. It stands upright
    facing the course (the wheel turns in the game); the inner disc glows sea green."""
    m = Model("SeaPortal", voxel=1.0, seed=5400)
    m.paint("w", "#9C6B3E", mat=PLANK, speckle=0.25)
    m.paint("wd", "#6B4426", mat=WOOD)
    m.paint("gold", "#FFC93C", mat=METAL)
    m.paint("coral", "#FF7A6B", speckle=0.2)
    m.paint("coral2", "#FF9FD8", speckle=0.2)
    m.paint("coral3", "#FFB347")
    m.paint("disc", "#3FF5D0", mat=NEON, transparency=0.55)
    R, R2 = 18, 15
    for x in range(-R - 1, R + 2):
        for y in range(-R - 1, R + 2):
            d = math.hypot(x, y)
            if R2 <= d <= R:
                m.box(x, x, y + 24, y + 24, -1, 1, "w")
            elif d < R2 - 1:
                m.box(x, x, y + 24, y + 24, 0, 0, "disc")
    for k in range(8):  # spokes ending in handles
        a = k / 8 * 2 * math.pi
        pts = [(round(math.cos(a) * 3), round(math.sin(a) * 3) + 24, 1), (round(math.cos(a) * (R + 5)), round(math.sin(a) * (R + 5)) + 24, 1)]
        m.line(pts, "wd")
        hx, hy = round(math.cos(a) * (R + 6)), round(math.sin(a) * (R + 6)) + 24
        m.box(hx - 1, hx + 1, hy - 1, hy + 1, 0, 2, "w")
    m.box(-3, 3, 21, 27, 1, 2, "gold")  # hub
    r = _rng(4)
    for k in range(30):  # coral growing over the rim
        a = r.uniform(0, 2 * math.pi)
        x, y = round(math.cos(a) * (R - 0.5)), round(math.sin(a) * (R - 0.5)) + 24
        c = r.choice(("coral", "coral2", "coral3"))
        m.box(x, x + r.randint(0, 1), y, y + r.randint(0, 2), -2, -1 + r.randint(0, 3), c)
    return m


PROPS = {
    "Galleon": lambda: galleon(False),
    "GhostShip": lambda: galleon(True),
    "WreckBow": wreck_bow,
    "BrokenMast1": lambda: broken_mast(1),
    "BrokenMast2": lambda: broken_mast(2),
    "Rowboat": rowboat,
    "ChestOpen": lambda: chest(True),
    "Chest": lambda: chest(False),
    "GoldPile1": lambda: gold_pile(1),
    "GoldPile2": lambda: gold_pile(2),
    "Barrel": barrel,
    "Cannon": cannon,
    "FortTower": fort_tower,
    "FortWall": fort_wall,
    "Lighthouse": lighthouse,
    "Dock": dock,
    "Buoy": buoy,
    "GhostLantern": ghost_lantern,
    "CoralFanPink": lambda: coral("Fan", "#FF6FA8", "#FFB3D1", 1),
    "CoralFanPurple": lambda: coral("Fan", "#9B5CFF", "#D3B8FF", 2),
    "CoralBrainOrange": lambda: coral("Brain", "#FF9A3C", "#FFD08A", 3),
    "CoralBrainYellow": lambda: coral("Brain", "#FFD23C", "#FFF0A0", 4),
    "CoralTubeTeal": lambda: coral("Tube", "#2ED3C0", "#B8FFF4", 5),
    "CoralTubeRed": lambda: coral("Tube", "#E8352E", "#FF9A8A", 6),
    "Seaweed10": lambda: seaweed(10, 1),
    "Seaweed16": lambda: seaweed(16, 2),
    "StormRock20": lambda: storm_rock(20, 1),
    "StormRock30": lambda: storm_rock(30, 2),
    "SunkenStatue": sunken_statue,
    "SeaPortal": sea_portal,
}
