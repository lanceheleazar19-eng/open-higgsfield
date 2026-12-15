"""Contact sheet of the avatar poses dumped by tools/voxel/body_dump.luau (the game's BodyPose code).

Blender preview (approximate lighting), not a Roblox capture.
Usage: <python with bpy> preview_body.py BODY.json OUT.png
"""

from __future__ import annotations

import json
import math
import os
import sys
import tempfile

sys.path.insert(0, os.path.dirname(__file__))

import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

import render as R  # noqa: E402

COLORS = {
    "Head": (245, 205, 48), "Torso": (13, 105, 172), "UpperTorso": (13, 105, 172), "LowerTorso": (40, 80, 150),
    "bar": (239, 227, 196), "post": (107, 68, 37), "bell": (70, 62, 58),
}


def color_of(name: str):
    if name in COLORS:
        return COLORS[name]
    if "Arm" in name or "Hand" in name:
        return (245, 205, 48)
    if "Leg" in name or "Foot" in name:
        return (75, 151, 75)
    return (180, 180, 180)


def mat(rgb):
    key = f"m{rgb}"
    if key in bpy.data.materials:
        return bpy.data.materials[key]
    m = bpy.data.materials.new(key)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*[R.srgb_to_lin(c) for c in rgb], 1)
    b.inputs["Roughness"].default_value = 0.6
    return m


def box(name, comps, size, rgb):
    x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = comps
    # Roblox (x, y, z) -> Blender (x, -z, y)
    conv = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
    rot = Matrix(((r00, r01, r02), (r10, r11, r12), (r20, r21, r22)))
    m3 = conv @ rot @ conv.transposed()
    bpy.ops.mesh.primitive_cube_add(size=1)
    ob = bpy.context.active_object
    ob.name = name
    mw = m3.to_4x4()
    mw.translation = Vector((x, -z, y))
    ob.matrix_world = mw
    ob.scale = (size[0], size[2], size[1])
    ob.data.materials.append(mat(rgb))


def main():
    frames = json.load(open(sys.argv[1]))
    out = sys.argv[2]
    tmp = tempfile.mkdtemp(prefix="body_tiles_")
    tiles = []
    for i, f in enumerate(frames):
        R.reset_scene(res=(360, 440), samples=24, bg=(0.78, 0.84, 0.92), bg_strength=1.0)
        bpy.ops.mesh.primitive_plane_add(size=30, location=(0, 0, 0))
        bpy.context.active_object.data.materials.append(mat((120, 160, 110)))
        for p in f["parts"]:
            box(p["name"], p["cf"], p["size"], color_of(p["name"]))
        for name, comps, size in f["extra"]:
            box(name, comps, size, color_of(name))
        sun = bpy.data.lights.new("sun", "SUN")
        sun.energy = 3.5
        so = bpy.data.objects.new("sun", sun)
        so.rotation_euler = (math.radians(50), math.radians(10), math.radians(30))
        bpy.context.scene.collection.objects.link(so)
        cam = bpy.data.cameras.new("cam")
        cam.lens = 50
        co = bpy.data.objects.new("cam", cam)
        bpy.context.scene.collection.objects.link(co)
        bpy.context.scene.camera = co
        # diagonal front view (the in-game training camera is also a front 3/4 view)
        target = Vector((0, 0, 4.2 if "pull-up" in f["label"] else 2.6))
        co.location = target + Vector((7.5, 13.5, 1.8))
        co.rotation_euler = (target - co.location).to_track_quat("-Z", "Y").to_euler()
        path = os.path.join(tmp, f"{i:02d}.png")
        bpy.context.scene.render.filepath = path
        bpy.ops.render.render(write_still=True)
        tiles.append((path, f["label"]))
    cols = 8
    rows = math.ceil(len(tiles) / cols)
    W, H = 360, 440
    sheet = Image.new("RGB", (cols * W, rows * (H + 30) + 40), (30, 30, 36))
    d = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("DejaVuSans.ttf", 17)
    except OSError:
        font = ImageFont.load_default()
    d.text((12, 10), "Blender preview of the in-game BodyPose code (approximate lighting) - not a Roblox capture", fill=(255, 220, 120), font=font)
    for i, (path, label) in enumerate(tiles):
        x, y = (i % cols) * W, 40 + (i // cols) * (H + 30)
        sheet.paste(Image.open(path), (x, y))
        d.text((x + 8, y + H + 5), label, fill=(235, 235, 235), font=font)
    sheet.save(out)
    print(out)


main()
