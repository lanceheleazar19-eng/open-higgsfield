"""World generator v0.2: the lobby island and the Primordial Isle course, in Roblox studs.

No road: the capsule flies over real terrain. The course runs along -Z from the portal (z = 0) to the
Barrier (z = -1000); 1 metre of flight = 1 stud. Landmarks follow the ChatGPT map and lobby references
(referencias-visuales/05 and 06): layered cliffs, waterfalls into the sea, a smoking cone volcano with
lava flows, a giant fossil, purple crystals in the Origin Crater, and a round lobby on a cliff island
with 8 fenced plots, the Training Zone, the Capsule Lab and the leaderboards.

Output:
  build/world.json                      scene for tools/world/build_place.luau (Lune)
  src/shared/Generated/CourseData.luau  flight profile, water regions and lobby layout for the scripts

Usage: python3 tools/world/worldgen.py
"""

from __future__ import annotations

import json
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "voxel"))

from vox import coarse, hex_rgb  # noqa: E402
import worldprops  # noqa: E402
import seaprops  # noqa: E402
import seas  # noqa: E402

C = 4  # horizontal cell size (studs)
S = 2  # vertical step (studs)
X0, X1 = -320, 320
Z0, Z1 = -1240, 312
SEA = 0
LOBBY_Y = 24
BARRIER_M = 1000

# ------------------------------------------------------------------ noise
_perm = list(range(256))
random.Random(1337).shuffle(_perm)
_perm += _perm
_grad = [(math.cos(a), math.sin(a)) for a in [i * 2 * math.pi / 16 for i in range(16)]]


def _fade(t):
    return t * t * t * (t * (t * 6 - 15) + 10)


def perlin(x, y):
    xi, yi = math.floor(x), math.floor(y)
    xf, yf = x - xi, y - yi
    xi &= 255
    yi &= 255

    def g(ix, iy, dx, dy):
        gx, gy = _grad[_perm[ix + _perm[iy]] & 15]
        return gx * dx + gy * dy

    u, v = _fade(xf), _fade(yf)
    n00 = g(xi, yi, xf, yf)
    n10 = g(xi + 1, yi, xf - 1, yf)
    n01 = g(xi, yi + 1, xf, yf - 1)
    n11 = g(xi + 1, yi + 1, xf - 1, yf - 1)
    a = n00 + u * (n10 - n00)
    b = n01 + u * (n11 - n01)
    return (a + v * (b - a)) * 1.414


def fbm(x, y, oct=4):
    s, a, f, norm = 0.0, 1.0, 1.0, 0.0
    for _ in range(oct):
        s += a * perlin(x * f, y * f)
        norm += a
        a *= 0.5
        f *= 2.03
    return s / norm


def smooth(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def q(h, step=S):
    return math.floor(h / step + 0.5) * step


# ------------------------------------------------------------------ palette
PAL = {
    # key: (hex, material, transparency)
    "grass": ("#5CD63A", "Plastic", 0),
    "grass2": ("#4BC22E", "Plastic", 0),
    "grass3": ("#72E24A", "Plastic", 0),
    "jgrass": ("#3DB238", "Plastic", 0),
    "jgrass2": ("#4CC744", "Plastic", 0),
    "moss": ("#52C23E", "Plastic", 0),
    "sand": ("#FFDF86", "Plastic", 0),
    "sand2": ("#F7CC6A", "Plastic", 0),
    "wetsand": ("#E6B65E", "Plastic", 0),
    "seafloor": ("#E0C27A", "Plastic", 0),
    "dirt": ("#9C6030", "Plastic", 0),
    "stone": ("#8F9AAB", "Plastic", 0),
    "stone2": ("#7A869A", "Plastic", 0),
    "stone3": ("#A9B3C2", "Plastic", 0),
    "cliff": ("#C08A52", "Plastic", 0),
    "cliff2": ("#A87440", "Plastic", 0),
    "basalt": ("#4F4760", "Plastic", 0),
    "basalt2": ("#3F3950", "Plastic", 0),
    "ash": ("#7A6560", "Plastic", 0),
    "ash2": ("#685654", "Plastic", 0),
    "redrock": ("#8E3B2A", "Plastic", 0),
    "lava": ("#FF6A12", "Neon", 0),
    "lava2": ("#FFB02E", "Neon", 0),
    "crust": ("#3A2A26", "Plastic", 0),
    "cfloor": ("#4E3F6E", "Plastic", 0),
    "cfloor2": ("#5C4A80", "Plastic", 0),
    "ccrack": ("#C77DFF", "Neon", 0),
    "crim": ("#7E6EA0", "Plastic", 0),
    "mount": ("#8C97AA", "Plastic", 0),
    "mount2": ("#737E92", "Plastic", 0),
    "mgrass": ("#4FB844", "Plastic", 0),
    "snow": ("#F4F8FF", "Plastic", 0),
    # lobby
    "tile": ("#E6D8C2", "Plastic", 0),
    "tile2": ("#CDBBA2", "Plastic", 0),
    "tile3": ("#B09C84", "Plastic", 0),
    "path": ("#E8CE9A", "Plastic", 0),
    "path2": ("#DABF88", "Plastic", 0),
    "kerb": ("#BFA073", "Plastic", 0),
    "arena": ("#F0D292", "Plastic", 0),
    "arena2": ("#E2BC78", "Plastic", 0),
    "gold": ("#FFC93C", "Neon", 0),
    "cyan": ("#39E6FF", "Neon", 0),
    "lawn": ("#72E24A", "Plastic", 0),
    "lawn2": ("#5CD63A", "Plastic", 0),
    "gymline": ("#FF9F1C", "Neon", 0),
    "wood": ("#A0703F", "Plastic", 0),
    "woodd": ("#7A5230", "Plastic", 0),
    "water": ("#5FD3F0", "Glass", 0.35),
    "pondbed": ("#2F7FA8", "Plastic", 0),
    "straw": ("#F2C14E", "Plastic", 0),
    "straw2": ("#DDA83A", "Plastic", 0),
    "leafy": ("#3FBF3F", "Plastic", 0),
    "berry": ("#E8384F", "Plastic", 0),
    "fall": ("#BFF3FF", "Glass", 0.25),
    "fallfoam": ("#F2FCFF", "Neon", 0.35),
    "invis": ("#FFFFFF", "SmoothPlastic", 1),
    "dais": ("#A0AABB", "Plastic", 0),
    "dais2": ("#7E8AA0", "Plastic", 0),
    # v0.4.1 Throw Zone
    "throwA": ("#FF8C1A", "Plastic", 0),
    "throwB": ("#FFD23A", "Plastic", 0),
    "throwEdge": ("#FFF27A", "Neon", 0),
    "throwArrow": ("#FFFFFF", "Neon", 0),
    "throwPost": ("#E0561C", "Plastic", 0),
}


class Scene:
    def __init__(self):
        self.pal_keys: list[str] = []
        self.boxes: list[list] = []  # [cx,cy,cz,sx,sy,sz,pal,group,flags]
        self.props: list[list] = []  # [name,x,y,z,yaw,scale,group]
        self.markers: list[dict] = []
        self.fx: list[dict] = []
        self.signs: list[dict] = []
        self.water: list[list] = []  # terrain water regions [cx,cy,cz,sx,sy,sz]
        self.groups: list[str] = []
        self.rnd = random.Random(7)

    def pal(self, key):
        if key not in self.pal_keys:
            self.pal_keys.append(key)
        return self.pal_keys.index(key)

    def group(self, name):
        if name not in self.groups:
            self.groups.append(name)
        return self.groups.index(name)

    def box(self, x0, x1, y0, y1, z0, z1, key, group, collide=True):
        x0, x1 = min(x0, x1), max(x0, x1)
        y0, y1 = min(y0, y1), max(y0, y1)
        z0, z1 = min(z0, z1), max(z0, z1)
        self.boxes.append([
            round((x0 + x1) / 2, 3), round((y0 + y1) / 2, 3), round((z0 + z1) / 2, 3),
            round(x1 - x0, 3), round(y1 - y0, 3), round(z1 - z0, 3),
            self.pal(key), self.group(group), 1 if collide else 0,
        ])

    def prop(self, name, x, y, z, yaw=None, scale=1.0, group="Props"):
        if yaw is None:
            yaw = self.rnd.choice((0, 90, 180, 270)) + self.rnd.uniform(-12, 12)
        self.props.append([name, round(x, 2), round(y, 2), round(z, 2), round(yaw, 1), scale, self.group(group)])

    def marker(self, name, x, y, z, yaw=0.0, **attrs):
        self.markers.append({"name": name, "pos": [round(x, 2), round(y, 2), round(z, 2)], "yaw": yaw, "attrs": attrs})

    def effect(self, kind, x, y, z, **kw):
        self.fx.append({"kind": kind, "pos": [round(x, 2), round(y, 2), round(z, 2)], **kw})

    def sign(self, text, x, y, z, yaw, w, h, color="#FFFFFF", key=None, bg=None, group="Signs", face="Front", double=False):
        self.signs.append({
            "text": text, "key": key, "pos": [x, y, z], "yaw": yaw, "w": w, "h": h, "color": color,
            "bg": bg, "group": group, "double": double,
        })


SC = Scene()


# ------------------------------------------------------------------ course shape
def path_x(m: float) -> float:
    return 14 * math.sin((m - 40) / 110) * smooth(40, 140, m)


ZONES = [("AmberBeach", 0, 200), ("FernJungle", 200, 400), ("SteamRiver", 400, 600),
         ("VolcanoSlopes", 600, 800), ("OriginCrater", 800, 1000)]


def zone_weights(m):
    """Soft zone membership (blend over +-30 m)."""
    w = []
    for _, a, b in ZONES:
        lo = smooth(a - 30, a + 30, m) if a > 0 else 1.0
        hi = 1 - smooth(b - 30, b + 30, m) if b < 1000 else 1.0
        w.append(max(0.0, lo * hi))
    s = sum(w) or 1
    return [x / s for x in w]


VOLC = (238.0, 748.0)  # x, m
VOLC_R, VOLC_H = 175.0, 196.0
NOTCH = math.atan2(690 - VOLC[1], -270 - VOLC[0])  # the rim breach points toward the course
CRATER = (0.0, 905.0)
CRATER_R = 86.0
RIVER_MX = -176  # x where the upper river falls off the plateau


def river_m(x):
    return 482 + 16 * math.sin(x / 55.0)


def lava_path():
    """From the crater breach, winding down a gully of the volcano, across the course, into the western sea."""
    pts = []
    for r in range(34, 190, 4):
        th = NOTCH + 0.22 * math.sin(r / 22)
        pts.append((VOLC[0] + r * math.cos(th), VOLC[1] + r * math.sin(th)))
    sx, sm = pts[-1]
    for t in range(1, 41):
        u = t / 40
        x = lerp(sx, -300, u)
        m = lerp(sm, 676, u) + 9 * math.sin(u * 9)
        pts.append((x, m))
    return pts


LAVA = lava_path()


def dist_to_lava(x, m):
    best = 1e9
    for (ax, am), (bx, bm) in zip(LAVA, LAVA[1:]):
        vx, vm = bx - ax, bm - am
        t = max(0, min(1, ((x - ax) * vx + (m - am) * vm) / (vx * vx + vm * vm)))
        d = math.hypot(x - (ax + vx * t), m - (am + vm * t))
        best = min(best, d)
    return best


def _cone(x, m, cx, cm, R, Hh, p, wob=0.0, seed=0.0):
    dx, dm = x - cx, m - cm
    r = math.hypot(dx, dm)
    th = math.atan2(dm, dx)
    r *= 1 + wob * (math.sin(4 * th + seed) * 0.6 + math.sin(9 * th + 2 * seed) * 0.4) + 0.08 * fbm(x * 0.02 + seed, m * 0.02, 3)
    if r >= R:
        return 0.0
    return Hh * (1 - r / R) ** p


VOLC_TOP = 0.0


def volcano_h(x, m):
    """An irregular volcanic massif, not a pyramid: a concave main cone with a steep summit and a
    jagged, breached crater, plus two lower shoulder cones."""
    dx, dm = x - VOLC[0], m - VOLC[1]
    r = math.hypot(dx, dm)
    if r > 260:
        return None
    th = math.atan2(dm, dx)
    main = _cone(x, m, VOLC[0], VOLC[1], 185, 172, 1.9, wob=0.16, seed=0.7)
    if r < 75:
        main += 46 * (1 - r / 75) ** 1.3
    sa = _cone(x, m, VOLC[0] + 78, VOLC[1] + 64, 115, 112, 1.7, wob=0.12, seed=2.1)
    sb = _cone(x, m, VOLC[0] - 30, VOLC[1] - 96, 95, 74, 1.6, wob=0.12, seed=4.4)
    h = max(main, sa, sb)
    if h < 3:
        return None
    # radial gullies and ridges
    h -= 7 * max(0.0, math.sin(7 * th + 0.5)) * smooth(45, 130, r) * smooth(185, 120, r)
    # jagged crater with a breach toward the course
    cr = 34 + 5 * math.sin(5 * th + 1) + 3 * math.sin(11 * th)
    if r < cr + 6:
        rim = h
        depth = 44 * (1 - (r / (cr + 6)) ** 2)
        h = rim - depth
    ang = abs((th - NOTCH + math.pi) % (2 * math.pi) - math.pi)
    if ang < 0.3 and r < 70:
        h -= 20 * (1 - ang / 0.3) * smooth(72, 26, r)
    return h


def course_h(x, m):
    """Returns (height, top paint, side style, flags) for a course cell centre."""
    w = zone_weights(m)
    ax = abs(x)
    # coast and the two ends of the island
    coast = 222 + 30 * fbm(m * 0.007, 3.1)
    m0 = 30 + 8 * fbm(x * 0.03, 9.2)
    m1 = 1022 + 10 * fbm(x * 0.02, 4.4)
    din = min(coast - ax, (m - m0) * 1.4, (m1 - m) * 1.4)

    n1 = fbm(x * 0.018, m * 0.018)
    n2 = fbm(x * 0.05 + 40, m * 0.05)
    base = (
        w[0] * (3 + 3 * smooth(30, 200, m) + 2.5 * n2)
        + w[1] * (10 + 7 * n1 + 2 * n2)
        + w[2] * (17 + 4 * n1)
        + w[3] * (18 + 5 * n1 + 2 * n2)
        + w[4] * (15 + 3 * n1)
    )
    # side ridges frame the flight like a valley (terraced cliffs, like the reference)
    amp = w[0] * 16 + w[1] * 42 + w[2] * 48 + w[3] * 30 + w[4] * 26
    band = smooth(68, 140, ax) * (1 - smooth(176, 214, ax))
    ridge = amp * band * (0.65 + 0.55 * fbm(x * 0.025 + 7, m * 0.025 - 3, 3))
    if ridge > 0:
        ridge = math.floor(ridge / 6) * 6
    h = base + ridge
    top = "grass"
    style = "grass"
    flags = ""

    zi = max(range(5), key=lambda i: w[i])
    if zi == 0:
        top = chk(x, m, "sand", "sand2")
        style = "sand"
        if ridge > 6:
            top, style = "moss", "cliff"
    elif zi == 1:
        top = chk(x, m, "jgrass", "jgrass2")
        style = "grass"
    elif zi == 2:
        top = chk(x, m, "grass", "grass2")
        style = "stone"
    elif zi == 3:
        top = chk(x, m, "ash", "ash2")
        style = "basalt"
        if ridge > 10:
            top = "basalt"
    else:
        top = "grass2" if n2 > 0.1 else "cfloor2"
        style = "crater"

    # upper plateau of the Steam River (west), the source of the big waterfall
    if w[2] > 0.3 and x < -150:
        plat = 56 + 4 * fbm(x * 0.05, m * 0.05)
        h = max(h, lerp(h, plat, smooth(-150, -170, x) * w[2]))
        style = "stone"
    # river: a canyon from the western waterfall to the eastern sea
    rm = river_m(x)
    dr = abs(m - rm)
    if x > RIVER_MX and w[2] > 0.2:
        wid = 15 + 5 * smooth(120, 220, x)
        if dr < wid:
            h, top, style = -4, "seafloor", "stone"
            flags = "river"
        elif dr < wid + 7:
            h = min(h, lerp(-4, h, (dr - wid) / 7))
            if h < 3:
                top = "wetsand"
    elif x <= RIVER_MX and w[2] > 0.2 and dr < 11:
        h, top = 44, "seafloor"
        flags = "upriver"

    # volcano
    vh = volcano_h(x, m)
    if vh is not None and vh + 12 > h:
        h = max(h, vh + 12)
        r = math.hypot(x - VOLC[0], m - VOLC[1])
        style = "volcano"
        top = "ash2" if n2 > 0 else "basalt"
        if h > 150:
            top = "redrock"
        if r < 30:
            top = "lava"
    # lava river
    if w[3] > 0.25 or vh is not None:
        dl = dist_to_lava(x, m)
        if dl < 5:
            h = h - 2
            top = "lava" if dl < 3.2 else "crust"
            flags = "lava"
        elif dl < 8 and top not in ("lava",):
            top = "crust"

    # Origin Crater
    rc = math.hypot(x - CRATER[0], m - CRATER[1])
    if w[4] > 0.2:
        rim = 24 * math.exp(-(((rc - CRATER_R) / 15) ** 2)) * w[4]
        h += rim
        if rc < CRATER_R - 10:
            h = lerp(h, 5, smooth(CRATER_R - 10, CRATER_R - 26, rc) * w[4])
            top = "cfloor" if n2 > -0.25 else "cfloor2"
            style = "crater"
            crack = abs(fbm(x * 0.022 + 11, m * 0.022 - 5, 2))
            if crack < 0.03 and rc < CRATER_R - 18:
                top = "ccrack"
        elif rim > 8:
            top = "crim" if n2 > 0 else "moss"
            style = "crater"

    # shoreline
    if din < 40:
        k = smooth(0, 40 if zi == 0 else 18, din)
        h = lerp(-5, h, k)
        if h < 2.5 and top not in ("lava", "crust", "ccrack"):
            top = "wetsand" if h > -1 else "seafloor"
            if style not in ("volcano",):
                style = "sand"
    if din < 0:
        h = -4 if din > -12 else -8
        top, style = "seafloor", "sand"
    return h, top, style, flags


# ------------------------------------------------------------------ lobby island
LOBBY_C = (0.0, 150.0)
LOBBY_RX, LOBBY_RZ = 186.0, 152.0
PORTAL = (0.0, 30.0)
THROW_ZONE = (-44, 44, 62, 90)  # x0, x1, z0, z1 of the shared launch area
PLOT_X = 118
PLOT_Z = [70, 122, 174, 226]
PLOT_SIZE = 44
PONDS = [(-80, 36), (80, 36)]


def lobby_din(x, z):
    dx, dz = (x - LOBBY_C[0]) / LOBBY_RX, (z - LOBBY_C[1]) / LOBBY_RZ
    r = math.hypot(dx, dz)
    th = math.atan2(dz, dx)
    wob = 0.045 * math.sin(6 * th + 0.4) + 0.03 * math.sin(13 * th) + 0.03 * fbm(x * 0.03, z * 0.03, 2)
    return (1 + wob - r) * min(LOBBY_RX, LOBBY_RZ)


def chk(x, z, a, b, size=12):
    """checkerboard of two palette keys (size studs per square)"""
    return a if (int(math.floor(x / size)) + int(math.floor(z / size))) % 2 == 0 else b


def lobby_h(x, z):
    din = lobby_din(x, z)
    if din > 0:
        h = LOBBY_Y
        top = chk(x, z, "grass3", "grass")
        # ponds and the streams that feed the two lobby waterfalls
        for (px, pz) in PONDS:
            if math.hypot(x - px, z - pz) < 8:
                return 20, "seafloor", "lobby", "pond"
            sx = -1 if px < 0 else 1
            if abs(z - pz) < 3 and sx * (x - px) > 0 and din > -1:
                return 21, "seafloor", "lobby", "stream"
        return h, top, "lobby", ""
    # rocky ledges below the rim, then the sea
    if din > -14:
        ledge = 10 + 6 * fbm(x * 0.05, z * 0.05)
        if din > -6:
            return q(lerp(ledge, LOBBY_Y, smooth(-6, 0, din))), "moss", "lobby", ""
        return q(ledge), "moss" if ledge > 8 else "wetsand", "lobby", ""
    return max(-12, -5 + (din + 14) * 0.1), "seafloor", "sand", ""


# ------------------------------------------------------------------ heightmap and voxels
NX = (X1 - X0) // C
NZ = (Z1 - Z0) // C
H = [[0] * NZ for _ in range(NX)]
TOP = [[""] * NZ for _ in range(NX)]
STYLE = [[""] * NZ for _ in range(NX)]
FLAG = [[""] * NZ for _ in range(NX)]


def cell_center(i, j):
    return X0 + i * C + C / 2, Z0 + j * C + C / 2


def ij(x, z):
    return int((x - X0) // C), int((z - Z0) // C)


def region_of(z):
    if z >= 0:
        return "Lobby"
    m = -z
    if m >= 1000:
        return "Beyond"
    return ZONES[min(4, int(m // 200))][0]


def build_heightmap():
    for i in range(NX):
        for j in range(NZ):
            x, z = cell_center(i, j)
            if z > -6:
                h, top, style, fl = lobby_h(x, z)
            else:
                h, top, style, fl = course_h(x, -z)
                # the sea between the lobby island and the course, and beyond the Barrier
            step = 4 if style in ("volcano",) or (style in ("cliff", "stone") and h > 30) else S
            H[i][j] = q(h, step) if h > 0 else q(h, S)
            TOP[i][j] = top
            STYLE[i][j] = style
            FLAG[i][j] = fl


SIDE = {
    "grass": ("dirt", ["stone", "stone2"]),
    "sand": ("sand2", ["cliff", "cliff2"]),
    "cliff": ("cliff", ["cliff", "cliff2"]),
    "stone": ("dirt", ["stone", "stone2", "stone3"]),
    "basalt": ("basalt", ["basalt", "basalt2"]),
    "volcano": ("basalt", ["basalt", "basalt2", "redrock"]),
    "crater": ("cfloor", ["crim", "cfloor"]),
    "lobby": ("dirt", ["stone", "stone2", "stone3"]),
}


LOD_NEAR, LOD_FAR = 100, 180  # studs from the flight line: 8-stud cells beyond NEAR, 16-stud beyond FAR


def lod_far():
    """Coarser terrain far from the flight line (copy each 2x2 / 4x4 block from its corner cell).
    The capsule flies along path_x, so these cells are always seen from a distance; the greedy
    mesher then merges each block into one box (about -30 % terrain Parts)."""
    for i in range(NX):
        for j in range(NZ):
            x, z = cell_center(i, j)
            if z > -40:
                continue  # the lobby keeps full detail
            d = abs(x - path_x(-z))
            b = 4 if d > LOD_FAR else (2 if d > LOD_NEAR else 1)
            if b > 1:
                i0, j0 = i - i % b, j - j % b
                H[i][j], TOP[i][j], STYLE[i][j], FLAG[i][j] = H[i0][j0], TOP[i0][j0], STYLE[i0][j0], FLAG[i0][j0]


def voxelize():
    """Exposed voxels only: each column is filled from its lowest neighbour up to its top."""
    vox = {}
    for i in range(NX):
        for j in range(NZ):
            top = H[i][j]
            kt = int(top // S)
            low = kt
            for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                ii, jj = i + di, j + dj
                if 0 <= ii < NX and 0 <= jj < NZ:
                    low = min(low, int(H[ii][jj] // S))
                else:
                    low = min(low, kt - 2)
            low = max(low + 1, -7) if low < kt else kt
            x, z = cell_center(i, j)
            grp = region_of(z)
            sub, strata = SIDE.get(STYLE[i][j], SIDE["grass"])
            tp = TOP[i][j]
            for k in range(low, kt + 1):
                if k == kt:
                    key = tp
                elif k == kt - 1 and tp not in ("lava", "crust", "ccrack"):
                    key = sub if STYLE[i][j] in ("grass", "lobby", "stone") and tp in ("grass", "grass2", "grass3", "jgrass", "jgrass2", "moss") else strata[(k // 4) % len(strata)]
                else:
                    key = strata[(k // 4) % len(strata)]
                if tp == "lava" and k == kt:
                    key = "lava"
                vox[(i, k, j)] = (key, grp)
    return vox


def greedy(vox, cx, cy, cz, ox, oy, oz, group_override=None):
    """Greedy meshing: grow along x, then z, then y. Returns boxes in studs."""
    done = set()
    keys = sorted(vox, key=lambda p: (p[1], p[2], p[0]))
    n = 0
    for st in keys:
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
        pal, grp = key
        SC.box(ox + i0 * cx, ox + (i1 + 1) * cx, oy + (k0 - 1) * cy, oy + k1 * cy, oz + j0 * cz, oz + (j1 + 1) * cz,
               pal, "Terrain/" + (group_override or grp))
        n += 1
    return n


# ------------------------------------------------------------------ far mountains and floating islands
def far_mountains():
    """Coarse distant mountain islands (16-stud cells) that frame the horizon on both sides,
    behind the lobby and beyond the Barrier. Atmosphere haze fades them."""
    FC = 16
    vox = {}
    fx0, fx1, fz0, fz1 = -768, 768, -1664, 704
    nx, nz = (fx1 - fx0) // FC, (fz1 - fz0) // FC
    hm = {}
    for i in range(nx):
        for j in range(nz):
            x, z = fx0 + i * FC + 8, fz0 + j * FC + 8
            dx = max(X0 - x, 0, x - X1)
            dz = max(Z0 - z, 0, z - Z1)
            d = math.hypot(dx, dz)
            if d < 60:
                continue
            n = fbm(x * 0.004 + 3, z * 0.004 - 7, 3)
            peak = (n + 0.05) * 330 * smooth(60, 260, d)
            if peak < 16:
                continue
            hm[(i, j)] = math.floor(peak / 16) * 16
    for (i, j), h in hm.items():
        kt = int(h // 16)
        low = kt
        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            low = min(low, int(hm.get((i + di, j + dj), -16) // 16))
        low = max(low + 1, 0) if low < kt else kt
        for k in range(low, kt + 1):
            if k == kt:
                key = "snow" if h >= 176 else ("mgrass" if h < 112 else "mount")
            else:
                key = "mount" if k % 2 else "mount2"
            vox[(i, k, j)] = (key, "Horizon")
    return greedy(vox, FC, 16, FC, fx0, 0, fz0)


def floating_island(cx, cy, cz, r, seed):
    rnd = random.Random(seed)
    vox = {}
    R = int(r)
    for i in range(-R, R + 1):
        for j in range(-R, R + 1):
            d = math.hypot(i, j) / r
            if d > 1:
                continue
            depth = int((1 - d) ** 0.8 * r * 1.1) + rnd.randint(0, 1)
            for k in range(-depth, 1):
                key = "grass3" if k == 0 else ("dirt" if k == -1 else ("stone" if (k // 2) % 2 else "stone2"))
                vox[(i, k, j)] = (key, "Sky")
    greedy(vox, 4, 4, 4, cx - 2, cy, cz - 2)
    SC.prop(rnd.choice(["Palm14", "Broadleaf1", "Palm11"]), cx + 2, cy + 4, cz, group="Sky")
    if r > 5:
        SC.prop("Bush2", cx - 6, cy + 4, cz + 4, group="Sky")
        SC.effect("fall_small", cx + r * 4 - 2, cy - 2, cz, height=20)


# ------------------------------------------------------------------ helpers
def ground(x, z):
    i, j = ij(x, z)
    if 0 <= i < NX and 0 <= j < NZ:
        return H[i][j]
    return -10


def ground_max(x, z, rad=6):
    best = -99
    for dx in range(-rad, rad + 1, 4):
        for dz in range(-rad, rad + 1, 4):
            best = max(best, ground(x + dx, z + dz))
    return best


def flat_enough(x, z, rad=4, tol=4):
    hs = [ground(x + dx, z + dz) for dx in (-rad, 0, rad) for dz in (-rad, 0, rad)]
    return max(hs) - min(hs) <= tol


def in_corridor(x, z, half=16):
    if z > 0:
        return False
    return abs(x - path_x(-z)) < half


def top_at(x, z):
    i, j = ij(x, z)
    if 0 <= i < NX and 0 <= j < NZ:
        return TOP[i][j], FLAG[i][j]
    return "", ""


def scatter(names, m0, m1, count, xmin, xmax, rnd, allow=("grass", "grass2", "jgrass", "jgrass2", "moss", "grass3"),
            minh=1, maxh=200, corridor=16, group="Props", scale=(1.0, 1.0), tol=4):
    placed = 0
    tries = 0
    while placed < count and tries < count * 40:
        tries += 1
        m = rnd.uniform(m0, m1)
        x = rnd.uniform(xmin, xmax) * rnd.choice((-1, 1)) if xmin >= 0 else rnd.uniform(xmin, xmax)
        z = -m
        if in_corridor(x, z, corridor):
            continue
        tp, fl = top_at(x, z)
        if allow and tp not in allow:
            continue
        if fl:
            continue
        g = ground(x, z)
        if g < minh or g > maxh or not flat_enough(x, z, tol=tol):
            continue
        SC.prop(rnd.choice(names), x, g, z, scale=rnd.uniform(*scale), group=group)
        placed += 1
    return placed


# ------------------------------------------------------------------ course dressing
def dress_course():
    rnd = random.Random(42)
    # ---- Amber Beach
    scatter(["Palm14", "Palm17", "Palm11"], 40, 215, 42, 18, 200, rnd, allow=("sand", "sand2", "wetsand", "moss"), minh=1, group="Course/AmberBeach")
    scatter(["Shell1", "Shell2", "Starfish"], 34, 200, 40, 4, 200, rnd, allow=("sand", "sand2", "wetsand"), minh=-1, corridor=3, group="Course/AmberBeach")
    scatter(["Amber1", "Amber2"], 50, 200, 16, 10, 190, rnd, allow=("sand", "sand2", "moss"), group="Course/AmberBeach")
    scatter(["Rock2", "Rock3", "Mossy3", "Driftwood"], 40, 200, 26, 16, 210, rnd, allow=("sand", "sand2", "wetsand", "moss"), minh=0, group="Course/AmberBeach")
    scatter(["Ammonite"], 60, 190, 6, 20, 160, rnd, allow=("sand", "sand2"), group="Course/AmberBeach")
    for (x, m, n) in ((-150, 70, "SeaStack26"), (-190, 130, "SeaStack18"), (175, 95, "SeaStack26"), (210, 160, "SeaStack18"),
                      (-60, 12, "SeaStack18"), (70, 8, "SeaStack18"), (-235, 230, "SeaStack26")):
        SC.prop(n, x, -6, -m, group="Course/AmberBeach")
    SC.prop("RockArch", -168, ground(-168, -150) - 2, -150, yaw=80, group="Course/AmberBeach")
    for (x, m) in ((-120, 110), (130, 150)):
        SC.effect("amber_glow", x, ground(x, -m) + 3, -m)
    # ---- Fern Jungle
    J = ["Jungle14a", "Jungle18b", "Araucaria22", "Araucaria28", "TreeFern8", "TreeFern11", "Broadleaf2", "Cycad1"]
    scatter(J, 195, 410, 85, 18, 215, rnd, group="Course/FernJungle")
    scatter(["Fern1", "Bush1", "Bush2", "Bush3", "Hibiscus"], 195, 410, 46, 12, 215, rnd, corridor=10, group="Course/FernJungle", scale=(1.0, 1.8))
    scatter(["Mushroom", "Flower"], 200, 400, 40, 8, 200, rnd, corridor=6, group="Course/FernJungle", scale=(1.0, 2.0))
    scatter(["Mossy3", "Mossy5"], 200, 400, 16, 16, 200, rnd, group="Course/FernJungle")
    for (x, m) in ((-70, 300), (90, 250)):
        SC.prop("FossilRibs", x, ground(x, -m), -m, yaw=rnd.uniform(0, 360), group="Course/FernJungle")
    for (x, m) in ((-40, 330), (52, 360), (-90, 230)):
        SC.prop("RuinPillar12", x, ground(x, -m), -m, group="Course/FernJungle")
    am = 300
    SC.prop("RuinArch", path_x(am), ground_max(path_x(am), -am, 14) - 1, -am, yaw=0, group="Course/FernJungle")
    for k in range(14):
        m = rnd.uniform(210, 400)
        x = rnd.uniform(-160, 160)
        SC.effect("fireflies", x, ground(x, -m) + 6, -m)
    # ---- Steam River
    scatter(["Broadleaf1", "Broadleaf3", "TreeFern8", "Jungle14a", "Araucaria22"], 400, 600, 50, 22, 200, rnd, group="Course/SteamRiver")
    scatter(["Reeds1", "Reeds2"], 430, 540, 30, 4, 200, rnd, allow=("wetsand", "grass", "grass2"), minh=-1, maxh=6, corridor=6, group="Course/SteamRiver", tol=6)
    scatter(["Rock3", "Mossy5", "Mossy3"], 400, 600, 20, 14, 200, rnd, group="Course/SteamRiver")
    # waterfall from the western plateau into the canyon
    rm = river_m(RIVER_MX)
    SC.effect("waterfall", RIVER_MX - 2, 46, -rm, height=46, width=22, yaw=90)
    SC.water.append([RIVER_MX - 74, 42, -rm, 150, 4, 22])  # upper river (terrain water)
    # small cascades on the canyon walls
    for (x, h) in ((-60, 0), (40, 0), (120, 0)):
        for side in (-1, 1):
            mm = river_m(x) + side * 20
            g = ground(x, -mm)
            if g > 10 and rnd.random() < 0.7:
                SC.effect("waterfall", x, g, -(river_m(x) + side * 17), height=g, width=6, yaw=0 if side < 0 else 180)
    for k in range(10):
        x = rnd.uniform(-140, 200)
        mm = river_m(x) + rnd.choice((-1, 1)) * rnd.uniform(4, 12)
        SC.effect("steam", x, 0.5, -mm)
    # hot springs on the east bank (terrain water pools)
    for (x, mm) in ((70, 430), (100, 418), (-95, 545)):
        g = ground(x, -mm)
        if g > 4:
            for dx in range(-8, 9, 4):
                for dz in range(-8, 9, 4):
                    if dx * dx + dz * dz <= 64:
                        i, j = ij(x + dx, -mm + dz)
                        H[i][j] = g - 4
                        TOP[i][j] = "stone3"
                        FLAG[i][j] = "pool"
            SC.water.append([x, g - 3, -mm, 20, 2, 20])
            SC.effect("steam", x, g - 1, -mm, big=True)
    SC.prop("RockArch", 0, -4, -(river_m(0) + 2), yaw=90, scale=1.15, group="Course/SteamRiver")
    # ---- Volcano Slopes
    scatter(["Charred1", "Charred2", "BasaltCols1", "BasaltCols2", "Basalt3", "Obsidian10", "Obsidian14"], 600, 800, 70, 14, 215, rnd,
            allow=("ash", "ash2", "basalt", "crust"), group="Course/VolcanoSlopes")
    top = ground(VOLC[0], -VOLC[1])
    SC.effect("volcano_smoke", VOLC[0], top + 6, -VOLC[1])
    SC.effect("lava_glow", VOLC[0], top + 4, -VOLC[1], range=90, brightness=5)
    for t in range(0, len(LAVA), 12):
        x, m = LAVA[t]
        SC.effect("lava_glow", x, ground(x, -m) + 3, -m, range=30, brightness=2)
    for k in range(8):
        x, m = rnd.uniform(-180, 40), rnd.uniform(610, 790)
        SC.effect("vent", x, ground(x, -m) + 1, -m)
    # ---- Origin Crater
    scatter(["Crystals8", "Crystals14", "Crystals5", "CrystalsCyan"], 820, 990, 46, 6, 110, rnd,
            allow=("cfloor", "cfloor2", "crim", "moss", "grass2"), minh=-2, corridor=10, group="Course/OriginCrater")
    # giant fossil: skull, ribs and tail half buried in the crater floor
    fx, fm = -46, 930
    g = ground(fx, -fm)
    SC.prop("FossilSkull", fx, g - 3, -fm + 26, yaw=200, scale=2.2, group="Course/OriginCrater")
    SC.prop("FossilRibs", fx + 8, g - 3, -fm, yaw=20, scale=2.6, group="Course/OriginCrater")
    SC.prop("SpineTail", fx + 12, g - 4, -fm - 30, yaw=20, scale=2.4, group="Course/OriginCrater")
    for k in range(10):
        a = k / 10 * 2 * math.pi
        x, m = CRATER[0] + math.cos(a) * (CRATER_R - 4), CRATER[1] + math.sin(a) * (CRATER_R - 4)
        if in_corridor(x, -m, 18):
            continue
        SC.prop("RuinPillar16", x, ground(x, -m), -m, group="Course/OriginCrater")
    for k in range(12):
        x, m = rnd.uniform(-70, 70), rnd.uniform(840, 975)
        SC.effect("crystal_glow", x, ground(x, -m) + 4, -m)
    for (x, m, r, y) in ((-60, 860, 4, 70), (70, 950, 5, 86), (20, 990, 3, 110)):
        floating_island(x, y, -m, r, int(x + m))
    # ---- zone totems and distance signs
    totems = ["TotemAmber", "TotemFern", "TotemSteam", "TotemLava", "TotemCrater"]
    for zi, (zid, a, b) in enumerate(ZONES):
        m = max(a, 46)
        px = path_x(m)
        for side in (-1, 1):
            x = px + side * 30
            SC.prop(totems[zi], x, ground_max(x, -m, 4), -m, yaw=0, scale=1.3, group="Course/Markers")
        gy = max(ground_max(px - 30, -m, 4), ground_max(px + 30, -m, 4))
        SC.sign(zid, px, gy + 44, -m, 180, 52, 9, color=ZONE_COLORS[zi], key="zone_" + zid, group="Course/Markers", double=True)
    for d in range(100, 1000, 100):
        px = path_x(d)
        x = px + 22
        g = ground_max(x, -d, 4)
        SC.box(x - 1, x + 1, g, g + 16, -d - 1, -d + 1, "stone2", "Course/Markers")
        SC.box(x - 2, x + 2, g, g + 1, -d - 2, -d + 2, "stone", "Course/Markers")
        SC.sign(f"{d} m", x, g + 20, -d, 180, 16, 6, color="#FFFFFF", bg="#1C1830", group="Course/Markers", double=True)
    # Barrier and the Buccaneer Seas preview behind it
    SC.marker("Barrier", 0, 70, -BARRIER_M, 0, width=460, height=170)
    for (x, m, r) in ((-80, 1110, 5), (60, 1160, 7), (180, 1080, 4), (-200, 1190, 6)):
        isle(x, m, r, rnd)
    SC.prop("Shipwreck", 20, -3, -1090, yaw=35, scale=1.4, group="Beyond")


ZONE_COLORS = ["#FFB02E", "#6BFF7A", "#5FE6FF", "#FF5A1F", "#C77DFF"]


def isle(x, m, r, rnd):
    vox = {}
    for i in range(-r, r + 1):
        for j in range(-r, r + 1):
            d = math.hypot(i, j) / r
            if d > 1:
                continue
            h = int((1 - d) * 4) + 1
            for k in range(-3, h + 1):
                vox[(i, k, j)] = ("sand" if k == h else "sand2", "Beyond")
    greedy(vox, 4, 2, 4, x - 2, 0, -m - 2)
    SC.prop(rnd.choice(["Palm14", "Palm17"]), x, 8, -m, group="Beyond")


# ------------------------------------------------------------------ lobby dressing
def overlay_disc(cx, cz, r, keyfn, y, group, thick=0.4):
    """Flat 2D overlay made of 2x2-stud tiles, merged per row and colour."""
    cells = {}
    T = 2
    R = int(r // T) + 1
    for a in range(-R, R + 1):
        for b in range(-R, R + 1):
            x, z = cx + a * T + T / 2, cz + b * T + T / 2
            d = math.hypot(x - cx, z - cz)
            k = keyfn(x, z, d)
            if k:
                cells[(a, b)] = k
    done = set()
    for (a, b) in sorted(cells, key=lambda p: (p[1], p[0])):
        if (a, b) in done:
            continue
        k = cells[(a, b)]
        a1 = a
        while (a1 + 1, b) in cells and cells[(a1 + 1, b)] == k and (a1 + 1, b) not in done:
            a1 += 1
        b1 = b
        while all((aa, b1 + 1) in cells and cells[(aa, b1 + 1)] == k and (aa, b1 + 1) not in done for aa in range(a, a1 + 1)):
            b1 += 1
        for aa in range(a, a1 + 1):
            for bb in range(b, b1 + 1):
                done.add((aa, bb))
        SC.box(cx + a * T, cx + (a1 + 1) * T, y, y + thick, cz + b * T, cz + (b1 + 1) * T, k, group)


def yaw_to(fx, fz, tx, tz):
    """Yaw (degrees) so that a model's -Z faces from (fx,fz) toward (tx,tz)."""
    return math.degrees(math.atan2(-(tx - fx), -(tz - fz)))


def paved(x0, x1, z0, z1, group, y=None, band=8.0, kerb=True):
    """Stone path: a low kerb on both long edges and two-tone paving bands across the path."""
    Y = LOBBY_Y if y is None else y
    x0, x1, z0, z1 = min(x0, x1), max(x0, x1), min(z0, z1), max(z0, z1)
    along_z = (z1 - z0) >= (x1 - x0)
    if kerb:
        if along_z:
            SC.box(x0, x0 + 1, Y, Y + 0.7, z0, z1, "kerb", group)
            SC.box(x1 - 1, x1, Y, Y + 0.7, z0, z1, "kerb", group)
            x0, x1 = x0 + 1, x1 - 1
        else:
            SC.box(x0, x1, Y, Y + 0.7, z0, z0 + 1, "kerb", group)
            SC.box(x0, x1, Y, Y + 0.7, z1 - 1, z1, "kerb", group)
            z0, z1 = z0 + 1, z1 - 1
    a0, a1 = (z0, z1) if along_z else (x0, x1)
    k, t = 0, a0
    while t < a1 - 0.01:
        u = min(t + band, a1)
        key = "path" if k % 2 == 0 else "path2"
        if along_z:
            SC.box(x0, x1, Y, Y + 0.45, t, u, key, group)
        else:
            SC.box(t, u, Y, Y + 0.45, z0, z1, key, group)
        t, k = u, k + 1


def dress_lobby():
    rnd = random.Random(5)
    Y = LOBBY_Y
    G = "Lobby"
    # ---- central plaza: concentric tile rings with a gold inlay (lobby reference)
    PC = (0, 128)

    def plaza(x, z, d):
        if d > 50:
            return None
        if 21 < d < 22.6 or 44 < d < 45.6:
            return "gold"
        if d < 8:
            return "tile3"
        ring = int(d // 4)
        ang = math.atan2(z - PC[1], x - PC[0])
        seg = int((ang + math.pi) / (2 * math.pi) * (8 + ring * 2))
        return "tile" if (ring + seg) % 2 == 0 else "tile2"

    overlay_disc(PC[0], PC[1], 50, plaza, Y, G + "/Plaza")
    SC.effect("plaza_glow", PC[0], Y + 1, PC[1])
    # v0.3: the purple crystal monument at the heart of the plaza (lobby reference)
    SC.prop("CrystalMonument", PC[0], Y + 0.4, PC[1], yaw=0, group=G + "/Plaza")
    # ---- avenue and side paths
    paved(-7, 7, 178, 258, G + "/Paths")
    for z in PLOT_Z:
        for side in (-1, 1):
            x0 = side * 50 if abs(z - PC[1]) < 40 else side * 34
            paved(x0, side * (PLOT_X - PLOT_SIZE / 2), z - 5, z + 5, G + "/Paths")
    for side in (-1, 1):
        paved(side * 30, side * 35, 60, 236, G + "/Paths")
    # ---- portal dais with stairs
    D = G + "/Portal"
    overlay_disc(PORTAL[0], PORTAL[1], 26, lambda x, z, d: ("dais" if d < 24 else "dais2") if d < 26 else None, Y, D, thick=3)
    for s in range(3):
        SC.box(-14 + s * 2, 14 - s * 2, Y, Y + 1 + s, 54 - s * 2, 58 - s * 2, "dais", D)
    SC.prop("PortalRing", PORTAL[0], Y + 3, PORTAL[1], yaw=0, group=D)
    SC.marker("Portal", PORTAL[0], Y + 3 + 21, PORTAL[1], 0, radius=17)
    # v0.3: the game title over the portal, held by two tall pillars (lobby reference)
    SC.prop("TitleFrame", PORTAL[0], Y + 3, PORTAL[1] + 4, yaw=0, group=D)
    SC.sign("Throw into Dimensions!", PORTAL[0], Y + 3 + 53, PORTAL[1] + 3.2, 180, 66, 11, color="#FFC93C", bg="#2A1A4A",
            key="game_title", group=D, double=True)
    for side in (-1, 1):
        SC.prop("BannerPurple", side * 44, Y + 3, PORTAL[1] + 14, yaw=180, group=D)
    for side in (-1, 1):
        SC.prop("Crystals14", side * 30, Y + 3, PORTAL[1] - 2, group=D)
        SC.prop("RuinPillar16", side * 24, Y + 3, PORTAL[1] + 12, yaw=0, group=D)
        SC.prop("Lantern", side * 18, Y + 3, PORTAL[1] + 22, yaw=0, group=D)
    # ---- v0.4.1: one shared Throw Zone in front of the portal (replaces the 8 separate pads).
    # Orange/yellow stud checker with a glowing rim, pixel arrows pointing at the portal and a big
    # sign. Walking onto it turns launch mode on; each player still has a lane (Pad/PadStand k) used
    # for spawning just behind the zone and as a fallback launch point.
    Z = G + "/ThrowZone"
    ZX0, ZX1, ZZ0, ZZ1 = THROW_ZONE
    top = Y + 1.0
    T4 = 4
    for i in range(int((ZX1 - ZX0) // T4)):
        for j in range(int((ZZ1 - ZZ0) // T4)):
            k = "throwA" if (i + j) % 2 == 0 else "throwB"
            x0, z0 = ZX0 + i * T4, ZZ0 + j * T4
            SC.box(x0, x0 + T4, Y + 0.3, top, z0, z0 + T4, k, Z)
    # glowing rim (low, walkable)
    for (a, b, c, d) in ((ZX0 - 1, ZX1 + 1, ZZ0 - 1, ZZ0), (ZX0 - 1, ZX1 + 1, ZZ1, ZZ1 + 1), (ZX0 - 1, ZX0, ZZ0, ZZ1), (ZX1, ZX1 + 1, ZZ0, ZZ1)):
        SC.box(a, b, Y + 0.3, top + 0.25, c, d, "throwEdge", Z)
    # pixel chevrons pointing at the portal (-Z); the client pulses them row by row
    cell = 1.6
    for row in range(3):
        for lane_x in (-26, 0, 26):
            cz = ZZ1 - 6 - row * 7
            for r, cols in enumerate(((0,), (-1, 1), (-2, 2), (-3, 3))):
                for c in cols:
                    x0 = lane_x + c * cell - cell / 2
                    z0 = cz - 4 * cell / 2 + r * cell
                    SC.box(x0, x0 + cell, top, top + 0.12, z0, z0 + cell, "throwArrow", f"{Z}/Arrow{row + 1}", collide=False)
    # the sign over the back edge, held by two chunky posts (faces players coming from the spawn)
    for side in (-1, 1):
        SC.box(side * 24 - 1.5, side * 24 + 1.5, Y, Y + 21, ZZ1 + 2, ZZ1 + 5, "throwPost", Z)
        SC.box(side * 24 - 2, side * 24 + 2, Y + 21, Y + 22, ZZ1 + 1.5, ZZ1 + 5.5, "throwEdge", Z)
    SC.box(-26, 26, Y + 15.4, Y + 16.4, ZZ1 + 2.5, ZZ1 + 4.5, "throwPost", Z)
    SC.sign("Throw here!", 0, Y + 21, ZZ1 + 3.5, 0, 44, 9, color="#FFE04A", bg="#3A1A08", key="sign_throw", group=Z, double=True)
    SC.marker("ThrowZone", (ZX0 + ZX1) / 2, Y + 3, (ZZ0 + ZZ1) / 2, 0, w=ZX1 - ZX0, d=ZZ1 - ZZ0)
    for k in range(8):
        lx = ZX0 + (ZX1 - ZX0) * (k + 0.5) / 8
        SC.marker(f"Pad{k + 1}", lx, top + 3, ZZ0 + 8, 0, index=k + 1)
        SC.marker(f"PadStand{k + 1}", lx, Y + 3.5, ZZ1 + 9, 0, index=k + 1)
    # ---- 8 plots (Creature Sanctuary)
    def plot_corners(cx, z, side, half, n, P):
        """Places the creatures use: a pond to drink from, a food trough and a straw nest."""
        # pond (far corner): blue bed, water surface and a ring of stones
        px, pz = cx + side * (half - 9), z - (half - 9)
        SC.box(px - 6, px + 6, Y + 0.5, Y + 0.55, pz - 4.5, pz + 4.5, "pondbed", P)
        SC.box(px - 6, px + 6, Y + 0.55, Y + 0.8, pz - 4.5, pz + 4.5, "water", P, collide=False)
        for (x0, x1, z0, z1) in ((-7, 7, -5.5, -4.5), (-7, 7, 4.5, 5.5), (-7, -6, -4.5, 4.5), (6, 7, -4.5, 4.5)):
            SC.box(px + x0, px + x1, Y + 0.5, Y + 1.3, pz + z0, pz + z1, "stone", P)
        SC.marker(f"PlotPond{n}", px, Y + 0.5, pz, 0, index=n, r=7.5)
        # food trough (other far corner): timber box full of leaves and berries
        fx, fz = cx + side * (half - 6), z + (half - 10)
        SC.box(fx - 1.4, fx + 1.4, Y + 0.5, Y + 2.1, fz - 3.6, fz + 3.6, "woodd", P)
        SC.box(fx - 1.1, fx + 1.1, Y + 2.1, Y + 2.4, fz - 3.3, fz + 3.3, "leafy", P)
        for k, dz in enumerate((-2.4, -0.6, 1.4, 2.6)):
            SC.box(fx - 0.5 + (k % 2) * 0.5, fx + (k % 2) * 0.5, Y + 2.4, Y + 2.9, fz + dz - 0.25, fz + dz + 0.25, "berry", P)
        SC.marker(f"PlotFeed{n}", fx, Y + 0.5, fz, 0, index=n, r=3)
        # straw nest (back middle): a low straw floor ringed by bundles
        nx, nz = cx + side * (half - 8), z + 3
        SC.box(nx - 3.5, nx + 3.5, Y + 0.5, Y + 0.7, nz - 3.5, nz + 3.5, "straw", P)
        for k in range(8):
            a = k * math.pi / 4
            bx, bz = nx + math.cos(a) * 3.6, nz + math.sin(a) * 3.6
            SC.box(bx - 0.9, bx + 0.9, Y + 0.5, Y + 1.5, bz - 0.9, bz + 0.9, "straw2" if k % 2 else "straw", P)
        SC.marker(f"PlotNest{n}", nx, Y + 0.5, nz, 0, index=n, r=4.5)

    n = 0
    for side in (-1, 1):
        for z in PLOT_Z:
            n += 1
            cx = side * PLOT_X
            P = f"{G}/Plots/Plot{n}"
            half = PLOT_SIZE / 2
            for s in range(11):
                x0 = cx - half + s * 4
                SC.box(x0, x0 + 4, Y, Y + 0.5, z - half, z + half, "lawn" if s % 2 == 0 else "lawn2", P)
            # glowing border (reference: cyan rim around each plot)
            for (a, b, c, d) in ((-half, half, -half, -half + 0.6), (-half, half, half - 0.6, half), (-half, -half + 0.6, -half, half), (half - 0.6, half, -half, half)):
                SC.box(cx + a, cx + b, Y + 0.5, Y + 0.7, z + c, z + d, "cyan", P, collide=False)
            # fence with a gate gap on the plaza side
            gate_x = cx - side * half
            for t in range(-int(half), int(half) + 1, 6):
                for (fx, fz) in ((cx + side * half, z + t), (cx + t, z - half), (cx + t, z + half), (gate_x, z + t)):
                    if fx == gate_x and abs(fz - z) < 8:
                        continue
                    SC.box(fx - 0.6, fx + 0.6, Y + 0.5, Y + 4.5, fz - 0.6, fz + 0.6, "woodd", P)
            for (x0, x1, z0, z1) in ((cx + side * half - 0.3, cx + side * half + 0.3, z - half, z + half),
                                     (cx - half, cx + half, z - half - 0.3, z - half + 0.3),
                                     (cx - half, cx + half, z + half - 0.3, z + half + 0.3)):
                for yy in (2.2, 3.8):
                    SC.box(x0, x1, Y + yy - 0.3, Y + yy + 0.3, z0, z1, "wood", P)
            for (z0, z1) in ((z - half, z - 8), (z + 8, z + half)):
                for yy in (2.2, 3.8):
                    SC.box(gate_x - 0.3, gate_x + 0.3, Y + yy - 0.3, Y + yy + 0.3, z0, z1, "wood", P)
            # low stone kerb under the fence (gap at the gate)
            far_x = cx + side * half
            SC.box(far_x - 0.8, far_x + 0.8, Y, Y + 1.5, z - half - 0.8, z + half + 0.8, "kerb", P)
            for zz in (z - half, z + half):
                SC.box(cx - half - 0.8, cx + half + 0.8, Y, Y + 1.5, zz - 0.8, zz + 0.8, "kerb", P)
            for (z0, z1) in ((z - half + 0.8, z - 8), (z + 8, z + half - 0.8)):
                SC.box(gate_x - 0.8, gate_x + 0.8, Y, Y + 1.5, z0, z1, "kerb", P)
            gyaw = 90 if side > 0 else -90
            SC.prop("PlotGate", gate_x, Y + 0.5, z, yaw=gyaw, group=P)
            SC.marker(f"Plot{n}", cx, Y + 0.5, z, yaw_to(cx, z, 0, z), index=n, size=PLOT_SIZE)
            SC.sign("Free plot", gate_x, Y + 15.5, z, yaw_to(gate_x, z, 0, z) + 180, 16, 3.2, color="#FFFFFF", bg="#2A2440",
                    key="plot_free", group=P, double=True)
            SC.signs[-1]["name"] = f"PlotSign{n}"
            SC.marker(f"PlotCollector{n}", gate_x + side * 5, Y + 0.6, z + 12, 0, index=n)
            SC.prop("Lantern", gate_x - side * 2, Y + 0.4, z + 10, group=P)
            SC.prop("Lantern", gate_x - side * 2, Y + 0.4, z - 10, group=P)
            plot_corners(cx, z, side, half, n, P)
    # ---- Training Zone (west)
    T = G + "/TrainingZone"
    tx0, tx1, tz0, tz1 = -84, -40, 160, 244
    # sandstone arena floor in bands, framed by a timber border with posts (v0.4 lobby pass)
    for k, z in enumerate(range(tz0, tz1, 6)):
        SC.box(tx0, tx1, Y, Y + 0.5, z, min(z + 6, tz1), "arena" if k % 2 == 0 else "arena2", T)
    for (a, b, c, d) in ((tx0 - 1, tx1 + 1, tz0 - 1, tz0), (tx0 - 1, tx1 + 1, tz1, tz1 + 1),
                         (tx0 - 1, tx0, tz0, tz1), (tx1, tx1 + 1, tz0, tz1)):
        if c == tz0 - 1:  # the gate side stays open between the pillars
            SC.box(a, -80, Y, Y + 0.9, c, d, "wood", T)
            SC.box(-44, b, Y, Y + 0.9, c, d, "wood", T)
            continue
        SC.box(a, b, Y, Y + 0.9, c, d, "wood", T)
    for x in (tx0 - 1, tx1):
        for z in range(tz0 + 12, tz1, 12):
            SC.box(x, x + 1, Y, Y + 2.2, z - 0.5, z + 0.5, "woodd", T)
    SC.box(-80, -44, Y + 0.5, Y + 0.6, tz0 - 0.6, tz0, "gymline", T, collide=False)  # glowing threshold
    # v0.3: red and orange gate with a giant dumbbell; the sign hangs between the pillars
    SC.prop("TrainingGate", -62, Y + 0.5, tz0 - 2, yaw=0, group=T)
    SC.sign("Training Zone", -62, Y + 22.5, tz0 - 3.4, 0, 33, 6, color="#FF9F1C", bg="#3A1410", key="sign_training", group=T, double=True)
    for z in (176, 200, 224):
        SC.prop("BannerRed", tx0 - 3, Y, z, yaw=90, group=T)
        SC.prop("BannerRed", tx1 + 3, Y, z, yaw=-90, group=T)
    for k in range(4):
        z = 172 + k * 10
        SC.prop("PullupBar", -74, Y + 0.5, z, yaw=90, group=T)
        SC.marker(f"PullUp{k + 1}", -74, Y + 0.5, z, -90, equipment="PullupBar", index=k + 1, barH=7.75, barF=0.5, barW=2.75)
        SC.prop("KettlebellStation", -52, Y + 0.5, z, yaw=-90, group=T)
        SC.marker(f"Kettlebell{k + 1}", -52, Y + 0.5, z, 90, equipment="BoneKettlebell", index=k + 1, floorH=0.5)
    locked = [("StationAnchor", "AnchorHoist"), ("StationEgg", "DragonEggSquat"), ("StationObelisk", "ObeliskPull"),
              ("StationColumn", "TitanColumnPress"), ("StationRing", "MeteorGravityRing")]
    for k, (prop, eq) in enumerate(locked):
        x = -80 + k * 9
        SC.prop(prop, x, Y + 0.5, 232, yaw=180, group=T)
        bar = dict(barH=9.5, barF=0, barW=2.5) if eq in ("AnchorHoist", "ObeliskPull") else {}
        SC.marker(f"Station{eq}", x, Y + 0.5, 232, 180, equipment=eq, floorH=1, **bar)
    SC.marker("TrainingBoard", -62, Y + 12, 246, 180)
    # training-yard dressing outside the border (does not touch the stations)
    for z in (188, 212):
        SC.prop("TrainingDummy1", -90, Y, z, yaw=90, group=T)
    SC.prop("StoneWeights", -90, Y, 166, yaw=30, group=T)
    SC.prop("StoneWeights", -35, Y, 240, yaw=200, group=T)
    # ---- Capsule Lab (east)
    L = G + "/CapsuleLab"
    SC.prop("CapsuleLab", 62, Y, 214, yaw=180, group=L)
    SC.marker("LabCounter", 62, Y + 3, 199, 180)
    SC.sign("Capsule Lab", 62, Y + 24, 196, 0, 30, 5.5, color="#C77DFF", key="sign_lab", group=L, double=True)
    # v0.3: blue/violet identity - glowing glass tubes around the building and banners
    for (x, z, k) in ((39, 206, 1), (85, 206, 2), (39, 222, 2), (85, 222, 1)):
        SC.prop(f"LabTube{k}", x, Y, z, group=L)
    for x in (34, 90):
        SC.prop("BannerBlue", x, Y, 193, yaw=0, group=L)
    for k in range(6):
        x = 38 + k * 9.6
        SC.prop("LabPedestal", x, Y, 186.5, yaw=0, group=L)
        SC.marker(f"LabDisplay{k + 1}", x, Y + 3.5, 186.5, 0, tier=k + 1)
    # ---- v0.3: Creature Sanctuary arches on the paths to the plots (green identity)
    S_ = G + "/Sanctuary"
    for side in (-1, 1):
        for z in (122, 174):
            ax = side * 80
            SC.prop("SanctuaryArch", ax, Y + 0.4, z, yaw=90 if side > 0 else -90, group=S_)
            if z == 122:
                SC.sign("Creature Sanctuary", ax, Y + 31, z, -90 if side > 0 else 90, 26, 4.6, color="#6BFF7A", bg="#12301A",
                        key="sign_sanctuary", group=S_, double=True)
            SC.prop("BannerGreen", ax, Y, z - 16, yaw=90 if side > 0 else -90, group=S_)
            SC.prop("BannerGreen", ax, Y, z + 16, yaw=90 if side > 0 else -90, group=S_)
    # ---- Creature Trail gate (Creature Adventures prototype): walk up and pick a creature to run with
    R_ = G + "/CreatureTrail"
    gx, gz = 30, 128
    for z0 in (gz - 6, gz + 4):
        SC.box(gx - 1, gx + 1, Y, Y + 12, z0, z0 + 2, "stone2", R_)
        SC.box(gx - 1.4, gx + 1.4, Y, Y + 1.2, z0 - 0.4, z0 + 2.4, "stone3", R_)
    SC.box(gx - 1.2, gx + 1.2, Y + 12, Y + 14, gz - 7, gz + 7, "wood", R_)
    SC.box(gx - 1.3, gx + 1.3, Y + 11.4, Y + 11.8, gz - 4, gz + 4, "cyan", R_, collide=False)
    SC.box(gx - 4, gx + 4, Y, Y + 0.3, gz - 4, gz + 4, "path", R_)
    SC.sign("Creature Trail", gx - 1.3, Y + 16.5, gz, -90, 16, 3, color="#9BF6FF", bg="#14304A", key="sign_trail", group=R_, double=True)
    SC.prop("Hibiscus", gx, Y, gz - 10, group=R_)
    SC.prop("Hibiscus", gx, Y, gz + 10, group=R_)
    SC.marker("TrailGate", gx, Y + 0.5, gz, -90)
    # v0.4: planting at the foot of each facility (reference: lush bushes and flowers by the buildings)
    for (name, x, z) in (("Hibiscus", 40, 194), ("Hibiscus", 84, 194), ("Bush2", 92, 200), ("Bush1", -88, 154),
                         ("Hibiscus", -88, 248)):
        SC.prop(name, x, Y, z, group=G + "/Decor")
    for side in (-1, 1):
        for z in (122, 174):
            for dz in (-12, 12):
                SC.prop("Hibiscus", side * 80 - side * 4, Y + 0.4, z + dz, group=S_)
    # cherry trees framing the plaza
    for k, ang in enumerate((205, 245, 295, 335)):  # only on the pads side: the gym and the lab stay visible
        a = math.radians(ang)
        SC.prop("Cherry1" if k % 2 else "Cherry2", PC[0] + math.cos(a) * 62, Y, PC[1] + math.sin(a) * 62, group=G + "/Decor")
    # ---- leaderboards (south)
    B = G + "/Leaderboards"
    boards = (("Strength", "board_strength"), ("Distance", "board_distance"), ("Marksman", "board_marksman"),
              ("Income", "board_income"))
    for k, (name, key) in enumerate(boards):
        x = -51 + k * 34
        SC.prop("BoardFrame", x, Y, 268, yaw=0, group=B)
        SC.marker(f"Board{name}", x, Y + 15, 267.2, 0, w=21, h=24, key=key)
    SC.marker("Spawn", 0, Y + 0.5, 244, 0)
    # ---- decoration
    SC.prop("BoneArch", 0, Y + 0.4, 182, yaw=0, scale=1.2, group=G + "/Decor")
    SC.prop("FossilSkull", -118, Y - 1, 20, yaw=150, scale=2.6, group=G + "/Decor")
    SC.prop("Crystals8", 112, Y, 26, group=G + "/Decor")
    for t in range(14):
        a = t / 14 * 2 * math.pi
        x, z = PC[0] + math.cos(a) * 53, PC[1] + math.sin(a) * 53
        if z < 96 or abs(x) < 10 and z > 170:
            continue
        SC.prop("Lantern", x, Y + 0.4, z, group=G + "/Decor")
    for z in range(190, 258, 16):
        for side in (-1, 1):
            SC.prop("Lantern", side * 10, Y + 0.4, z, group=G + "/Decor")
    for z in range(196, 258, 22):
        for side in (-1, 1):
            SC.prop("FlowerBed1" if z % 2 else "FlowerBed2", side * 15, Y + 0.4, z, yaw=90, group=G + "/Decor")
    for (x, z) in ((-20, 172), (20, 172), (-20, 84), (20, 84)):
        SC.prop("Bench", x, Y + 0.4, z, yaw=yaw_to(x, z, PC[0], PC[1]) + 180, group=G + "/Decor")
    # trees and bushes around the edge of the island (avoid plots, facilities and paths)
    def free(x, z):
        if lobby_din(x, z) < 8:
            return False
        if abs(x) > PLOT_X - PLOT_SIZE / 2 - 6 and 40 < z < 256:
            return False
        if math.hypot(x - PC[0], z - PC[1]) < 56 or math.hypot(x - PORTAL[0], z - PORTAL[1]) < 76:
            return False
        if -92 < x < -32 and 148 < z < 252 or 28 < x < 96 and 160 < z < 240 or abs(x) < 68 and z > 236:
            return False
        if abs(x) < 16 and z > 170:
            return False
        if abs(abs(x) - 80) < 12 and (abs(z - 122) < 20 or abs(z - 174) < 20):
            return False  # sanctuary arches and banners
        if abs(abs(math.hypot(x - PC[0], z - PC[1])) - 62) < 7:
            return False  # ring of cherry trees
        return True

    placed = 0
    for _ in range(4000):
        if placed >= 60:
            break
        x, z = rnd.uniform(-185, 185), rnd.uniform(0, 300)
        if not free(x, z):
            continue
        d = lobby_din(x, z)
        name = rnd.choice(["Palm14", "Palm17", "Palm11"] if d < 24 else ["Broadleaf1", "Cherry1", "Broadleaf3", "Cherry2", "Bush1", "Bush2", "Bush3", "Hibiscus", "Palm14"])
        SC.prop(name, x, Y, z, group=G + "/Decor")
        placed += 1
    # ponds, streams and the two lobby waterfalls into the sea
    for (px, pz) in PONDS:
        SC.water.append([px, 21, pz, 16, 3, 16])
        sx = -1 if px < 0 else 1
        x = px + sx * 8
        while lobby_din(x, pz) > -2:
            x += sx * 4
        SC.water.append([(px + x) / 2, 22, pz, abs(x - px), 2, 6])
        SC.effect("waterfall", x, 22, pz, height=22, width=7, yaw=90 if sx < 0 else -90)
        SC.prop("Reeds1", px + 4, 20, pz + 6, group=G + "/Decor")
    # v0.3: no floating islands over the lobby any more - they hid the facilities (ChatGPT review)
    # invisible walls on the island rim so nobody falls into the sea by accident
    for t in range(48):
        a0 = t / 48 * 2 * math.pi
        a1 = (t + 1) / 48 * 2 * math.pi
        pts = []
        for a in (a0, a1):
            # walk the ray from the centre until the rim
            rr = 0
            while lobby_din(LOBBY_C[0] + math.cos(a) * rr, LOBBY_C[1] + math.sin(a) * rr) > 3:
                rr += 2
            pts.append((LOBBY_C[0] + math.cos(a) * rr, LOBBY_C[1] + math.sin(a) * rr))
        (ax, az), (bx, bz) = pts
        if az < 12 and abs(ax) < 40:
            continue  # the portal side stays open for the capsules
        SC.marker(f"Wall{t}", (ax + bx) / 2, Y + 10, (az + bz) / 2, yaw_to(ax, az, bx, bz), wall=round(math.hypot(bx - ax, bz - az) + 2, 1))


# ------------------------------------------------------------------ flight profile
def flight_profile():
    prof = []
    for m in range(0, 1101, 5):
        x = path_x(m)
        g = -20
        for dx in (-8, -4, 0, 4, 8):
            for dz in (-4, 0, 4):
                g = max(g, ground(x + dx, -m + dz))
        land = ground(x, -m)
        tp, fl = top_at(x, -m)
        prof.append((m, round(x, 2), g, land, 1 if (fl in ("river",) or land < 0) else 0))
    return prof


# distance level of detail for course props: trees and boulders far from the flight line use a coarse
# copy (voxels twice as big, about half the Parts). The ones near the line keep full detail.
LOD_PROPS = {"Palm14", "Palm17", "Palm11", "FortTower", "Seaweed16", "CoralBrainYellow", "CoralBrainOrange", "StormRock30", "Broadleaf1", "Broadleaf2", "Broadleaf3", "Jungle14a", "TreeFern8",
             "TreeFern11", "Mossy5", "Mossy3", "Cycad1", "Bush1", "Bush2", "Bush3"}
LOD_PROP_DIST = 60


def lod_props():
    n = 0
    for p in SC.props:
        name, x, z, gi = p[0], p[1], p[3], p[6]
        grp = SC.groups[gi]
        far = (grp.startswith("Course/") and abs(x - path_x(-z)) > LOD_PROP_DIST) or \
            (grp.startswith("Seas/") and abs(x - seas.line_x(-z)) > LOD_PROP_DIST + 20)
        if name in LOD_PROPS and far:
            p[0] = name + "Far"
            n += 1
    return n


def make_prop(name):
    if name.endswith("Far"):
        return coarse(worldprops.PROPS[name[:-3]](), 2, name)
    return worldprops.PROPS[name]()


# v0.4.1 art direction: no realistic textures (wood grain, slate, cobbles, grass, marble...).
# Props keep their colours on smooth plastic; only Neon, Glass and Metal keep their look.
STYLISED = {"Wood", "WoodPlanks", "Slate", "Cobblestone", "Marble", "Sandstone", "Grass", "LeafyGrass", "Ground",
            "Basalt", "Sand", "Pebble", "Fabric", "Granite", "Rock", "Brick", "Concrete", "Limestone", "Mud"}


def stylise(mat):
    return "SmoothPlastic" if mat in STYLISED else mat


def export(prop_models):
    models = {}
    for name in prop_models:
        mdl = make_prop(name)
        mdl.speckle_scale = 0.05  # less colour noise = fewer Parts (props are seen at a distance)
        boxes = mdl.mesh()
        keys = sorted({b["key"] for b in boxes})
        pal = []
        for k in keys:
            rgb, paint = mdl.color_of(k)
            pal.append([rgb[0], rgb[1], rgb[2], stylise(paint.mat), paint.transparency])
        bl = []
        for b in boxes:
            (x0, y0, z0), (x1, y1, z1) = b["min"], b["max"]
            bl.append([keys.index(b["key"]), (x0 + x1) / 2, (y0 + y1) / 2 + 0.5, -(z0 + z1) / 2, x1 - x0 + 1, y1 - y0 + 1, z1 - z0 + 1])
        models[name] = {"voxel": mdl.voxel, "palette": pal, "boxes": bl}
    palette = []
    for k in SC.pal_keys:
        hx, mat, tr = PAL[k]
        r, g, b = hex_rgb(hx)
        palette.append([r, g, b, mat, tr])
    return models, palette


def main():
    build_heightmap()
    lod_far()
    dress_course()  # may carve pools into the heightmap
    vox = voxelize()
    nterr = greedy(vox, C, S, C, X0, 0, Z0)
    nfar = far_mountains()
    dress_lobby()
    # dimension 2, the Buccaneer Seas, beside the Primordial Isle course
    PAL.update(seas.PAL)
    worldprops.PROPS.update(seaprops.PROPS)
    sea = seas.Seas(SC, fbm)
    nsea = sea.build()
    SC.water.extend(sea.water())
    print("seas terrain boxes:", nsea)
    print("far props:", lod_props())
    used = sorted({p[0] for p in SC.props})
    models, palette = export(used)
    prop_parts = sum(len(models[p[0]]["boxes"]) for p in SC.props)
    scene = {
        "palette": palette, "groups": SC.groups, "boxes": SC.boxes, "models": models, "props": SC.props,
        "markers": SC.markers, "fx": SC.fx, "signs": SC.signs, "water": SC.water,
    }
    os.makedirs(os.path.join(ROOT, "build"), exist_ok=True)
    with open(os.path.join(ROOT, "build", "world.json"), "w") as f:
        json.dump(scene, f, separators=(",", ":"))
    # runtime data for the scripts
    prof = flight_profile()
    lines = [
        "-- Generated by tools/world/worldgen.py. Do not edit by hand.\n",
        "-- profile: every 5 m along the flight line: {metres, x, highest ground near the line, ground at the line, water(0/1)}\n",
        "return {\n",
        f"\tseaLevel = {SEA},\n\tlobbyY = {LOBBY_Y},\n\tbarrierZ = {-BARRIER_M},\n",
        "\tprofile = {" + ",".join("{%d,%s,%s,%s,%d}" % (m, x, g, l, w) for (m, x, g, l, w) in prof) + "},\n",
        "\twater = {" + ",".join("{%s}" % ",".join(str(round(v, 2)) for v in wv) for wv in SC.water) + "},\n",
        "\t-- dimension 2: its course runs beside this one at x = courseX (1 stud = 5 m)\n",
        "\tseas = {\n",
        f"\t\tcourseX = {seas.SX},\n\t\tbarrierZ = {-seas.LENGTH},\n",
        "\t\tprofile = {" + ",".join("{%d,%s,%s,%s,%d}" % row for row in sea.profile()) + "},\n",
        "\t},\n",
        "}\n",
    ]
    with open(os.path.join(ROOT, "src", "shared", "Generated", "CourseData.luau"), "w") as f:
        f.write("".join(lines))
    print(f"terrain boxes {nterr}, horizon boxes {nfar}, authored+total boxes {len(SC.boxes)}")
    print(f"props {len(SC.props)} ({prop_parts} parts), models {len(models)}, markers {len(SC.markers)}, fx {len(SC.fx)}, signs {len(SC.signs)}")
    print(f"TOTAL PARTS ~ {len(SC.boxes) + prop_parts}")
    for g in SC.groups:
        gi = SC.groups.index(g)
        nb = sum(1 for b in SC.boxes if b[7] == gi)
        npp = sum(len(models[p[0]]["boxes"]) for p in SC.props if p[6] == gi)
        if nb + npp > 300:
            print(f"  {g}: {nb} boxes + {npp} prop parts")


if __name__ == "__main__":
    main()
