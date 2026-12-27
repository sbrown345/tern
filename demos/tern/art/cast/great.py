"""Photographs the Keeper as it is in the Reactor: a lamp as wide as a door is high, on a neck of many joints.

blender -b --factory-startup --python demos/tern/art/cast/great.py -- [greathead|greatneck] [pose] [angle ...]
"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import forge as F
import great_sheets as G
from forge import at, shift, turn
from render import studio

RAW = HERE.parents[3] / "out" / "tern" / "great"


def ring(r, z, wide, thick, name, bevel=0.006):
    F.lathe([(r - thick, z - wide / 2), (r, z - wide / 2), (r, z + wide / 2), (r - thick, z + wide / 2)], name, bevel, 72)


def round_about(many, r, z, way, size, start=0.0):
    for k in range(many):
        t = math.tau * k / many + start
        c, s = math.cos(t), math.sin(t)
        F.rivet((r * c, r * s, z), (way[0] * c, way[0] * s, way[1]), size)


def iris(aperture):
    """Nine blades, each what a straight cut leaves of a disc."""
    r, z = 0.70, 0.33
    if aperture >= r:
        return
    half = math.acos(aperture / r)
    for k in range(9):
        a = math.tau * k / 9
        arc = [(r * math.cos(a - half + 2 * half * i / 24), r * math.sin(a - half + 2 * half * i / 24)) for i in range(25)]
        F.slab(arc, z + k * 0.003, z + k * 0.003 + 0.012, "blade", 0.003, "Z")
        edge = [(aperture * math.cos(a) - q * math.sin(a), aperture * math.sin(a) + q * math.cos(a), z + k * 0.003 + 0.013) for q in (-math.sin(half) * r * 0.98, math.sin(half) * r * 0.98)]
        F.pipe(edge, 0.009, "copper", 0, 6)
        for q in (0.35, 0.8):
            F.rivet((0.64 * math.cos(a + half * (q - 0.5)), 0.64 * math.sin(a + half * (q - 0.5)), z + k * 0.003 + 0.012), (0, 0, 1), 0.014)


def greathead(pose):
    # The dark drum under its plates, then the plates.
    F.lathe([(0.30, -0.52), (0.44, -0.44), (0.60, -0.10), (0.80, 0.36), (0.72, 0.36), (0.50, -0.10), (0.30, -0.36)], "iron", 0.01, 72)
    for k in range(8):
        F.lathe([(0.47, -0.42), (0.51, -0.43), (0.665, -0.10), (0.635, -0.08)], "enamel", 0.008, 72, 45 * k + 3, 39)
        F.lathe([(0.655, -0.055), (0.688, -0.07), (0.865, 0.33), (0.825, 0.34)], "plate", 0.008, 72, 45 * k + 2, 41)
        t = math.radians(45 * k + 22.5)
        with at(turn(45 * k, "Z")):
            # Between two plates: a rib, and the ram that moves the shutter.
            F.pipe([(0.0, -0.50, -0.40), (0.0, -0.70, -0.06)], 0.022, "copper", 0, 10)
            F.pipe([(0.0, -0.735, 0.0), (0.0, -0.87, 0.30)], 0.034, "iron", 0, 12)
            F.pipe([(0.0, -0.80, 0.14), (0.0, -0.885, 0.36)], 0.020, "rivet", 0, 10)
    round_about(16, 0.665, -0.13, (1, -0.45), 0.015, 0.12)
    round_about(16, 0.862, 0.27, (1, -0.45), 0.018, 0.10)
    round_about(16, 0.735, 0.0, (1, -0.45), 0.015, 0.10)
    ring(0.70, -0.075, 0.05, 0.10, "copper")
    # Its rim.
    F.lathe([(0.74, 0.34), (0.90, 0.32), (0.945, 0.37), (0.945, 0.50), (0.90, 0.55), (0.80, 0.55), (0.77, 0.50), (0.77, 0.40)], "steel", 0.012, 80)
    ring(0.955, 0.435, 0.045, 0.05, "copper")
    round_about(24, 0.855, 0.552, (0, 1), 0.021)
    for k in range(8):
        with at(turn(45 * k + 22.5, "Z")):
            F.box((0, -0.945, 0.435), (0.13, 0.05, 0.15), "enamel", 0.012)
            F.rivet((0, -0.972, 0.435), (0, -1, 0), 0.02)
    # Inside: a mirror in steps, and the lamp.
    F.lathe([(0.775, 0.44), (0.60, 0.12), (0.46, -0.02), (0.30, -0.10), (0.30, -0.13), (0.48, -0.05), (0.62, 0.09), (0.79, 0.42)], "mirror", 0.0, 90)
    for r, z in ((0.70, 0.30), (0.585, 0.10), (0.44, -0.03)):
        ring(r + 0.02, z, 0.02, 0.03, "copper", 0.002)
    F.ball((0, 0, 0.02), (0.34, 0.34, 0.20), "bulb")
    F.ball((0, 0, 0.13), (0.17, 0.17, 0.11), "core")
    if pose == "open":
        for k in range(4):
            with at(turn(45 * k + 22.5, "Z")):
                F.pipe([(-0.77, 0, 0.50), (-0.44, 0, 0.56), (0.44, 0, 0.56), (0.77, 0, 0.50)], 0.015, "rivet", 0.1, 8)
        ring(0.30, 0.565, 0.02, 0.03, "rivet", 0.002)
    iris(G.APERTURES[pose])
    # Its back: fins, a boss and hoses.
    F.lathe([(0.0, -0.66), (0.26, -0.66), (0.33, -0.60), (0.40, -0.46), (0.0, -0.40)], "steel", 0.01, 64)
    for k in range(20):
        with at(turn(18 * k, "Z")):
            F.slab([(-0.27, -0.63), (-0.36, -0.60), (-0.47, -0.45), (-0.40, -0.42)], -0.011, 0.011, "iron", 0.004)
    F.lathe([(0.0, -0.80), (0.17, -0.80), (0.21, -0.76), (0.21, -0.64), (0.0, -0.64)], "copper", 0.01, 56)
    round_about(8, 0.215, -0.70, (1, 0), 0.02)
    for k in range(6):
        with at(turn(60 * k + 30, "Z")):
            F.pipe([(0, -0.16, -0.84), (0, -0.30, -0.80), (0, -0.44, -0.62), (0, -0.50, -0.40)], 0.030, "copper", 0.1)


def greatneck(pose):
    F.lathe([(0.0, -0.24), (0.135, -0.24), (0.135, 0.24), (0.0, 0.24)], "steel", 0.0, 48)
    for z in (-0.215, -0.175, -0.135, 0.135, 0.175, 0.215):
        F.lathe([(0.10, z - 0.017), (0.165, z - 0.006), (0.165, z + 0.006), (0.10, z + 0.017)], "iron", 0.003, 48)
    F.lathe([(0.12, -0.105), (0.19, -0.105), (0.19, 0.105), (0.12, 0.105)], "iron", 0.008, 48)
    for k in range(6):
        F.lathe([(0.19, -0.085), (0.222, -0.075), (0.222, 0.075), (0.19, 0.085)], "enamel", 0.007, 72, 60 * k + 5, 50)
        with at(turn(60 * k, "Z")):
            F.pipe([(0, -0.195, -0.26), (0, -0.195, 0.26)], 0.024, "copper", 0, 10)
            F.box((0, -0.215, 0), (0.075, 0.05, 0.05), "steel", 0.006)
    round_about(6, 0.222, 0.0, (1, 0), 0.017, math.pi / 2 + math.pi / 6)
    for z in (-0.105, 0.105):
        ring(0.205, z, 0.026, 0.05, "copper", 0.004)


def lights(scene):
    """Mostly from the front and evenly round, as the watch turns the pictures, with more from where the ceiling is as it looks down."""
    for o in [o for o in scene.objects if o.type == "LIGHT"]:
        bpy.data.objects.remove(o)
    from render import sun
    sun("front", (0.0, 1.0, -0.55), 1.9, 40)
    sun("top", (0, 0.15, -1), 2.2, 20)
    for s in (-1, 1):
        sun(f"rim{s}", (s, -0.35, 0.2), 0.9, 20)


def main(args):
    RAW.mkdir(parents=True, exist_ok=True)
    for name, shot in G.SHOTS.items():
        if args and args[0] != name:
            continue
        for pose, angles in G.POSES[name].items():
            if len(args) > 1 and args[1] != pose:
                continue
            scene, cam = studio()
            lights(scene)
            F.materials()
            F.material("mirror", (0.80, 0.52, 0.27), (1.0, 0.8, 0.5), 0.22, 0.9, wear=0.2, grime=0.3)
            F.material("blade", (0.13, 0.115, 0.10), (0.62, 0.46, 0.32), 0.38, 0.5, wear=0.9, bevel=0.010, grime=0.12)
            F.light("core", (1.0, 0.95, 0.82), (1.0, 0.80, 0.42), 3.0)
            globals()[name](pose)
            hub = bpy.data.objects.new("hub", None)
            scene.collection.objects.link(hub)
            for o in scene.objects:
                if o.type == "MESH":
                    o.parent = hub
            cam.location, cam.rotation_euler = (0, -shot["away"], 0), (math.pi / 2, 0, 0)
            cam.data.sensor_width, cam.data.lens = 36, 36 * shot["away"] / shot["frame"]
            scene.render.resolution_x = scene.render.resolution_y = round(shot["frame"] * shot["taken"])
            for a in [int(v) for v in args[2:]] or angles:
                # Its axis points down the picture, and towards the eye at 0.
                hub.rotation_euler.x = math.pi / 2 + math.radians(a)
                scene.render.filepath = str(RAW / f"{name}-{pose}-{a}.png")
                bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
