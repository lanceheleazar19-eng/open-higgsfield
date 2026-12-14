"""Primordial Isle map generator (Roblox axes, studs). 1 metre of flight distance = 1 stud along -Z.

Layout (GDD 3.5): Launch Plaza (z > 0) -> Portal (z = 0) -> 5 zones of 200 m each along a straight track
-> Barrier at 1000 m with a preview of Buccaneer Seas behind it.

Output: terrain boxes, prop placements and markers (effects added by Luau: particles, lights, barrier...).
"""

from __future__ import annotations

import math
import random

ZONES = [
    # id, start, end, ground top, ground side, ground alt
    ("AmberBeach", 0, 200),
    ("FernJungle", 200, 400),
    ("SteamRiver", 400, 600),
    ("VolcanoSlopes", 600, 800),
    ("OriginCrater", 800, 1000),
]
TRACK_HALF = 14
TRACK_TOP = 6.0
BARRIER_Z = -1000
PADS_X = [-50, -30, -10, 10, 30, 50]
PAD_Z = 78

PAL = {
    # name: (hex, material, transparency)
    "sand": ("#F2D48F", "SmoothPlastic", 0),
    "sand2": ("#E8C47A", "SmoothPlastic", 0),
    "sandside": ("#D9AE62", "SmoothPlastic", 0),
    "grass": ("#62C23E", "SmoothPlastic", 0),
    "grass2": ("#52AE35", "SmoothPlastic", 0),
    "grass3": ("#74CF4A", "SmoothPlastic", 0),
    "dirt": ("#8A5B36", "SmoothPlastic", 0),
    "stone": ("#9097A1", "SmoothPlastic", 0),
    "stone2": ("#7E8590", "SmoothPlastic", 0),
    "basalt": ("#4B4652", "SmoothPlastic", 0),
    "basalt2": ("#3D3944", "SmoothPlastic", 0),
    "ash": ("#6A5E5A", "SmoothPlastic", 0),
    "lava": ("#FF6A12", "Neon", 0),
    "lava2": ("#FFB02E", "Neon", 0),
    "crys": ("#6B4C9A", "SmoothPlastic", 0),
    "crys2": ("#5A3F86", "SmoothPlastic", 0),
    "crysglow": ("#C77DFF", "Neon", 0),
    "water": ("#2FB8E8", "Glass", 0.25),
    "water2": ("#3FE0D8", "Glass", 0.2),
    "foam": ("#E9FBFF", "Neon", 0.2),
    "seafloor": ("#C9B27A", "SmoothPlastic", 0),
    "track": ("#7B5CFF", "SmoothPlastic", 0),
    "track2": ("#6A4BEA", "SmoothPlastic", 0),
    "trackside": ("#4C3AA8", "SmoothPlastic", 0),
    "rail": ("#29E0FF", "Neon", 0),
    "plaza": ("#B8BDC7", "SmoothPlastic", 0),
    "plaza2": ("#A6ACB7", "SmoothPlastic", 0),
    "plazaline": ("#FFC93C", "Neon", 0),
    "arch": ("#8E939C", "SmoothPlastic", 0),
    "bone": ("#EFE3C4", "SmoothPlastic", 0),
}

ZONE_GLOW = ["#FFB02E", "#6BFF7A", "#5FE6FF", "#FF5A1F", "#C77DFF"]


class Map:
    def __init__(self, seed=7):
        self.rnd = random.Random(seed)
        self.boxes: list[tuple] = []  # (cx, cy, cz, sx, sy, sz, palette key)
        self.props: list[tuple] = []  # (name, x, y, z, rotY)
        self.markers: list[dict] = []
        self.extra_pal: dict = {}

    def box(self, x0, x1, y0, y1, z0, z1, key):
        self.boxes.append(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, abs(x1 - x0), abs(y1 - y0), abs(z1 - z0), key))

    def prop(self, name, x, y, z, rot=None):
        if rot is None:
            rot = self.rnd.choice((0, 90, 180, 270))
        self.props.append((name, round(x, 2), round(y, 2), round(z, 2), rot))

    def marker(self, kind, x, y, z, **kw):
        d = {"kind": kind, "pos": (round(x, 2), round(y, 2), round(z, 2))}
        d.update(kw)
        self.markers.append(d)


def zone_of(dist: float) -> int:
    for i, (_, a, b) in enumerate(ZONES):
        if a <= dist < b:
            return i
    return -1


def build() -> Map:
    M = Map()
    rnd = M.rnd
    C = 20  # chunk size

    def noise(x, z, s=1.0):
        return (math.sin(x * 0.043 * s + 1.3) + math.sin(z * 0.031 * s + 0.7) + math.sin((x + z) * 0.021 * s)) / 3

    # ---------------- terrain chunks
    for cx in range(-180, 180, C):
        for cz in range(140, -1240, -C):
            xm, zm = cx + C / 2, cz - C / 2
            dist = -zm
            ax = abs(xm)
            if ax < TRACK_HALF + 6 and -20 < zm < 0:
                continue  # leave room for the portal base
            if zm > 0:  # launch plaza area and beach behind it
                if xm < -100 or zm > 130:
                    continue  # sea
                h = 3
                top, side = ("sand" if (cx // C + cz // C) % 2 else "sand2"), "sandside"
                if -90 < xm < 90 and 20 < zm < 125:
                    continue  # plaza floor is built separately
            elif dist >= 1000:  # Buccaneer Seas preview: sea with small islands
                isl = math.hypot(xm - 60, zm + 1100) < 45 or math.hypot(xm + 90, zm + 1160) < 35
                if not isl:
                    continue
                h = 3
                top, side = "sand", "sandside"
            else:
                z = zone_of(dist)
                n = noise(xm, zm)
                if z == 0:  # Amber Beach: sea on the left
                    if xm < -60:
                        continue
                    h = 2 + (1 if xm > 40 else 0) + (1 if n > 0.3 and xm > 0 else 0)
                    top, side = ("sand" if (cx // C + cz // C) % 2 else "sand2"), "sandside"
                    if xm > 90:
                        h, top, side = 5 + int(3 * (n + 1)), "grass", "dirt"
                elif z in (1, 2):  # jungle and river
                    h = 4 + int(3 * (n + 1))
                    if ax > 110:
                        h = 18 + int(10 * (n + 1))
                    k = (cx // C * 3 + cz // C) % 3
                    top, side = ("grass", "grass2", "grass3")[k], "dirt"
                    if z == 2 and -530 < zm < -470:
                        continue  # river channel
                    if ax > 110:
                        side = "stone2"
                elif z == 3:  # volcano slopes
                    h = 4 + int(3 * (n + 1))
                    top, side = ("basalt" if (cx // C + cz // C) % 2 else "ash"), "basalt2"
                else:  # origin crater
                    rim = math.hypot(xm, zm + 900)
                    h = 4 + int(2 * (n + 1)) + (6 if 60 < rim < 100 else 0)
                    top, side = ("crys" if (cx // C + cz // C) % 2 else "crys2"), "basalt2"
            if ax < TRACK_HALF + 2:
                h = min(h, 3)
            M.box(cx, cx + C, -4, h - 1, cz, cz - C, side)
            M.box(cx, cx + C, h - 1, h, cz, cz - C, top)
            # store heights for prop placement
            HEIGHTS[(cx, cz)] = h

    # ---------------- water bodies
    M.box(-400, 400, -6, -4, 300, -1500, "seafloor")
    M.box(-400, -60, -4, 1.5, 300, -200, "water")  # beach sea (left)
    M.box(-400, -100, -4, 1.5, 300, 0, "water")
    M.box(-400, 400, -4, 1.5, 300, 130, "water")
    M.box(-180, 180, -4, 1.5, -470, -530, "water")  # river
    M.box(-400, 400, -4, 1.5, -1000, -1500, "water2")  # Buccaneer sea
    M.box(180, 400, -4, 1.5, 130, -1000, "water")  # outer ocean
    M.box(-400, -180, -4, 1.5, 0, -1000, "water")

    # ---------------- launch plaza
    for x in range(-90, 90, 10):
        for z in range(20, 130, 10):
            M.box(x, x + 10, -4, 3, z, z + 10, "plaza" if (x // 10 + z // 10) % 2 else "plaza2")
    M.box(-3, 3, 3, 3.2, 20, 70, "plazaline")
    for px in PADS_X:
        M.prop("LaunchPad", px, 3, PAD_Z, 0)
        M.marker("pad", px, 3, PAD_Z)
        for i, (ox, oz) in enumerate(((-7, 0), (0, 0), (7, 0), (-7, 8), (0, 8), (7, 8))):
            M.prop("Pedestal", px + ox, 3, PAD_Z + 20 + oz, 0)
            M.marker("pedestal", px + ox, 3 + 3, PAD_Z + 20 + oz, pad=PADS_X.index(px) + 1, slot=i + 1)
    M.marker("spawn", 0, 3, 120)
    for x in (-85, 85):
        for z in (30, 70, 110):
            M.prop("Palm15" if z % 20 else "Palm12", x, 3, z)
    for x in (-60, 60):
        M.prop("Flower", x, 3, 26)
        M.prop("Flower", x + 4, 3, 28)

    # ---------------- portal at z = 0
    M.box(-26, 26, -4, 4, 6, -6, "stone2")
    M.prop("PortalRing", 0, 4, 0, 0)
    M.marker("portal", 0, 4 + 21, 0, radius=17)
    M.prop("FossilSkull", -34, 3, -4, 90)
    M.prop("FossilSkull", 34, 3, -4, 270)

    # ---------------- track (bridge) from the portal to past the barrier
    tz = 0
    while tz > -1040:
        for i, x in enumerate(range(-TRACK_HALF, TRACK_HALF, 7)):
            k = "track" if ((tz // 7) + i) % 2 == 0 else "track2"
            M.box(x, x + 7, TRACK_TOP - 1, TRACK_TOP, tz, tz - 7, k)
        tz -= 7
    for z0 in range(0, -1040, -104):
        M.box(-TRACK_HALF - 1, TRACK_HALF + 1, 1, TRACK_TOP - 1, z0, z0 - 104, "trackside")
        for s in (-1, 1):
            M.box(s * TRACK_HALF - 0.5, s * TRACK_HALF + 0.5, TRACK_TOP, TRACK_TOP + 0.8, z0, z0 - 104, "rail")
    # distance posts every 50 m, arches at zone borders
    for d in range(50, 1000, 50):
        for s in (-1, 1):
            M.box(s * 17 - 1, s * 17 + 1, 3, 10, -d + 1, -d - 1, "arch")
            M.box(s * 17 - 1.2, s * 17 + 1.2, 10, 11, -d + 1.2, -d - 1.2, "rail")
        if d % 100 == 0:
            M.marker("distance", 0, 12, -d, metres=d)
    for zi, (name, a, b) in enumerate(ZONES):
        z0 = -a
        key = f"zglow{zi}"
        PAL[key] = (ZONE_GLOW[zi], "Neon", 0)
        if a == 0:
            M.marker("zone", 0, 32, 0, zone=1, name=name)
            continue
        for s in (-1, 1):
            M.box(s * 19 - 2, s * 19 + 2, 0, 30, z0 + 2, z0 - 2, "arch")
            M.box(s * 19 - 2.2, s * 19 + 2.2, 30, 32, z0 + 2.2, z0 - 2.2, key)
        M.box(-21, 21, 30, 34, z0 + 2, z0 - 2, "arch")
        M.box(-17, 17, 29, 30, z0 + 2.3, z0 - 2.3, key)
        M.marker("zone", 0, 32, z0, zone=zi + 1, name=name)

    # ---------------- props per zone
    def ground_h(x, z):
        cx = int(math.floor(x / C) * C)
        cz = int(math.ceil(z / C) * C)
        return HEIGHTS.get((cx, cz))

    def scatter(names, z0, z1, n, xmin=24, xmax=170, side=None, avoid_track=True):
        for _ in range(n):
            s = side if side else rnd.choice((-1, 1))
            x = s * rnd.uniform(xmin, xmax)
            z = -rnd.uniform(z0, z1)
            h = ground_h(x, z)
            if h is None:
                continue
            M.prop(rnd.choice(names), x, h, z)

    # Amber Beach
    scatter(["Palm12", "Palm15"], 10, 200, 26, side=1, xmax=150)
    scatter(["Palm12", "Palm15"], 10, 200, 8, side=-1, xmin=22, xmax=55)
    scatter(["Rock2", "Rock3", "Rock5"], 10, 200, 18)
    scatter(["AmberCrystal"], 20, 200, 10, xmax=90)
    scatter(["Flower"], 10, 200, 14, side=1, xmax=90)
    # Fern Jungle
    scatter(["Jungle14a", "Jungle18b"], 200, 400, 40, xmax=170)
    scatter(["Fern1"], 200, 400, 26, xmax=120)
    scatter(["Mushroom", "Flower"], 200, 400, 22, xmax=100)
    scatter(["Rock3", "Rock5"], 200, 400, 10)
    # Steam River
    scatter(["Jungle14a", "Jungle18b"], 400, 465, 16)
    scatter(["Jungle14a", "Jungle18b"], 535, 600, 16)
    scatter(["Rock3", "Rock5", "Rock2"], 400, 600, 24)
    scatter(["Fern1"], 400, 600, 12, xmax=110)
    for x in (-70, -25, 30, 75):
        M.marker("steam", x, 2, -500 + rnd.uniform(-20, 20))
    for s in (-1, 1):
        x = s * 112
        M.box(x - 6, x + 6, 2, 40, -488, -512, "water")
        M.box(x - 6.2, x + 6.2, 1.5, 4, -486, -514, "foam")
        M.marker("waterfall", x, 4, -500)
    # Volcano Slopes
    scatter(["Basalt3"], 600, 800, 28)
    scatter(["FossilRibs"], 610, 790, 4, xmin=40, xmax=100)
    for i in range(6):
        z = -610 - i * 32
        x0 = rnd.choice((-1, 1)) * rnd.uniform(30, 60)
        for j in range(5):
            x = x0 + j * 12 * (1 if x0 < 0 else -1) * -1
            h = ground_h(x, z)
            if h is not None and abs(x) > 20:
                M.box(x - 6, x + 6, h, h + 0.3, z + 3, z - 3, "lava" if j % 2 else "lava2")
        M.marker("ember", x0, 6, z)
    # the volcano (right side), stepped cone
    vx, vz, steps = 150, -700, 14
    for i in range(steps):
        r = 70 - i * 4.6
        y0, y1 = i * 7, i * 7 + 7
        key = "basalt" if i % 2 else "basalt2"
        if i == steps - 1:
            key = "ash"
        M.box(vx - r, vx + r, y0, y1, vz + r, vz - r, key)
    top = steps * 7
    M.box(vx - 6, vx + 6, top - 1, top + 0.4, vz + 6, vz - 6, "lava")
    for i in range(steps):
        r = 70 - i * 4.6
        M.box(vx - r - 0.4, vx - r + 3, i * 7, i * 7 + 7, vz + 4, vz - 4, "lava" if i % 2 else "lava2")
    M.marker("smoke", vx, top + 2, vz)
    M.marker("lavalight", vx, top + 4, vz)
    # Origin Crater
    scatter(["PurpleCrystal", "PurpleCrystalBig"], 800, 1000, 46, xmax=150)
    scatter(["Rock3", "Basalt3"], 800, 1000, 14)
    M.prop("FossilSkull", -60, ground_h(-60, -880) or 6, -880, 90)
    M.prop("FossilRibs", 70, ground_h(70, -940) or 6, -940, 0)
    M.box(-12, 12, 0, 1, -888, -912, "crysglow")
    M.marker("crater", 0, 4, -900)
    # Barrier + Buccaneer Seas preview
    M.marker("barrier", 0, 60, BARRIER_Z, width=420, height=140)
    for (x, z) in ((60, -1100), (75, -1080), (-90, -1160), (40, -1120)):
        M.prop("Palm12" if x % 2 else "Palm15", x, 3, z)
    M.prop("Shipwreck", -20, 0, -1120, 30)
    return M


HEIGHTS: dict = {}


def export_luau(M: Map) -> str:
    from vox import fmt, hex_rgb

    keys = list(PAL)
    pal = []
    for k in keys:
        hx, mat, tr = PAL[k]
        r, g, b = hex_rgb(hx)
        pal.append(f'{{{r},{g},{b},"{mat}",{fmt(tr)}}}')
    used = [b for b in M.boxes]
    bs = ";".join(
        f"{keys.index(b[6]) + 1},{fmt(b[0])},{fmt(b[1])},{fmt(b[2])},{fmt(b[3])},{fmt(b[4])},{fmt(b[5])}" for b in used
    )
    ps = ";".join(f"{p[0]},{fmt(p[1])},{fmt(p[2])},{fmt(p[3])},{p[4]}" for p in M.props)
    mk = []
    for m in M.markers:
        extra = "".join(
            f',{k}={v if isinstance(v, (int, float)) else chr(34) + str(v) + chr(34)}'
            for k, v in m.items()
            if k not in ("kind", "pos")
        )
        mk.append(f'{{kind="{m["kind"]}",pos={{{",".join(fmt(v) for v in m["pos"])}}}{extra}}}')
    return (
        "-- Generated by tools/voxel/build.py from tools/voxel/mapgen.py. Do not edit by hand.\n"
        "return {\n"
        f"\tpalette = {{{','.join(pal)}}},\n"
        f'\tboxes = "{bs}",\n'
        f'\tprops = "{ps}",\n'
        f"\tmarkers = {{\n\t\t{(','+chr(10)+chr(9)+chr(9)).join(mk)}\n\t}},\n"
        f"\ttrackHalfWidth = {TRACK_HALF},\n"
        f"\ttrackTop = {fmt(TRACK_TOP)},\n"
        f"\tbarrierZ = {BARRIER_Z},\n"
        "}\n"
    )
