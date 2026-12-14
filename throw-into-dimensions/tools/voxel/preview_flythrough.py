"""Blender flythrough of the generated map: the capsule leaves a pad, crosses the portal and flies the
whole track, roughly following the in-game camera path (Flight.luau). Preview only, not Roblox.
Usage: <python with bpy> preview_flythrough.py OUT_DIR [seconds] [fps] [start_frame]"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402

import mapgen  # noqa: E402
import preview_map as PM  # noqa: E402
import render as R  # noqa: E402
from creatures import capsule  # noqa: E402


def lerp(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def bezier(p0, p1, p2, t):
    return lerp(lerp(p0, p1, t), lerp(p1, p2, t), t)


def smooth(t):
    return t * t * (3 - 2 * t)


def capsule_pos(t, pad, land_z=-960.0):
    """t in [0, 1] over the whole flight. 12 % pad -> portal, the rest along the track."""
    portal = (0.0, 25.0, 0.0)
    if t < 0.12:
        u = smooth(t / 0.12)
        return bezier((pad[0], pad[1] + 3, pad[2]), (pad[0] * 0.5, 40.0, pad[2] * 0.5), portal, u)
    u = (t - 0.12) / 0.88
    u = 1 - (1 - u) ** 1.6  # fast out of the portal, easing into the landing
    z = land_z * u
    y = 9 + (25 - 9) * (1 - u) + 38 * math.sin(math.pi * u)
    return (0.0, y, z)


def main():
    out = sys.argv[1]
    seconds = float(sys.argv[2]) if len(sys.argv) > 2 else 8
    fps = int(sys.argv[3]) if len(sys.argv) > 3 else 24
    start = int(sys.argv[4]) if len(sys.argv) > 4 else 0
    os.makedirs(out, exist_ok=True)
    M = mapgen.build()
    PM.build_scene(M)
    sc = bpy.context.scene
    sc.render.resolution_x, sc.render.resolution_y = 960, 540
    sc.cycles.samples = 12
    pads = sorted([m["pos"] for m in M.markers if m["kind"] == "pad"], key=lambda p: abs(p[0]))
    pad = pads[0]
    cap = R.add_boxes("flycap", R.model_boxes(capsule(), scale=1.6))
    cam, tgt = R.add_camera((0, 0, 0), (0, 0, 0), lens=24)
    cam.data.clip_end = 5000
    n = int(seconds * fps)
    prev = capsule_pos(0, pad)
    for f in range(n):
        t = f / (n - 1)
        p = capsule_pos(t, pad)
        ahead = capsule_pos(min(1, t + 0.02), pad)
        cap.location = PM.rb(p)
        cap.rotation_euler = (0, 0, (t * 18) % (2 * math.pi))
        # behind and above the capsule, looking down the track
        back = (p[0] - (ahead[0] - p[0]) * 0.0, p[1] + 7, p[2] + 20)
        if t < 0.12:
            back = (p[0] + 6, p[1] + 9, p[2] + 24)
        cam.location = PM.rb(back)
        tgt.location = PM.rb((ahead[0], ahead[1] - 2, ahead[2] - 25))
        prev = p
        if f < start:
            continue
        R.render(os.path.join(out, f"f{f:04d}.png"))
        print("frame", f, "/", n, flush=True)
    del prev


if __name__ == "__main__":
    main()
