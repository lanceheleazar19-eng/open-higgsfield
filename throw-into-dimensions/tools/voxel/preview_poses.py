"""Render creature poses exported by tools/voxel/pose_dump.luau (the real client animation code).

Each pose is drawn from the generated model data the game builds (src/shared/Generated/
CreatureModels.luau): every rig group is placed with its Motor6D chain and joint Transform, so
what you see is the in-game pose (preview, approximate lighting).

Usage: <python with bpy> preview_poses.py POSES.json OUT_DIR
"""

from __future__ import annotations

import json
import math
import os
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))

import bpy  # noqa: E402
import bmesh  # noqa: E402

from PIL import Image, ImageDraw, ImageFont  # noqa: E402

import render as R  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GEN = os.path.join(ROOT, "src", "shared", "Generated", "CreatureModels.luau")


def parse_models(path):
    text = open(path).read()
    out = {}
    for m in re.finditer(r'\["([^"]+)"\] = \{voxel=([\d.]+),size=\{[\d,]+\},palette=\{(.*?)\},groups=\{(.*?)\},boxes="([^"]*)"', text):
        name, voxel = m.group(1), float(m.group(2))
        pal = [(int(a), int(b), int(c), mat) for a, b, c, mat in re.findall(r'\{(\d+),(\d+),(\d+),"(\w+)",[\d.]+\}', m.group(3))]
        groups = []
        for g in re.finditer(r'\{name="(\w+)",pivot=\{([-\d.]+),([-\d.]+),([-\d.]+)\},parent=(nil|"(\w+)")\}', m.group(4)):
            groups.append({"name": g.group(1), "pivot": (float(g.group(2)), float(g.group(3)), float(g.group(4))), "parent": g.group(6)})
        boxes = [tuple(float(v) for v in b.split(",")) for b in m.group(5).split(";") if b]
        out[name] = {"voxel": voxel, "palette": pal, "groups": groups, "boxes": boxes}
    return out


# 4x4 matrices as nested lists (row-major), Roblox axes
def mat_cf(x, y, z, r):
    return [[r[0], r[1], r[2], x], [r[3], r[4], r[5], y], [r[6], r[7], r[8], z], [0, 0, 0, 1]]


def mat_t(x, y, z):
    return [[1, 0, 0, x], [0, 1, 0, y], [0, 0, 1, z], [0, 0, 0, 1]]


def mul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(4)) for j in range(4)] for i in range(4)]


def apply(m, p):
    return tuple(m[i][0] * p[0] + m[i][1] * p[1] + m[i][2] * p[2] + m[i][3] for i in range(3))


def world_mats(model, joints):
    s = model["voxel"]
    gs = {g["name"]: g for g in model["groups"]}
    cache = {}

    def w(name):
        if name in cache:
            return cache[name]
        g = gs[name]
        px, py, pz = (v * s for v in g["pivot"])
        if g["parent"]:
            ppx, ppy, ppz = (v * s for v in gs[g["parent"]]["pivot"])
            base = mul(w(g["parent"]), mat_t(px - ppx, py - ppy, pz - ppz))
        else:
            base = mat_t(px, py, pz)
        j = joints.get(name)
        tr = mat_cf(j[0], j[1], j[2], j[3:]) if j else mat_t(0, 0, 0)
        cache[name] = mul(base, tr)
        return cache[name]

    return {name: mul(w(name), mat_t(*(-v * s for v in gs[name]["pivot"]))) for name in gs}


def add_posed(model, joints, name):
    s = model["voxel"]
    mats = world_mats(model, joints)
    names = [g["name"] for g in model["groups"]]
    me = bpy.data.meshes.new(name)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    bm = bmesh.new()
    col = bm.loops.layers.color.new("Col")
    kinds = []
    for b in model["boxes"]:
        gi, pi, cx, cy, cz, sx, sy, sz = b
        m = mats[names[int(gi) - 1]]
        r, g_, bl, mat = model["palette"][int(pi) - 1]
        if mat not in kinds:
            kinds.append(mat)
        vs = []
        for dx in (-1, 1):
            for dy in (-1, 1):
                for dz in (-1, 1):
                    p = apply(m, ((cx + dx * sx / 2) * s, (cy + dy * sy / 2) * s, (cz + dz * sz / 2) * s))
                    vs.append(bm.verts.new((p[0], -p[2], p[1])))
        lin = (R.srgb_to_lin(r), R.srgb_to_lin(g_), R.srgb_to_lin(bl), 1.0)
        for f in [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]:
            face = bm.faces.new([vs[i] for i in f])
            face.material_index = kinds.index(mat)
            for lp in face.loops:
                lp[col] = lin
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    for k in kinds:
        me.materials.append(R.material(k))
    ob.rotation_euler = (0, 0, math.radians(-118))
    return ob


def main():
    poses = json.load(open(sys.argv[1]))
    out = sys.argv[2]
    os.makedirs(out, exist_ok=True)
    models = parse_models(GEN)
    files = []
    for spec, p in poses.items():
        model = models[p["species"]]
        R.reset_scene(res=(480, 360), samples=24)
        add_posed(model, p["joints"], "Pose")
        s = model["voxel"]
        h = max(b[4] + b[7] / 2 for b in model["boxes"]) * s
        size = h * 1.9
        cz = h * 0.5
        R.ground(size=size * 20, z=0, color=(0.5, 0.5, 0.5))
        R.studio_lights(center=(0, 0, cz), dist=size * 1.6)
        R.add_camera((size * 0.35, -size * 2.2, cz + size * 0.45), (0, 0, cz), lens=50)
        f = os.path.join(out, re.sub(r"[^\w.]+", "_", spec) + ".png")
        R.render(f)
        im = Image.open(f).convert("RGB")
        d = ImageDraw.Draw(im)
        d.text((8, 6), spec, fill=(255, 255, 255), font=ImageFont.load_default(18))
        im.save(f)
        files.append(f)
    ims = [Image.open(f) for f in files]
    w, hh = ims[0].size
    cols = min(5, len(ims))
    rows = (len(ims) + cols - 1) // cols
    sheet = Image.new("RGB", (w * cols, hh * rows), (128, 128, 128))
    for i, im in enumerate(ims):
        sheet.paste(im, ((i % cols) * w, (i // cols) * hh))
    sheet.save(os.path.join(out, "poses.png"))
    print("rendered", len(files))


main()
