"""Photographs what turns, from below and through half a turn, with each light in a layer of its own and where every pixel is.

blender -b --factory-startup --python demos/tern/art/cast/orbit.py -- head [row,row] [every]
"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import around as O
import forge
import giant
from render import pick_device


def lamp(kind, group, energy, **more):
    data = bpy.data.lights.new(group, kind)
    data.energy = energy
    for key, value in more.items():
        setattr(data, key, value)
    o = bpy.data.objects.new(group, data)
    bpy.context.scene.collection.objects.link(o)
    o.lightgroup = group
    return o


def main(who, rows, every):
    away, half, side, pitches = O.SHOTS[who]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.preferences.addon_enable(module="cycles")
    scene = bpy.context.scene
    forge.materials()
    # Its glass is dark until it wakes.
    forge.light("eye", (1.0, 0.36, 0.16), (0.95, 0.10, 0.03), 2.2)
    giant.BUILDS[who]()
    view = bpy.context.view_layer
    for g in O.LIGHTS:
        view.lightgroups.add(name=g)
    for o in scene.objects:
        if o.get("layer") == "lens":
            o.lightgroup = "own"
    view.use_pass_position = True
    world = scene.world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.7, 1.0, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.16
    world.lightgroup = "torch"
    torch = lamp("SUN", "torch", 3.4, angle=math.radians(4))
    own = lamp("AREA", "own", 40 if who == "claw" else 5, color=(1.0, 0.16, 0.07), size=0.5)
    if who == "claw":
        own.location = (0, -1.45, 1.0)
    else:
        own.location = Matrix.Rotation(math.radians(giant.DROOPS), 3, "X") @ Vector((0, -0.42, 0))
    own.rotation_euler = (-own.location).to_track_quat("-Z", "Y").to_euler()
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.sensor_width, cam.data.lens = 36, 36 * away / (2 * half)
    r = scene.render
    r.engine = "CYCLES"
    scene.cycles.device = pick_device()
    scene.cycles.samples, scene.cycles.use_denoising, scene.cycles.max_bounces = 48, True, 4
    r.use_persistent_data = r.film_transparent = True
    r.resolution_x = r.resolution_y = side * O.TAKEN
    r.image_settings.media_type = "MULTI_LAYER_IMAGE"
    r.image_settings.file_format, r.image_settings.color_depth = "OPEN_EXR_MULTILAYER", "16"
    for row in rows or range(len(pitches)):
        for k in range(0, O.STEPS, every):
            eye, right, up = (Vector(v) for v in O.basis(k * O.TURN, math.radians(pitches[row])))
            cam.matrix_world = Matrix.Translation(eye * away) @ Matrix((right, up, eye)).transposed().to_4x4()
            # On a shoulder, so that what it lights has a dark side.
            torch.matrix_world = Matrix((right, up, (eye + 0.42 * up - 0.32 * right).normalized())).transposed().to_4x4()
            torch.rotation_euler = (-(eye + 0.42 * up - 0.32 * right)).to_track_quat("-Z", "Y").to_euler()
            r.filepath = str(O.OUT / f"{O.name(who, row, k)}.exr")
            bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    O.OUT.mkdir(parents=True, exist_ok=True)
    main(args[0], [int(v) for v in args[1].split(",")] if len(args) > 1 and args[1] != "all" else None, int(args[2]) if len(args) > 2 else 1)
