"""Photographs the liquid metal: a body that has the mechanic's shape and stride, too tall, as it comes up out of its own pool.

blender -b --factory-startup --python demos/tern/art/cast/silver.py -- [pose ...]
"""
import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent), str(HERE.parents[2] / "kitbash" / "art")]
import machines
import plan as K
import render
import silver_sheets as S

RAW = K.OUT / "silver"
# In the body's own units, of which it is TALL high.
TALL = S.TALL
VOXEL = 0.013
FLOOR = (0.10, 0.12, 0.17, 1)
SHOULDER = Vector((-0.15, 0.0, TALL * 0.79))


def surroundings(world):
    """What it mirrors: a dark floor, lamps in a row at the horizon, and pale panels overhead. Alike on the left and the right, as half of the views are mirrored."""
    n, l = world.node_tree.nodes, world.node_tree.links
    n.clear()
    out, back = n.new("ShaderNodeOutputWorld"), n.new("ShaderNodeBackground")
    where, split, ramp = n.new("ShaderNodeTexCoord"), n.new("ShaderNodeSeparateXYZ"), n.new("ShaderNodeValToRGB")
    l.new(where.outputs["Generated"], split.inputs[0])
    span = n.new("ShaderNodeMapRange")
    span.inputs["From Min"].default_value = -1
    l.new(split.outputs["Z"], span.inputs["Value"])
    ramp.color_ramp.interpolation = "EASE"
    e = ramp.color_ramp.elements
    e[0].position, e[0].color = 0.0, FLOOR
    e[1].position, e[1].color = 1.0, (0.36, 0.45, 0.58, 1)
    for at, colour in ((0.30, (0.05, 0.06, 0.09)), (0.46, (0.012, 0.015, 0.025)), (0.52, (0.85, 0.52, 0.24)), (0.56, (0.95, 0.80, 0.60)), (0.62, (0.20, 0.25, 0.33)), (0.74, (0.42, 0.52, 0.66)), (0.86, (1.25, 1.4, 1.6))):
        e.new(at).color = (*colour, 1)
    l.new(span.outputs[0], ramp.inputs[0])
    l.new(ramp.outputs[0], back.inputs[0])
    back.inputs[1].default_value = 1.0
    l.new(back.outputs[0], out.inputs[0])


def chrome():
    m = bpy.data.materials.new("chrome")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.88, 0.90, 0.94, 1)
    b.inputs["Metallic"].default_value, b.inputs["Roughness"].default_value = 1.0, 0.07
    return m


def melted(mesh, up):
    """The body with only the part `up` of it out of its pool: the lower it is, the more it runs together."""
    sunk = (1 - up) * TALL * 0.98
    for v in mesh.vertices:
        x, y, z = v.co
        z -= sunk
        # What is near the floor spreads into the pool, like wax.
        foot = max(0.0, 1 - max(z, 0) / (0.10 + 0.22 * (1 - up)))
        wide = 1 + (0.25 + 1.6 * (1 - up)) * foot ** 2
        v.co = (x * wide, y * wide, z)


def torn(body, much):
    """The body as it comes apart: lumps that pull away from each other, with strings between them. At first some of it still stands."""
    chance = random.Random(5)
    points = [v.co.copy() for v in body.data.vertices]
    seeds = []
    while len(seeds) < 26:
        c = points[chance.randrange(len(points))]
        if all((c - s).length > 0.10 for s in seeds):
            seeds.append(c)
    ball = bpy.data.metaballs.new("lumps")
    ball.resolution, ball.threshold = 0.018, 0.35
    ends = []
    for c in seeds:
        way = Vector((c.x * 2.2, c.y * 2.2, (c.z - TALL * 0.5) * 0.45)) + Vector([chance.uniform(-0.12, 0.12) for _ in range(3)])
        ends.append(c * 0.98 + way * much)
        e = ball.elements.new()
        e.co, e.radius = ends[-1], chance.uniform(0.085, 0.15)
    for i, c in enumerate(seeds):
        k = min((k for k in range(len(seeds)) if k != i), key=lambda k: (seeds[k] - c).length)
        for n in range(1, 8):
            part = n / 8
            e = ball.elements.new()
            e.co, e.radius = ends[i].lerp(ends[k], part), 0.034 + 0.05 * abs(2 * part - 1) ** 3
    o = bpy.data.objects.new("lumps", ball)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.update()
    mesh = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    if much > 0.5:
        body.data = mesh
        return []
    # What still stands gets thin.
    for v in body.data.vertices:
        v.co = Vector((v.co.x * 0.94, v.co.y * 0.94, v.co.z))
    o = bpy.data.objects.new("lumps", mesh)
    bpy.context.scene.collection.objects.link(o)
    return [o]


def lump(seed):
    """A drop in the air, which is never round."""
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1, segments=64, ring_count=48)
    o = bpy.context.object
    for v in o.data.vertices:
        way = v.co.copy()
        v.co = way * S.POOL * (0.80 + 0.36 * noise.noise(way * 0.9 + Vector((seed * 7.3, 0, 0))) + 0.05 * noise.noise(way * 2.2 + Vector((0, seed * 3.1, 0))))
    return o


def pool(across, seed):
    """A drop of it on the floor, its edge uneven."""
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1, segments=96, ring_count=48)
    o = bpy.context.object
    for v in o.data.vertices:
        x, y, z = v.co
        a = math.atan2(y, x)
        r = across * (1 + 0.13 * noise.noise(Vector((math.cos(a) * 1.4 + seed, math.sin(a) * 1.4, 0))))
        ripples = 0.010 * noise.noise(Vector((x * 2.6 + seed * 5, y * 2.6, 0))) * (1 - x * x - y * y)
        v.co = (x * r, y * r, z * 0.035 + (ripples if z > 0 else 0))
    return o


def build(pose, metal):
    kind, n = pose[0], pose[1]
    before = {*bpy.data.objects}
    if kind == "walk":
        clip, up = ("walk", n * machines.STRIDE / S.STRIDE), 1.0
    elif kind == "rise":
        clip, up = ("walk", 0), S.RISES[n]
    else:
        clip, up = ("walk", 0), 1.0 if kind in ("strike", "tear") else 0.0
    if up > 0:
        machines.body(*clip, TALL / machines.TALL, 0)
    made = [o for o in bpy.data.objects if o not in before]
    if kind == "tear":
        made += torn(made[0], S.TEARS[n])
    for o in made:
        melted(o.data, up)
        cut(o, kind == "strike")
    if kind == "strike":
        made += reach(n)
    if kind == "drop":
        made.append(lump(n))
    elif up < 1:
        made.append(pool(S.POOL if kind == "pool" else 0.20 + 0.20 * (1 - up), 3 + n))
    bpy.ops.object.select_all(action="DESELECT")
    for o in made:
        o.select_set(True)
    bpy.context.view_layer.objects.active = made[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(made) > 1:
        bpy.ops.object.join()
    o = bpy.context.object
    o.data.materials.clear()
    o.data.materials.append(metal)
    for p in o.data.polygons:
        p.material_index = 0
    # One skin over all of it, with nothing sharp left.
    skin = o.modifiers.new("skin", "REMESH")
    skin.mode, skin.voxel_size, skin.use_smooth_shade = "VOXEL", VOXEL, True
    soft = o.modifiers.new("soft", "SMOOTH")
    soft.factor, soft.iterations = 0.5, 10 if kind in ("tear", "pool", "drop") else round(34 + 40 * (1 - up))
    return o


def reach(n):
    """The arm runs out into a long point: first drawn back, then through whoever is in front."""
    shoulder = SHOULDER
    tip = Vector((-0.42, 0.10, TALL * 1.18)) if n == 0 else Vector((-0.06, -1.0, TALL * 0.60))
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.088, location=shoulder)
    ball = bpy.context.object
    way = tip - shoulder
    bpy.ops.mesh.primitive_cone_add(radius1=0.07, radius2=0.010, depth=way.length, location=shoulder + way / 2, vertices=24)
    o = bpy.context.object
    o.rotation_euler = way.to_track_quat("Z", "Y").to_euler()
    return [ball, o]


def cut(o, armless):
    """Takes away what is under the floor, and the arm that becomes a point."""
    b = bmesh.new()
    b.from_mesh(o.data)
    if armless:
        # Into the shoulder, as a skin with a gap in it can't be made whole.
        for v in b.verts:
            if v.co.x < SHOULDER.x and v.co.z < SHOULDER.z:
                v.co = SHOULDER
    bmesh.ops.bisect_plane(b, geom=[*b.verts, *b.edges, *b.faces], plane_co=(0, 0, -0.015), plane_no=(0, 0, -1), clear_outer=True)
    bmesh.ops.holes_fill(b, edges=[e for e in b.edges if e.is_boundary])
    b.to_mesh(o.data)
    b.free()


def aim(cam, kind):
    down = math.radians(S.LOOKS_DOWN) if kind == "pool" else 0
    away, lying = S.NEARER.get(kind, S.AWAY), kind in ("pool", "drop")
    cam.location = (0, -away * math.cos(down), away * math.sin(down) if lying else S.EYE)
    cam.rotation_euler = (math.pi / 2 - down, 0, 0)
    cam.data.lens, cam.data.shift_y = 36 * away / S.frame(kind), 0 if lying else (S.MIDDLE - S.EYE) / S.frame(kind)


def main(names):
    RAW.mkdir(parents=True, exist_ok=True)
    scene, cam = render.studio()
    for o in [o for o in scene.objects if o.type == "LIGHT"]:
        bpy.data.objects.remove(o)
    surroundings(scene.world)
    scene.cycles.samples = 48
    floor = next(n for n in scene.world.node_tree.nodes if n.type == "VALTORGB").color_ramp.elements[0]
    metal = chrome()
    cam.data.sensor_width = 36
    for pose, views in S.POSES.items():
        name = f"{pose[0]}{pose[1]}"
        if names and name not in names:
            continue
        o = build(pose, metal)
        frame = S.frame(pose[0])
        # What is in the air has more light from below, or its lower half would be lost against the dark.
        floor.color = (0.42, 0.46, 0.54, 1) if pose[0] == "drop" else FLOOR
        aim(cam, pose[0])
        scene.render.resolution_x = scene.render.resolution_y = round(frame * S.TAKEN)
        for v in views:
            o.rotation_euler.z = -math.radians(v)
            scene.render.filepath = str(RAW / f"{name}-{v:g}.png")
            bpy.ops.render.render(write_still=True)
        bpy.data.objects.remove(o)


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
