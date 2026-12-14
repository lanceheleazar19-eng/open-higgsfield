"""The 10 Primordial Isle creatures (GDD 6.7, C01-C10) and the dimensional capsule, in voxels.

Reference: the voxel creature sheet approved by the owner (referencias-visuales/estilo-voxel).
Authoring axes: x right, y up, z forward (head at +z). Voxel = 0.25 studs unless noted.
Groups are rig parts animated procedurally in Luau (Motor6D.Transform).
"""

from vox import GLASS, METAL, NEON, Model

CREAM = "#F3E2B3"
WHITE = "#FFFFFF"
BLACK = "#1B1B22"
RED_MOUTH = "#D9364A"


def eyes(m: Model, x: int, y0: int, y1: int, z0: int, z1: int, white_z: int, white_y: tuple[int, int]):
    """Big black voxel eye on both sides with a white highlight (as in the references)."""
    m.recolor(x, x, y0, y1, z0, z1, "eye", mirror=True)
    m.recolor(x, x, white_y[0], white_y[1], white_z, white_z, "shine", mirror=True)


def base_paints(m: Model):
    m.paint("eye", BLACK)
    m.paint("shine", WHITE)
    m.paint("cream", CREAM, speckle=0.12, spread=0.06)
    m.paint("mouth", RED_MOUTH)
    m.paint("tooth", WHITE)


# ---------------------------------------------------------------- C01 Chomplet (Common, biped)
def chomplet() -> Model:
    m = Model("Chomplet", voxel=0.25, seed=101)
    base_paints(m)
    m.paint("g", "#7BC52E", speckle=0.22, spread=0.09)
    m.paint("gd", "#4E9A22", speckle=0.15)
    m.paint("gl", "#A9DD4E", speckle=0.15)
    m.group("body", (0, 8, 0))
    m.group("head", (0, 13, 2), "body")
    m.group("jaw", (0, 12, 5), "head")
    m.group("tail", (0, 9, -4), "body")
    for s in ("R", "L"):
        x = 3 if s == "R" else -3
        m.group("leg" + s, (x, 7, -1), "body")
        m.group("arm" + s, (x * 1.5, 9, 4), "body")
    # legs
    m.sym(2, 4, 0, 0, -1, 3, "cream", "leg#")
    m.sym(2, 4, 1, 1, -1, 1, "cream", "leg#")
    m.sym(2, 4, 2, 4, -1, 1, "g", "leg#")
    m.sym(2, 5, 5, 8, -3, 1, "g", "leg#")
    # torso and belly
    m.box(-4, 4, 6, 12, -4, 3, "g")
    m.box(-3, 3, 6, 11, 4, 4, "cream")
    m.box(-3, 3, 5, 5, -2, 3, "cream")
    # neck
    m.box(-3, 3, 12, 14, 0, 4, "g")
    m.box(-2, 2, 12, 13, 5, 5, "cream")
    # head + snout
    m.box(-4, 4, 14, 19, 0, 8, "g", "head")
    m.box(-3, 3, 14, 18, 9, 11, "g", "head")
    m.box(-3, 3, 14, 14, 5, 11, "cream", "head")
    m.box(-3, 3, 13, 13, 5, 10, "mouth", "head")
    m.box(-3, 3, 11, 12, 5, 10, "cream", "jaw")
    m.box(-2, 2, 12, 12, 6, 9, "mouth", "jaw")
    eyes(m, 4, 15, 17, 4, 6, 6, (15, 16))
    m.recolor(2, 2, 18, 18, 11, 11, "gd", mirror=True)
    # arms
    m.sym(4, 5, 8, 10, 4, 5, "g", "arm#")
    m.sym(4, 5, 7, 7, 5, 6, "cream", "arm#")
    # tail
    m.box(-3, 3, 7, 11, -8, -5, "g", "tail")
    m.box(-2, 2, 8, 11, -12, -9, "g", "tail")
    m.box(-1, 1, 9, 11, -16, -13, "g", "tail")
    m.box(-1, 1, 10, 11, -19, -17, "g", "tail")
    m.recolor(-3, 3, 7, 7, -8, -5, "gl")
    m.recolor(-2, 2, 8, 8, -12, -9, "gl")
    # back stripes
    for z in (-3, -1, 1):
        m.recolor(-4, 4, 12, 12, z, z, "gd")
    for z in (-7, -10, -14):
        m.recolor(-2, 2, 11, 11, z, z, "gd")
    return m


# ---------------------------------------------------------------- C02 Mossback (Common, quadruped)
def mossback() -> Model:
    m = Model("Mossback", voxel=0.25, seed=102)
    base_paints(m)
    m.paint("b", "#8A5A35", speckle=0.2)
    m.paint("bd", "#6B4226", speckle=0.1)
    m.paint("moss", "#5FB236", speckle=0.3, spread=0.12)
    m.paint("cap", "#E23B3B", speckle=0.1)
    m.paint("dot", "#FFF6E8")
    m.paint("stem", "#F2E8D5")
    m.group("body", (0, 5, 0))
    m.group("head", (0, 5, 6), "body")
    m.group("tail", (0, 4, -7), "body")
    for s, x in (("R", 4), ("L", -4)):
        m.group("legF" + s, (x, 4, 4), "body")
        m.group("legB" + s, (x, 4, -4), "body")
    # legs
    for z0, z1, g in ((3, 5, "legF#"), (-5, -3, "legB#")):
        m.sym(4, 6, 0, 3, z0, z1, "b", g)
        m.sym(4, 6, 0, 0, z1 + 1, z1 + 1, "cream", g)
    # shell body
    m.box(-6, 6, 3, 8, -6, 6, "b")
    m.box(-5, 5, 9, 10, -5, 5, "moss")
    m.box(-6, 6, 8, 8, -6, 6, "moss")
    m.box(-4, 4, 11, 11, -3, 3, "moss")
    m.recolor(-6, 6, 3, 3, -6, 6, "bd")
    # head
    m.box(-3, 3, 3, 7, 7, 11, "b", "head")
    m.box(-2, 2, 3, 4, 12, 12, "cream", "head")
    m.sym(3, 4, 6, 7, 7, 8, "cream", "head")  # little horn nubs
    eyes(m, 3, 5, 6, 9, 10, 10, (6, 6))
    # tail with cream club
    m.box(-1, 1, 3, 5, -10, -7, "b", "tail")
    m.box(-2, 2, 3, 5, -12, -11, "cream", "tail")
    # mushrooms
    for (x, z, h) in ((-3, -2, 2), (2, 2, 3), (4, -4, 2), (-1, 3, 1)):
        top = 11 if abs(x) <= 4 and abs(z) <= 3 else 10
        m.box(x, x, top + 1, top + h, z, z, "stem")
        m.box(x - 1, x + 1, top + h + 1, top + h + 1, z - 1, z + 1, "cap")
        m.box(x, x, top + h + 2, top + h + 2, z, z, "cap")
        m.recolor(x + 1, x + 1, top + h + 1, top + h + 1, z, z, "dot")
        m.recolor(x, x, top + h + 2, top + h + 2, z, z, "dot")
    return m


# ---------------------------------------------------------------- C03 Pebblebeak (Uncommon, biped holding a stone)
def pebblebeak() -> Model:
    m = Model("Pebblebeak", voxel=0.25, seed=103)
    base_paints(m)
    m.paint("t", "#2BB3B3", speckle=0.22)
    m.paint("td", "#1D8C8F", speckle=0.1)
    m.paint("o", "#FF8A1F", speckle=0.15)
    m.paint("beak", "#F7C948", speckle=0.1)
    m.paint("rock", "#9AA0A8", speckle=0.35, spread=0.14)
    m.group("body", (0, 8, 0))
    m.group("head", (0, 14, 3), "body")
    m.group("tail", (0, 9, -4), "body")
    for s, x in (("R", 2), ("L", -2)):
        m.group("leg" + s, (x, 7, -1), "body")
        m.group("arm" + s, (x * 1.8, 10, 3), "body")
    m.sym(2, 3, 0, 0, -1, 2, "o", "leg#")
    m.sym(2, 3, 1, 5, -1, 0, "t", "leg#")
    m.sym(2, 4, 5, 8, -3, 0, "t", "leg#")
    m.box(-3, 3, 7, 11, -4, 2, "t")
    m.box(-2, 2, 7, 10, 3, 3, "cream")
    m.box(-2, 2, 11, 14, 1, 3, "t", "head")
    m.box(-1, 1, 11, 13, 4, 4, "cream", "head")
    m.box(-3, 3, 15, 18, 1, 6, "t", "head")
    m.box(-2, 2, 15, 16, 7, 9, "beak", "head")
    m.box(-1, 1, 15, 15, 10, 10, "beak", "head")
    m.box(-1, 1, 19, 20, 1, 5, "o", "head")
    m.box(-1, 1, 21, 21, 2, 3, "o", "head")
    m.box(-1, 1, 18, 19, -1, 0, "o", "head")
    eyes(m, 3, 16, 17, 4, 5, 5, (16, 16))
    # arms holding the pebble
    m.sym(3, 4, 9, 10, 2, 5, "t", "arm#")
    m.box(-2, 2, 8, 11, 5, 8, "rock", "armR")
    # tail
    m.box(-2, 2, 8, 10, -8, -5, "t", "tail")
    m.box(-1, 1, 9, 10, -12, -9, "t", "tail")
    m.box(-2, 2, 9, 11, -15, -13, "o", "tail")
    m.box(-1, 1, 12, 12, -15, -14, "o", "tail")
    for z in (-3, 0):
        m.recolor(-3, 3, 11, 11, z, z, "td")
    return m


# ---------------------------------------------------------------- C04 Trikoko (Uncommon, quadruped)
def trikoko() -> Model:
    m = Model("Trikoko", voxel=0.25, seed=104)
    base_paints(m)
    m.paint("b", "#B9814A", speckle=0.22)
    m.paint("bd", "#8E5F33", speckle=0.1)
    m.paint("frill", "#D9A066", speckle=0.2)
    m.paint("leaf", "#4CB847", speckle=0.25)
    m.paint("coco", "#6E4A2A", speckle=0.3, spread=0.15)
    m.paint("horn", "#F6EBD0")
    m.group("body", (0, 6, 0))
    m.group("head", (0, 7, 6), "body")
    m.group("tail", (0, 6, -7), "body")
    for s, x in (("R", 4), ("L", -4)):
        m.group("legF" + s, (x, 4, 4), "body")
        m.group("legB" + s, (x, 4, -4), "body")
    for z0, z1, g in ((2, 4, "legF#"), (-5, -3, "legB#")):
        m.sym(3, 5, 0, 4, z0, z1, "b", g)
        m.sym(3, 5, 0, 0, z1 + 1, z1 + 1, "cream", g)
    m.box(-5, 5, 4, 10, -6, 5, "b")
    m.box(-4, 4, 11, 11, -5, 3, "b")
    m.box(-4, 4, 4, 4, -5, 4, "cream")
    # head and beak
    m.box(-4, 4, 4, 9, 6, 11, "b", "head")
    m.box(-2, 2, 4, 6, 12, 13, "cream", "head")
    m.box(0, 0, 8, 9, 12, 12, "horn", "head")
    # brow horns
    m.sym(2, 3, 10, 11, 9, 10, "horn", "head")
    m.sym(2, 3, 11, 11, 11, 13, "horn", "head")
    m.sym(2, 2, 11, 11, 14, 14, "horn", "head")
    eyes(m, 4, 7, 8, 9, 10, 10, (8, 8))
    # frill with leaves and a coconut
    m.box(-7, 7, 6, 13, 4, 5, "frill", "head")
    m.box(-6, 6, 14, 14, 4, 5, "frill", "head")
    m.box(-4, 4, 15, 15, 4, 5, "frill", "head")
    for x in range(-7, 8, 2):
        m.box(x, x, 14 - abs(x) // 3, 15 - abs(x) // 3, 3, 3, "leaf", "head")
    m.sym(8, 8, 8, 12, 4, 5, "leaf", "head")
    m.ellipsoid(0, 16.5, 1.5, 2.3, 2.3, 2.3, "coco", "head")
    m.box(-1, 1, 19, 19, 0, 2, "leaf", "head")
    m.sym(2, 3, 18, 18, 1, 2, "leaf", "head")
    # tail
    m.box(-2, 2, 5, 8, -10, -7, "b", "tail")
    m.box(-1, 1, 6, 7, -13, -11, "b", "tail")
    for z in (-4, -1, 2):
        m.recolor(-5, 5, 10, 10, z, z, "bd")
    return m


# ---------------------------------------------------------------- C05 Ptero-Pip (Rare, flyer)
def pteropip() -> Model:
    m = Model("Ptero-Pip", voxel=0.25, seed=105)
    base_paints(m)
    m.paint("bl", "#3C7FE0", speckle=0.2)
    m.paint("bd", "#2A5DB0", speckle=0.1)
    m.paint("mem", "#F07C88", speckle=0.18)
    m.paint("beak", "#F7D58A", speckle=0.1)
    m.paint("o", "#FF9A2E")
    m.group("body", (0, 8, 0))
    m.group("head", (0, 11, 3), "body")
    m.group("wingR", (3, 10, 0), "body")
    m.group("wingL", (-3, 10, 0), "body")
    m.group("tail", (0, 8, -3), "body")
    m.box(-2, 2, 6, 10, -3, 3, "bl")
    m.box(-1, 1, 6, 9, 4, 4, "cream")
    m.sym(1, 2, 3, 5, -1, 0, "o")
    m.sym(1, 2, 3, 3, 1, 2, "o")
    # head with long beak and crest
    m.box(-2, 2, 10, 13, 2, 6, "bl", "head")
    m.box(-1, 1, 10, 11, 7, 10, "beak", "head")
    m.box(-1, 1, 10, 10, 11, 13, "beak", "head")
    m.box(-1, 1, 13, 14, -1, 2, "bd", "head")
    m.box(0, 0, 15, 15, -3, 0, "mem", "head")
    eyes(m, 2, 11, 12, 4, 5, 5, (12, 12))
    # wings (blue leading edge, pink membrane)
    for i in range(3, 17):
        z0 = -2 + (i - 3) // 5
        m.sym(i, i, 10, 11, 2, 3, "bl", "wing#")
        m.sym(i, i, 10, 10, z0, 1, "mem", "wing#")
    m.sym(15, 17, 10, 12, 1, 3, "bl", "wing#")
    m.sym(13, 14, 10, 10, -3, -2, "mem", "wing#")
    m.box(-1, 1, 7, 8, -6, -4, "bl", "tail")
    m.box(0, 0, 7, 7, -8, -7, "bl", "tail")
    return m


# ---------------------------------------------------------------- C06 Spinosnap (Rare, sail-back crawler)
def spinosnap() -> Model:
    m = Model("Spinosnap", voxel=0.25, seed=106)
    base_paints(m)
    m.paint("t", "#24B5B0", speckle=0.22)
    m.paint("td", "#16807F", speckle=0.1)
    m.paint("sail", "#FF8A23", speckle=0.12)
    m.paint("sail2", "#E2502E")
    m.group("body", (0, 5, 0))
    m.group("head", (0, 6, 6), "body")
    m.group("jaw", (0, 4, 7), "head")
    m.group("tail", (0, 6, -7), "body")
    m.group("sail", (0, 9, 0), "body")
    for s, x in (("R", 4), ("L", -4)):
        m.group("legF" + s, (x, 4, 3), "body")
        m.group("legB" + s, (x, 4, -4), "body")
    for z0, z1, g in ((2, 4, "legF#"), (-5, -3, "legB#")):
        m.sym(3, 5, 0, 4, z0, z1, "t", g)
        m.sym(3, 5, 0, 0, z1 + 1, z1 + 1, "cream", g)
    m.box(-4, 4, 4, 9, -6, 5, "t")
    m.box(-3, 3, 4, 4, -5, 5, "cream")
    # head with open jaws and teeth
    m.box(-3, 3, 6, 10, 6, 12, "t", "head")
    m.box(-3, 3, 6, 6, 8, 12, "mouth", "head")
    m.sym(2, 2, 5, 5, 9, 12, "tooth", "head")
    m.box(-3, 3, 3, 4, 7, 12, "cream", "jaw")
    m.box(-2, 2, 5, 5, 8, 11, "mouth", "jaw")
    m.sym(2, 2, 5, 5, 10, 12, "tooth", "jaw")
    eyes(m, 3, 8, 9, 8, 9, 9, (9, 9))
    # sail
    heights = [3, 5, 6, 7, 7, 7, 6, 5, 4, 3]
    for i, h in enumerate(heights):
        z = 4 - i
        m.box(-1, 1, 10, 9 + h, z, z, "sail", "sail")
        if i % 2 == 0:
            m.recolor(-1, 1, 10, 9 + h, z, z, "sail2")
    # tail
    m.box(-3, 3, 5, 8, -10, -7, "t", "tail")
    m.box(-2, 2, 6, 7, -14, -11, "t", "tail")
    m.box(-1, 1, 6, 7, -18, -15, "t", "tail")
    for z in (-4, -1, 2):
        m.recolor(-4, 4, 9, 9, z, z, "td")
    return m


# ---------------------------------------------------------------- C07 Thunderhorn (Epic, quadruped with lightning)
def thunderhorn() -> Model:
    m = Model("Thunderhorn", voxel=0.25, seed=107)
    base_paints(m)
    m.paint("b", "#2F5FD0", speckle=0.2)
    m.paint("bd", "#1E3F99", speckle=0.1)
    m.paint("bolt", "#FFD21F", mat=NEON)
    m.paint("horn", "#F4EBD2", speckle=0.1)
    m.group("body", (0, 6, 0))
    m.group("head", (0, 7, 6), "body")
    m.group("tail", (0, 6, -7), "body")
    for s, x in (("R", 4), ("L", -4)):
        m.group("legF" + s, (x, 4, 4), "body")
        m.group("legB" + s, (x, 4, -4), "body")
    for z0, z1, g in ((2, 4, "legF#"), (-5, -3, "legB#")):
        m.sym(3, 6, 0, 4, z0, z1, "b", g)
        m.sym(3, 6, 0, 0, z1 + 1, z1 + 1, "horn", g)
    m.box(-6, 6, 4, 11, -7, 5, "b")
    m.box(-5, 5, 12, 12, -6, 3, "b")
    # lightning bolts on the flanks and back
    for z0 in (-5, -1, 3):
        m.line([(6, 10, z0), (6, 8, z0 - 1), (6, 8, z0 + 1), (6, 5, z0)], "bolt", mirror=True)
        m.line([(-2, 12, z0), (0, 12, z0 - 1), (2, 12, z0)], "bolt")
    # head: frill + two big horns + beak
    m.box(-4, 4, 4, 9, 6, 11, "b", "head")
    m.box(-2, 2, 4, 6, 12, 13, "horn", "head")
    m.box(-6, 6, 9, 13, 5, 5, "bd", "head")
    m.sym(2, 3, 10, 13, 7, 8, "horn", "head")
    m.sym(2, 3, 14, 16, 8, 9, "horn", "head")
    m.sym(2, 2, 17, 18, 9, 10, "horn", "head")
    eyes(m, 4, 6, 7, 9, 10, 10, (7, 7))
    m.line([(-3, 9, 9), (-1, 9, 8), (1, 9, 10), (3, 9, 9)], "bolt", "head")
    # tail
    m.box(-2, 2, 5, 8, -11, -8, "b", "tail")
    m.box(-1, 1, 6, 7, -14, -12, "b", "tail")
    m.line([(0, 8, -9), (0, 8, -13)], "bolt", "tail")
    return m


# ---------------------------------------------------------------- C08 Prismaback (Epic, crystal stegosaurus)
def prismaback() -> Model:
    m = Model("Prismaback", voxel=0.25, seed=108)
    base_paints(m)
    m.paint("p", "#8F55D6", speckle=0.22)
    m.paint("pl", "#B98AF0", speckle=0.1)
    m.paint("cry", "#FF4FD8", mat=GLASS, transparency=0.15)
    m.paint("cry2", "#C46BFF", mat=NEON)
    m.group("body", (0, 6, 0))
    m.group("head", (0, 5, 6), "body")
    m.group("tail", (0, 6, -8), "body")
    m.group("plates", (0, 11, 0), "body")
    for s, x in (("R", 3), ("L", -3)):
        m.group("legF" + s, (x, 4, 3), "body")
        m.group("legB" + s, (x, 4, -5), "body")
    for z0, z1, g in ((2, 4, "legF#"), (-6, -4, "legB#")):
        m.sym(2, 4, 0, 4, z0, z1, "p", g)
        m.sym(2, 4, 0, 0, z1 + 1, z1 + 1, "cream", g)
    m.box(-4, 4, 4, 10, -7, 5, "p")
    m.box(-3, 3, 11, 11, -6, 3, "p")
    m.box(-3, 3, 4, 4, -6, 4, "pl")
    m.box(-2, 2, 3, 7, 6, 9, "p", "head")
    m.box(-1, 1, 3, 5, 10, 10, "pl", "head")
    eyes(m, 2, 5, 6, 7, 8, 8, (6, 6))
    # crystal plates, two rows, tallest in the middle
    for z, h in ((3, 3), (0, 5), (-3, 6), (-6, 4)):
        m.box(1, 2, 12, 11 + h, z, z + 1, "cry", "plates")
        m.box(-2, -1, 12, 10 + h, z - 1, z, "cry", "plates")
        m.box(1, 1, 12 + h, 12 + h, z, z, "cry2", "plates")
        m.box(-1, -1, 11 + h, 11 + h, z - 1, z - 1, "cry2", "plates")
    # tail with crystal spikes
    m.box(-2, 2, 6, 9, -11, -8, "p", "tail")
    m.box(-1, 1, 7, 8, -15, -12, "p", "tail")
    m.sym(1, 2, 9, 11, -14, -13, "cry", "tail")
    return m


# ---------------------------------------------------------------- C09 Volcanorex (Legendary, big biped of rock and lava)
def volcanorex() -> Model:
    m = Model("Volcanorex", voxel=0.25, seed=109)
    base_paints(m)
    m.paint("r", "#5A5A6B", speckle=0.25, spread=0.12)
    m.paint("rd", "#3E3E4B", speckle=0.1)
    m.paint("lava", "#FF7A12", mat=NEON)
    m.paint("lava2", "#FF3D17", mat=NEON)
    m.paint("o", "#FF9B2E", speckle=0.12)
    m.group("body", (0, 12, 0))
    m.group("head", (0, 19, 4), "body")
    m.group("jaw", (0, 17, 7), "head")
    m.group("tail", (0, 13, -6), "body")
    for s, x in (("R", 4), ("L", -4)):
        m.group("leg" + s, (x * 1.1, 11, -1), "body")
        m.group("arm" + s, (x * 1.4, 14, 6), "body")
    # legs
    m.sym(3, 6, 0, 1, -2, 4, "o", "leg#")
    m.sym(3, 6, 2, 6, -2, 1, "r", "leg#")
    m.sym(3, 7, 7, 12, -5, 2, "r", "leg#")
    # torso
    m.box(-6, 6, 10, 18, -6, 5, "r")
    m.box(-4, 4, 10, 16, 6, 6, "o")
    m.box(-5, 5, 19, 19, -5, 3, "r")
    # neck and head
    m.box(-4, 4, 17, 20, 2, 7, "r", "head")
    m.box(-5, 5, 20, 26, 3, 11, "r", "head")
    m.box(-4, 4, 20, 25, 12, 15, "r", "head")
    m.box(-4, 4, 19, 19, 7, 15, "mouth", "head")
    for z in (8, 10, 12, 14):
        m.sym(3, 3, 19, 19, z, z, "tooth", "head")
    m.box(-1, 1, 19, 19, 15, 15, "tooth", "head")
    m.box(-4, 4, 15, 17, 7, 14, "o", "jaw")
    m.box(-3, 3, 18, 18, 8, 13, "mouth", "jaw")
    for z in (9, 11, 13):
        m.sym(3, 3, 18, 18, z, z, "tooth", "jaw")
    eyes(m, 5, 22, 24, 8, 9, 9, (22, 23))
    m.recolor(5, 5, 25, 25, 7, 10, "lava2", mirror=True)  # glowing brow
    # back spikes
    for z, h in ((2, 2), (-1, 3), (-4, 2)):
        m.box(-1, 1, 20, 19 + h, z, z + 1, "rd")
    m.box(-1, 1, 27, 28, 4, 6, "rd", "head")
    # arms
    m.sym(5, 6, 13, 15, 6, 9, "r", "arm#")
    m.sym(5, 6, 12, 12, 8, 9, "o", "arm#")
    # tail
    m.box(-4, 4, 12, 17, -10, -7, "r", "tail")
    m.box(-3, 3, 13, 16, -15, -11, "r", "tail")
    m.box(-2, 2, 14, 16, -20, -16, "r", "tail")
    m.box(-1, 1, 15, 16, -24, -21, "r", "tail")
    # lava cracks
    m.line([(6, 18, 1), (6, 15, -1), (6, 13, 2), (6, 10, 0)], "lava", mirror=True)
    m.line([(6, 17, -4), (6, 14, -5), (6, 11, -3)], "lava2", mirror=True)
    m.line([(7, 12, -2), (7, 9, 0), (7, 7, -2)], "lava", mirror=True)
    m.line([(4, 17, -8), (4, 14, -10), (3, 16, -13), (2, 15, -17)], "lava", mirror=True)
    m.line([(-3, 19, -4), (0, 19, -2), (3, 19, -4)], "lava")
    m.line([(5, 24, 3), (5, 21, 5)], "lava", mirror=True)
    return m


# ---------------------------------------------------------------- C10 Brontowhisper (Mythic, colossal sauropod with auroras)
def brontowhisper() -> Model:
    m = Model("Brontowhisper", voxel=0.25, seed=110)
    base_paints(m)
    m.paint("t", "#2FB7A8", speckle=0.22)
    m.paint("td", "#1F8A80", speckle=0.1)
    m.paint("aur", "#7DFFEA", mat=NEON)
    m.paint("aur2", "#B07CFF", mat=NEON)
    m.group("body", (0, 8, 0))
    m.group("neck", (0, 11, 4), "body")
    m.group("head", (0, 25, 9), "neck")
    m.group("tail", (0, 9, -7), "body")
    for s, x in (("R", 3), ("L", -3)):
        m.group("legF" + s, (x, 6, 3), "body")
        m.group("legB" + s, (x, 6, -5), "body")
    for z0, z1, g in ((1, 3, "legF#"), (-6, -4, "legB#")):
        m.sym(2, 4, 0, 6, z0, z1, "t", g)
        m.sym(2, 4, 0, 0, z1 + 1, z1 + 1, "cream", g)
    m.box(-4, 4, 6, 12, -7, 4, "t")
    m.box(-3, 3, 13, 13, -6, 3, "t")
    m.box(-3, 3, 6, 6, -6, 4, "cream")
    # neck rising forward
    segs = [(11, 15, 4, 6), (14, 18, 6, 7), (17, 21, 7, 8), (20, 24, 8, 9)]
    for (y0, y1, z0, z1) in segs:
        m.box(-2, 2, y0, y1, z0, z1, "t", "neck")
        m.box(-1, 1, y0, y1, z1 + 1, z1 + 1, "cream", "neck")
    m.box(-2, 2, 24, 27, 7, 12, "t", "head")
    m.box(-1, 1, 24, 25, 13, 13, "t", "head")
    eyes(m, 2, 25, 26, 10, 11, 11, (26, 26))
    # tail
    m.box(-3, 3, 8, 11, -11, -8, "t", "tail")
    m.box(-2, 2, 9, 10, -15, -12, "t", "tail")
    m.box(-1, 1, 9, 10, -20, -16, "t", "tail")
    m.box(0, 0, 9, 9, -23, -21, "t", "tail")
    # aurora spots (glowing) along neck, back and tail
    for (y, z, k) in ((13, 6, "aur"), (16, 7, "aur2"), (19, 8, "aur"), (22, 9, "aur2")):
        m.recolor(2, 2, y, y + 1, z, z, k, mirror=True)
    for z, k in ((2, "aur"), (-1, "aur2"), (-4, "aur")):
        m.recolor(-1, 1, 13, 13, z, z, k)
        m.recolor(4, 4, 10, 11, z, z, k, mirror=True)
    m.recolor(-1, 1, 11, 11, -10, -9, "aur2")
    m.recolor(0, 0, 10, 10, -15, -14, "aur")
    for z in (-6, -3, 0, 3):
        m.recolor(-4, 4, 12, 12, z, z, "td", only="t")
    return m


# ---------------------------------------------------------------- Capsule (from the capsule sheet, voxelized)
def capsule() -> Model:
    m = Model("Capsule", voxel=0.2, seed=201)
    m.paint("dark", "#3A3F4E", speckle=0.15)
    m.paint("white", "#ECEFF5", speckle=0.12, spread=0.05)
    m.paint("orange", "#FF9F1C", speckle=0.12)
    m.paint("cyan", "#39E6FF", mat=NEON)
    m.paint("glass", "#BFD9FF", mat=GLASS, transparency=0.55)
    m.paint("core", "#B04DFF", mat=NEON)
    m.paint("core2", "#FF7BF2", mat=NEON)
    m.group("base", (0, 0, 0))
    m.group("shell", (0, 4, 0), "base")
    m.group("top", (0, 15, 0), "base")
    m.group("core", (0, 10, 0), "base")
    m.cylinder(0, 0, 6.6, 0, 2, "dark", "base")
    m.cylinder(0, 0, 7.4, 3, 5, "white", "base")
    for (x, z) in ((7, 0), (-7, 0), (0, 7), (0, -7)):
        m.box(x - (1 if x else 1), x + (1 if x else 1), 3, 5, z - 1, z + 1, "orange", "base")
    for (x, z) in ((6, 0), (-6, 0), (0, 6), (0, -6)):
        m.box(x, x, 1, 1, z - 1 if x else z, z + 1 if x else z, "cyan", "base")
    m.cylinder(0, 0, 5.6, 6, 14, "glass", "shell", hollow_r=4.6)
    m.cylinder(0, 0, 4.6, 15, 15, "glass", "shell")
    m.cylinder(0, 0, 6.2, 16, 17, "white", "top")
    m.cylinder(0, 0, 5.2, 18, 18, "orange", "top")
    m.cylinder(0, 0, 3.2, 19, 19, "white", "top")
    m.box(-1, 1, 19, 19, -1, 1, "cyan", "top")
    m.ellipsoid(0, 10, 0, 3.2, 3.6, 3.2, "core", "core")
    m.ellipsoid(0, 10, 0, 1.8, 2.0, 1.8, "core2", "core")
    # triangle emblem on the front band
    m.box(-2, 2, 3, 3, 8, 8, "cyan", "base")
    m.box(-1, 1, 4, 4, 8, 8, "cyan", "base")
    m.box(0, 0, 5, 5, 8, 8, "cyan", "base")
    return m


ALL = {
    "Chomplet": chomplet,
    "Mossback": mossback,
    "Pebblebeak": pebblebeak,
    "Trikoko": trikoko,
    "Ptero-Pip": pteropip,
    "Spinosnap": spinosnap,
    "Thunderhorn": thunderhorn,
    "Prismaback": prismaback,
    "Volcanorex": volcanorex,
    "Brontowhisper": brontowhisper,
}
