"""Render every creature (3/4 view, grey studio background like the reference sheet) and a montage.

Usage: <python with bpy> preview_creatures.py OUT_DIR [name ...]
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

from PIL import Image  # noqa: E402

import render as R  # noqa: E402
from creatures import ALL, capsule  # noqa: E402
from creatures_d2 import ALL_D2, AMBIENT_D2  # noqa: E402

ALL = {**ALL, **ALL_D2, **AMBIENT_D2}

out = sys.argv[1]
names = sys.argv[2:] or list(ALL) + ["Capsule"]
os.makedirs(out, exist_ok=True)

files = []
for name in names:
    m = capsule() if name == "Capsule" else ALL[name]()
    boxes = R.model_boxes(m)
    R.reset_scene(res=(520, 340), samples=40)
    R.add_boxes(name, boxes, rot_z=math.radians(-118))
    (x0, x1), (y0, y1), (z0, z1) = m.bounds()
    h = (y1 - y0 + 1) * m.voxel
    length = max((z1 - z0 + 1), (x1 - x0 + 1)) * m.voxel
    size = max(h * 1.25, length * 0.8)
    cz = h * 0.48
    R.ground(size=size * 20, z=0, color=(0.5, 0.5, 0.5))
    R.studio_lights(center=(0, 0, cz), dist=size * 1.6)
    R.add_camera((size * 0.35, -size * 2.2, cz + size * 0.45), (0, 0, cz), lens=50)
    f = os.path.join(out, f"{name}.png")
    R.render(f)
    files.append(f)
    print("rendered", name, "boxes:", len(boxes), flush=True)

# montage: 5 columns
ims = [Image.open(f) for f in files]
w, hh = ims[0].size
cols = 5 if len(ims) >= 5 else len(ims)
rows = (len(ims) + cols - 1) // cols
sheet = Image.new("RGB", (w * cols, hh * rows), (128, 128, 128))
for i, im in enumerate(ims):
    sheet.paste(im, ((i % cols) * w, (i // cols) * hh))
sheet.save(os.path.join(out, "montage.png"))
