"""Blender (bpy) preview renderer for voxel models and the map.

Renders exactly the boxes that the game builds, so ChatGPT can review shapes, colors and proportions.
Lighting and materials only approximate Roblox (Future lighting + Bloom); the geometry is identical.
Run with the Python that has the `bpy` module installed.
"""

from __future__ import annotations

import math

import bpy
import bmesh

from vox import GLASS, METAL, NEON, Model


def reset_scene(res=(900, 600), samples=48, bg=(0.5, 0.5, 0.5), bg_strength=1.0):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.film_transparent = False
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    world = bpy.data.worlds.new("W")
    sc.world = world
    world.use_nodes = True
    bgn = world.node_tree.nodes["Background"]
    bgn.inputs[0].default_value = (*bg, 1)
    bgn.inputs[1].default_value = bg_strength
    return sc


_mats: dict = {}


def material(kind: str):
    if kind in _mats:
        return _mats[kind]
    m = bpy.data.materials.new(kind)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    attr = nt.nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "Col"
    nt.links.new(attr.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.45
    if kind == NEON:
        nt.links.new(attr.outputs["Color"], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = 3.0
    elif kind == GLASS:
        bsdf.inputs["Transmission Weight"].default_value = 0.85
        bsdf.inputs["Roughness"].default_value = 0.05
        bsdf.inputs["Alpha"].default_value = 0.55
    elif kind == METAL:
        bsdf.inputs["Metallic"].default_value = 0.9
        bsdf.inputs["Roughness"].default_value = 0.3
    _mats[kind] = m
    return m


def srgb_to_lin(c: float) -> float:
    c = c / 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def add_boxes(name: str, boxes: list[tuple], location=(0, 0, 0), rot_z=0.0):
    """boxes: (cx, cy, cz, sx, sy, sz, (r,g,b), material) in Roblox axes (x right, y up, -z forward), studs.
    Blender: X = x, Y = -z (so Roblox forward (-Z) becomes Blender +Y), Z = y."""
    me = bpy.data.meshes.new(name)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    kinds = []
    for (cx, cy, cz, sx, sy, sz, rgb, mat) in boxes:
        if mat not in kinds:
            kinds.append(mat)
        mi = kinds.index(mat)
        X, Y, Z = cx, -cz, cy
        hx, hy, hz = sx / 2, sz / 2, sy / 2
        vs = [bm.verts.new((X + dx * hx, Y + dy * hy, Z + dz * hz)) for dx in (-1, 1) for dy in (-1, 1) for dz in (-1, 1)]
        faces = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        lin = (srgb_to_lin(rgb[0]), srgb_to_lin(rgb[1]), srgb_to_lin(rgb[2]), 1.0)
        for f in faces:
            face = bm.faces.new([vs[i] for i in f])
            face.material_index = mi
            for loop in face.loops:
                loop[col_layer] = lin
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    for k in kinds:
        me.materials.append(material(k))
    ob.location = location
    ob.rotation_euler = (0, 0, rot_z)
    return ob


def model_boxes(m: Model, scale: float = 1.0) -> list[tuple]:
    out = []
    s = m.voxel * scale
    for b in m.mesh():
        (x0, y0, z0), (x1, y1, z1) = b["min"], b["max"]
        rgb, paint = m.color_of(b["key"])
        out.append(
            (
                (x0 + x1) / 2 * s,
                ((y0 + y1) / 2 + 0.5) * s,
                -(z0 + z1) / 2 * s,
                (x1 - x0 + 1) * s,
                (y1 - y0 + 1) * s,
                (z1 - z0 + 1) * s,
                rgb,
                paint.mat,
            )
        )
    return out


def add_light(kind, loc, energy, rot=(0, 0, 0), size=1.0, color=(1, 1, 1)):
    ld = bpy.data.lights.new(kind + "L", kind)
    ld.energy = energy
    ld.color = color
    if kind == "AREA":
        ld.size = size
    if kind == "SUN":
        ld.angle = math.radians(8)
    lo = bpy.data.objects.new(kind + "L", ld)
    lo.location = loc
    lo.rotation_euler = rot
    bpy.context.scene.collection.objects.link(lo)
    return lo


def add_camera(loc, target, lens=50, ortho_scale=None):
    cd = bpy.data.cameras.new("Cam")
    cd.lens = lens
    if ortho_scale:
        cd.type = "ORTHO"
        cd.ortho_scale = ortho_scale
    co = bpy.data.objects.new("Cam", cd)
    co.location = loc
    bpy.context.scene.collection.objects.link(co)
    tgt = bpy.data.objects.new("Tgt", None)
    tgt.location = target
    bpy.context.scene.collection.objects.link(tgt)
    c = co.constraints.new("TRACK_TO")
    c.target = tgt
    c.track_axis = "TRACK_NEGATIVE_Z"
    c.up_axis = "UP_Y"
    bpy.context.scene.camera = co
    return co, tgt


def studio_lights(center=(0, 0, 1), dist=10.0):
    cx, cy, cz = center
    add_light("SUN", (0, 0, 10), 3.2, rot=(math.radians(50), 0, math.radians(-35)))
    add_light("AREA", (cx - dist, cy + dist * 0.6, cz + dist * 0.8), 900 * dist / 10, size=dist)
    add_light("AREA", (cx + dist, cy - dist, cz + dist * 0.4), 300 * dist / 10, size=dist)


def ground(size=200, z=0.0, color=(0.5, 0.5, 0.5)):
    bpy.ops.mesh.primitive_plane_add(size=size, location=(0, 0, z))
    pl = bpy.context.active_object
    m = bpy.data.materials.new("Ground")
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*color, 1)
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.8
    pl.data.materials.append(m)
    return pl


def render(path: str):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
