"""D2 Buccaneer Seas creatures (GDD 6.7, C11-C20) in voxels.

Same conventions as creatures.py: x right, y up, z forward (head at +z), voxel = 0.25 studs,
groups are rig parts animated procedurally in Luau. Palette from the GDD (5.4): turquoise, white
sand, gold and wood. Art target: the art director's Buccaneer Seas lineup, adapted to the GDD names
(Sandsnap Crab -> Barnacrab, Cannonpuffer -> Puffcannon, Cutlass Gull -> Gullbeard, Barnaclaw
Turtle -> Anchor Turtle). The long bodies are chains of rig groups so they bend instead of moving
as one block: serpents and the whale undulate, every kraken tentacle has three joints.
Also here: three ambient sea animals for the course (parrot, reef fish, ray); never rolled.
"""

import math

from creatures import base_paints, eyes
from vox import GLASS, METAL, NEON, Model

GOLD = "#FFC93C"
WOOD = "#8A5A35"
HAT = "#2B2233"


def tube(m: Model, pts, radii, paint: str, groups, belly: str | None = None, belly_dir=(0, -1, 0)):
    """Spheres along a polyline: a smooth voxel tube. groups[i] owns the sphere at pts[i].
    belly: a second paint on the side facing belly_dir (a lighter underside)."""
    for (x, y, z), r, g in zip(pts, radii, groups):
        m.ellipsoid(x, y, z, r, r, r, paint, g)
        if belly:
            bx, by, bz = belly_dir
            for vx in range(int(x - r) - 1, int(x + r) + 2):
                for vy in range(int(y - r) - 1, int(y + r) + 2):
                    for vz in range(int(z - r) - 1, int(z + r) + 2):
                        dx, dy, dz = vx - x, vy - y, vz - z
                        if dx * dx + dy * dy + dz * dz <= r * r and (dx * bx + dy * by + dz * bz) > r * 0.45:
                            m.vox[(vx, vy, vz)] = (belly, g)


def pirate_hat(m: Model, cx: int, y: int, cz: int, w: int, g: str, trim: str = "gold"):
    """A small tricorn: wide brim, a crown, gold trim along the brim and a gold badge."""
    m.box(cx - w, cx + w, y, y, cz - w + 1, cz + w - 1, "hat", g)
    m.box(cx - w + 1, cx + w - 1, y, y, cz - w, cz + w, "hat", g)
    m.box(cx - w + 2, cx + w - 2, y + 1, y + 3, cz - w + 2, cz + w - 2, "hat", g)
    m.recolor(cx - w, cx + w, y, y, cz + w - 1, cz + w, trim)
    m.box(cx - w, cx - w, y + 1, y + 1, cz, cz, "hat", g)  # turned-up corners
    m.box(cx + w, cx + w, y + 1, y + 1, cz, cz, "hat", g)
    m.box(cx, cx, y + 2, y + 2, cz + w - 1, cz + w - 1, trim, g)


# ---------------------------------------------------------------- C11 Barnacrab (Common, grumpy crab)
def barnacrab() -> Model:
    m = Model("Barnacrab", voxel=0.25, seed=201)
    base_paints(m)
    m.paint("r", "#F0703A", speckle=0.2, spread=0.08)
    m.paint("rd", "#C0482A", speckle=0.1)
    m.paint("sand", "#F6D9A0", speckle=0.2)
    m.paint("barn", "#ECE6D2", speckle=0.3, spread=0.1)
    m.paint("brow", "#7A2A1C")
    m.paint("white", "#FFFFFF")
    m.group("body", (0, 5, 0))
    m.group("eyeR", (2, 9, 3), "body")
    m.group("eyeL", (-2, 9, 3), "body")
    m.group("clawR", (6, 6, 3), "body")
    m.group("pinchR", (9, 8, 7), "clawR")
    m.group("clawL", (-6, 6, 3), "body")
    m.group("pinchL", (-8, 7, 6), "clawL")
    for i, z in enumerate((2, 0, -2)):
        m.group(f"leg{i}R", (6, 5, z), "body")
        m.group(f"leg{i}L", (-6, 5, z), "body")
    # shell: a wide dome, darker rim, sandy belly
    m.ellipsoid(0, 6, 0, 7, 3.5, 5, "r")
    m.box(-6, 6, 4, 5, -4, 4, "r")
    m.recolor(-7, 7, 4, 4, -5, 5, "rd")
    m.box(-5, 5, 3, 3, -3, 3, "sand")
    for (x, z) in ((-3, -2), (2, -2), (0, 0), (4, 1), (-4, 1), (1, -3)):  # barnacles
        m.box(x, x + 1, 9, 9, z, z + 1, "barn")
        m.box(x, x, 10, 10, z, z, "barn")
    m.box(-3, 3, 5, 6, 5, 5, "r")  # face plate
    m.box(-2, 2, 5, 5, 6, 6, "mouth")  # grumpy frown
    m.box(-2, -2, 6, 6, 6, 6, "mouth")
    m.box(2, 2, 6, 6, 6, 6, "mouth")
    # eye stalks with heavy, angry brows
    for s, x in (("R", 2), ("L", -2)):
        g = "eye" + s
        m.box(x, x, 9, 11, 3, 3, "rd", g)
        m.box(x - 1, x + 1, 12, 14, 2, 4, "white", g)
        m.box(x, x, 12, 13, 4, 4, "eye", g)
        out = 1 if x > 0 else -1
        m.box(x - 1, x + 1, 15, 15, 2, 4, "brow", g)
        m.box(x - out, x - out, 14, 14, 3, 4, "brow", g)  # slants down toward the middle: grumpy
    # big right claw, small left claw (a fiddler's swagger)
    m.box(6, 8, 5, 6, 3, 5, "r", "clawR")
    m.box(8, 12, 4, 8, 5, 9, "r", "clawR")
    m.box(10, 12, 3, 4, 8, 11, "rd", "clawR")  # lower fixed finger
    m.box(9, 12, 9, 10, 7, 11, "r", "pinchR")  # upper moving finger
    m.box(12, 12, 8, 8, 10, 11, "barn", "pinchR")
    m.box(-7, -6, 5, 6, 3, 4, "r", "clawL")
    m.box(-10, -7, 5, 7, 5, 7, "r", "clawL")
    m.box(-10, -9, 4, 4, 7, 9, "rd", "clawL")
    m.box(-10, -8, 8, 8, 6, 9, "r", "pinchL")
    for i, z in enumerate((2, 0, -2)):
        for s, sx in (("R", 1), ("L", -1)):
            g = f"leg{i}{s}"
            m.box(7 * sx, 9 * sx, 5, 5, z, z, "rd", g)
            m.box(9 * sx, 10 * sx, 3, 4, z, z, "rd", g)
            m.box(10 * sx, 10 * sx, 0, 2, z, z, "r", g)
    return m


# ---------------------------------------------------------------- C12 Puffcannon (Common, scared pufferfish)
def puffcannon() -> Model:
    m = Model("Puffcannon", voxel=0.25, seed=202)
    base_paints(m)
    m.paint("y", "#F7C548", speckle=0.2)
    m.paint("yd", "#D9922B", speckle=0.15)
    m.paint("spot", "#8A5A2B")
    m.paint("spike", "#FFF1C2")
    m.paint("iron", "#3A3F4A", speckle=0.12)
    m.paint("hat", HAT, speckle=0.1)
    m.paint("gold", GOLD)
    m.paint("white", "#FFFFFF")
    m.paint("fin", "#FF9F5A", mat=GLASS, transparency=0.25)
    m.group("body", (0, 9, 0))
    m.group("tail", (0, 9, -7), "body")
    m.group("finR", (7, 9, 1), "body")
    m.group("finL", (-7, 9, 1), "body")
    m.group("hat", (0, 15, 0), "body")
    m.group("cannonR", (6, 7, 0), "body")
    m.group("cannonL", (-6, 7, 0), "body")
    for k in ("U", "D", "R", "L"):
        m.group("spikes" + k, (0, 9, 0), "body")
    m.ellipsoid(0, 9, 0, 6.5, 6, 6.5, "y")
    m.ellipsoid(0, 6.5, 1, 5, 3, 5, "spike")  # pale belly
    m.recolor(-7, 7, 13, 15, -7, 7, "yd")
    for (x, y, z) in ((-3, 13, -2), (3, 12, -4), (0, 14, 1), (-5, 11, -4), (5, 11, 2)):
        m.recolor(x, x + 1, y, y, z, z + 1, "spot")
    # spikes in four rig groups: they shoot outward when it puffs up
    for i in range(14):
        a = i / 14 * 2 * math.pi
        for (y, k) in ((15, "U"), (3, "D")):
            x, z = round(math.cos(a) * 3), round(math.sin(a) * 3)
            if i % 2 == 0:
                m.box(x, x, y, y, z, z, "spike", "spikes" + k)
        x, y = round(math.cos(a) * 7), round(9 + math.sin(a) * 6)
        if i % 2 == 1 and abs(x) >= 5:
            m.box(x + (1 if x > 0 else -1), x + (1 if x > 0 else -1), y, y, -2, -2, "spike", "spikes" + ("R" if x > 0 else "L"))
    # scared face: wide eyes with tiny pupils, a little "o" mouth
    for sx in (1, -1):
        m.box(2 * sx, 4 * sx, 10, 12, 6, 6, "white")
        m.box(3 * sx, 3 * sx, 11, 11, 7, 7, "eye")
        m.box(2 * sx, 4 * sx, 13, 13, 6, 6, "yd")  # raised worried brows
    m.box(-1, 1, 7, 8, 7, 7, "mouth")
    m.box(0, 0, 7, 7, 8, 8, "mouth")
    # tricorn hat a size too big, slipping forward
    pirate_hat(m, 0, 15, 1, 4, "hat")
    # tiny cannons strapped to its sides
    for s, sx in (("R", 1), ("L", -1)):
        g = "cannon" + s
        m.box(6 * sx, 7 * sx, 6, 7, -1, 3, "iron", g)
        m.box(6 * sx, 7 * sx, 5, 8, 3, 3, "iron", g)
        m.box(6 * sx, 7 * sx, 6, 7, 4, 4, "mouth", g)
        m.box(6 * sx, 6 * sx, 5, 5, -2, 0, "spot", g)
        m.box(8 * sx, 9 * sx, 9, 10, 0, 2, "fin", "fin" + s)
    m.box(-1, 1, 8, 10, -9, -7, "fin", "tail")
    m.box(-2, 2, 7, 11, -10, -10, "fin", "tail")
    return m


# ---------------------------------------------------------------- C13 Gullbeard (Uncommon, thief gull)
def gullbeard() -> Model:
    m = Model("Gullbeard", voxel=0.25, seed=203)
    base_paints(m)
    m.paint("w", "#F7F7F2", speckle=0.12)
    m.paint("grey", "#8F9BAA", speckle=0.15)
    m.paint("steel", "#D8E2EC", mat=METAL)
    m.paint("beak", "#F2A33A")
    m.paint("feet", "#F28A3A")
    m.paint("beard", "#D9D4C7", speckle=0.25)
    m.paint("hat", HAT, speckle=0.1)
    m.paint("gold", GOLD)
    m.paint("patch", "#151318")
    m.group("body", (0, 8, 0))
    m.group("head", (0, 12, 4), "body")
    m.group("wingR", (4, 11, 0), "body")
    m.group("wingR2", (12, 11, -1), "wingR")
    m.group("wingL", (-4, 11, 0), "body")
    m.group("wingL2", (-12, 11, -1), "wingL")
    m.group("tail", (0, 9, -6), "body")
    m.group("legR", (2, 6, 0), "body")
    m.group("legL", (-2, 6, 0), "body")
    m.ellipsoid(0, 9, -1, 4, 3.5, 6, "w")
    m.recolor(-5, 5, 11, 13, -8, 2, "grey")  # grey back
    m.box(-2, 2, 8, 10, -10, -7, "grey", "tail")
    m.box(-1, 1, 9, 9, -11, -11, "w", "tail")
    m.ellipsoid(0, 14, 5, 3.5, 3.5, 3.5, "w", "head")
    m.box(-1, 1, 13, 14, 8, 11, "beak", "head")
    m.box(-1, 1, 12, 12, 9, 10, "beak", "head")
    m.box(0, 0, 12, 12, 11, 11, "gold", "head")  # a stolen coin
    m.box(-1, 1, 11, 11, 11, 11, "gold", "head")
    m.box(-2, 2, 10, 12, 6, 8, "beard", "head")
    m.box(-1, 1, 9, 9, 6, 7, "beard", "head")
    m.box(3, 3, 14, 15, 5, 6, "eye", "head")  # one beady eye
    m.box(3, 3, 15, 15, 6, 6, "shine", "head")
    m.box(-3, -3, 14, 15, 5, 6, "patch", "head")  # and an eye patch
    m.box(-3, 3, 16, 16, 4, 4, "patch", "head")
    pirate_hat(m, 0, 17, 4, 4, "head")
    # wings: inner feathers grey, the long tips shaped like curved cutlass blades
    for s, sx in (("R", 1), ("L", -1)):
        m.box(4 * sx, 11 * sx, 10, 11, -3, 2, "grey", "wing" + s)
        m.box(5 * sx, 11 * sx, 10, 10, 3, 3, "w", "wing" + s)
        m.box(12 * sx, 16 * sx, 10, 11, -3, 1, "grey", "wing" + s + "2")
        m.box(16 * sx, 20 * sx, 10, 10, -3, 0, "steel", "wing" + s + "2")
        m.box(20 * sx, 21 * sx, 10, 10, -4, -2, "steel", "wing" + s + "2")
        m.box(12 * sx, 12 * sx, 11, 12, -1, -1, "gold", "wing" + s + "2")  # the cutlass guard
        m.box(2 * sx, 2 * sx, 3, 5, 0, 0, "feet", "leg" + s)
        m.box(1 * sx, 3 * sx, 2, 2, 0, 2, "feet", "leg" + s)
    return m


# ---------------------------------------------------------------- C14 Sharkhook (Uncommon, cocky swimmer)
def sharkhook() -> Model:
    m = Model("Sharkhook", voxel=0.25, seed=204)
    base_paints(m)
    m.paint("s", "#5B86B0", speckle=0.18)
    m.paint("sd", "#3C5F86", speckle=0.1)
    m.paint("hook", "#D6DEE6", mat=METAL)
    m.paint("band", "#D7263D", speckle=0.1)
    m.paint("white", "#FFFFFF")
    m.group("body", (0, 7, 2))
    m.group("jaw", (0, 5, 7), "body")
    m.group("mid", (0, 7, -3), "body")
    m.group("tail", (0, 7, -9), "mid")
    m.group("finR", (4, 5, 2), "body")
    m.group("finL", (-4, 5, 2), "body")
    pts = [(0, 7, 9), (0, 7, 5), (0, 7, 1), (0, 7, -3), (0, 7, -7), (0, 7.5, -10)]
    tube(m, pts, [3, 4, 4.3, 3.6, 2.6, 1.8], "s", ["body", "body", "body", "mid", "mid", "tail"], belly="cream")
    m.recolor(-5, 5, 10, 12, -12, 12, "sd")
    m.box(-2, 2, 4, 5, 6, 10, "cream", "jaw")
    m.box(-2, 2, 6, 6, 8, 11, "mouth", "jaw")
    for x in (-2, 0, 2):  # a cocky grin full of teeth
        m.box(x, x, 6, 6, 11, 11, "tooth", "jaw")
        m.box(x, x, 7, 7, 11, 11, "tooth")
    m.box(-1, 1, 7, 7, 12, 12, "mouth")
    for sx in (1, -1):
        m.box(3 * sx, 3 * sx, 8, 9, 7, 8, "white")
        m.box(3 * sx, 3 * sx, 8, 8, 8, 8, "eye")
        m.box(3 * sx, 3 * sx, 10, 10, 6, 8, "sd")  # half-lidded, sure of itself
    m.box(-4, 4, 9, 9, 3, 5, "band")  # bandana
    m.box(-3, -2, 8, 9, 0, 1, "band")
    # dorsal fin that curls into a pirate hook
    m.box(-1, 0, 11, 13, -2, 2, "sd", "mid")
    m.box(-1, 0, 14, 16, -2, 0, "hook", "mid")
    m.box(-1, 0, 16, 16, 1, 3, "hook", "mid")
    m.box(-1, 0, 15, 15, 3, 3, "hook", "mid")
    m.box(4, 7, 4, 5, 0, 3, "sd", "finR")
    m.box(-7, -4, 4, 5, 0, 3, "sd", "finL")
    m.box(-1, 0, 8, 12, -13, -11, "sd", "tail")
    m.box(-1, 0, 3, 7, -12, -11, "sd", "tail")
    return m


# ---------------------------------------------------------------- C15 Lanternjelly (Rare, dreamy jellyfish)
def lanternjelly() -> Model:
    m = Model("Lanternjelly", voxel=0.25, seed=205)
    base_paints(m)
    m.paint("bell", "#B9A6FF", mat=GLASS, transparency=0.3)
    m.paint("rim", "#FF9FD8", mat=GLASS, transparency=0.2)
    m.paint("glow", "#FFE27A", mat=NEON)
    m.paint("tent", "#9FE8FF", mat=GLASS, transparency=0.25)
    m.paint("brass", "#C99A3C", mat=METAL)
    m.paint("blush", "#FF8FB8")
    m.group("body", (0, 14, 0))
    m.ellipsoid(0, 16, 0, 7, 6, 7, "bell")
    m.carve(-8, 8, 9, 12, -8, 8)
    m.carve(-5, 5, 12, 14, -5, 5)
    m.recolor(-8, 8, 13, 13, -8, 8, "rim")
    m.ellipsoid(0, 15, 0, 2.5, 2.5, 2.5, "glow")  # the lantern flame inside
    m.box(-1, 1, 12, 12, -1, 1, "brass")
    m.box(-1, 1, 22, 23, -1, 1, "brass")
    m.box(-2, 2, 24, 24, 0, 0, "brass")  # lantern ring on top
    # sleepy, content face: closed curved eyes and blush
    for sx in (1, -1):
        m.box(2 * sx, 4 * sx, 17, 17, 6, 6, "eye")
        m.box(2 * sx, 2 * sx, 18, 18, 6, 6, "eye")
        m.box(4 * sx, 4 * sx, 18, 18, 6, 6, "eye")
        m.box(4 * sx, 5 * sx, 16, 16, 6, 6, "blush")
    m.box(-1, 1, 15, 15, 7, 7, "mouth")
    # six two-jointed tentacles that drift independently
    for i in range(6):
        a = i / 6 * 2 * math.pi + 0.3
        x, z = round(math.cos(a) * 4), round(math.sin(a) * 4)
        ga, gb = f"tent{i}a", f"tent{i}b"
        m.group(ga, (x, 12, z), "body")
        m.group(gb, (x, 7, z), ga)
        for k in range(10):
            wob = round(math.sin(k * 0.9 + i) * 1)
            g = ga if k < 5 else gb
            m.box(x + wob, x + wob, 11 - k, 11 - k, z, z, "tent", g)
        m.box(x, x, 1, 1, z, z, "glow", gb)
    return m


# ---------------------------------------------------------------- C16 Anchor Turtle (Rare, wise old turtle)
def anchorturtle() -> Model:
    m = Model("Anchor Turtle", voxel=0.25, seed=206)
    base_paints(m)
    m.paint("skin", "#74C08A", speckle=0.2)
    m.paint("skind", "#4E9468", speckle=0.12)
    m.paint("shell", "#7A4FB8", speckle=0.2, spread=0.08)
    m.paint("shelld", "#55348A", speckle=0.12)
    m.paint("barn", "#ECE6D2", speckle=0.3)
    m.paint("coral", "#FF7A8A", speckle=0.2)
    m.paint("iron", "#59606E", mat=METAL)
    m.paint("rope", "#C8A46A", speckle=0.2)
    m.paint("beard", "#F4F1E6", speckle=0.15)
    m.group("body", (0, 6, 0))
    m.group("neck", (0, 7, 7), "body")
    m.group("head", (0, 8, 10), "neck")
    m.group("jaw", (0, 6, 12), "head")
    m.group("tail", (0, 5, -8), "body")
    m.group("anchor", (0, 15, -2), "body")
    for s, x in (("R", 6), ("L", -6)):
        m.group("legF" + s, (x, 5, 4), "body")
        m.group("legB" + s, (x, 5, -5), "body")
    # tall purple barnacle shell with a coral sprig
    m.ellipsoid(0, 9, 0, 8, 6, 9, "shell")
    m.carve(-9, 9, 0, 4, -10, 10)
    m.box(-7, 7, 4, 4, -8, 8, "cream")
    m.recolor(-9, 9, 5, 5, -10, 10, "shelld")
    for (x, z) in ((-5, -3), (-2, 4), (3, -5), (5, 2), (0, -1), (-4, 1)):
        m.recolor(x, x + 1, 9, 15, z, z + 1, "shelld")
    for (x, y, z) in ((-6, 11, -4), (6, 11, 3), (-3, 14, 3), (4, 13, -5), (-6, 9, 5)):
        m.box(x, x + 1, y, y + 1, z, z + 1, "barn")
    m.box(5, 5, 14, 17, 1, 1, "coral")
    m.box(4, 6, 17, 17, 1, 1, "coral")
    m.box(6, 6, 18, 18, 1, 1, "coral")
    # a rusty anchor carried on its back, tied with rope: it sways as it walks
    m.box(-1, 1, 15, 15, -3, -1, "rope", "anchor")
    m.box(0, 0, 15, 22, -2, -2, "iron", "anchor")
    m.box(-2, 2, 21, 21, -2, -2, "iron", "anchor")
    m.box(-4, 4, 14, 14, -2, -2, "iron", "anchor")
    m.box(-4, -4, 15, 16, -2, -2, "iron", "anchor")
    m.box(4, 4, 15, 16, -2, -2, "iron", "anchor")
    m.box(-1, 1, 23, 24, -2, -2, "iron", "anchor")
    # neck, old wise head, long white beard and bushy brows
    m.box(-2, 2, 5, 8, 6, 9, "skin", "neck")
    m.box(-3, 3, 6, 11, 9, 14, "skin", "head")
    m.box(-2, 2, 6, 7, 13, 15, "skin", "head")
    m.box(-3, 3, 5, 5, 11, 15, "skind", "jaw")
    m.box(-2, 2, 2, 4, 12, 14, "beard", "jaw")
    m.box(-1, 1, 0, 1, 12, 13, "beard", "jaw")
    m.box(-1, 1, 6, 6, 15, 15, "mouth", "head")
    for sx in (1, -1):
        m.box(3 * sx, 3 * sx, 9, 9, 12, 13, "eye", "head")
        m.box(3 * sx, 3 * sx, 10, 10, 13, 13, "shine", "head")
        m.box(2 * sx, 4 * sx, 11, 11, 11, 14, "beard", "head")
    for z0, g in ((4, "legF#"), (-5, "legB#")):
        m.sym(6, 9, 2, 4, z0 - 1, z0 + 1, "skin", g)
        m.sym(7, 10, 0, 1, z0 - 1, z0 + 2, "skind", g)
    m.box(-1, 1, 4, 5, -11, -8, "skin", "tail")
    return m


# ---------------------------------------------------------------- C17 Sirenfish (Epic, mysterious singing eel)
def sirenfish() -> Model:
    m = Model("Sirenfish", voxel=0.25, seed=207)
    base_paints(m)
    m.paint("e", "#6E4BE0", speckle=0.2, spread=0.08)
    m.paint("ed", "#43308F", speckle=0.12)
    m.paint("belly", "#7FE3D6", speckle=0.15)
    m.paint("veil", "#FF8BEA", mat=GLASS, transparency=0.3)
    m.paint("note", "#9FFFF0", mat=NEON)
    m.paint("pearl", "#FFF4F8", mat=NEON)
    # a hovering S-curve: head up front, a tail that trails and curls behind it
    path = [(0, 14, 10), (0, 13, 7), (1, 11, 4), (2, 9, 1), (2, 8, -3), (0, 8, -7), (-2, 9, -10),
            (-3, 11, -13), (-2, 13, -15), (0, 14, -16)]
    radii = [3.4, 3.2, 3.0, 2.9, 2.7, 2.5, 2.2, 1.9, 1.6, 1.3]
    m.group("head", path[0])
    m.group("jaw", (0, 12, 12), "head")
    prev = "head"
    groups = ["head"]
    for i in range(1, len(path)):
        g = f"seg{i}"
        m.group(g, path[i], prev)
        prev = g
        groups.append(g)
    tube(m, path, radii, "e", groups, belly="belly")
    m.recolor(-4, 4, 15, 18, -18, 14, "ed")
    for i, (x, y, z) in enumerate(path[1:], 1):  # a flowing veil fin along the back and belly
        r = round(radii[i])
        m.box(x, x, y + r + 1, y + r + 2 + (i % 2), z - 1, z, "veil", groups[i])
        if i % 2 == 0:
            m.box(x, x, y - r - 2, y - r - 1, z - 1, z, "veil", groups[i])
    m.box(0, 0, 9, 16, -18, -16, "veil", groups[-1])  # tail fan
    # head: siren "hair" fins, glowing pearl, open singing mouth
    m.box(-3, 3, 11, 12, 11, 13, "e", "jaw")
    m.box(-2, 2, 12, 12, 12, 14, "mouth", "jaw")
    for sx in (1, -1):
        m.box(3 * sx, 3 * sx, 15, 15, 11, 12, "eye", "head")
        m.box(3 * sx, 3 * sx, 16, 16, 12, 12, "note", "head")
        m.box(2 * sx, 5 * sx, 17, 19, 6, 8, "veil", "head")
        m.box(4 * sx, 6 * sx, 15, 17, 4, 6, "veil", "head")
    m.box(0, 0, 18, 18, 10, 10, "pearl", "head")
    for (x, y, z) in ((4, 20, 13), (6, 22, 9), (-4, 21, 6)):  # floating music notes
        m.box(x, x + 1, y, y + 1, z, z, "note", "head")
        m.box(x + 1, x + 1, y + 2, y + 4, z, z, "note", "head")
    return m


# ---------------------------------------------------------------- C18 Bonewhale (Epic, melancholic ghost whale)
def bonewhale() -> Model:
    m = Model("Bonewhale", voxel=0.25, seed=208)
    base_paints(m)
    m.paint("ghost", "#7FC8FF", mat=GLASS, transparency=0.5)
    m.paint("ghostd", "#4A7FD8", mat=GLASS, transparency=0.4)
    m.paint("bone", "#F2EEDF", speckle=0.15)
    m.paint("boned", "#CFC6AE", speckle=0.1)
    m.paint("soul", "#7DFFE0", mat=NEON)
    m.paint("crystal", "#5FE8FF", mat=NEON)
    m.group("body", (0, 12, 2))
    m.group("jaw", (0, 9, 16), "body")
    m.group("finR", (8, 9, 8), "body")
    m.group("finL", (-8, 9, 8), "body")
    m.group("tail1", (0, 12, -14), "body")
    m.group("tail2", (0, 12, -24), "tail1")
    m.group("fluke", (0, 12, -31), "tail2")
    # the spectral body: a translucent whale with a darker back
    pts = [(0, 12, 18), (0, 12.5, 12), (0, 13, 5), (0, 13, -2), (0, 12.5, -9), (0, 12, -16), (0, 12, -22), (0, 12, -27), (0, 12, -31)]
    rad = [6, 8, 9, 9, 8, 6.5, 5, 3.6, 2.4]
    grp = ["body", "body", "body", "body", "body", "tail1", "tail1", "tail2", "tail2"]
    tube(m, pts, rad, "ghost", grp)
    m.recolor(-10, 10, 19, 23, -32, 20, "ghostd")
    # skeleton inside: spine, ribs and a skull
    m.box(0, 0, 18, 18, -30, 14, "bone")
    for z in range(-12, 10, 3):
        w = 7 if -6 < z < 6 else 5
        m.box(-w, w, 18, 18, z, z, "bone")
        m.sym(w, w, 9, 17, z, z, "bone")
        m.sym(w - 1, w - 1, 8, 8, z, z, "boned")
    for z in range(-28, -12, 3):
        m.box(0, 0, 16, 18, z, z, "bone", "tail1" if z > -22 else "tail2")
    m.box(-5, 5, 10, 17, 14, 22, "bone")  # skull
    m.carve(-4, 4, 11, 13, 20, 22)
    m.box(-5, 5, 7, 9, 15, 23, "bone", "jaw")  # long lower jaw
    for x in (-4, -2, 0, 2, 4):
        m.box(x, x, 10, 10, 22, 22, "tooth", "jaw")
    for sx in (1, -1):  # glowing soul eyes, a little sad
        m.box(5 * sx, 5 * sx, 14, 15, 18, 19, "eye")
        m.box(5 * sx, 5 * sx, 15, 15, 19, 19, "soul")
        m.box(4 * sx, 6 * sx, 16, 16, 17, 17, "boned")
    # glowing crystals growing from its back
    for (x, z, hgt) in ((0, 8, 5), (-2, 3, 4), (2, -2, 6), (0, -7, 4), (-1, -12, 3), (3, 6, 3), (-3, -4, 3)):
        m.box(x, x, 21, 21 + hgt, z, z, "crystal")
        m.box(x - 1, x + 1, 21, 22, z, z, "crystal")
    m.box(-1, 1, 13, 15, -1, 1, "soul")  # a ghost heart
    for s, sx in (("R", 1), ("L", -1)):
        g = "fin" + s
        m.box(8 * sx, 14 * sx, 8, 9, 6, 10, "ghost", g)
        m.box(14 * sx, 17 * sx, 7, 8, 4, 8, "ghost", g)
        m.box(8 * sx, 16 * sx, 9, 9, 8, 8, "bone", g)
    m.box(-11, 11, 12, 12, -33, -30, "ghost", "fluke")
    m.box(-8, 8, 12, 12, -35, -34, "ghost", "fluke")
    m.box(-11, -9, 12, 12, -36, -35, "ghostd", "fluke")
    m.box(9, 11, 12, 12, -36, -35, "ghostd", "fluke")
    m.box(-10, 10, 12, 12, -31, -31, "bone", "fluke")
    return m


# ---------------------------------------------------------------- C19 Inkmaw (Legendary, theatrical kraken)
def inkmaw() -> Model:
    m = Model("Inkmaw", voxel=0.25, seed=209)
    m.speckle_scale = 0.15  # big curved surfaces: little speckle keeps the Part count down
    base_paints(m)
    m.paint("k", "#8A3FD1", speckle=0.22, spread=0.1)
    m.paint("kd", "#5B2496", speckle=0.12)
    m.paint("kl", "#B979F0", speckle=0.12)
    m.paint("ink", "#1D0F38", speckle=0.2)
    m.paint("sucker", "#FFB3E0")
    m.paint("iris", "#FFD23C", mat=NEON)
    m.paint("hat", HAT, speckle=0.1)
    m.paint("gold", GOLD)
    m.paint("feather", "#E8355A")
    m.group("body", (0, 18, 0))
    m.group("brow", (0, 27, 7), "body")
    # mantle: tall bulb leaning back, spots, lighter face
    m.ellipsoid(0, 27, -3, 9, 11, 9, "k")
    m.ellipsoid(0, 18, 0, 10, 6, 10, "k")
    m.recolor(-10, 10, 31, 38, -13, 6, "kd")
    for (x, y, z) in ((-5, 33, -6), (4, 31, -8), (6, 26, -9), (-7, 27, -7), (0, 36, -4)):
        m.recolor(x, x + 1, y, y + 1, z - 1, z, "kl")
    # huge yellow eyes with dark slit pupils, theatrical arched brows
    for sx in (1, -1):
        m.box(4 * sx, 8 * sx, 20, 25, 7, 8, "iris")
        m.box(5 * sx, 7 * sx, 22, 23, 9, 9, "eye")
        m.box(5 * sx, 5 * sx, 24, 24, 9, 9, "shine")
        m.box(3 * sx, 8 * sx, 27, 27, 7, 9, "kd", "brow")
        m.box(8 * sx, 9 * sx, 26, 26, 7, 8, "kd", "brow")
    m.box(-3, 3, 16, 17, 9, 10, "ink")
    # a captain's tricorn with a red feather, tilted back for drama
    pirate_hat(m, 0, 37, -3, 6, "body")
    m.box(5, 5, 40, 44, -6, -6, "feather")
    m.box(6, 6, 43, 46, -7, -7, "feather")
    # eight tentacles, three joints each: they curl and reach on their own
    for i in range(8):
        a = i / 8 * 2 * math.pi + math.pi / 8
        ca, sa = math.cos(a), math.sin(a)
        ga, gb, gc = f"t{i}a", f"t{i}b", f"t{i}c"
        r0 = 7
        m.group(ga, (round(ca * r0), 15, round(sa * r0)), "body")
        m.group(gb, (round(ca * 13), 7, round(sa * 13)), ga)
        m.group(gc, (round(ca * 18), 3, round(sa * 18)), gb)
        pts, rr, gg = [], [], []
        for k in range(17):
            t = k / 16
            r = r0 + t * 15
            y = 15 - 13 * math.sin(t * math.pi * 0.6) + (6 * (t - 0.75) / 0.25 if t > 0.75 else 0)
            pts.append((ca * r, y, sa * r))
            rr.append(max(1.25, 2.7 - t * 1.7))
            gg.append(ga if t < 0.36 else (gb if t < 0.7 else gc))
        tube(m, pts, rr, "k", gg, belly="sucker", belly_dir=(0, -1, 0))
        for k in (4, 9, 14):
            x, y, z = pts[k]
            m.recolor(round(x) - 1, round(x) + 1, round(y) + 1, round(y) + 3, round(z) - 1, round(z) + 1, "kd")
    return m


# ---------------------------------------------------------------- C20 Maelstrom Serpent (Mythic, colossal sea serpent)
def maelstromserpent() -> Model:
    m = Model("Maelstrom Serpent", voxel=0.25, seed=210)
    m.speckle_scale = 0.1
    base_paints(m)
    m.paint("t", "#18A9B8", speckle=0.22, spread=0.1)
    m.paint("td", "#0C6A80", speckle=0.12)
    m.paint("belly", "#BFF3E6", speckle=0.15)
    m.paint("spine", "#8E44E8", speckle=0.12)
    m.paint("spineg", "#C98BFF", mat=NEON)
    m.paint("storm", "#7DF9FF", mat=NEON)
    m.paint("horn", "#F1E3C0", speckle=0.15)
    m.paint("foam", "#E9FBFF", speckle=0.3)
    m.paint("sea", "#2A7FC8", mat=GLASS, transparency=0.35)
    # A neck that rises out of the water in a tall S, two humps of body arching out of the sea
    # behind it, and a whirlpool of foam around the base. Every segment is its own rig group so
    # a wave can run up the body.
    neck = [(0, 2, 6), (0, 8, 7), (1, 14, 6), (2, 20, 3), (2, 26, 0), (1, 32, -1), (0, 38, 1),
            (0, 43, 5), (0, 47, 10)]
    rad = [6.5, 6.2, 5.9, 5.6, 5.3, 5.0, 4.7, 4.4, 4.2]
    m.group("pool", (0, 0, -4))
    m.group("body", neck[0])
    prev, groups = "body", ["body"]
    for i in range(1, len(neck)):
        g = f"seg{i}"
        m.group(g, neck[i], prev)
        prev = g
        groups.append(g)
    m.group("head", (0, 48, 13), prev)
    m.group("jaw", (0, 45, 16), "head")
    tube(m, neck, rad, "t", groups, belly="belly", belly_dir=(0, 0, 1))
    for i, (x, y, z) in enumerate(neck):  # purple dorsal spines with glowing tips, down the back
        if i == 0:
            continue
        r = rad[i]
        bz = round(z - r)
        m.box(x, x, round(y) - 1, round(y) + 1, bz - 1, bz - 3, "spine", groups[i])
        m.box(x, x, round(y), round(y), bz - 4, bz - 4, "spineg", groups[i])
        m.recolor(x - 7, x + 7, round(y) - 1, round(y) + 1, bz, bz + 2, "td")
    # the head: long snout, swept horns, glowing eyes, a jaw full of teeth
    m.box(-5, 5, 46, 52, 8, 17, "t", "head")
    m.box(-4, 4, 46, 50, 18, 22, "t", "head")
    m.box(-4, 4, 52, 52, 9, 15, "td", "head")
    m.box(-4, 4, 46, 46, 18, 22, "tooth", "head")
    m.box(-4, 4, 41, 44, 12, 21, "t", "jaw")
    m.box(-3, 3, 45, 45, 13, 21, "mouth", "jaw")
    for x in (-3, -1, 1, 3):
        m.box(x, x, 45, 45, 21, 21, "tooth", "jaw")
    m.box(-3, 3, 41, 41, 12, 20, "belly", "jaw")
    for sx in (1, -1):
        m.box(5 * sx, 5 * sx, 49, 50, 15, 17, "storm", "head")
        m.box(5 * sx, 5 * sx, 51, 51, 14, 17, "td", "head")
        m.line([(4 * sx, 52, 10), (6 * sx, 56, 6), (7 * sx, 58, 1), (7 * sx, 58, -2)], "horn", "head")
        m.line([(4 * sx, 53, 10), (6 * sx, 57, 6)], "horn", "head")
        m.box(6 * sx, 7 * sx, 47, 49, 7, 9, "spine", "head")  # gill frills
        m.box(7 * sx, 9 * sx, 48, 51, 5, 7, "spine", "head")
        m.box(9 * sx, 9 * sx, 51, 52, 5, 5, "spineg", "head")
    for x in (-2, 2):
        m.box(x, x, 53, 55, 7, 9, "spine", "head")
    # two humps breaking the surface behind the neck, each its own group
    for hi, (cz, rr) in enumerate(((-14, 5.0), (-30, 4.0))):
        g = f"hump{hi + 1}"
        m.group(g, (0, 0, cz), "body")
        arc = [(math.sin(a) * 2, -2 + math.sin(a) * 9, cz + math.cos(a) * 8) for a in [k / 8 * math.pi for k in range(9)]]
        tube(m, arc, [rr] * 9, "t", [g] * 9, belly="belly", belly_dir=(0, -1, 0))
        top = arc[4]
        m.box(round(top[0]), round(top[0]), round(top[1]) + round(rr) + 1, round(top[1]) + round(rr) + 3, round(top[2]) - 1, round(top[2]) + 1, "spine", g)
        m.box(round(top[0]), round(top[0]), round(top[1]) + round(rr) + 4, round(top[1]) + round(rr) + 4, round(top[2]), round(top[2]), "spineg", g)
    m.carve(-40, 40, -8, -1, -45, 30)  # everything under the waterline goes
    # the whirlpool: a spiral of foam and water around the base; it spins in the game
    for k in range(36):
        a = k / 36 * 4 * math.pi
        r = 9 + k * 0.55
        x, z = round(math.cos(a) * r), round(math.sin(a) * r) - 4
        m.box(x - 1, x + 1, 0, 0, z - 1, z + 1, "foam" if k % 3 else "sea", "pool")
    return m


# ---------------------------------------------------------------- ambient sea life (never rolled, decorates the course)
def parrobit() -> Model:
    m = Model("Parrobit", voxel=0.25, seed=211)
    base_paints(m)
    m.paint("red", "#E8352E", speckle=0.15)
    m.paint("blue", "#2E7BE8", speckle=0.15)
    m.paint("yel", "#FFD23C")
    m.paint("beak", "#F4EEDC")
    m.group("body", (0, 6, 0))
    m.group("wingR", (3, 8, 0), "body")
    m.group("wingL", (-3, 8, 0), "body")
    m.group("head", (0, 9, 2), "body")
    m.group("tail", (0, 5, -3), "body")
    m.ellipsoid(0, 7, 0, 3, 3.5, 3.5, "red")
    m.ellipsoid(0, 11, 2, 2.5, 2.5, 2.5, "red", "head")
    m.box(-1, 1, 10, 11, 4, 5, "beak", "head")
    m.box(0, 0, 9, 9, 5, 5, "beak", "head")
    eyes(m, 2, 11, 12, 2, 3, 3, (12, 12))
    for s, sx in (("R", 1), ("L", -1)):
        m.box(3 * sx, 8 * sx, 7, 8, -2, 2, "blue", "wing" + s)
        m.box(6 * sx, 8 * sx, 7, 7, -3, -2, "yel", "wing" + s)
    m.box(-1, 1, 2, 5, -7, -3, "blue", "tail")
    m.box(0, 0, 1, 3, -8, -7, "yel", "tail")
    return m


def reeffin() -> Model:
    m = Model("Reeffin", voxel=0.25, seed=212)
    base_paints(m)
    m.paint("o", "#FF8A2A", speckle=0.12)
    m.paint("w", "#FFFFFF")
    m.paint("fin", "#FFD23C", mat=GLASS, transparency=0.2)
    m.group("body", (0, 4, 0))
    m.group("tail", (0, 4, -4), "body")
    m.ellipsoid(0, 4, 0, 1.6, 2.5, 4, "o")
    m.recolor(-2, 2, 1, 7, 1, 1, "w")
    m.recolor(-2, 2, 1, 7, -2, -2, "w")
    eyes(m, 1, 4, 5, 3, 3, 3, (5, 5))
    m.box(0, 0, 7, 8, -2, 1, "fin")
    m.box(0, 0, 2, 6, -6, -5, "fin", "tail")
    return m


def gloomray() -> Model:
    m = Model("Gloomray", voxel=0.25, seed=213)
    base_paints(m)
    m.paint("d", "#2B3A6B", speckle=0.15)
    m.paint("b", "#BFD4F2")
    m.paint("glow", "#5FE8FF", mat=NEON)
    m.group("body", (0, 3, 0))
    m.group("wingR", (4, 3, 0), "body")
    m.group("wingL", (-4, 3, 0), "body")
    m.group("tail", (0, 3, -6), "body")
    m.ellipsoid(0, 3, 0, 4, 1.5, 6, "d")
    for s, sx in (("R", 1), ("L", -1)):
        for k in range(7):
            m.box((4 + k) * sx, (4 + k) * sx, 2, 3, -4 + k // 2, 5 - k, "d", "wing" + s)
        m.box(6 * sx, 6 * sx, 4, 4, 0, 0, "glow", "wing" + s)
    m.box(-3, 3, 2, 2, -4, 4, "b")
    eyes(m, 2, 4, 4, 4, 5, 5, (4, 4))
    m.box(0, 0, 3, 3, -14, -7, "d", "tail")
    m.box(0, 0, 3, 3, -15, -15, "glow", "tail")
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

AMBIENT_D2 = {
    "Parrobit": parrobit,
    "Reeffin": reeffin,
    "Gloomray": gloomray,
}
