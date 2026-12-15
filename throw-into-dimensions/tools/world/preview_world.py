"""Blender preview of build/world.json (the same boxes and props that build_place.luau puts in the place).
Usage: <python with bpy> tools/world/preview_world.py OUT_DIR [shot ...]
These are Blender previews, NOT Roblox screenshots (no Roblox materials, water, atmosphere or effects)."""

import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "voxel"))
import bpy  # noqa: E402

import render as R  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))

SHOTS = {
    # name: (camera position, target) in Roblox coordinates, lens
    "lobby_air": ((0, 190, 420), (0, 20, 130), 24),
    "lobby_spawn": ((0, 34, 262), (0, 30, 90), 22),
    "lobby_plots": ((40, 50, 150), (118, 24, 140), 22),
    "lobby_portal": ((0, 52, 150), (0, 52, 30), 22),
    "lobby_gym": ((-14, 46, 120), (-62, 34, 175), 20),
    "lobby_lab": ((14, 46, 130), (62, 34, 200), 20),
    "launch": ((0, 70, 120), (0, 10, -160), 26),
    "jungle": ((30, 70, -170), (0, 10, -340), 24),
    "river": ((60, 80, -400), (-150, 20, -490), 24),
    "volcano": ((-120, 90, -560), (220, 90, -760), 22),
    "crater": ((0, 90, -780), (0, 0, -930), 24),
    "top": ((0, 1600, -480), (0, 0, -479), 30),
    # Buccaneer Seas (dimension 2), x = 1400
    "seas_portal": ((1400, 60, 90), (1400, 20, -160), 26),
    "seas_reef": ((1480, 70, -20), (1380, -6, -200), 24),
    "seas_cove": ((1340, 70, -200), (1220, 20, -310), 22),
    "seas_wrecks": ((1460, 60, -390), (1390, 0, -530), 24),
    "seas_fog": ((1400, 50, -600), (1420, 10, -760), 24),
    "seas_eye": ((1400, 150, -700), (1400, 0, -930), 24),
    "seas_top": ((1400, 1700, -480), (1400, 0, -479), 30),
}


def rb(p):
    return (p[0], -p[2], p[1])


def water_material():
    m = bpy.data.materials.new("Water")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.05, 0.45, 0.6, 1)
    b.inputs["Roughness"].default_value = 0.08
    b.inputs["Transmission Weight"].default_value = 0.4
    return m


def build(scene):
    R.reset_scene(res=(1280, 720), samples=16, bg=(0.55, 0.75, 0.97), bg_strength=1.0)
    sc = bpy.context.scene
    pal = scene["palette"]
    boxes = []
    for b in scene["boxes"]:
        p = pal[b[6]]
        if p[4] >= 1:
            continue
        mat = p[3] if p[3] in ("Neon", "Glass", "Metal") else "SmoothPlastic"
        boxes.append((b[0], b[1], b[2], b[3], b[4], b[5], (p[0], p[1], p[2]), mat))
    R.add_boxes("World", boxes)
    meshes = {}
    for (name, x, y, z, yaw, scale, _g) in scene["props"]:
        if name not in meshes:
            md = scene["models"][name]
            v = md["voxel"]
            bl = []
            for (pi, cx, cy, cz, sx, sy, sz) in md["boxes"]:
                p = md["palette"][pi]
                mat = p[3] if p[3] in ("Neon", "Glass", "Metal") else "SmoothPlastic"
                bl.append((cx * v, cy * v, cz * v, sx * v, sy * v, sz * v, (p[0], p[1], p[2]), mat))
            ob = R.add_boxes(name, bl)
            meshes[name] = ob.data
            bpy.data.objects.remove(ob)
        o = bpy.data.objects.new(name, meshes[name])
        sc.collection.objects.link(o)
        o.location = rb((x, y, z))
        o.rotation_euler = (0, 0, math.radians(yaw))
        o.scale = (scale, scale, scale)
    # sea and terrain-water regions
    bpy.ops.mesh.primitive_plane_add(size=6000, location=(0, 400, -0.2))
    sea = bpy.context.object
    sea.data.materials.append(water_material())
    for (cx, cy, cz, sx, sy, sz) in scene["water"]:
        if sy > 40:
            continue  # the deep sea of dimension 2: the plane above already shows its surface
        bpy.ops.mesh.primitive_cube_add(size=1, location=rb((cx, cy, cz)))
        w = bpy.context.object
        w.scale = (sx, sz, sy)
        w.data.materials.append(bpy.data.materials["Water"])
    R.add_light("SUN", (0, 0, 100), 4.2, rot=(math.radians(42), math.radians(8), math.radians(205)), color=(1, 0.93, 0.82))


def shoot(out, name):
    loc, tgt, lens = SHOTS[name]
    for o in [o for o in bpy.data.objects if o.name.startswith(("Cam", "Tgt"))]:
        bpy.data.objects.remove(o)
    R.add_camera(rb(loc), rb(tgt), lens=lens)
    bpy.context.scene.camera.data.clip_end = 8000
    R.render(os.path.join(out, f"world_{name}.png"))


if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    with open(os.path.join(ROOT, "build", "world.json")) as f:
        scene = json.load(f)
    build(scene)
    for s in sys.argv[2:] or list(SHOTS):
        shoot(out, s)
        print("shot", s, flush=True)
