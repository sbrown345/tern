"""Photographs the cast. Each picture keeps one part of a machine and cuts out what stands in front of it.

blender -b --factory-startup --python demos/tern/art/cast/render.py -- keeper bowed,up [views] [parts] [enlarged]
"""
import math
import os
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import flyer
import forge
import heavy
import keeper
import roles

BUILDS = {"keeper": keeper, "flyer": flyer, "heavy": heavy}
# What each part shows, then what is cut out of it.
PARTS = {
    "body": ({"body"}, set()),
    "arm": ({"arm", "lamp", "dull", "cage"}, {"body"}),
    "all": ({"body", "arm", "lamp", "dull", "cage"}, set()),
    "lamp": ({"lamp", "glass", "cage"}, {"body", "arm"}),
    "lit": ({"body", "arm", "lamp", "glass", "cage"}, set()),
}


def sun(name, way, energy, size):
    data = bpy.data.lights.new(name, "SUN")
    data.energy, data.angle = energy, math.radians(size)
    o = bpy.data.objects.new(name, data)
    o.rotation_euler = Vector(way).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(o)


def pick_device():
    """The graphics card through OptiX or Metal, or else the processor."""
    prefs = bpy.context.preferences.addons["cycles"].preferences
    for kind in () if "CAST_CPU" in os.environ else ("OPTIX", "METAL"):
        try:
            prefs.compute_device_type = kind
        except TypeError:
            continue
        prefs.get_devices()
        for d in prefs.devices:
            d.use = d.type == kind
        if any(d.use for d in prefs.devices):
            return "GPU"
    return "CPU"


def studio():
    """Light that is alike on the left and the right, since half of the views are mirrored."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.preferences.addon_enable(module="cycles")
    scene = bpy.context.scene
    world = bpy.data.worlds.new("w")
    scene.world = world
    world.use_nodes = True
    n, l = world.node_tree.nodes, world.node_tree.links
    where, split, ramp = n.new("ShaderNodeTexCoord"), n.new("ShaderNodeSeparateXYZ"), n.new("ShaderNodeValToRGB")
    span = n.new("ShaderNodeMapRange")
    span.inputs["From Min"].default_value = -1
    l.new(where.outputs["Generated"], split.inputs[0])
    l.new(split.outputs["Z"], span.inputs["Value"])
    l.new(span.outputs[0], ramp.inputs[0])
    e = ramp.color_ramp.elements
    e[0].position, e[0].color, e[1].position, e[1].color = 0.2, (0.06, 0.06, 0.06, 1), 1.0, (1, 1, 1, 1)
    e.new(0.50).color = (0.16, 0.16, 0.16, 1)
    e.new(0.70).color = (1.0, 1.0, 1.0, 1)
    l.new(ramp.outputs[0], n["Background"].inputs[0])
    n["Background"].inputs[1].default_value = 0.8
    sun("key", (0, 0.62, -1), 2.6, 14)
    for s in (-1, 1):
        sun(f"rim{s}", (s, -0.55, -0.5), 1.7, 10)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    r = scene.render
    r.engine = "CYCLES"
    scene.cycles.device = pick_device()
    scene.cycles.samples, scene.cycles.use_denoising = 64, True
    scene.cycles.use_auto_tile, scene.cycles.tile_size = True, 512
    scene.cycles.max_bounces = 5
    r.use_persistent_data = r.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    r.image_settings.file_format, r.image_settings.color_mode, r.image_settings.color_depth = "PNG", "RGBA", "8"
    return scene, cam


def main(name, pose, views, parts, enlarged):
    shot = roles.SHOTS[name]
    frame = shot.get("wider", {}).get(pose, shot["frame"])
    away = shot.get("nearer", {}).get(pose, shot["away"])
    scene, cam = studio()
    forge.materials()
    BUILDS[name].build(pose)
    hub = bpy.data.objects.new("hub", None)
    scene.collection.objects.link(hub)
    pieces = [o for o in scene.objects if o.type == "MESH"]
    for o in pieces:
        o.parent = hub
    cam.location = (0, -away, shot["eye"])
    cam.rotation_euler = (math.pi / 2, 0, 0)
    # Blender has no lens shorter than 1.
    cam.data.sensor_width, cam.data.lens, cam.data.shift_y = 36, 36 * away / frame, (shot["middle"] - shot["eye"]) / frame
    scene.render.resolution_x = scene.render.resolution_y = round(frame * shot["taken"] * enlarged)
    lights = [o for o in scene.objects if o.type == "LIGHT"]
    for part in parts:
        shown, gone = PARTS[part]
        for o in pieces:
            o.hide_render = o["layer"] not in shown | gone
            o.is_holdout = o["layer"] in gone
        for o in lights:
            o.hide_render = part == "lamp"
        scene.world.node_tree.nodes["Background"].inputs[1].default_value = 0.10 if part == "lamp" else 0.8
        for v in views:
            hub.rotation_euler.z = -v * math.pi / 8
            scene.render.filepath = str(roles.RAW / f"{name}-{pose}-{part}-{v:g}.png")
            bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    roles.RAW.mkdir(parents=True, exist_ok=True)
    for pose in args[1].split(","):
        main(args[0], pose, [float(v) for v in args[2].split(",")] if len(args) > 2 else range(9), args[3].split(",") if len(args) > 3 else ["all"], float(args[4]) if len(args) > 4 else 1)
