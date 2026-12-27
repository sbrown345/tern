"""Photographs Tern from the outside, for the opening. `hand.py` puts it over the planet.

blender -b --factory-startup --python demos/tern/art/outside.py [-- samples]
"""
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[2] / "out" / "tern" / "raw" / "outside.png"
PIXELS = 1400
RING, WIDE, TALL = 3.0, 0.44, 0.40
CABINS = 24
sys.path.insert(0, str(HERE / "cast"))
import forge as F
from forge import at, shift, turn


def glow(name, colour, strength):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = 0, 0, 0, 1
    b.inputs["Emission Color"].default_value = *colour, 1
    b.inputs["Emission Strength"].default_value = strength
    F.MATERIALS[name] = m


def materials():
    F.materials()
    F.material("hull", (0.62, 0.60, 0.55), (0.9, 0.87, 0.8), 0.45, wear=0.4, stains=0.35, bevel=0.01, grime=0.6)
    F.material("wing", (0.020, 0.035, 0.10), (0.10, 0.14, 0.25), 0.22, 0.5, wear=0.2, bevel=0.004)
    glow("window", (1.0, 0.56, 0.17), 2.2)
    glow("cold", (0.30, 0.65, 1.0), 1.6)
    glow("beacon", (1.0, 0.10, 0.04), 5)


def ring(chance, gone=()):
    """All its cabins but those `gone`, which lie next to each other."""
    out, low, high = RING + WIDE / 2, -TALL / 2, TALL / 2
    F.lathe([(RING - WIDE / 2 + 0.03, low + 0.05), (out - 0.03, low + 0.05), (out - 0.03, high - 0.05), (RING - WIDE / 2 + 0.03, high - 0.05)], "steel", 0, 192, *((gone[-1] + 1) * 360 / CABINS, 360 - len(gone) * 360 / CABINS) if gone else ())
    each = 360 / CABINS
    for i in range(CABINS):
        if i in gone:
            continue
        # Some stand out of the ring, and no two neighbours are alike.
        big = i % 6 == 2
        r, h = out + (0.16 if big else 0.03 * (i % 2)), high + (0.13 if big else 0.02 * (i % 3))
        skin = "copper" if i % 8 == 5 else "hull"
        c = 0.07
        F.lathe([(RING - WIDE / 2, -h + c), (RING - WIDE / 2 + c, -h), (r - c, -h), (r, -h + c), (r, h - c), (r - c, h), (RING - WIDE / 2 + c, h), (RING - WIDE / 2, h - c)], skin, 0.012, 192, i * each + 1.0, each - 2.0)
        for side, z in ((1, h), (-1, -h)):
            F.lathe([(RING - 0.12, z - 0.02), (RING + 0.10, z - 0.02), (RING + 0.10, z + 0.02), (RING - 0.12, z + 0.02)], "iron", 0.006, 192, i * each + 3, each - 6)
        for k in range(5):
            a = i * each + 2.6 + k * (each - 5.2) / 4
            lit = chance.random() < 0.72
            for z in (-0.07, 0.07) if big else (0.0,):
                with at(turn(a, "Z")):
                    F.box((0, -r - 0.004, z), (0.075, 0.02, 0.055), "window" if lit else "steel", 0.004)
                    if k % 2 == 0:
                        F.box((0, -(RING - WIDE / 2) + 0.004, z), (0.06, 0.02, 0.06), "window" if lit else "steel", 0.004)
                    F.box((0, -RING - 0.15, h + 0.004), (0.055, 0.05, 0.02), "window" if lit and k % 2 else "iron", 0.004)
        if i % 4 == 0:
            with at(turn(i * each + each / 2, "Z")):
                F.box((0, -out - 0.06, 0), (0.05, 0.10, 0.05), "iron", 0.005)
                F.ball((0, -out - 0.13, 0), (0.028, 0.028, 0.028), "beacon")


def spokes():
    for i in range(4):
        with at(turn(i * 90 + 15, "Z")):
            F.pipe([(0, -0.55, 0), (0, -RING + WIDE / 2, 0)], 0.115, "hull", 0, 24)
            for k in range(6):
                F.disc((0, -0.80 - k * 0.36, 0), (0, 1, 0), 0.140, 0.05, "copper" if k in (0, 5) else "iron")
            for s in (-1, 1):
                F.pipe([(s * 0.19, -0.55, 0.0), (s * 0.19, -RING + 0.2, 0.0)], 0.018, "steel", 0, 8)
                for k in range(9):
                    F.pipe([(s * 0.19, -0.68 - k * 0.24, 0), (s * 0.10, -0.80 - k * 0.24, 0)], 0.010, "steel", 0, 6)
            for k in range(5):
                F.box((0, -1.0 - k * 0.36, 0.115), (0.05, 0.09, 0.02), "window", 0.003)


def hub():
    F.turned([(0.30, -1.10), (0.42, -1.0), (0.42, -0.66), (0.62, -0.52), (0.66, -0.20), (0.66, 0.24), (0.56, 0.46), (0.44, 0.56), (0.44, 0.95), (0.34, 1.05)], "hull", 0.012, 64)
    for z, r in ((-0.98, 0.45), (-0.70, 0.45), (0.62, 0.47), (0.90, 0.47)):
        F.lathe([(r - 0.06, z - 0.03), (r, z - 0.03), (r, z + 0.03), (r - 0.06, z + 0.03)], "copper", 0.008, 64)
    for z in (-0.12, 0.14):
        for k in range(20):
            with at(turn(k * 18, "Z")):
                F.box((0, -0.665, z), (0.10, 0.02, 0.07), "window" if (k * 7 + int(z * 50)) % 5 else "steel", 0.004)
    # Star Deck's dome, on top.
    F.turned([(0.36, 1.03), (0.37, 1.10), (0.33, 1.14)], "copper", 0.006)
    F.ball((0, 0, 1.12), (0.29, 0.29, 0.25), "cold")
    for k in range(8):
        with at(turn(k * 45, "Z")):
            F.pipe([(0, -0.30 * math.cos(b), 1.12 + 0.262 * math.sin(b)) for b in (j * math.pi / 16 for j in range(9))], 0.014, "iron", 0, 8)
    # The dock and its long mast, below.
    F.turned([(0.22, -1.62), (0.27, -1.55), (0.27, -1.10)], "iron", 0.008)
    F.turned([(0.10, -3.0), (0.10, -1.6)], "steel", 0)
    for k in range(5):
        F.disc((0, 0, -1.78 - k * 0.26), (0, 0, 1), 0.155, 0.05, "copper" if k % 2 else "iron")
    with at(shift(0, 0, -3.05)):
        F.turned([(0.10, 0.10), (0.24, 0.0), (0.24, -0.16), (0.16, -0.22)], "hull", 0.008)
        F.ball((0, 0, -0.25), (0.04, 0.04, 0.04), "beacon")
    for s in (-1, 1):
        F.pipe([(s * 0.40, 0, 0.75), (s * 0.70, 0, 1.0), (s * 0.70, 0, 1.75)], 0.012, "steel", 0.1, 8)
        F.ball((s * 0.70, 0, 1.78), (0.022, 0.022, 0.022), "beacon")


def wings():
    """Four long sails on the mast."""
    for s in (-1, 1):
        for z in (-1.92, -2.58):
            F.pipe([(0, 0, z), (s * 2.75, 0, z)], 0.030, "steel", 0, 10)
            for k in range(6):
                x = s * (0.55 + k * 0.40)
                F.box((x, 0, z), (0.36, 0.022, 0.56), "wing", 0.004)
                for q in range(1, 4):
                    F.box((x, -0.012, z - 0.28 + q * 0.14), (0.36, 0.006, 0.008), "rivet", 0)
                F.box((x + s * 0.20, 0, z), (0.02, 0.035, 0.58), "copper", 0.003)


def sun(way, energy, colour, size):
    data = bpy.data.lights.new("sun", "SUN")
    data.energy, data.color, data.angle = energy, colour, math.radians(size)
    o = bpy.data.objects.new("sun", data)
    o.rotation_euler = Vector(way).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(o)


def main(samples):
    import render
    scene, cam = render.studio()
    for o in [o for o in scene.objects if o.type == "LIGHT"]:
        bpy.data.objects.remove(o)
    # Black space, with the planet's blue from below.
    ramp = next(n for n in scene.world.node_tree.nodes if n.type == "VALTORGB").color_ramp.elements
    for e, colour in zip(ramp, ((0.10, 0.26, 0.60, 1), (0.035, 0.08, 0.18, 1), (0.004, 0.006, 0.012, 1), (0.004, 0.006, 0.012, 1))):
        e.color = colour
    scene.world.node_tree.nodes["Background"].inputs[1].default_value = 0.9
    sun((0.95, 0.30, -0.42), 5.6, (1.0, 0.90, 0.76), 0.6)
    materials()
    with at(turn(-16, "Y") @ turn(27, "X") @ turn(8, "Z")):
        ring(random.Random(61))
        spokes()
        hub()
        wings()
    cam.location, cam.rotation_euler = (0, -13, 0.0), (math.pi / 2, 0, 0)
    cam.data.sensor_width, cam.data.lens = 1, 1.62
    scene.cycles.samples = samples
    scene.render.resolution_x = scene.render.resolution_y = PIXELS
    scene.render.filepath = str(OUT)
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main(int(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv else 96)
