"""Buccaneer Seas course (dimension 2): sea floor, islands, set pieces and effects.

The course lies beside the Primordial Isle one, at x = SX (Config.Seas.courseX), and runs along -Z
from the sea portal (z = 0) to the Barrier of waterspouts (z = -1000). One stud along it is five
metres (Config.Seas.scale): 1,000-6,000 m. Most of it is open sea: the water itself is Roblox
terrain water filled at runtime (real waves, real underwater view); here we build what is under it
and what rises out of it.

Zones (studs along the course): Coral Reef 0-200, Treasure Cove 200-400, Shipwreck Graveyard
400-600, Fog Sea 600-800, Eye of the Maelstrom 800-1000.
"""

from __future__ import annotations

import math
import random

SX = 1400
LENGTH = 1000
XL, XR = SX - 340, SX + 340
ZN, ZS = 140, -1160
C = 4
S = 2
FLOOR = -72

ZONES = [("CoralReef", 0, 200), ("TreasureCove", 200, 400), ("ShipwreckGraveyard", 400, 600),
         ("FogSea", 600, 800), ("EyeOfTheMaelstrom", 800, 1000)]
WHIRL = (SX, 900.0)  # centre of the maelstrom (x, studs along the course)
WHIRL_R = 150.0

PAL = {
    "seasand": ("#F4E3B0", "Plastic", 0),
    "seasand2": ("#E9D49A", "Plastic", 0),
    "beach": ("#FFF1C9", "Plastic", 0),
    "beach2": ("#F6DFA6", "Plastic", 0),
    "isgrass": ("#5FD13E", "Plastic", 0),
    "isgrass2": ("#4CC23A", "Plastic", 0),
    "searock": ("#7C8794", "Plastic", 0),
    "searock2": ("#66717E", "Plastic", 0),
    "seadark": ("#3C4A5E", "Plastic", 0),
    "seadark2": ("#313D4F", "Plastic", 0),
    "seadeep": ("#25324A", "Plastic", 0),
    "seadeep2": ("#1C2740", "Plastic", 0),
    "coralbed": ("#FF8F7A", "Plastic", 0),
    "seacliff": ("#C9A774", "Plastic", 0),
    "seacliff2": ("#B08E5E", "Plastic", 0),
}

SIDES = {
    "beach": ["beach2", "seasand2"],
    "grass": ["seacliff", "seacliff2"],
    "cliff": ["seacliff", "seacliff2"],
    "rock": ["searock", "searock2"],
    "reef": ["seasand2", "seasand"],
    "grave": ["searock2", "searock"],
    "fog": ["seadark2", "seadark"],
    "eye": ["seadeep2", "seadeep"],
}


def smooth(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def line_x(m: float) -> float:
    """x of the flight line at m studs along the course (a gentle weave)."""
    return SX + 16 * math.sin(m / 140) * smooth(30, 120, m)


# islands: (dx from the line, m, radius, peak height, kind)
ISLANDS = [
    (0, -30, 34, 4, "portal"),
    (-78, 52, 22, 7, "palm"), (94, 120, 30, 9, "palm"), (-108, 178, 20, 5, "palm"), (160, 30, 26, 6, "palm"),
    (-176, 300, 84, 34, "cliff"), (130, 256, 40, 12, "palm"), (210, 370, 30, 8, "palm"),
    (-96, 452, 16, 4, "rock"), (108, 522, 24, 7, "rock"), (-60, 578, 12, 3, "rock"), (220, 470, 28, 10, "rock"),
    (-150, 640, 20, 6, "rock"), (170, 720, 22, 8, "rock"),
]


def island_centre(isl):
    dx, m, r, pk, kind = isl
    return line_x(m) + dx, m


class Seas:
    def __init__(self, sc, fbm):
        self.sc = sc
        self.fbm = fbm
        self.rnd = random.Random(2024)
        self.nx = (XR - XL) // C
        self.nz = (ZN - ZS) // C
        self.H = [[0.0] * self.nz for _ in range(self.nx)]
        self.TOP = [[""] * self.nz for _ in range(self.nx)]
        self.STY = [[""] * self.nz for _ in range(self.nx)]

    # -------------------------------------------------------------- shape
    def zone_index(self, m):
        return max(0, min(4, int(m // 200)))

    def seabed(self, x, m):
        depths = [-9, -12, -18, -26, -30]
        w = []
        for i, (_, a, b) in enumerate(ZONES):
            lo = smooth(a - 30, a + 30, m) if i > 0 else 1.0
            hi = 1 - smooth(b - 30, b + 30, m) if i < 4 else 1.0
            w.append(max(0.0, lo * hi))
        tot = sum(w) or 1
        h = sum(d * k for d, k in zip(depths, w)) / tot
        n = self.fbm(x / 46.0 + 31, m / 46.0)
        h += 2.6 * n
        if 380 < m < 640:  # rocky shoals among the wrecks
            h += 5 * max(0.0, self.fbm(x / 22.0, m / 22.0 + 9)) * smooth(380, 440, m) * (1 - smooth(580, 640, m))
        d = math.hypot(x - WHIRL[0], m - WHIRL[1])
        if d < WHIRL_R * 1.2:  # the maelstrom digs a funnel into the sea floor
            h -= 34 * max(0.0, 1 - d / (WHIRL_R * 1.2)) ** 1.4
        zi = self.zone_index(m)
        style = ["reef", "reef", "grave", "fog", "eye"][zi]
        top = ["seasand", "seasand2", "searock", "seadark", "seadeep"][zi]
        if zi == 0 and n > 0.28:
            top = "coralbed"
        return h, top, style

    def island(self, x, m):
        best, kind_best = -999.0, ""
        for isl in ISLANDS:
            cx, cm = island_centre(isl)
            dx, _, r, pk, kind = isl
            d = math.hypot(x - cx, m - cm) / r
            if d > 1.9:
                continue
            n = self.fbm(x / 18.0 + cm, m / 18.0)
            if kind == "cliff":
                h = pk * (1 - smooth(0.72, 1.0, d)) + 3 * n * (1 - smooth(0.6, 1, d))
                # a cove bites into the cliff on the side facing the flight line
                toward = math.copysign(1, -dx)
                lx = (x - cx) * toward
                if lx > 0 and abs(m - cm) < r * 0.32 * (lx / r + 0.4) and d > 0.35:
                    h = min(h, 2 if d < 0.48 else -10)
                if d > 1:
                    h = min(h, -(d - 1) * 16)
            else:
                h = pk * (1 - d * d) + 1.5 * n if d < 1 else (1 - d * d) * 7
            if h > best:
                best, kind_best = h, kind
        return best, kind_best

    def height(self, x, m):
        h, top, style = self.seabed(x, m)
        ih, kind = self.island(x, m)
        if ih > h:
            h = ih
            if h > 3.2 and kind in ("palm", "portal"):
                top, style = ("isgrass" if self.fbm(x / 9, m / 9) > -0.1 else "isgrass2"), "grass"
            elif h > 3.2 and kind == "cliff":
                top, style = "isgrass", "cliff"
            elif h > 3.2 and kind == "rock":
                top, style = "searock", "rock"
            elif h > -1.5:
                top, style = ("beach" if h > 0.5 else "beach2"), "beach"
            else:
                top = "seasand"
        return h, top, style

    def build_grid(self):
        for i in range(self.nx):
            for j in range(self.nz):
                x = XL + i * C + C / 2
                z = ZS + j * C + C / 2
                m = -z
                h, top, sty = self.height(x, m)
                step = 4 if sty == "cliff" and h > 8 else S
                self.H[i][j] = max(FLOOR + S, round(h / step) * step)
                self.TOP[i][j] = top
                self.STY[i][j] = sty
        # coarser cells far from the flight line: they are only ever seen from a distance
        for i in range(self.nx):
            for j in range(self.nz):
                x = XL + i * C + C / 2
                m = -(ZS + j * C + C / 2)
                d = abs(x - line_x(m))
                # the sea floor is seen through the waves: it coarsens sooner than the islands
                wet = self.H[i][j] < -4
                b = 4 if d > (150 if wet else 210) else (2 if d > (56 if wet else 110) else 1)
                if b > 1:
                    i0, j0 = i - i % b, j - j % b
                    self.H[i][j], self.TOP[i][j], self.STY[i][j] = self.H[i0][j0], self.TOP[i0][j0], self.STY[i0][j0]

    def ground(self, x, z):
        i, j = int((x - XL) // C), int((z - ZS) // C)
        i = max(0, min(self.nx - 1, i))
        j = max(0, min(self.nz - 1, j))
        return self.H[i][j]

    def top(self, x, z):
        i, j = int((x - XL) // C), int((z - ZS) // C)
        i = max(0, min(self.nx - 1, i))
        j = max(0, min(self.nz - 1, j))
        return self.TOP[i][j]

    # -------------------------------------------------------------- voxels
    def voxelize(self):
        vox = {}
        for i in range(self.nx):
            for j in range(self.nz):
                top = self.H[i][j]
                kt = int(top // S)
                low = kt
                for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    ii, jj = i + di, j + dj
                    if 0 <= ii < self.nx and 0 <= jj < self.nz:
                        low = min(low, int(self.H[ii][jj] // S))
                    else:
                        low = min(low, kt - 2)
                low = max(low + 1, FLOOR // S) if low < kt else kt
                m = -(ZS + j * C + C / 2)
                zone = ZONES[self.zone_index(min(max(m, 0), 999))][0]
                strata = SIDES.get(self.STY[i][j], SIDES["reef"])
                for k in range(low, kt + 1):
                    key = self.TOP[i][j] if k == kt else strata[(k // 3) % len(strata)]
                    vox[(i, k, j)] = (key, zone)
        return vox

    def greedy(self, vox):
        done = set()
        n = 0
        for st in sorted(vox, key=lambda p: (p[1], p[2], p[0])):
            if st in done:
                continue
            key = vox[st]
            i0, k0, j0 = st
            i1, j1, k1 = i0, j0, k0

            def ok(p):
                return p not in done and vox.get(p) == key

            while ok((i1 + 1, k0, j0)):
                i1 += 1
            while all(ok((i, k0, j1 + 1)) for i in range(i0, i1 + 1)):
                j1 += 1
            while all(ok((i, k1 + 1, j)) for i in range(i0, i1 + 1) for j in range(j0, j1 + 1)):
                k1 += 1
            for i in range(i0, i1 + 1):
                for j in range(j0, j1 + 1):
                    for k in range(k0, k1 + 1):
                        done.add((i, k, j))
            pal, zone = key
            self.sc.box(XL + i0 * C, XL + (i1 + 1) * C, (k0 - 1) * S, k1 * S, ZS + j0 * C, ZS + (j1 + 1) * C,
                        pal, "Seas/Terrain/" + zone)
            n += 1
        return n

    # -------------------------------------------------------------- dressing
    def prop(self, name, x, z, y=None, yaw=None, scale=1.0, zone=None):
        m = -z
        zn = zone or ZONES[self.zone_index(min(max(m, 0), 999))][0]
        self.sc.prop(name, x, self.ground(x, z) if y is None else y, z, yaw=yaw, scale=scale, group="Seas/Props/" + zn)

    def scatter(self, names, m0, m1, count, dmin, dmax, want=None, under=True, scale=(0.9, 1.3)):
        r = self.rnd
        placed = 0
        tries = 0
        while placed < count and tries < count * 30:
            tries += 1
            m = r.uniform(m0, m1)
            dx = r.choice((-1, 1)) * r.uniform(dmin, dmax)
            x, z = line_x(m) + dx, -m
            g = self.ground(x, z)
            if under and g > -3:
                continue
            if not under and g < 1:
                continue
            if want and self.top(x, z) not in want:
                continue
            self.prop(r.choice(names), x, z, scale=round(r.uniform(*scale), 2))
            placed += 1
        return placed

    def dress(self):
        sc, r = self.sc, self.rnd
        # ---- the sea portal: a giant coral ship's wheel on its own little island, facing the course
        px = line_x(0)
        gy = self.ground(px, 6)
        self.prop("SeaPortal", px, 4, y=gy + 2, yaw=0, scale=1.0, zone="CoralReef")
        sc.marker("SeasPortal", px, gy + 2 + 24, 4)
        sc.marker("SeasStart", px, gy + 2 + 24, -6)
        for (dx, dz, nm) in ((-26, 18, "Palm14"), (24, 22, "Palm17"), (-16, 36, "Palm11"), (30, 40, "Palm14"),
                             (12, 30, "Barrel"), (16, 32, "Barrel"), (-10, 26, "ChestOpen")):
            self.prop(nm, px + dx, dz)
        self.prop("Dock", px + 34, 6, y=-6, yaw=90)
        self.prop("Rowboat", px + 44, 12, y=-0.2, yaw=40)
        # ---- islands get palms, beaches, treasure
        for isl in ISLANDS:
            cx, cm = island_centre(isl)
            dx, _, rad, pk, kind = isl
            if kind == "palm":
                for _ in range(max(2, int(rad / 7))):
                    a, d = r.uniform(0, 6.283), r.uniform(0, rad * 0.55)
                    x, z = cx + math.cos(a) * d, -(cm + math.sin(a) * d)
                    if self.ground(x, z) > 2:
                        self.prop(r.choice(("Palm11", "Palm14", "Palm17")), x, z)
                for _ in range(2):
                    a = r.uniform(0, 6.283)
                    x, z = cx + math.cos(a) * rad * 0.82, -(cm + math.sin(a) * rad * 0.82)
                    if self.ground(x, z) >= 0:
                        self.prop(r.choice(("Starfish", "Shell1", "Shell2", "Barrel")), x, z)
            elif kind == "rock":
                self.prop("StormRock20", cx, -cm, scale=0.8 + pk / 10)
        # ---- Coral Reef: colourful coral gardens close under the surface, buoys and fish
        coral = ["CoralFanPink", "CoralFanPurple", "CoralBrainOrange", "CoralBrainYellow", "CoralTubeTeal",
                 "CoralTubeRed", "Seaweed10"]
        self.scatter(coral, 10, 230, 80, 8, 130, scale=(1.3, 2.4))
        self.scatter(["Seaweed10", "Seaweed16"], 10, 420, 30, 10, 140, scale=(1.2, 1.8))
        for k, m in enumerate((60, 140, 220)):
            self.prop("Buoy", line_x(m) + (34 if k % 2 else -34), -m, y=-1.2, scale=1.4)
        # ---- Treasure Cove: the cliff fort, a waterfall into the cove, a galleon at anchor, treasure
        cl = ISLANDS[5]
        ccx, ccm = island_centre(cl)
        # the cliff island lies left of the line; the fort on its rim faces the course (+x), either
        # side of the cove
        def edge(dm):
            """x of the cliff's rim toward the line at ccm + dm (last cell still on the plateau)."""
            z = -(ccm + dm)
            hi = self.ground(ccx, z)
            x = ccx
            while self.ground(x + 4, z) > hi - 8 and x < ccx + 90:
                x += 4
            return x, self.ground(x, z)

        for dm, nm, scl in ((-40, "FortTower", 1.1), (44, "FortTower", 1.0)):
            ex, _ = edge(dm)
            self.prop(nm, ex - 8, -(ccm + dm), yaw=0, scale=scl)
        for dm in (-28, 32):
            ex, _ = edge(dm)
            self.prop("FortWall", ex - 2, -(ccm + dm), yaw=90)
            for k in (-6, 6):
                self.prop("Cannon", ex - 1, -(ccm + dm + k), yaw=-90)
        for dm, w in ((58, 10), (-56, 7)):
            ex, ey = edge(dm)
            sc.effect("waterfall", ex + 2, ey, -(ccm + dm), height=ey + 1, width=w, yaw=90, group="Seas/Effects")
        cove_x = ccx + 28
        for (dx, dz, nm) in ((0, 0, "ChestOpen"), (6, 4, "GoldPile1"), (-4, -6, "GoldPile2"), (8, -8, "Barrel"),
                             (10, -4, "Barrel"), (-6, 8, "Chest"), (2, 12, "Palm11")):
            x, z = cove_x + dx, -(ccm + dz)
            if self.ground(x, z) > -1:
                self.prop(nm, x, z)
        self.prop("Galleon", line_x(312) - 62, -312, y=-3.5, yaw=160, scale=1.2)
        sc.marker("SeasGalleon", line_x(312) - 62, 10, -312)
        self.prop("Dock", cove_x + 6, -(ccm - 22), y=-6, yaw=90)
        isl = ISLANDS[6]
        icx, icm = island_centre(isl)
        for (dx, dz, nm) in ((0, 0, "ChestOpen"), (5, 3, "GoldPile1"), (-6, 4, "Barrel"), (-3, -7, "Cannon")):
            self.prop(nm, icx + dx, -(icm + dz))
        # treasure lost on the sea floor
        self.scatter(["Chest", "GoldPile2", "Barrel", "ChestOpen"], 200, 420, 18, 12, 120)
        # ---- Shipwreck Graveyard: broken hulls, masts out of the water, sunken ruins, a lighthouse
        for (m, dx, yaw, nm, sc_) in ((430, -40, 30, "WreckBow", 1.3), (470, 52, -50, "Shipwreck", 1.4),
                                      (520, -70, 110, "WreckBow", 1.6), (556, 30, 200, "Shipwreck", 1.2),
                                      (590, -24, -20, "WreckBow", 1.1), (500, 130, 70, "Shipwreck", 1.6)):
            x = line_x(m) + dx
            self.prop(nm, x, -m, yaw=yaw, scale=sc_)
        for k in range(9):
            m = 410 + k * 21 + r.uniform(-6, 6)
            dx = r.choice((-1, 1)) * r.uniform(18, 110)
            self.prop(r.choice(("BrokenMast1", "BrokenMast2")), line_x(m) + dx, -m, scale=1.4)
        for (m, dx, nm) in ((448, 24, "RuinPillar12"), (462, 36, "RuinPillar16"), (486, -30, "RuinArch"),
                            (540, -48, "SunkenStatue"), (566, 60, "RuinPillar12"), (600, -60, "RuinPillar16")):
            self.prop(nm, line_x(m) + dx, -m, scale=1.4)
        lh = ISLANDS[9]
        lx, lm = island_centre(lh)
        self.prop("Lighthouse", lx, -lm, scale=1.1)
        sc.marker("SeasLighthouse", lx, self.ground(lx, -lm) + 34, -lm)
        self.scatter(["Barrel", "Seaweed10", "Seaweed16"], 400, 620, 24, 10, 140)
        # ---- Fog Sea: sea stacks, a ghost ship, lanterns in the mist
        for k in range(16):
            m = 610 + k * 12 + r.uniform(-4, 4)
            dx = r.choice((-1, 1)) * r.uniform(36, 230)
            self.prop(r.choice(("SeaStack18", "SeaStack26", "StormRock30")), line_x(m) + dx, -m, scale=round(r.uniform(1.6, 2.6), 2))
        self.prop("GhostShip", line_x(710) + 58, -710, y=-2.5, yaw=200, scale=1.3)
        sc.marker("SeasGhostShip", line_x(710) + 58, 12, -710)
        for k in range(7):
            m = 620 + k * 26
            dx = (1 if k % 2 else -1) * r.uniform(22, 44)
            x = line_x(m) + dx
            g = self.ground(x, -m)
            self.prop("GhostLantern", x, -m, y=max(g, -1.5), scale=1.6)
            sc.effect("ghost_light", x + 2, max(g, -1.5) + 18, -m, group="Seas/Effects")
        sc.effect("fog_bank", line_x(700), 14, -700, size=420, group="Seas/Effects")
        # ---- Eye of the Maelstrom: a ring of storm rocks, the whirlpool, the storm, the Barrier
        for k in range(16):
            a = k / 16 * 2 * math.pi + r.uniform(-0.1, 0.1)
            rr = WHIRL_R + r.uniform(4, 40)
            x, m = WHIRL[0] + math.cos(a) * rr, WHIRL[1] + math.sin(a) * rr * 0.8
            if abs(x - line_x(m)) < 30:
                continue
            self.prop(r.choice(("StormRock20", "StormRock30")), x, -m, scale=round(r.uniform(1.5, 2.6), 2))
        sc.effect("whirlpool", WHIRL[0], 0.3, -WHIRL[1], radius=WHIRL_R * 0.92, group="Seas/Effects")
        sc.marker("SeasWhirlpool", WHIRL[0], 0.3, -WHIRL[1], radius=WHIRL_R * 0.92)
        sc.effect("storm", WHIRL[0], 150, -WHIRL[1], size=520, group="Seas/Effects")
        sc.marker("SeasStorm", WHIRL[0], 150, -WHIRL[1])
        for x in range(XL + 30, XR - 20, 56):
            sc.effect("waterspout", x + r.uniform(-8, 8), 0, -LENGTH - r.uniform(0, 14), height=r.uniform(120, 170), group="Seas/Effects")
        sc.marker("SeasBarrier", SX, 90, -LENGTH, width=XR - XL, height=180)
        # ---- living sea: where the course spawns its ambient animals (client side)
        for k in range(10):
            m = 20 + k * 58
            sc.marker("SeasLife", line_x(m) + r.uniform(-50, 50), -6, -m, kind="Reeffin")
        for k in range(5):
            m = 420 + k * 70
            sc.marker("SeasLife", line_x(m) + r.uniform(-60, 60), -10, -m, kind="Gloomray")
        for isl in ISLANDS[1:8]:
            cx, cm = island_centre(isl)
            sc.marker("SeasLife", cx, 26, -cm, kind="Parrobit")

    def water(self):
        """Deep terrain water over the whole course, in tiles."""
        out = []
        for x in range(XL, XR, 240):
            for z in range(ZS, ZN, 240):
                out.append([x + 120, FLOOR / 2, z + 120, 240, -FLOOR, 240])
        return out

    def profile(self):
        prof = []
        for m in range(0, 1101, 5):
            x = line_x(m)
            g = -60
            for dx in (-8, -4, 0, 4, 8):
                for dz in (-4, 0, 4):
                    g = max(g, self.ground(x + dx, -m + dz))
            land = self.ground(x, -m)
            prof.append((m, round(x, 2), g, land, 1 if land < 0 else 0))
        return prof

    def build(self):
        self.build_grid()
        vox = self.voxelize()
        n = self.greedy(vox)
        self.dress()
        return n
