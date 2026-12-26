"""What is bolted to the flat sides of the big machine's legs, seen straight on. Each stays clear of the edges of its side, as the watch only leans it to fit.

blender -b --factory-startup --python demos/tern/art/cast/limbs.py
"""
import math
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import forge as F
from orbit import lamp
from render import pick_device


def studs(places, y=-0.012, r=0.010):
    for x, z in places:
        F.rivet((x, y, z), (0, -1, 0), r)


def shin(w, h):
    """w and h are half of the side's size."""
    F.slab(F.cut(w * 1.44, h * 0.62, 0.03, (0, h * 0.58)), -0.012, 0.01, "plate", 0.005, "Y")
    F.slab(F.cut(w * 1.44, h * 0.80, 0.03, (0, -h * 0.30)), -0.012, 0.01, "plate", 0.005, "Y")
    for s in (-1, 1):
        F.pipe([(s * w * 0.40, -0.028, -h * 0.80), (s * w * 0.40, -0.028, h * 0.95)], 0.013, "copper", 0)
        for z in (-0.62, -0.05, 0.45, 0.82):
            F.collar((s * w * 0.40, -0.028, z * h), (s * w * 0.40, -0.028, 9), 0.019, 0.018, "rivet")
        studs([(s * w * 0.60, z * h) for z in (-0.64, -0.36, 0.02, 0.34, 0.60, 0.82)])
    F.box((0, -0.014, h * 0.19), (w * 1.5, 0.03, 0.03), "steel", 0.005)
    F.box((0, -0.012, -h * 0.84), (w * 1.6, 0.03, 0.05), "iron", 0.006)
    studs([(x * w, -h * 0.84) for x in (-0.6, -0.2, 0.2, 0.6)], -0.028)


def knee(w, h):
    F.slab(F.cut(w * 1.7, h * 1.7, 0.06), -0.012, 0.01, "steel", 0.006, "Y")
    F.disc((0, -0.02, 0), (0, -1, 0), w * 0.62, 0.05, "enamel", 0.010, 64)
    F.disc((0, -0.045, 0), (0, -1, 0), w * 0.40, 0.04, "copper", 0.008, 48)
    F.disc((0, -0.065, 0), (0, -1, 0), w * 0.17, 0.03, "rivet", 0.006)
    studs([(w * 0.51 * math.cos(t), w * 0.51 * math.sin(t)) for t in (math.tau * k / 10 for k in range(10))], -0.046)
    studs([(a * w * 0.72, b * h * 0.72) for a in (-1, 1) for b in (-1, 1)], -0.014, 0.014)


def thigh(w, h):
    F.slab(F.cut(w * 1.3, h * 1.55, 0.05, (0, h * 0.05)), -0.012, 0.01, "plate", 0.005, "Y")
    F.slab([(-0.05, -h * 0.85), (0.05, -h * 0.85), (0.035, h * 0.35), (-0.035, h * 0.35)], -0.04, 0, "iron", 0.008, "Y")
    F.pipe([(0, -0.055, h * 0.30), (0, -0.055, h * 0.80)], 0.022, "rivet", 0)
    studs([(a * w * 0.52, b * h) for a in (-1, 1) for b in (-0.62, -0.25, 0.12, 0.48, 0.74)])


def foot(w, h):
    F.slab(F.cut(w * 1.5, h * 1.2, 0.03), -0.012, 0.01, "iron", 0.006, "Y")
    studs([(a * w, 0) for a in (-0.6, -0.2, 0.2, 0.6)], -0.016, 0.016)


# Half the size of each side, in squares, and how many pixels it gets.
SIDES = {"shin": (shin, 0.135, 0.665, 56, 276), "knee": (knee, 0.23, 0.225, 88, 86), "thigh": (thigh, 0.205, 0.58, 64, 181), "foot": (foot, 0.26, 0.115, 96, 42)}


def main():
    for name, (build, w, h, wide, tall) in SIDES.items():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.preferences.addon_enable(module="cycles")
        scene = bpy.context.scene
        F.materials()
        build(w, h)
        world = scene.world = bpy.data.worlds.new("w")
        world.use_nodes = True
        world.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.85, 1.0, 1)
        world.node_tree.nodes["Background"].inputs[1].default_value = 0.45
        for g in ("torch",):
            bpy.context.view_layer.lightgroups.add(name=g)
        sun = lamp("SUN", "torch", 3.6, angle=math.radians(4))
        sun.rotation_euler = (math.radians(52), 0, math.radians(-28))
        cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
        scene.collection.objects.link(cam)
        scene.camera = cam
        cam.data.type, cam.data.ortho_scale = "ORTHO", 2 * max(w, h)
        cam.location, cam.rotation_euler = (0, -2, 0), (math.pi / 2, 0, 0)
        r = scene.render
        r.engine = "CYCLES"
        scene.cycles.device = pick_device()
        scene.cycles.samples, scene.cycles.use_denoising = 64, True
        r.film_transparent = True
        r.resolution_x, r.resolution_y = wide * 2, tall * 2
        scene.view_settings.view_transform = "Standard"
        r.image_settings.file_format, r.image_settings.color_mode = "PNG", "RGBA"
        r.filepath = str(Path(__file__).resolve().parent / "limbs" / f"{name}.png")
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main()
