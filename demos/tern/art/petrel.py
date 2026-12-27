"""Photographs the Petrel, the supply ship, from the side that passes the Star Deck. Lengths are in squares, its nose at 0 and its engines at LONG. What is nearer to the glass is a picture of its own, so that the two shift against each other as she goes by.

blender -b --factory-startup --python demos/tern/art/petrel.py [-- samples]
"""
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
RAW = HERE.parents[2] / "out" / "tern" / "raw"
LONG, TALL, PIXELS = 30.0, 7.6, 72
sys.path[:0] = [str(HERE), str(HERE / "cast")]
import forge as F
import outside
from forge import at, shift, turn


def materials():
    outside.materials()
    F.material("pale", (0.66, 0.64, 0.58), (0.9, 0.87, 0.8), 0.5, wear=0.5, chips=0.25, stains=0.5, bevel=0.03, grime=0.7)
    F.material("rust", (0.44, 0.15, 0.07), (0.80, 0.42, 0.25), 0.55, 0.1, wear=0.6, chips=0.4, stains=0.6, bevel=0.03)
    F.material("navy", (0.05, 0.10, 0.19), (0.32, 0.40, 0.5), 0.5, 0.1, wear=0.6, chips=0.3, stains=0.5, bevel=0.03)
    F.material("ochre", (0.55, 0.33, 0.08), (0.85, 0.65, 0.35), 0.5, 0.1, wear=0.6, chips=0.4, stains=0.5, bevel=0.03)
    F.material("letters", (0.055, 0.07, 0.10), (0.3, 0.3, 0.3), 0.6, wear=0.3)
    outside.glow("deadglass", (0.02, 0.05, 0.08), 0.6)


def text(words, x, y, z, size, name="letters"):
    data = bpy.data.curves.new("text", "FONT")
    data.body, data.size, data.extrude, data.align_x, data.align_y = words, size, 0.004, "CENTER", "CENTER"
    data.space_character = 1.15
    o = bpy.data.objects.new("text", data)
    bpy.context.scene.collection.objects.link(o)
    o.location, o.rotation_euler = (x, y, z), (math.pi / 2, 0, 0)
    bpy.context.view_layer.update()
    mesh = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    made = bpy.data.objects.new("text", mesh)
    made.matrix_world = o.matrix_world
    bpy.context.scene.collection.objects.link(made)
    bpy.data.objects.remove(o)
    return F.finish(made, name, smooth=False)


def container(x, z, name, wide=2.7, high=2.25):
    """A ribbed box, held by the frame round it."""
    F.box((x, 0, z), (wide, 2.6, high), name, 0.04)
    many = 9
    for i in range(many):
        F.box((x + (i - (many - 1) / 2) * wide * 0.92 / many, -1.33, z), (0.13, 0.10, high * 0.80), name, 0.03)
    for s in (-1, 1):
        F.box((x, -1.36, z + s * high * 0.455), (wide * 1.02, 0.16, 0.16), "steel", 0.02)
        F.box((x + s * wide * 0.485, -1.36, z), (0.16, 0.18, high * 1.02), "steel", 0.02)
        for t in (-1, 1):
            F.box((x + s * wide * 0.485, -1.42, z + t * high * 0.455), (0.27, 0.2, 0.27), "copper", 0.02)


def spine():
    """The lattice that everything hangs on."""
    for z in (-0.42, 0.42):
        for y in (-0.5, 0.5):
            F.pipe([(4.5, y, z), (25.5, y, z)], 0.075, "steel", 0, 12)
        for k in range(28):
            x = 4.9 + k * 0.73
            F.pipe([(x, -0.5, -z), (x + 0.73, -0.5, z)], 0.036, "iron", 0, 8)
    for k in range(8):
        x = 5.6 + k * 2.92
        F.box((x, 0, 0), (0.20, 1.3, 1.25), "copper", 0.02)
        F.box((x, 0, 0), (0.12, 0.9, 5.4 if k < 7 else 1.4), "iron", 0.02)


def nose():
    with at(shift(0, 0, 0) @ turn(90, "Y")):
        bow = [(0.80 + 1.35 * math.sin(math.pi / 2 * k / 14) ** 0.9, 0.42 + 2.2 * (1 - math.cos(math.pi / 2 * k / 14)) ** 0.8) for k in range(15)]
        quarter = [(0.95 + 1.20 * math.cos(math.pi / 2 * k / 8), 3.9 + 0.9 * math.sin(math.pi / 2 * k / 8)) for k in range(9)]
        F.turned([(0.55, 0.0), (0.72, 0.10), *bow, *quarter], "hull", 0.03, 96)
        for r, x in ((0.80, 0.12), (1.96, 1.66), (2.19, 2.7), (2.19, 3.8)):
            F.lathe([(r - 0.10, x - 0.05), (r + 0.03, x - 0.05), (r + 0.03, x + 0.05), (r - 0.10, x + 0.05)], "copper", 0.01, 96)
        F.lathe([(0.35, -0.10), (0.62, -0.10), (0.62, 0.06), (0.35, 0.06)], "iron", 0.02, 64)
        for i in range(3, 22):
            with at(turn(i * 15, "Z")):
                F.box((0, -2.17, 3.25), (0.05, 0.04, 0.92), "iron", 0.01)
        # Nobody is at the windows.
        for i in range(-3, 4):
            with at(turn(i * 17, "Z")):
                with at(shift(0, -1.66, 1.18) @ turn(-37, "X")):
                    F.box((0, 0, 0), (0.33, 0.05, 0.42), "iron", 0.02)
                    F.box((0, -0.03, 0), (0.25, 0.03, 0.33), "deadglass", 0.02)
    F.slab(F.cut(1.75, 0.86, 0.14, (3.24, 0.1)), -2.24, -2.0, "pale", 0.02, "Y")
    text("PETREL", 3.24, -2.242, 0.1, 0.46)
    F.pipe([(2.4, 0, 2.1), (2.4, 0, 3.25)], 0.05, "steel", 0, 10)
    F.pipe([(2.0, 0, 2.95), (2.8, 0, 2.95)], 0.03, "steel", 0, 8)
    F.ball((2.4, 0, 3.32), (0.09, 0.09, 0.09), "beacon")


def stern():
    for z in (-1.35, 1.35):
        F.ball((22.4, 0, z), (1.28, 1.28, 1.28), "pale")
        for x in (21.75, 22.4, 23.05):
            r = math.sqrt(1.30 ** 2 - (x - 22.4) ** 2)
            with at(shift(x, 0, z) @ turn(90, "Y")):
                F.lathe([(r - 0.03, -0.05), (r + 0.03, -0.05), (r + 0.03, 0.05), (r - 0.03, 0.05)], "copper", 0.008, 64)
    F.slab(F.cut(3.0, 4.4, 0.7, (25.7, 0)), -1.7, 1.7, "hull", 0.05, "Y")
    for i in range(5):
        F.box((24.75 + i * 0.47, -1.74, 0), (0.12, 0.12, 3.5), "iron", 0.02)
    F.box((25.7, -1.80, 0), (3.02, 0.08, 0.42), "copper", 0.02)
    for s in (-1, 1):
        # The fins that shed its heat.
        for k in range(4):
            F.box((25.0 + k * 0.5, 0, s * 2.85), (0.09, 2.4, 1.35), "iron", 0.02)
        F.box((25.75, 0, s * 3.45), (1.9, 0.16, 0.12), "copper", 0.02)
    for y, z in ((0, 1.25), (0, -1.25), (-1.0, 0)):
        with at(shift(27.1, y, z) @ turn(90, "Y")):
            F.lathe([(0.30, 0.0), (0.42, 0.0), (0.50, 0.5), (0.80, 1.5), (0.98, 2.4), (0.90, 2.4), (0.70, 1.5), (0.38, 0.5)], "steel", 0.01, 64)
            for r, x in ((0.56, 0.62), (0.82, 1.48)):
                F.lathe([(r - 0.06, x - 0.05), (r + 0.04, x - 0.05), (r + 0.04, x + 0.05), (r - 0.06, x + 0.05)], "copper", 0.01, 64)
    F.ball((26.6, -1.8, 1.9), (0.08, 0.08, 0.08), "beacon")


BAYS = [7.06, 9.98, 12.90, 15.82, 18.74]


def far():
    spine()
    nose()
    stern()
    for i, (top, foot) in enumerate((("navy", "pale"), ("pale", "rust"), (None, "navy"), ("ochre", "pale"), ("rust", None))):
        for name, z in ((top, 1.72), (foot, -1.72)):
            if name:
                container(BAYS[i], z, name)


def near():
    """The row of boxes nearer to the glass, with two gone, and the crane that loads them."""
    for i, (top, foot) in enumerate((("pale", None), ("rust", "ochre"), ("navy", "pale"), (None, "rust"), ("pale", "navy"))):
        for name, z in ((top, 1.72), (foot, -1.72)):
            if name:
                container(BAYS[i], z, name)
                if (i, z > 0) in ((0, True), (2, False), (4, False)):
                    F.box((BAYS[i], -1.41, z), (1.5, 0.08, 0.85), "pale" if name != "pale" else "rust", 0.01)
                    text(("T-04", "", "T-17", "", "T-31")[i], BAYS[i], -1.452, z, 0.5, "letters")
    for x in (5.55, 20.25):
        F.box((x, 0, 0), (0.24, 0.9, 6.5), "iron", 0.03)
        for z in (-2.9, -1.0, 1.0, 2.9):
            F.box((x, -0.5, z), (0.40, 0.2, 0.30), "copper", 0.02)
    F.pipe([(5.55, -0.45, 3.25), (20.25, -0.45, 3.25)], 0.09, "steel", 0, 12)
    F.pipe([(5.55, -0.45, -3.25), (20.25, -0.45, -3.25)], 0.09, "steel", 0, 12)
    F.box((14.2, -0.5, 3.25), (1.0, 0.7, 0.5), "ochre", 0.04)
    F.pipe([(14.2, -0.6, 3.0), (14.2, -0.6, 1.3)], 0.035, "iron", 0, 8)
    F.box((14.2, -0.6, 1.2), (0.5, 0.3, 0.2), "copper", 0.03)


def main(samples):
    import render
    for name, build in (("petrelfar", far), ("petrelnear", near)):
        scene, cam = render.studio()
        for o in [o for o in scene.objects if o.type == "LIGHT"]:
            bpy.data.objects.remove(o)
        ramp = next(n for n in scene.world.node_tree.nodes if n.type == "VALTORGB").color_ramp.elements
        for e, colour in zip(ramp, ((0.12, 0.30, 0.66, 1), (0.045, 0.10, 0.22, 1), (0.012, 0.018, 0.032, 1), (0.012, 0.018, 0.032, 1))):
            e.color = colour
        scene.world.node_tree.nodes["Background"].inputs[1].default_value = 0.6
        # The sun is behind it, as its shadow falls into the room. What little gets round to this side comes low along it.
        outside.sun((0.30, -0.42, -0.85), 9.0, (1.0, 0.90, 0.76), 1.0)
        outside.sun((0.90, 0.22, -0.38), 1.5, (1.0, 0.82, 0.62), 1.0)
        materials()
        build()
        cam.location, cam.rotation_euler = (LONG / 2, -20, 0), (math.pi / 2, 0, 0)
        cam.data.type, cam.data.ortho_scale = "ORTHO", LONG
        scene.cycles.samples = samples
        scene.render.resolution_x, scene.render.resolution_y = round(LONG * PIXELS), round(TALL * PIXELS)
        scene.render.filepath = str(RAW / f"{name}.png")
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main(int(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv else 96)
