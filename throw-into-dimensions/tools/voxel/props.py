"""Voxel props for Primordial Isle (and the Buccaneer Seas preview behind the Barrier).
Voxel = 1 stud unless noted. Authoring axes as in vox.py; props are placed by mapgen.py."""

from vox import GLASS, NEON, Model


def palm(h=12, lean=1) -> Model:
    m = Model(f"Palm{h}", voxel=1.0, seed=300 + h)
    m.paint("trunk", "#9A6A3E", speckle=0.3)
    m.paint("ring", "#7A5230")
    m.paint("leaf", "#4DBF3A", speckle=0.25)
    m.paint("leafd", "#36962B")
    m.paint("coco", "#6B4A2B")
    x = 0
    for y in range(h):
        if y and y % 4 == 0:
            x += lean
        m.box(x, x, y, y, 0, 0, "ring" if y % 3 == 0 else "trunk")
    top = h
    m.box(x - 1, x + 1, top, top, -1, 1, "leaf")
    for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        for i in range(1, 6):
            yy = top - (i * i) // 8
            m.box(x + dx * i, x + dx * i + (dz != 0), yy, yy, dz * i, dz * i + (dx != 0), "leaf" if i % 2 else "leafd")
    for dx, dz in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
        for i in range(1, 4):
            m.box(x + dx * i, x + dx * i, top - i // 2, top - i // 2, dz * i, dz * i, "leafd")
    m.box(x, x + 1, top - 1, top - 1, 0, 1, "coco")
    return m


def jungle_tree(h=14, seed=1) -> Model:
    m = Model(f"Jungle{h}_{seed}", voxel=1.0, seed=400 + seed)
    m.paint("trunk", "#6E4B2E", speckle=0.3)
    m.paint("leaf", "#2E9E3A", speckle=0.3, spread=0.14)
    m.paint("leafl", "#5CC447", speckle=0.2)
    m.paint("vine", "#3DAA48")
    m.box(-1, 1, 0, h, -1, 1, "trunk")
    m.box(-2, 2, 0, 1, -2, 2, "trunk")
    m.box(-5, 5, h - 2, h + 2, -5, 5, "leaf")
    m.box(-4, 4, h + 3, h + 4, -4, 4, "leaf")
    m.box(-3, 3, h + 5, h + 5, -3, 3, "leafl")
    m.box(-6, 6, h - 1, h, -3, 3, "leaf")
    m.box(-3, 3, h - 1, h, -6, 6, "leaf")
    m.carve(5, 5, h + 2, h + 2, 5, 5, mirror=True)
    m.carve(5, 5, h + 2, h + 2, -5, -5, mirror=True)
    for (x, z, l) in ((5, 0, 4), (-4, 3, 3), (0, -6, 5), (2, 6, 3)):
        m.box(x, x, h - 2 - l, h - 3, z, z, "vine")
    m.box(-5, 5, h + 2, h + 2, -5, 5, "leafl")
    return m


def fern(seed=1) -> Model:
    m = Model(f"Fern{seed}", voxel=0.5, seed=500 + seed)
    m.paint("f", "#3FB24A", speckle=0.3)
    m.paint("fd", "#2A8A36")
    for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1)):
        for i in range(0, 5):
            y = 1 + i - (i * i) // 4
            m.box(dx * i, dx * i, y, y, dz * i, dz * i, "f" if i % 2 else "fd")
    m.box(0, 0, 0, 2, 0, 0, "fd")
    return m


def rock(seed=1, s=3) -> Model:
    m = Model(f"Rock{seed}_{s}", voxel=1.0, seed=600 + seed)
    m.paint("r", "#8E939C", speckle=0.35, spread=0.12)
    m.paint("rd", "#6F747D")
    m.box(-s, s, 0, s, -s + 1, s - 1, "r")
    m.box(-s + 1, s - 1, s + 1, s + 1 + s // 2, -s + 2, s - 2, "r")
    m.box(-s + 1, s + 1, 0, s - 1, -s, s - 2, "rd")
    m.carve(s, s, s, s, s - 1, s - 1, mirror=True)
    return m


def boulder_dark(seed=1, s=3) -> Model:
    m = Model(f"Basalt{seed}_{s}", voxel=1.0, seed=650 + seed)
    m.paint("r", "#4B4550", speckle=0.35)
    m.paint("lava", "#FF6A1A", mat=NEON)
    m.box(-s, s, 0, s, -s, s, "r")
    m.box(-s + 1, s - 1, s + 1, s + 2, -s + 1, s - 1, "r")
    m.line([(s, s, -1), (s, 1, 1)], "lava")
    return m


def crystal(color="#B34DFF", glow="#E7A6FF", h=7, name="Crystal") -> Model:
    m = Model(f"{name}{h}", voxel=1.0, seed=700 + h)
    m.paint("c", color, mat=GLASS, transparency=0.2)
    m.paint("g", glow, mat=NEON)
    m.box(-1, 1, 0, h, -1, 1, "c")
    m.box(0, 0, h + 1, h + 2, 0, 0, "g")
    m.box(2, 3, 0, h // 2 + 1, 0, 1, "c")
    m.box(3, 3, h // 2 + 2, h // 2 + 2, 1, 1, "g")
    m.box(-3, -2, 0, h // 2, -1, 0, "c")
    m.box(-1, 0, 0, h // 3, 2, 3, "c")
    m.box(-1, 1, 0, 0, -1, 1, "g")
    return m


def mushroom(seed=1) -> Model:
    m = Model(f"Mushroom{seed}", voxel=0.5, seed=800 + seed)
    m.paint("stem", "#F2E8D5")
    m.paint("cap", "#E23B3B", speckle=0.1)
    m.paint("dot", "#FFF6E8")
    m.box(0, 1, 0, 3, 0, 1, "stem")
    m.box(-2, 3, 4, 5, -2, 3, "cap")
    m.box(-1, 2, 6, 6, -1, 2, "cap")
    m.recolor(-2, -2, 5, 5, 0, 0, "dot")
    m.recolor(3, 3, 4, 4, 2, 2, "dot")
    m.recolor(1, 1, 6, 6, 0, 0, "dot")
    return m


def flower(seed=1) -> Model:
    m = Model(f"Flower{seed}", voxel=0.5, seed=850 + seed)
    m.paint("stem", "#2E9E3A")
    m.paint("pet", "#FF3D4A", speckle=0.1)
    m.paint("mid", "#FFD24A")
    m.box(0, 0, 0, 3, 0, 0, "stem")
    m.box(-2, 2, 4, 4, -1, 1, "pet")
    m.box(-1, 1, 4, 4, -2, 2, "pet")
    m.box(0, 0, 5, 5, 0, 0, "mid")
    m.box(1, 2, 1, 1, 0, 0, "stem")
    return m


def ribs() -> Model:
    m = Model("FossilRibs", voxel=1.0, seed=901)
    m.paint("bone", "#EFE3C4", speckle=0.2)
    m.box(-1, 1, 0, 1, -10, 10, "bone")  # spine on the ground
    for z in range(-8, 9, 4):
        for side in (1, -1):
            pts = [(side * 1, 1, z), (side * 4, 4, z), (side * 6, 8, z), (side * 6, 11, z), (side * 4, 13, z)]
            m.line(pts, "bone")
            m.line([(p[0], p[1], p[2] + 1) for p in pts], "bone")
    return m


def skull() -> Model:
    m = Model("FossilSkull", voxel=1.0, seed=902)
    m.paint("bone", "#EFE3C4", speckle=0.2)
    m.paint("hole", "#2B2622")
    m.box(-5, 5, 0, 7, -6, 4, "bone")
    m.box(-4, 4, 0, 4, 5, 12, "bone")
    m.box(-4, 4, 2, 2, 5, 12, "hole")
    for z in (6, 8, 10, 12):
        m.box(-4, 4, 1, 1, z, z, "bone")
    m.box(-5, -2, 4, 6, 0, 2, "hole")
    m.box(2, 5, 4, 6, 0, 2, "hole")
    m.box(-2, 2, 3, 4, 11, 12, "hole")
    return m


def shipwreck() -> Model:
    m = Model("Shipwreck", voxel=1.0, seed=903)
    m.paint("wood", "#8B5A2B", speckle=0.3)
    m.paint("wd", "#5E3B1C")
    m.paint("sail", "#2A2A33", speckle=0.2)
    m.box(-5, 5, 0, 5, -14, 12, "wood")
    m.box(-4, 4, 6, 6, -12, 10, "wd")
    m.box(-3, 3, 0, 4, 13, 16, "wood")
    m.box(-4, 4, 6, 9, -16, -12, "wood")
    m.box(0, 0, 7, 26, 0, 0, "wd")
    m.box(-7, 7, 14, 23, 1, 1, "sail")
    m.carve(3, 7, 14, 17, 1, 1)
    m.box(0, 0, 7, 18, -9, -9, "wd")
    m.box(-5, 5, 12, 17, -8, -8, "sail")
    return m


def pedestal() -> Model:
    m = Model("Pedestal", voxel=1.0, seed=950)
    m.paint("s", "#9AA0AA")
    m.paint("sd", "#6F7580")
    m.paint("glow", "#FFC93C", mat=NEON)
    m.box(-3, 3, 0, 0, -3, 3, "sd")
    m.box(-2, 2, 1, 1, -2, 2, "s")
    m.box(-3, 3, 2, 2, -2, 2, "glow")
    m.box(-2, 2, 2, 2, -3, 3, "glow")
    m.box(-2, 2, 2, 2, -2, 2, "s")
    return m


def launch_pad() -> Model:
    """Launch pad inspired by the capsule/launch sheet: stone base, cyan ring, two curved arms."""
    m = Model("LaunchPad", voxel=0.5, seed=960)
    m.speckle_scale = 0.0
    m.paint("stone", "#8E919C", speckle=0.3)
    m.paint("dark", "#4A4E5C", speckle=0.15)
    m.paint("orange", "#FF9F1C", speckle=0.1)
    m.paint("cyan", "#39E6FF", mat=NEON)
    m.paint("grass", "#5CC447", speckle=0.3)
    m.cylinder(0, 0, 16, 0, 2, "stone")
    m.cylinder(0, 0, 13, 3, 3, "dark")
    m.cylinder(0, 0, 11, 4, 4, "cyan", hollow_r=10)
    m.cylinder(0, 0, 10, 4, 4, "dark")
    m.cylinder(0, 0, 6, 5, 5, "cyan", hollow_r=5)
    for side in (1, -1):
        pts = [(side * 13, 3, 0), (side * 15, 10, 0), (side * 15, 18, 0), (side * 13, 24, 0), (side * 10, 27, 0)]
        for dz in (-1, 0, 1):
            m.line([(p[0], p[1], p[2] + dz) for p in pts], "dark")
            m.line([(p[0] + side, p[1], p[2] + dz) for p in pts[:-1]], "dark")
        m.line([(side * 14, 5, -2), (side * 16, 16, -2)], "cyan")
        m.box(side * 10, side * 12, 27, 28, -1, 1, "orange")
    # front console with the power gauge
    m.box(-6, 6, 3, 6, 14, 17, "dark")
    m.box(-5, 5, 5, 5, 18, 18, "cyan")
    for (x, z) in ((12, 9), (-12, 9), (12, -9), (-12, -9), (5, -14)):
        m.box(x, x + 1, 3, 3, z, z + 1, "grass")
    return m


def portal() -> Model:
    """Primordial portal: a stone ring with fossils and lava (GDD 5.4). Ring radius ~18 studs."""
    m = Model("PortalRing", voxel=1.0, seed=970)
    m.paint("s", "#8A8F99", speckle=0.35, spread=0.12)
    m.paint("sd", "#5F6470")
    m.paint("lava", "#FF7A1A", mat=NEON)
    m.paint("bone", "#EFE3C4")
    m.paint("moss", "#5CC447", speckle=0.3)
    import math

    R0, R1 = 17, 21
    for x in range(-R1, R1 + 1):
        for y in range(-R1, R1 + 1):
            d = math.hypot(x, y)
            if R0 <= d <= R1:
                k = "s" if (x * 7 + y * 3) % 5 else "sd"
                if abs(d - 19) < 0.5 and (x + y) % 4 == 0:
                    k = "lava"
                m.box(x, x, y + R1, y + R1, -2, 2, k)
    for ang in range(0, 360, 45):
        a = math.radians(ang)
        x, y = round(math.cos(a) * 19), round(math.sin(a) * 19) + R1
        m.box(x - 1, x + 1, y - 1, y + 1, -3, 3, "bone")
    for x in range(-12, 13):
        m.box(x, x, R1 * 2 - 1, R1 * 2, -2, 2, "moss") if abs(x) < 9 else None
    m.box(-24, -18, 0, 3, -4, 4, "sd")
    m.box(18, 24, 0, 3, -4, 4, "sd")
    return m


ALL_PROPS = {
    "Palm12": lambda: palm(12, 1),
    "Palm15": lambda: palm(15, -1),
    "Jungle14a": lambda: jungle_tree(14, 1),
    "Jungle18b": lambda: jungle_tree(18, 2),
    "Fern1": lambda: fern(1),
    "Rock2": lambda: rock(1, 2),
    "Rock3": lambda: rock(2, 3),
    "Rock5": lambda: rock(3, 5),
    "Basalt3": lambda: boulder_dark(1, 3),
    "AmberCrystal": lambda: crystal("#FFB02E", "#FFE08A", 5, "Amber"),
    "PurpleCrystal": lambda: crystal("#A64DFF", "#E7A6FF", 8, "Purple"),
    "PurpleCrystalBig": lambda: crystal("#8F3DF0", "#F0B8FF", 14, "PurpleBig"),
    "Mushroom": lambda: mushroom(1),
    "Flower": lambda: flower(1),
    "FossilRibs": ribs,
    "FossilSkull": skull,
    "Shipwreck": shipwreck,
    "Pedestal": pedestal,
    "LaunchPad": launch_pad,
    "PortalRing": portal,
}
