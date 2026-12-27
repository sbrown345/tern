"""Photographs Tern all the way round from a gantry outside its ring, for the level out there. `hand.py` puts the planet behind it.

blender -b --factory-startup --python demos/tern/art/afar.py [-- samples]
"""
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE / "cast")]
import outside as O
from forge import at, turn
import forge as F

OUT = HERE.parents[2] / "out" / "tern" / "raw" / "afar.png"
WIDE = 3072
# Which way the ring's middle is, how far off and how far below. As in levels/hullwalk.py, the sun is south west.
WAY, AWAY, BELOW = 62, 4.25, 0.95
SUN = 225, 30


def across(degrees):
    return math.sin(math.radians(degrees)), math.cos(math.radians(degrees))


def outer(azimuth, z):
    """Turns what is built at the ring's south side, before its outer face, to another place on it."""
    return turn(azimuth, "Z")


def patch(azimuth, z, wide, tall):
    """A new plate over a hole, its seam still warm, and the machine that put it there."""
    out = O.RING + O.WIDE / 2 + 0.035
    with at(outer(azimuth, z)):
        F.box((0, -out, z), (wide + 0.03, 0.02, tall + 0.03), "seam", 0.004)
        F.box((0, -out - 0.012, z), (wide, 0.03, tall), "fresh", 0.006)
        for x in (-1, 1):
            for y in (-1, 1):
                F.ball((x * wide * 0.42, -out - 0.03, z + y * tall * 0.40), (0.008, 0.008, 0.008), "iron")
        F.ball((wide * 0.8, -out - 0.10, z + tall * 0.55), (0.045, 0.045, 0.032), "iron")
        F.ball((wide * 0.8, -out - 0.145, z + tall * 0.55), (0.018, 0.012, 0.018), "beacon")


def wound(azimuth, chance):
    """Where the rock went in: torn plates round the dark."""
    out = O.RING + O.WIDE / 2 + 0.03
    with at(outer(azimuth, 0)):
        F.disc((0, -out + 0.02, 0), (0, 1, 0), 0.17, 0.06, "dark")
        for k in range(15):
            a = k * 24 + chance.uniform(-8, 8)
            x, z = 0.17 * math.cos(math.radians(a)), 0.17 * math.sin(math.radians(a))
            long = chance.uniform(0.07, 0.16)
            F.pipe([(x, -out, z), (x * (1 + long * 3), -out - long, z * (1 + long * 3))], 0.028 * chance.uniform(0.6, 1.3), "hull" if k % 3 else "copper", 0, 4)


def main(samples):
    import render
    scene, cam = render.studio()
    for o in [o for o in scene.objects if o.type == "LIGHT"]:
        bpy.data.objects.remove(o)
    ramp = next(n for n in scene.world.node_tree.nodes if n.type == "VALTORGB").color_ramp.elements
    for e, colour in zip(ramp, ((0.10, 0.26, 0.60, 1), (0.035, 0.08, 0.18, 1), (0.004, 0.006, 0.012, 1), (0.004, 0.006, 0.012, 1))):
        e.color = colour
    scene.world.node_tree.nodes["Background"].inputs[1].default_value = 0.9
    x, y = across(SUN[0])
    flat = math.cos(math.radians(SUN[1]))
    O.sun((-x * flat, -y * flat, -math.sin(math.radians(SUN[1]))), 5.6, (1.0, 0.93, 0.82), 0.6)
    O.materials()
    F.material("fresh", (0.80, 0.82, 0.86), (0.95, 0.97, 1.0), 0.30, 0.5, wear=0.05, bevel=0.004)
    O.glow("seam", (1.0, 0.36, 0.06), 3.0)
    O.glow("dark", (0, 0, 0), 0)
    x, y = across(WAY)
    # The side of the ring that is nearest: a south side turned to face the eye.
    near = 180 - WAY - 180
    from mathutils import Matrix
    with at(Matrix.Translation((x * AWAY, y * AWAY, -BELOW))):
        with at(turn(20, "Z")):
            O.ring(random.Random(61))
            O.spokes()
            O.hub()
        with at(turn(-WAY + 90 + 0, "Z")):
            O.wings()
        for off, z, wide, tall in ((24, 0.02, 0.13, 0.19), (-37, -0.03, 0.17, 0.15), (-9.5, 0.05, 0.12, 0.16), (3, -0.02, 0.19, 0.20), (14, 0.05, 0.13, 0.14)):
            patch(near + off, z, wide, tall)
        wound(near - 21, random.Random(4))
    cam.location, cam.rotation_euler = (0, 0, 0), (math.pi / 2, 0, 0)
    cam.data.type = "PANO"
    cam.data.panorama_type = "EQUIRECTANGULAR"
    cam.data.clip_start = 0.001
    scene.cycles.samples = samples
    scene.render.resolution_x, scene.render.resolution_y = WIDE, WIDE // 2
    scene.render.filepath = str(OUT)
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main(int(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv else 64)
