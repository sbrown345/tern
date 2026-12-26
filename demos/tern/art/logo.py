"""Builds Tern's name out of the station's own plates, under the bird it is called after.

blender -b --factory-startup --python demos/tern/art/logo.py
"""
import math
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE / "cast")]
import bpy

import forge as F
import letters
import outside
import render
from forge import at, shift

NAME = "TERN"
OUT = HERE.parents[2] / "out" / "tern" / "raw" / "logo.png"
APART = 2.0
# Half of the bird, from its beak round its wing to its tail: right and up.
BIRD = [(0, 0.95), (0.12, 0.62), (0.20, 0.36), (0.95, 0.74), (1.55, 0.60), (3.05, -0.30), (1.60, 0.16), (0.95, 0.14), (0.27, -0.12), (0.17, -0.50), (0.46, -1.45), (0.0, -0.72)]


def plates(stroke, weight, front, back, skin):
    for i, shape in enumerate(letters.outlines(stroke, weight)):
        # No two in the same plane, or they would show through each other.
        F.slab([(x, letters.TALL - y) for x, y in shape], front - i * 0.002, back, skin, 0, "Y")


def plain(name, colour, metal, rough):
    """Without the wear that `forge` puts at edges, as the strokes' plates overlap."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value, b.inputs["Metallic"].default_value, b.inputs["Roughness"].default_value = (*colour, 1), metal, rough
    F.MATERIALS[name] = m


def main():
    scene, cam = render.studio()
    for o in [o for o in scene.objects if o.type == "LIGHT"]:
        bpy.data.objects.remove(o)
    outside.sun((0.55, 0.75, -0.75), 4.2, (1.0, 0.92, 0.80), 3)
    outside.sun((-0.7, 0.4, 0.6), 1.2, (0.35, 0.60, 1.0), 10)
    F.MATERIALS.clear()
    plain("enamel", (0.80, 0.76, 0.66), 0.0, 0.45)
    plain("copper", (0.62, 0.20, 0.07), 0.6, 0.35)
    long = sum(letters.wide(c) for c in NAME) + APART * (len(NAME) - 1)
    x = -long / 2
    for c in NAME:
        with at(shift(x, 0, 0)):
            for stroke in letters.LETTERS[c]:
                plates(stroke, 1.42, 0.10, 0.75, "copper")
                plates(stroke, 1.08, -0.12, 0.2, "enamel")
        x += letters.wide(c) + APART
    with at(shift(0, 0, 8.9) @ F.Matrix.Scale(1.25, 4)):
        for s in (-1, 1):
            half = [(s * a, b) for a, b in BIRD]
            F.slab(half, -0.08, 0.10, "enamel", 0.02, "Y")
            F.slab([(s * a * 1.03, b * 1.0 - 0.10) for a, b in BIRD], 0.10, 0.32, "copper", 0.02, "Y")
    cam.location, cam.rotation_euler = (0, -60, 4.6), (math.pi / 2, 0, 0)
    cam.data.sensor_width, cam.data.lens = 1, 60 / (long + 3.2)
    scene.render.resolution_x, scene.render.resolution_y = 1500, 900
    scene.cycles.samples = 64
    scene.render.filepath = str(OUT)
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main()
