"""Quick isometric preview sheet of the D2 creatures (PIL only, no Blender).

Usage: python3 tools/voxel/preview_d2.py OUT.png
This is a modelling preview of our own voxel geometry, not a render from Roblox.
"""

import math
import sys

from PIL import Image, ImageDraw, ImageFont

from creatures_d2 import ALL_D2


def iso(m, cell=520, s=None):
    vox = m.colored()
    xs = [p[0] for p in vox]
    ys = [p[1] for p in vox]
    zs = [p[2] for p in vox]
    span = max(max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs)) + 1
    s = s or max(3, int(cell / (span * 1.9)))
    img = Image.new("RGB", (cell, cell), (196, 200, 208))
    d = ImageDraw.Draw(img)
    cx, cy = cell / 2, cell * 0.62
    ox, oy, oz = (max(xs) + min(xs)) / 2, min(ys), (max(zs) + min(zs)) / 2
    # rotate 3/4 view: head (+z) towards the viewer's right
    c, sn = math.cos(math.radians(-40)), math.sin(math.radians(-40))

    def proj(x, y, z):
        rx, rz = c * (x - ox) - sn * (z - oz), sn * (x - ox) + c * (z - oz)
        return cx + (rx - rz) * s * 0.87, cy - (y - oy) * s - (rx + rz) * s * 0.5

    order = sorted(vox, key=lambda p: (sn * (p[0] - ox) + c * (p[2] - oz)) + (c * (p[0] - ox) - sn * (p[2] - oz)) + p[1] * 0.01)
    for p in order:
        x, y, z = p
        rgb, paint = m.color_of(vox[p][0])
        top = [proj(x, y + 1, z), proj(x + 1, y + 1, z), proj(x + 1, y + 1, z + 1), proj(x, y + 1, z + 1)]
        f1 = [proj(x + 1, y, z), proj(x + 1, y + 1, z), proj(x + 1, y + 1, z + 1), proj(x + 1, y, z + 1)]
        f2 = [proj(x, y, z + 1), proj(x + 1, y, z + 1), proj(x + 1, y + 1, z + 1), proj(x, y + 1, z + 1)]
        for poly, k in ((f1, 0.72), (f2, 0.86), (top, 1.0)):
            d.polygon(poly, fill=tuple(min(255, int(v * k)) for v in rgb))
    return img


def main(out):
    cell = 420
    names = list(ALL_D2)
    sheet = Image.new("RGB", (cell * 5, cell * 2 + 0), (40, 44, 56))
    font = ImageFont.load_default()
    for i, n in enumerate(names):
        img = iso(ALL_D2[n](), cell)
        ImageDraw.Draw(img).text((12, 10), f"{n}  ({len(ALL_D2[n]().mesh())} Parts)", fill=(20, 20, 30), font=font)
        sheet.paste(img, ((i % 5) * cell, (i // 5) * cell))
    sheet.save(out)
    print("saved", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "previews/d2-buccaneer-creatures.png")


def side(m, cell=380, from_right=True):
    """Orthographic side view (z horizontal, y up): the silhouette that reads at a distance."""
    vox = m.colored()
    xs = [p[0] for p in vox]
    ys = [p[1] for p in vox]
    zs = [p[2] for p in vox]
    span = max(max(ys) - min(ys), max(zs) - min(zs)) + 1
    s = max(2, int(cell * 0.85 / span))
    img = Image.new("RGB", (cell, cell), (196, 200, 208))
    d = ImageDraw.Draw(img)
    zc, y0 = (max(zs) + min(zs)) / 2, min(ys)
    nearest = {}
    for p in vox:
        key = (p[1], p[2])
        depth = p[0] if from_right else -p[0]
        if key not in nearest or depth > nearest[key][0]:
            nearest[key] = (depth, p)
    xr = max(xs) - min(xs) + 1
    for (y, z), (depth, p) in nearest.items():
        rgb, _ = m.color_of(vox[p][0])
        k = 0.7 + 0.3 * (depth - min(xs)) / xr
        px = cell / 2 + (z - zc) * s
        py = cell * 0.92 - (y - y0 + 1) * s
        d.rectangle([px, py, px + s - 1, py + s - 1], fill=tuple(int(v * k) for v in rgb))
    return img
