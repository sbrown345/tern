"""Photographs the end's film: Tern as the sleepers leave it, dark, through the gap where they were, then the Petrel as she comes for them. `hand.py` cuts the pictures out.

blender -b --factory-startup --python demos/tern/art/farewell.py -- tern|petrel|own [samples] [pose ...]
"""
import json
import math
import random
import sys
from pathlib import Path

import bpy
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE / "cast")]
import afar
import forge as F
import outside as O
import petrel as P
from forge import at, turn

# Each of those put its own folder first, and `render` is the one in cast.
sys.path.insert(0, str(HERE / "cast"))

OUT = HERE.parents[2] / "out" / "tern" / "raw"
PIXELS = 466
# How many poses, how much farther from its middle each is than the one before, and how far the first is.
TERN, GROWS, FIRST = 30, 1.085, 3.95
PETREL, NEARS, SHIP_FIRST = 24, 1.098, 270.0
GONE = (23, 0)


def studio(under, sun):
    import render
    scene, cam = render.studio()
    for o in [o for o in scene.objects if o.type == "LIGHT"]:
        bpy.data.objects.remove(o)
    ramp = next(n for n in scene.world.node_tree.nodes if n.type == "VALTORGB").color_ramp.elements
    for e, colour in zip(ramp, ((0.10, 0.26, 0.60, 1), (0.035, 0.08, 0.18, 1), (0.004, 0.006, 0.012, 1), (0.004, 0.006, 0.012, 1))):
        e.color = colour
    scene.world.node_tree.nodes["Background"].inputs[1].default_value = under
    for way, energy, colour in sun:
        O.sun(way, energy, colour, 0.6)
    cam.data.type, cam.data.sensor_width, cam.data.lens, cam.data.clip_start, cam.data.clip_end = "PERSP", 1, 0.5, 0.01, 1000
    scene.render.resolution_x = scene.render.resolution_y = PIXELS
    return scene, cam


def look(cam, eye, to, lean=0):
    cam.location = eye
    cam.rotation_euler = (Vector(to) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    cam.rotation_euler.rotate_axis("Z", math.radians(lean))


def shoot(scene, cam, name, poses, wanted, samples, lamps):
    scene.cycles.samples = samples
    where = []
    for i, (eye, to, lean) in enumerate(poses):
        look(cam, eye, to, lean)
        bpy.context.view_layer.update()
        where.append([[round(v, 4) for v in (q.x, 1 - q.y)] for q in (world_to_camera_view(scene, cam, Vector(l)) for l in lamps)])
        if wanted and i not in wanted:
            continue
        scene.render.filepath = str(OUT / f"{name}-{i:02d}.png")
        bpy.ops.render.render(write_still=True)
    (OUT / f"{name}.json").write_text(json.dumps(where))


def tern(samples, wanted):
    scene, cam = studio(0.8, [((-0.90, -0.30, -0.34), 2.8, (1.0, 0.88, 0.72)), ((0.5, -0.75, 0.2), 0.7, (0.5, 0.7, 1.0))])
    O.materials()
    for name in ("window", "cold"):
        O.glow(name, (0.05, 0.08, 0.12), 0.12)
    O.glow("beacon", (0, 0, 0), 0)
    O.glow("seam", (1.0, 0.36, 0.06), 0.6)
    O.glow("lamp", (1.0, 0.50, 0.10), 14)
    F.material("fresh", (0.80, 0.82, 0.86), (0.95, 0.97, 1.0), 0.30, 0.5, wear=0.05, bevel=0.004)
    O.ring(random.Random(61), GONE)
    O.spokes()
    O.hub()
    O.wings()
    # Where the sleepers were, each end is shut by a door.
    for side in (-1, 1):
        with at(turn(side * 360 / O.CABINS, "Z")):
            F.box((side * 0.03, -O.RING, 0), (0.05, O.WIDE + 0.02, O.TALL + 0.02), "iron", 0.01)
            F.box((0, -O.RING, 0), (0.03, 0.16, 0.26), "copper", 0.01)
    for way, z, wide, tall in ((22, 0.02, 0.13, 0.19), (-24, -0.03, 0.17, 0.15), (-33, 0.05, 0.12, 0.16), (39, -0.02, 0.19, 0.20)):
        afar.patch(way, z, wide, tall)
    lamp = (0, -0.70, 0.02)
    F.ball(lamp, (0.045, 0.03, 0.045), "lamp")
    poses = []
    for i in range(TERN):
        far = FIRST * GROWS ** i - O.RING - O.WIDE / 2
        part = i / (TERN - 1)
        rise = 0.42 * far * min(1, far / 9) + 0.05
        poses.append(((0.16 * far * part, -O.RING - O.WIDE / 2 - far, rise), (0, -0.6 - 2.4 * (1 - part) ** 2, -0.35 * part), 9 * part))
    shoot(scene, cam, "tern", poses, wanted, samples, [lamp])


def petrel(samples, wanted):
    scene, cam = studio(0.5, [((0.55, 0.60, -0.45), 5.0, (1.0, 0.90, 0.76))])
    P.materials()
    O.glow("flood", (0.9, 0.96, 1.0), 20)
    P.far()
    P.near()
    lamps = [(0.6, -1.5, -1.0), (0.6, 1.5, -1.0), (1.2, 0, 2.0), (5.5, -1.0, 3.3), (20.2, -1.0, 3.3), (26.6, -1.8, 1.9), (11, 0, 0)]
    # The last is no lamp, but where her middle is.
    for l in lamps[:3]:
        F.ball(l, (0.16, 0.16, 0.16), "flood")
    poses = []
    for i in range(PETREL):
        far = SHIP_FIRST / NEARS ** i
        part = i / (PETREL - 1)
        way = math.radians(-112 - 26 * part)
        middle = (6 + 5 * part, 0, 0)
        poses.append(((middle[0] + far * math.sin(way) * 0.8, middle[1] + far * math.cos(way) * 0.8, -0.12 * far), middle, -7))
    shoot(scene, cam, "petrelcomes", poses, wanted, samples, lamps)


def own(samples, wanted):
    """The capsule that stands open, with its name over it, between two that are shut."""
    sys.path.insert(0, str(HERE.parents[1] / "kitbash" / "art"))
    import parts
    import rime
    import shop as S
    from mathutils import Matrix
    scene, cam = parts.stage()
    parts.quick(scene, samples)
    rime.model("own")
    bpy.context.view_layer.update()
    for x in (-1, 1):
        before = {*scene.objects}
        rime.capsules()
        bpy.context.view_layer.update()
        for o in {*scene.objects} - before:
            o.matrix_world = Matrix.Translation((x, 0, 0)) @ o.matrix_world
    S.plate(0.13, 0.87, 1.44, 1.70, -0.075, 0.0, "frame", 0.03, 0.010)
    S.plate(0.16, 0.84, 1.47, 1.67, -0.085, 0.0, "snow", 0.02, 0.006)
    for words, x, z, size in (("MECHANIC", 0.5, 1.545, 0.115), ("13", 0.5, 1.635, 0.05)):
        data = bpy.data.curves.new("name", "FONT")
        data.body, data.size, data.extrude, data.align_x, data.align_y, data.space_character = words, size, 0.003, "CENTER", "CENTER", 1.12
        o = bpy.data.objects.new("name", data)
        o.location, o.rotation_euler = (x, -0.088, z), (math.pi / 2, 0, 0)
        scene.collection.objects.link(o)
        o.data.materials.append(S.MADE["black"])
    cam.data.type, cam.data.sensor_width, cam.data.lens, cam.data.clip_start = "PERSP", 1, 0.95, 0.01
    cam.data.shift_x = cam.data.shift_y = 0
    look(cam, (0.62, -1.75, 0.98), (0.52, 0, 1.02))
    scene.render.resolution_x = scene.render.resolution_y = 2 * PIXELS
    scene.render.filepath = str(OUT / "own13.png")
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    what, *more = sys.argv[sys.argv.index("--") + 1:]
    {"tern": tern, "petrel": petrel, "own": own}[what](int(more[0]) if more else 64, [int(k) for k in more[1:]])
