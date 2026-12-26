"""What The Drain's machine walks on and what it carries: foot, shin, thigh, ram and hull, each photographed from all round. In squares. A limb stands on its lower joint, at 0, 0, 0, and its upper one is straight above. Its front, towards -y, is the side that its knee bends to.

blender -b --factory-startup --python demos/tern/art/cast/limbs.py -- [shin,foot]
"""
import math
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import forge as F
import roles
from forge import at, shift, turn
from render import studio


def studs(places, way, r=0.013):
    for p in places:
        F.rivet(p, way, r)


def ram(foot, head, r, part=0.55):
    """A hydraulic ram: a fat sleeve, and the rod that slides in it."""
    middle = [a + (b - a) * part for a, b in zip(foot, head)]
    F.pipe([foot, middle], r, "iron", 0, 20)
    F.pipe([middle, head], r * 0.55, "rivet", 0, 16)
    F.collar(middle, head, r * 1.25, 0.05, "copper")
    F.collar([a + (b - a) * 0.08 for a, b in zip(foot, head)], head, r * 1.2, 0.04, "steel")


def knuckle(z, r, wide, name="enamel"):
    """A joint's drum, across."""
    F.disc((0, 0, z), (1, 0, 0), r, wide, name, 0.016, 56)
    F.disc((0, 0, z), (1, 0, 0), r * 1.07, wide * 0.42, "steel", 0.010, 56)
    for s in (-1, 1):
        F.disc((s * wide / 2, 0, z), (s, 0, 0), r * 0.70, 0.035, "copper", 0.008, 48)
        F.disc((s * (wide / 2 + 0.02), 0, z), (s, 0, 0), r * 0.32, 0.04, "steel", 0.006)
        studs([(s * (wide / 2 + 0.004), r * 0.85 * math.cos(t), z + r * 0.85 * math.sin(t)) for t in (math.tau * k / 12 for k in range(12))], (s, 0, 0), 0.012)


def shin():
    h = roles.LIMBS["shin"]["long"]
    # Its bone, which shows between the plates and from behind.
    F.slab([(-0.085, 0.0), (0.085, 0.0), (0.105, h * 0.3), (0.10, h), (-0.10, h), (-0.105, h * 0.3)], -0.075, 0.075, "iron", 0.012)
    for k in range(9):
        F.box((0, 0.10, 0.22 + k * 0.125), (0.13, 0.05, 0.035), "steel", 0.006)
    # The greave in front, in two pieces that stand out in the middle.
    for low, high, out in ((0.16, 0.80, 0.0), (0.86, 1.34, 0.012)):
        F.sweep(F.frames([(0, 0, low), (0, 0, high)], (1, 0, 0)), [(-0.175, 0.03), (-0.175, -0.07), (-0.10, -0.165 - out), (0.10, -0.165 - out), (0.175, -0.07), (0.175, 0.03), (0.155, 0.03), (0.155, -0.06), (0.09, -0.145), (-0.09, -0.145), (-0.155, -0.06), (-0.155, 0.03)], "enamel", 0.008)
        studs([(a, -0.166 - out, z) for a in (-0.08, 0.08) for z in (low + 0.05, high - 0.05)], (0, -1, 0), 0.015)
        for s in (-1, 1):
            studs([(s * 0.176, -0.02, z) for z in (low + 0.06, (low + high) / 2, high - 0.06)], (s, 0, 0), 0.013)
    F.box((0, -0.176, 0.48), (0.10, 0.02, 0.34), "steel", 0.006)
    for k in range(5):
        F.box((0, -0.188, 0.37 + k * 0.055), (0.075, 0.012, 0.022), "copper", 0.004)
    # The calf: two rams, one shorter, and the hoses that feed them.
    ram((0.055, 0.20, 0.10), (0.055, 0.17, h - 0.06), 0.050)
    ram((-0.065, 0.19, 0.10), (-0.065, 0.17, h - 0.06), 0.040, 0.38)
    for s, r in ((-1, 0.020), (1, 0.016)):
        F.pipe([(s * 0.12, 0.09, 0.05), (s * 0.20, 0.10, 0.30), (s * 0.19, 0.12, 0.95), (s * 0.13, 0.08, h - 0.05)], r, "copper", 0.12)
        for z in (0.42, 0.68, 0.94):
            F.box((s * 0.175, 0.105, z), (0.07, 0.055, 0.025), "steel", 0.005)
    F.disc((0, 0, 0), (1, 0, 0), 0.115, 0.30, "steel", 0.010)
    F.disc((0, 0, 0), (1, 0, 0), 0.075, 0.35, "copper", 0.008)
    knuckle(h, 0.205, 0.38)
    # The kneecap.
    F.lathe([(0.225, h - 0.13), (0.262, h - 0.10), (0.268, h + 0.10), (0.232, h + 0.14)], "plate", 0.006, 48, -48, 96)
    F.rivet((0, -0.268, h), (0, -1, 0), 0.03)


def thigh():
    h = roles.LIMBS["thigh"]["long"]
    # Two beams with holes in them, and a ram between.
    for s in (-1, 1):
        F.slab([(-0.10, 0.10), (0.08, 0.06), (0.15, h * 0.45), (0.13, h - 0.05), (-0.13, h - 0.05), (-0.16, h * 0.45)], *sorted((s * 0.13, s * 0.175)), "enamel", 0.010)
        for z, r in ((0.40, 0.055), (0.68, 0.070), (0.98, 0.060)):
            F.disc((s * 0.178, 0, z), (s, 0, 0), r, 0.012, "steel", 0.004)
            F.disc((s * 0.186, 0, z), (s, 0, 0), r * 0.55, 0.012, "copper", 0.004)
        studs([(s * 0.176, y, z) for z in (0.24, 0.54, 0.83, 1.15) for y in (-0.075, 0.075)], (s, 0, 0), 0.013)
    for z in (0.30, 0.62, 0.95, 1.22):
        F.box((0, -0.05, z), (0.28, 0.05, 0.05), "iron", 0.008)
        F.box((0, 0.10, z), (0.28, 0.035, 0.035), "steel", 0.006)
    ram((0, -0.03, 0.12), (0, 0.02, h - 0.08), 0.060, 0.5)
    F.pipe([(0.06, 0.17, 0.10), (0.09, 0.24, 0.45), (0.05, 0.22, 0.95), (0.03, 0.10, h - 0.05)], 0.022, "copper", 0.14)
    F.pipe([(-0.06, 0.15, 0.10), (-0.05, 0.21, 0.45), (-0.08, 0.20, 0.95), (-0.03, 0.10, h - 0.05)], 0.018, "copper", 0.14)
    # The shield that hangs over the front.
    F.slab([(-0.15, h - 0.12), (-0.19, h * 0.62), (-0.10, h * 0.36), (0.10, h * 0.36), (0.19, h * 0.62), (0.15, h - 0.12)], -0.205, -0.180, "plate", 0.010, "Y")
    studs([(x, -0.206, z) for x, z in ((-0.12, h - 0.18), (0.12, h - 0.18), (-0.155, h * 0.62), (0.155, h * 0.62), (0, h * 0.42))], (0, -1, 0), 0.016)
    F.ball((0, 0, h), (0.19, 0.19, 0.19), "steel")
    F.lathe([(0.17, h - 0.05), (0.215, h - 0.05), (0.215, h + 0.05), (0.17, h + 0.05)], "copper", 0.008)


def foot():
    h = roles.LIMBS["foot"]["long"]
    F.lathe([(0.0, 0.0), (0.27, 0.0), (0.295, 0.03), (0.28, 0.075), (0.19, 0.12), (0.12, 0.19), (0.0, 0.19)], "steel", 0.006, 40)
    F.lathe([(0.215, 0.085), (0.25, 0.085), (0.25, 0.11), (0.205, 0.125)], "copper", 0.004, 40)
    for k, way in enumerate((0, 120, 240)):
        with at(turn(way, "Z")):
            # A toe, its plate, and the ram that lifts it.
            F.slab([(-0.18, 0.0), (-0.44, 0.0), (-0.475, 0.035), (-0.40, 0.095), (-0.20, 0.15), (-0.12, 0.15)], -0.085, 0.085, "iron", 0.012)
            F.slab([(-0.21, 0.150), (-0.385, 0.105), (-0.385, 0.128), (-0.21, 0.176)], -0.068, 0.068, "enamel", 0.006)
            for s in (-1, 1):
                F.rivet((s * 0.045, -0.25, 0.166), (0, -0.25, 1), 0.013)
            F.pipe([(0, -0.31, 0.13), (0, -0.09, h + 0.02)], 0.024, "rivet", 0, 14)
            F.pipe([(0, -0.20, 0.175), (0, -0.09, h + 0.02)], 0.034, "iron", 0, 14)
    for s in (-1, 1):
        F.slab([(-0.09, 0.10), (0.09, 0.10), (0.075, h + 0.05), (-0.075, h + 0.05)], *sorted((s * 0.155, s * 0.19)), "steel", 0.008)
        F.disc((s * 0.195, 0, h), (s, 0, 0), 0.05, 0.03, "copper", 0.005)


def arm():
    """Between the hull and what it reaches out with. The same from every side."""
    F.lathe([(0.0, 0.0), (0.075, 0.0), (0.075, 0.52), (0.095, 0.52), (0.095, 0.60), (0.115, 0.60), (0.115, 1.0), (0.0, 1.0)], "iron", 0.006, 40)
    for z, r in ((0.06, 0.092), (0.12, 0.092), (0.56, 0.12), (0.66, 0.135), (0.92, 0.135)):
        F.lathe([(r - 0.03, z - 0.02), (r, z - 0.02), (r, z + 0.02), (r - 0.03, z + 0.02)], "copper", 0.005, 40)
    for k in range(6):
        with at(turn(60 * k, "Z")):
            F.box((0, -0.117, 0.79), (0.05, 0.02, 0.18), "enamel", 0.005)
    for z in (0.22, 0.32, 0.42):
        F.lathe([(0.06, z - 0.006), (0.082, z - 0.006), (0.082, z + 0.006), (0.06, z + 0.006)], "steel", 0.002, 40)


def hull():
    """Seen from below, so that is where most of it is. Its middle is at 0, 0, 0."""
    ring = lambda x, y, z: [(-x, -y + 0.25, z), (-x + 0.25, -y, z), (x - 0.25, -y, z), (x, -y + 0.25, z), (x, y - 0.25, z), (x - 0.25, y, z), (-x + 0.25, y, z), (-x, y - 0.25, z)]
    def tub(rings, name, bevel):
        v = [p for r in rings for p in ring(*r)]
        F.solid(v, [tuple(range(8)), tuple(range(len(v) - 8, len(v))), *[(i * 8 + k, i * 8 + (k + 1) % 8, i * 8 + 8 + (k + 1) % 8, i * 8 + 8 + k) for i in range(len(rings) - 1) for k in range(8)]], name, bevel)
    tub([(1.02, 0.86, -0.36), (1.26, 1.06, -0.16), (1.26, 1.06, 0.02)], "steel", 0.02)
    tub([(1.22, 1.02, 0.02), (1.30, 1.10, 0.08), (1.30, 1.10, 0.30), (1.02, 0.84, 0.50)], "enamel", 0.025)
    # Ribs across its belly, with pipes along between them.
    for x in (-0.80, -0.48, 0.48, 0.80):
        F.slab([(-0.90, -0.33), (-0.74, -0.45), (0.74, -0.45), (0.90, -0.33)], x - 0.04, x + 0.04, "iron", 0.012)
    for x, r in ((-0.68, 0.035), (-0.60, 0.022), (0.66, 0.030)):
        F.pipe([(x, -0.95, -0.22), (x, -0.80, -0.41), (x, 0.80, -0.41), (x, 0.95, -0.22)], r, "copper", 0.12)
    # The turntable that the claw's arm hangs from.
    F.disc((0, 0, -0.41), (0, 0, -1), 0.40, 0.10, "enamel", 0.015, 64)
    F.disc((0, 0, -0.47), (0, 0, -1), 0.28, 0.08, "copper", 0.012, 56)
    F.disc((0, 0, -0.52), (0, 0, -1), 0.18, 0.08, "steel", 0.010, 48)
    studs([(0.345 * math.cos(t), 0.345 * math.sin(t), -0.462) for t in (math.tau * k / 14 for k in range(14))], (0, 0, -1), 0.020)
    # Furnace doors that glow, on both flanks and behind.
    for way, out in ((90, 1.262), (-90, 1.262), (180, 1.062)):
        with at(turn(way, "Z")):
            F.box((0, -out, -0.06), (0.72, 0.04, 0.17), "inside", 0.008)
            for k in range(4):
                F.box((-0.24 + 0.16 * k, -out - 0.012, -0.06), (0.095, 0.03, 0.10), "bulb", 0.004)
            for k in range(5):
                F.box((-0.32 + 0.16 * k, -out - 0.03, -0.06), (0.030, 0.05, 0.19), "iron", 0.006)
            studs([(-0.60 + 0.24 * k, -out - 0.042, 0.20) for k in range(6)], (0, -1, 0), 0.020)
    # Where the legs go in.
    for sx in (-1, 1):
        for sy in (-1, 1):
            F.lathe([(0.17, -0.44), (0.27, -0.44), (0.31, -0.20), (0.31, 0.12), (0.17, 0.12)], "plate", 0.012, 40).matrix_world @= shift(sx * 0.98, -sy * 0.80, 0)
    # The neck's mounting, in front.
    F.slab([(-0.98, -0.30), (-1.20, -0.16), (-1.22, 0.14), (-0.98, 0.14)], -0.24, 0.24, "plate", 0.015)
    F.disc((0, -1.16, -0.06), (1, 0, 0), 0.13, 0.56, "copper", 0.012)
    for s in (-1, 1):
        F.pipe([(s * 0.34, -0.96, -0.26), (s * 0.42, -1.14, -0.10), (s * 0.40, -1.13, 0.22), (s * 0.40, -0.92, 0.40)], 0.035, "copper", 0.08)


BUILDS = {"shin": shin, "thigh": thigh, "foot": foot, "arm": arm, "hull": hull}


def main(names):
    for name in names:
        limb = roles.LIMBS[name]
        scene, cam = studio()
        F.materials()
        BUILDS[name]()
        hub = bpy.data.objects.new("hub", None)
        scene.collection.objects.link(hub)
        for o in scene.objects:
            if o.type == "MESH":
                o.parent = hub
        size, middle = limb["frame"], limb["long"] / 2
        cam.data.type, cam.data.ortho_scale = "ORTHO", size
        scene.render.resolution_x = scene.render.resolution_y = round(size * limb["grain"] * 4)
        for row, pitch in enumerate(limb["pitches"]):
            p = math.radians(pitch)
            cam.location, cam.rotation_euler = (0, -8 * math.cos(p), middle + 8 * math.sin(p)), (math.pi / 2 - p, 0, 0)
            for k in range(roles.limb_views(limb)):
                hub.rotation_euler.z = -k * math.tau / limb["round"]
                scene.render.filepath = str(roles.RAW / f"limb-{name}-{row}-{k}.png")
                bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    roles.RAW.mkdir(parents=True, exist_ok=True)
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    main(args[0].split(",") if args else [*BUILDS])
