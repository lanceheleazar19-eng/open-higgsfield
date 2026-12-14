"""Render the generated Primordial Isle map in Blender (same boxes and props as the game).
Usage: <python with bpy> preview_map.py OUT_DIR [shot ...]   shots: top, plaza, jungle, volcano, crater"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402

import mapgen  # noqa: E402
import render as R  # noqa: E402
from creatures import ALL, capsule  # noqa: E402
from props import ALL_PROPS  # noqa: E402
from vox import hex_rgb  # noqa: E402

SHOTS = {
    # name: (camera location in Roblox coords, target in Roblox coords, lens)
    "top": ((0, 900, -480), (0, 0, -480), 18),
    "plaza": ((0, 45, 150), (0, 15, 0), 28),
    "track": ((0, 30, 40), (0, 8, -200), 30),
    "jungle": ((40, 40, -170), (0, 5, -330), 28),
    "river": ((-60, 45, -420), (40, 5, -520), 28),
    "volcano": ((-40, 50, -560), (100, 30, -720), 26),
    "crater": ((0, 40, -760), (0, 5, -960), 28),
}


def rb(p):  # Roblox -> Blender coordinates
    return (p[0], -p[2], p[1])


def build_scene(M, with_creatures=True):
    R.reset_scene(res=(1280, 720), samples=24, bg=(0.55, 0.75, 0.95), bg_strength=0.9)
    sc = bpy.context.scene
    boxes = []
    for (cx, cy, cz, sx, sy, sz, key) in M.boxes:
        hx, mat, tr = mapgen.PAL[key]
        boxes.append((cx, cy, cz, sx, sy, sz, hex_rgb(hx), mat))
    R.add_boxes("Terrain", boxes)
    meshes = {}
    for (name, x, y, z, rot) in M.props:
        if name not in meshes:
            ob = R.add_boxes(name, R.model_boxes(ALL_PROPS[name]()))
            meshes[name] = ob.data
            bpy.data.objects.remove(ob)
        o = bpy.data.objects.new(name, meshes[name])
        sc.collection.objects.link(o)
        o.location = rb((x, y, z))
        o.rotation_euler = (0, 0, math.radians(rot))
    if with_creatures:
        # a few creatures and capsules on the pedestals, like a player's display
        names = list(ALL)
        peds = [m for m in M.markers if m["kind"] == "pedestal"]
        for i, mk in enumerate(peds[:24]):
            n = names[i % len(names)]
            ob = R.add_boxes(n, R.model_boxes(ALL[n](), scale=1.0))
            ob.location = rb(mk["pos"])
            ob.rotation_euler = (0, 0, math.radians(180))
        for mk in M.markers:
            if mk["kind"] == "pad":
                ob = R.add_boxes("cap", R.model_boxes(capsule()))
                x, y, z = mk["pos"]
                ob.location = rb((x, y + 2.5, z))
    R.add_light("SUN", (0, 0, 100), 4.0, rot=(math.radians(40), math.radians(10), math.radians(30)), color=(1, 0.95, 0.85))


def shoot(out, name):
    loc, tgt, lens = SHOTS[name]
    for o in [o for o in bpy.data.objects if o.name.startswith(("Cam", "Tgt"))]:
        bpy.data.objects.remove(o)
    R.add_camera(rb(loc), rb(tgt), lens=lens)
    bpy.context.scene.camera.data.clip_end = 5000
    R.render(os.path.join(out, f"map_{name}.png"))


if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    M = mapgen.build()
    build_scene(M)
    for s in sys.argv[2:] or list(SHOTS):
        shoot(out, s)
        print("shot", s, flush=True)
