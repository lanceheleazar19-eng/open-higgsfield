"""Voxel toolkit for Throw into Dimensions!

One source of truth for creatures, props and the map:
  - author voxel models in Python (boxes, mirrored boxes, carving),
  - add per-voxel shade variation ("speckle") like the voxel references,
  - greedy-mesh them into as few boxes as possible,
  - export the boxes to Luau (Roblox builds Parts from them),
  - and render the very same boxes in Blender for visual review.

Coordinates while authoring: x = right, y = up, z = forward (the head points to +z).
Export to Roblox: (x, y, z) -> (x, y, -z), so models face -Z (Roblox LookVector).
"""

from __future__ import annotations

import colorsys
import random
from dataclasses import dataclass, field


def hex_rgb(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


def shade(rgb: tuple[int, int, int], f: float) -> tuple[int, int, int]:
    r, g, b = (c / 255 for c in rgb)
    hh, ll, ss = colorsys.rgb_to_hls(r, g, b)
    ll = max(0.0, min(1.0, ll * f))
    r, g, b = colorsys.hls_to_rgb(hh, ll, ss)
    return round(r * 255), round(g * 255), round(b * 255)


# Materials understood by the Luau builder and the Blender renderer.
SPECKLE_SCALE = 0.6  # global speckle amount: lower = fewer Parts in Roblox

PLASTIC = "SmoothPlastic"
NEON = "Neon"
GLASS = "Glass"
METAL = "Metal"


@dataclass
class Paint:
    """A palette entry: color, material, and how much it speckles."""

    hex: str
    mat: str = PLASTIC
    speckle: float = 0.0  # probability that a surface voxel gets a lighter or darker shade
    spread: float = 0.10  # +-10 % lightness for speckled voxels
    transparency: float = 0.0


@dataclass
class Model:
    name: str
    voxel: float = 0.25  # size of one voxel in studs
    paints: dict[str, Paint] = field(default_factory=dict)
    vox: dict[tuple[int, int, int], tuple[str, str]] = field(default_factory=dict)  # pos -> (paint, group)
    groups: dict[str, dict] = field(default_factory=dict)  # name -> {pivot, parent}
    seed: int = 1
    speckle_scale: float = 1.0  # per-model multiplier (props use less to save Parts)

    # ---------- authoring ----------
    def paint(self, key: str, hex_: str, **kw) -> None:
        self.paints[key] = Paint(hex_, **kw)

    def group(self, name: str, pivot: tuple[float, float, float], parent: str | None = None) -> None:
        self.groups[name] = {"pivot": pivot, "parent": parent}

    def box(self, x0, x1, y0, y1, z0, z1, p: str, g: str = "body", mirror: bool = False) -> None:
        """Fill an inclusive box. mirror=True also fills the box mirrored across x = 0.
        For mirrored limbs pass the group name with a '#' (e.g. 'leg#'): it becomes 'legR'/'legL'."""
        xa, xb = min(x0, x1), max(x0, x1)
        for x in range(xa, xb + 1):
            for y in range(min(y0, y1), max(y0, y1) + 1):
                for z in range(min(z0, z1), max(z0, z1) + 1):
                    self.vox[(x, y, z)] = (p, g.replace("#", "R"))
                    if mirror:
                        self.vox[(-x, y, z)] = (p, g.replace("#", "L"))

    def sym(self, x0, x1, y0, y1, z0, z1, p, g="body"):
        self.box(x0, x1, y0, y1, z0, z1, p, g, mirror=True)

    def carve(self, x0, x1, y0, y1, z0, z1, mirror: bool = False) -> None:
        for x in range(min(x0, x1), max(x0, x1) + 1):
            for y in range(min(y0, y1), max(y0, y1) + 1):
                for z in range(min(z0, z1), max(z0, z1) + 1):
                    self.vox.pop((x, y, z), None)
                    if mirror:
                        self.vox.pop((-x, y, z), None)

    def recolor(self, x0, x1, y0, y1, z0, z1, p: str, mirror: bool = False, only: str | None = None) -> None:
        """Repaint existing voxels (keeps their group)."""
        for x in range(min(x0, x1), max(x0, x1) + 1):
            for y in range(min(y0, y1), max(y0, y1) + 1):
                for z in range(min(z0, z1), max(z0, z1) + 1):
                    for xx in ((x, -x) if mirror else (x,)):
                        v = self.vox.get((xx, y, z))
                        if v and (only is None or v[0] == only):
                            self.vox[(xx, y, z)] = (p, v[1])

    def ellipsoid(self, cx, cy, cz, rx, ry, rz, p, g="body") -> None:
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
                for z in range(int(cz - rz) - 1, int(cz + rz) + 2):
                    if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 + ((z - cz) / rz) ** 2 <= 1.0:
                        self.vox[(x, y, z)] = (p, g)

    def cylinder(self, cx, cz, r, y0, y1, p, g="body", hollow_r: float | None = None) -> None:
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            for z in range(int(cz - r) - 1, int(cz + r) + 2):
                d2 = (x - cx) ** 2 + (z - cz) ** 2
                if d2 <= r * r and (hollow_r is None or d2 > hollow_r * hollow_r):
                    for y in range(y0, y1 + 1):
                        self.vox[(x, y, z)] = (p, g)

    def line(self, pts: list[tuple[int, int, int]], p: str, g: str = "body", mirror: bool = False) -> None:
        """Paint (or add) single voxels along a polyline: used for lava cracks, stripes and lightning."""
        for (a, b) in zip(pts, pts[1:]):
            n = max(abs(b[0] - a[0]), abs(b[1] - a[1]), abs(b[2] - a[2]), 1)
            for i in range(n + 1):
                q = tuple(round(a[k] + (b[k] - a[k]) * i / n) for k in range(3))
                for qq in ((q, (-q[0], q[1], q[2])) if mirror else (q,)):
                    old = self.vox.get(qq)
                    self.vox[qq] = (p, old[1] if old else g)

    # ---------- processing ----------
    def exposed(self, pos) -> bool:
        x, y, z = pos
        for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)):
            if (x + d[0], y + d[1], z + d[2]) not in self.vox:
                return True
        return False

    def colored(self) -> dict[tuple[int, int, int], tuple[str, str]]:
        """Return pos -> (color key, group), where color key is 'paint' or 'paint+'/'paint-' (speckle)."""
        rnd = random.Random(self.seed)
        out = {}
        for pos in sorted(self.vox):
            p, g = self.vox[pos]
            paint = self.paints[p]
            key = p
            if paint.speckle > 0 and self.exposed(pos) and rnd.random() < paint.speckle * SPECKLE_SCALE * self.speckle_scale:
                key = p + ("+" if rnd.random() < 0.5 else "-")
            out[pos] = (key, g)
        return out

    def color_of(self, key: str) -> tuple[tuple[int, int, int], Paint]:
        base = key.rstrip("+-")
        paint = self.paints[base]
        rgb = hex_rgb(paint.hex)
        if key.endswith("+"):
            rgb = shade(rgb, 1 + paint.spread)
        elif key.endswith("-"):
            rgb = shade(rgb, 1 - paint.spread)
        return rgb, paint

    def mesh(self) -> list[dict]:
        """Greedy meshing per group and color.
        Hidden (fully enclosed) voxels act as wildcards and may be absorbed by any box,
        which lets big single-color boxes swallow the interior."""
        col = self.colored()
        hidden = {p for p in col if not self.exposed(p)}
        boxes = []
        done: set = set()
        order = sorted(col, key=lambda p: (p[1], p[2], p[0]))
        for start in order:
            if start in done or start in hidden:
                continue
            key, grp = col[start]

            def ok(p):
                if p not in col or col[p][1] != grp:
                    return False
                if p in hidden:
                    return True
                return p not in done and col[p][0] == key

            x0, y0, z0 = start
            x1, y1, z1 = x0, y0, z0
            while ok((x1 + 1, y0, z0)):
                x1 += 1
            while all(ok((x, y1 + 1, z0)) for x in range(x0, x1 + 1)):
                y1 += 1
            while all(ok((x, y, z1 + 1)) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)):
                z1 += 1
            for x in range(x0, x1 + 1):
                for y in range(y0, y1 + 1):
                    for z in range(z0, z1 + 1):
                        if (x, y, z) not in hidden:
                            done.add((x, y, z))
            boxes.append({"min": (x0, y0, z0), "max": (x1, y1, z1), "key": key, "group": grp})
        # hidden voxels never covered by any box would leave holes only inside the model: harmless.
        return boxes

    def bounds(self):
        xs = [p[0] for p in self.vox]
        ys = [p[1] for p in self.vox]
        zs = [p[2] for p in self.vox]
        return (min(xs), max(xs)), (min(ys), max(ys)), (min(zs), max(zs))


# ---------- Luau export ----------

def fmt(v: float) -> str:
    s = f"{v:.3f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def export_model_luau(m: Model, extra: dict | None = None) -> str:
    """One Luau table literal per model. Boxes are packed in a string to keep the source small:
    'group,colorIndex,x,y,z,sx,sy,sz;...' in voxel units (center of box, Roblox axes)."""
    boxes = m.mesh()
    keys = sorted({b["key"] for b in boxes})
    groups = list(m.groups) or ["body"]
    for b in boxes:
        if b["group"] not in groups:
            groups.append(b["group"])
    palette = []
    for k in keys:
        rgb, paint = m.color_of(k)
        palette.append(f'{{{rgb[0]},{rgb[1]},{rgb[2]},"{paint.mat}",{fmt(paint.transparency)}}}')
    parts = []
    for b in boxes:
        (x0, y0, z0), (x1, y1, z1) = b["min"], b["max"]
        cx, cy, cz = (x0 + x1) / 2, (y0 + y1) / 2 - 0.5 + 0.5, (z0 + z1) / 2
        # voxel (i) spans [i-0.5, i+0.5]; y is shifted so the lowest voxel layer (y=0) sits on the ground
        cy = (y0 + y1) / 2 + 0.5
        sx, sy, sz = x1 - x0 + 1, y1 - y0 + 1, z1 - z0 + 1
        parts.append(
            f"{groups.index(b['group']) + 1},{keys.index(b['key']) + 1},{fmt(cx)},{fmt(cy)},{fmt(-cz)},{sx},{sy},{sz}"
        )
    gl = []
    for g in groups:
        info = m.groups.get(g, {"pivot": (0, 0, 0), "parent": None})
        px, py, pz = info["pivot"]
        parent = info["parent"]
        gl.append(
            f'{{name="{g}",pivot={{{fmt(px)},{fmt(py + 0.5)},{fmt(-pz)}}},parent={("\"" + parent + "\"") if parent else "nil"}}}'
        )
    (bx0, bx1), (by0, by1), (bz0, bz1) = m.bounds()
    ext = ""
    if extra:
        for k, v in extra.items():
            ext += f"{k}={v},"
    return (
        f'{{voxel={fmt(m.voxel)},size={{{bx1 - bx0 + 1},{by1 - by0 + 1},{bz1 - bz0 + 1}}},'
        f"palette={{{','.join(palette)}}},groups={{{','.join(gl)}}},{ext}"
        f'boxes="{";".join(parts)}"}}'
    )


def coarse(m: Model, f: int = 2, name: str | None = None) -> Model:
    """Distance level of detail: the same model on an f-times bigger voxel grid.
    Each coarse cell that holds any voxel takes the most common paint inside it, so thin parts (palm
    fronds, branches) keep their silhouette. One rig group: far props are never animated."""
    out = Model(name or m.name + "Far", voxel=m.voxel * f, seed=m.seed)
    out.paints = dict(m.paints)
    out.speckle_scale = m.speckle_scale
    cells: dict[tuple[int, int, int], dict[str, int]] = {}
    for (x, y, z), (p, _g) in m.vox.items():
        c = cells.setdefault((x // f, y // f, z // f), {})
        c[p] = c.get(p, 0) + 1
    for pos, counts in cells.items():
        out.vox[pos] = (max(sorted(counts), key=lambda k: counts[k]), "body")
    return out
