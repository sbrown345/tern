"""The Drain's walls, floor and ceiling: the cast lining of a tunnel, rusted and wet, made with the Star Deck's materials and shapes."""
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.append(str(Path(__file__).resolve().parent / "star"))
import shop as S
from shop import ball, bolt, box, collar, disc, linear, pipe, plate, ring, round_, slab

HIGH = 1.5
# How high the water has stood.
TIDE = 0.40
TILES = 3


def weathered(name, colour, dark, metal=0.0, rough=(0.45, 0.85), rust=0.5, algae=1.0, pits=1.0, tide=True, scale=1.0):
    """What the water has had for years: worn edges, rust that runs down from the seams, and green and wet up to the tide."""
    n = S.Nodes(name)
    base = n.mix(n.ramp(n.noise(4.5 * scale, 8, 0.65), 0.34, 0.68), linear(colour), linear(dark))
    base = n.mix(n.ramp(n.noise(26 * scale, 6, 0.7, shift=4), 0.52, 0.72, 0, 0.45), base, linear([c * 0.45 for c in dark]))
    worn = n.math("MULTIPLY", n.ramp(n.edges(0.016), 0.006, 0.09), n.ramp(n.noise(18, 6, 0.7), 0.35, 0.62))
    base = n.mix(n.math("MULTIPLY", worn, 0.75), base, linear([min(1, c * 1.55 + 0.05) for c in colour]))
    shut = n.add("AmbientOcclusion", Distance=0.09)
    shut.samples = 8
    seam = n.ramp(shut.outputs["AO"], 0.35, 0.95, 1, 0)
    runs = n.ramp(n.noise(13, 6, 0.65, (1, 1, 0.09), 2), 0.50, 0.68)
    rusty = n.mix(n.ramp(n.noise(30, 6, 0.7, shift=7), 0.35, 0.65), linear((0.46, 0.23, 0.11)), linear((0.27, 0.13, 0.08)))
    base = n.mix(n.math("MULTIPLY", n.math("MAXIMUM", runs, n.math("MULTIPLY", seam, 0.8)), rust), base, rusty)
    base = n.mix(n.math("MULTIPLY", seam, 0.7), base, linear((0.045, 0.05, 0.05)))
    wet = 0.0
    if tide:
        up = n.add("SeparateXYZ", Vector=n.where).outputs["Z"]
        ragged = n.math("ADD", up, n.math("MULTIPLY", n.math("SUBTRACT", n.noise(7, 6, 0.65, (1, 1, 0.35), 5), 0.5), 0.42))
        wet = n.ramp(ragged, TIDE - 0.03, TIDE + 0.05, 1, 0)
        chalk = n.math("MULTIPLY", n.ramp(ragged, TIDE, TIDE + 0.04), n.ramp(ragged, TIDE + 0.05, TIDE + 0.13, 1, 0))
        base = n.mix(n.math("MULTIPLY", chalk, 0.42), base, linear((0.62, 0.60, 0.49)))
        base = n.mix(n.math("MULTIPLY", wet, 0.55), base, linear((0.07, 0.085, 0.075)))
        slime = n.mix(n.ramp(n.noise(34, 5, 0.7, shift=9), 0.35, 0.65), linear((0.13, 0.20, 0.07)), linear((0.27, 0.33, 0.12)))
        patches = n.math("MULTIPLY", wet, n.ramp(n.noise(8, 7, 0.72, (1, 1, 0.55), 11), 0.40, 0.60))
        base = n.mix(n.math("MULTIPLY", patches, 0.85 * algae), base, slime)
        # It hangs down from the seams above, too.
        base = n.mix(n.math("MULTIPLY", n.math("MULTIPLY", seam, n.ramp(n.noise(9, 5, 0.6, (1, 1, 0.2), 13), 0.5, 0.62)), 0.7 * algae), base, slime)
    n.put(n.shader, "Base Color", base)
    n.put(n.shader, "Metallic", metal)
    dry = n.ramp(n.noise(10, 6, 0.65, shift=6), 0.3, 0.7, *rough)
    n.put(n.shader, "Roughness", n.math("SUBTRACT", dry, n.math("MULTIPLY", wet, 0.28)) if tide else dry)
    n.bump(n.math("ADD", n.noise(48 * scale, 7, 0.72), n.math("MULTIPLY", n.ramp(n.noise(15 * scale, 5, 0.6, shift=15), 0.60, 0.70), -0.8 * pits)), 0.5, 0.007)
    S.MADE[name] = n.material


def materials():
    S.materials()
    weathered("lining", (0.43, 0.45, 0.43), (0.27, 0.30, 0.30), 0.15, rust=0.85)
    weathered("cast", (0.27, 0.29, 0.30), (0.17, 0.18, 0.19), 0.55, (0.35, 0.65), 0.75, 0.75, 0.6)
    weathered("sluice", (0.38, 0.42, 0.44), (0.25, 0.28, 0.30), 0.6, (0.3, 0.6), 0.8, 0.8, 0.5)
    weathered("rusted", (0.42, 0.22, 0.12), (0.24, 0.12, 0.08), 0.35, (0.5, 0.85), 0.6, 0.6)
    weathered("paint", (0.66, 0.24, 0.10), (0.48, 0.16, 0.08), 0.1, (0.35, 0.6), 0.45, 0.4, 0.5, scale=1.5)
    weathered("newsteel", (0.70, 0.72, 0.72), (0.56, 0.58, 0.60), 0.45, (0.25, 0.45), 0.0, 0.0, 0.0, tide=False)
    weathered("scorched", (0.12, 0.11, 0.11), (0.05, 0.05, 0.055), 0.2, (0.5, 0.8), 0.25, 0.0, tide=False)
    weathered("flagstone", (0.40, 0.43, 0.42), (0.27, 0.30, 0.29), 0.0, (0.25, 0.6), 0.22, 0.0, tide=False)
    weathered("vaultstone", (0.36, 0.38, 0.38), (0.24, 0.26, 0.26), 0.0, (0.6, 0.9), 0.35, 0.0, tide=False)
    weathered("castdry", (0.27, 0.29, 0.30), (0.17, 0.18, 0.19), 0.55, (0.35, 0.65), 0.75, 0.0, 0.6, tide=False)
    S.light("weld", (1.0, 0.34, 0.05), 5)
    S.light("ember", (1.0, 0.16, 0.02), 1.6)
    S.light("red", (1.0, 0.10, 0.05), 2.6)


def pan(x0, x1, z0, z1, deep=0.048):
    """A field of the lining, sunk between its flanges, with sides that slope into it."""
    edge = 0.055
    box(x0, x1, z0, z1, deep, 0.13, "lining", 0)
    for points, lean in (([(x0, z0), (x1, z0), (x1 - edge, z0 + edge), (x0 + edge, z0 + edge)], 0), ([(x0, z1), (x1, z1), (x1 - edge, z1 - edge), (x0 + edge, z1 - edge)], 0),
                         ([(x0, z0), (x0, z1), (x0 + edge, z1 - edge), (x0 + edge, z0 + edge)], 0), ([(x1, z0), (x1, z1), (x1 - edge, z1 - edge), (x1 - edge, z0 + edge)], 0)):
        o = slab(points, 0.022, deep + 0.01, "cast", 0)
        middle_x, middle_z = (x0 + x1) / 2, (z0 + z1) / 2
        for v in o.data.vertices:
            inner = abs(v.co.x - middle_x) < (x1 - x0) / 2 - edge / 2 and abs(v.co.z - middle_z) < (z1 - z0) / 2 - edge / 2
            if inner and v.co.y < deep:
                v.co.y = deep - 0.002


def flanges(rows=(0.0, 0.50, 1.41), thick=0.09):
    for x0, x1 in ((0.0, 0.075), (0.925, 1.0)):
        box(x0, x1, 0, HIGH, 0.0, 0.13, "cast", 0.010)
        for z in (0.20, 0.40, 0.70, 0.90, 1.10, 1.30):
            bolt((x0 + x1) / 2, z, 0.019, 0.0, "rusted")
    for z in rows:
        box(0.07, 0.93, z, z + thick, 0.004, 0.13, "cast", 0.010)
        for x in (0.24, 0.5, 0.76):
            bolt(x, z + thick / 2, 0.017, 0.004, "rusted")


def conduit():
    """The copper that goes along every room of Tern, green by now."""
    pipe([(-0.05, 0.012, 1.325), (1.05, 0.012, 1.325)], 0.030)
    pipe([(-0.05, 0.030, 1.255), (1.05, 0.030, 1.255)], 0.020, "rusted")
    box(0.46, 0.54, 1.215, 1.375, -0.022, 0.06, "cast", 0.010)


def lining(pipes=True):
    box(0, 1, 0, HIGH, 0.125, 0.135, "black", 0)
    flanges()
    for z0, z1 in ((0.085, 0.505), (0.585, 1.415)):
        pan(0.07, 0.93, z0, z1)
    if pipes:
        conduit()
        # Two plates meet here, under a strap.
        box(0.615, 0.665, 0.60, 1.40, 0.030, 0.13, "lining", 0.008)
        for i in range(7):
            bolt(0.64, 0.66 + i * 0.09, 0.012, 0.030, "rusted")


def drain():
    lining()


def drains():
    for i in range(2):
        before = {*bpy.context.scene.objects}
        lining()
        bpy.context.view_layer.update()
        for o in {*bpy.context.scene.objects} - before:
            o.location.x += i
    import parts as P
    P.squeezed(2)


def drainpipe():
    """An outfall: a heavy collar and bars."""
    box(0, 1, 0, HIGH, 0.125, 0.135, "black", 0)
    flanges()
    box(0.07, 0.93, 0.08, 1.42, 0.075, 0.13, "lining", 0)
    x, z = 0.5, 0.86
    disc(x, z, 0.405, 0.02, 0.13, "cast", 0.014, 64)
    for i in range(12):
        a = (i + 0.5) * math.pi / 6
        bolt(x + 0.362 * math.cos(a), z + 0.362 * math.sin(a), 0.021, 0.02, "rusted")
    ring(x, z, 0.292, 0.040, 0.005, "rusted")
    disc(x, z, 0.268, 0.001, 0.13, "black", 0)
    ring(x, z, 0.235, 0.022, 0.0, "scorched")
    for i, dx in enumerate((-0.17, -0.085, 0.0, 0.085, 0.17)):
        tall = math.sqrt(0.262 ** 2 - dx * dx)
        pipe([(x + dx, -0.012, z - tall), (x + dx + (0.02 if i == 3 else 0), -0.012, z), (x + dx, -0.012, z + tall)], 0.0155, "cast")
    pipe([(x - 0.25, -0.004, z + 0.06), (x + 0.25, -0.004, z + 0.06)], 0.012, "rusted")


def draingate():
    """A sluice that a rack lifts: ribbed steel, scraped where it slides."""
    box(0, 1, 0, HIGH, 0.125, 0.135, "black", 0)
    for x0, x1 in ((0.0, 0.10), (0.90, 1.0)):
        box(x0, x1, 0, HIGH, 0.0, 0.13, "cast", 0.012)
        for i in range(7):
            bolt((x0 + x1) / 2, 0.12 + i * 0.21, 0.020, 0.0, "rusted")
    box(0.0, 1.0, 1.36, HIGH, -0.004, 0.13, "cast", 0.012)
    box(0.10, 0.90, 0.0, 1.37, 0.085, 0.13, "sluice", 0)
    for z in (0.05, 0.37, 0.69, 1.01, 1.27):
        S.ramped(0.10, 0.90, z, z + 0.085, 0.022, 0.045, 0.12, "paint" if z == 0.69 else "sluice", 0.010)
    for x in (0.22, 0.78):
        box(x - 0.028, x + 0.028, 0.0, 1.36, 0.034, 0.12, "sluice", 0.008)
    box(0.41, 0.59, 0.0, 1.40, 0.008, 0.12, "cast", 0.012)
    for i in range(18):
        box(0.445, 0.555, 0.045 + i * 0.075, 0.083 + i * 0.075, -0.012, 0.05, "rusted", 0.006)
    disc(0.5, 1.43, 0.05, -0.02, 0.05, "rusted", 0.006)


def plain_field():
    """The lining without its middle ribs, for what is mounted there."""
    box(0, 1, 0, HIGH, 0.125, 0.135, "black", 0)
    flanges((0.0, 1.41))
    pan(0.07, 0.93, 0.085, 1.415)


def drainpatch():
    """A plate that was put on just now: its seam still glows, and the wall round it is burnt."""
    plain_field()
    plate(0.12, 0.88, 0.30, 1.30, 0.052, 0.12, "scorched", 0.14, 0.02)
    plate(0.17, 0.83, 0.36, 1.24, 0.0, 0.12, "newsteel", 0.11, 0.014)
    corners = [(0.28, 0.36), (0.72, 0.36), (0.83, 0.47), (0.83, 1.13), (0.72, 1.24), (0.28, 1.24), (0.17, 1.13), (0.17, 0.47)]
    luck = random.Random(3)
    for (x0, z0), (x1, z1) in zip(corners, corners[1:] + corners[:1]):
        long = math.hypot(x1 - x0, z1 - z0)
        many = max(2, round(long / 0.020))
        for i in range(many):
            t = i / many
            ball((x0 + (x1 - x0) * t + luck.uniform(-0.004, 0.004), 0.022, z0 + (z1 - z0) * t + luck.uniform(-0.004, 0.004)), (0.016, 0.015, 0.016), "weld" if luck.random() < 0.72 else "ember")
    for x in (0.29, 0.71):
        for z in (0.48, 0.80, 1.12):
            bolt(x, z, 0.022, 0.0)


def drainway():
    lining(False)
    pipe([(0.5, 0.0, 1.05), (0.5, 0.0, 1.45)], 0.022)
    plate(0.29, 0.71, 0.62, 1.12, -0.006, 0.12, "cast", 0.09, 0.016)
    disc(0.5, 0.87, 0.165, -0.026, 0.05, "brass", 0.012)
    disc(0.5, 0.87, 0.130, -0.034, 0.05, "green", 0.02)
    for turn in (0, 1):
        o = pipe([(-0.15, 0, 0), (-0.09, -0.028, 0), (0.09, -0.028, 0), (0.15, 0, 0)], 0.011, "cast", 0.05)
        o.location, o.rotation_euler = (0.5, -0.026, 0.87), (0, turn * math.pi / 2, 0)
    for x in (0.35, 0.65):
        for z in (0.70, 1.04):
            bolt(x, z, 0.016, -0.006, "rusted")


def wheel(turned):
    """The inlet's wheel, large enough for two hands, on the pipe that it shuts."""
    plain_field()
    x, z = 0.5, 0.76
    pipe([(x, 0.02, -0.02), (x, 0.02, 1.52)], 0.115, "cast", sides=16)
    for at in (0.17, 1.24):
        collar((x, 0.02, at), (0, 0, 1), 0.165, 0.05, "cast")
        collar((x, 0.02, at + 0.055), (0, 0, 1), 0.165, 0.05, "rusted")
    round_((x, 0.03, z), (0, -1, 0), 0.165, 0.125, 0.115, "cast", 48, 0.012)
    round_((x, -0.08, z), (0, -1, 0), 0.042, 0.042, 0.07, "steel", 32, 0.006)
    ring(x, z, 0.315, 0.034, -0.105, "paint")
    for i in range(5):
        a = i * 2 * math.pi / 5 + (0.5 if turned else 0.1)
        pipe([(x + 0.05 * math.cos(a), -0.13, z + 0.05 * math.sin(a)), (x + 0.18 * math.cos(a), -0.125, z + 0.18 * math.sin(a)), (x + 0.31 * math.cos(a), -0.105, z + 0.31 * math.sin(a))], 0.021, "paint")
    disc(x, z, 0.072, -0.155, -0.10, "paint", 0.012)
    disc(x, z, 0.030, -0.170, -0.10, "steel", 0.006)
    plate(0.79, 0.93, 1.20, 1.38, -0.004, 0.10, "cast", 0.03, 0.008)
    disc(0.86, 1.29, 0.050, -0.022, 0.05, "brass", 0.006)
    disc(0.86, 1.29, 0.037, -0.030, 0.05, "green" if turned else "red", 0.01)


def wheel1():
    wheel(False)


def wheel0():
    wheel(True)


def fill():
    """A little light from the left. Without it every side that faces away from the lantern is black."""
    lamp = bpy.data.lights.new("fill", "SUN")
    lamp.energy, lamp.color, lamp.angle = 1.1, (0.80, 0.92, 1.0), 0.6
    o = bpy.data.objects.new("fill", lamp)
    o.rotation_euler = Vector((0.8, 1, -0.35)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(o)


def model(part):
    import parts as P
    P.MATERIALS.clear()
    fill()
    materials()
    globals()[part]()
    P.MATERIALS.update(S.MADE)


def floor(which):
    """Slabs with a gutter along one side, and what water stands in the joints."""
    luck = random.Random(which)
    box(-0.1, 1.1, -0.1, 1.1, 0.022, 0.08, "castdry", 0)
    for z0, z1 in ((0, 0.5), (0.5, 1)) if which == 1 else ((0, 1),):
        for x0, x1 in ((0, 1),):
            box(x0 + 0.010, x1 - 0.010, z0 + 0.010, z1 - 0.010, luck.uniform(0, 0.012), 0.08, "flagstone", 0.016)
    if which == 2:
        box(0.30, 0.70, 0.30, 0.70, -0.006, 0.05, "castdry", 0.014)
        for i in range(5):
            box(0.345, 0.655, 0.345 + i * 0.066, 0.378 + i * 0.066, -0.0085, 0.0, "black", 0)


def ceiling(which):
    box(-0.1, 1.1, -0.1, 1.1, 0.06, 0.08, "black", 0)
    box(0.0, 1.0, 0.0, 1.0, 0.045, 0.08, "vaultstone", 0)
    box(0.0, 0.085, 0, 1, 0.0, 0.08, "castdry", 0.010)
    box(0.915, 1.0, 0, 1, 0.0, 0.08, "castdry", 0.010)
    if which:
        box(0.085, 0.915, 0.46, 0.54, 0.012, 0.08, "castdry", 0.010)
    if which == 2:
        pipe([(0.68, 0.0, -0.05), (0.68, 0.0, 1.05)], 0.045, "rusted")


def tiles(raw):
    """Photographs the floor's and the ceiling's squares from straight before them."""
    import parts as P
    for name, build in (("floor", floor), ("ceiling", ceiling)):
        for i in range(TILES):
            scene, cam = P.stage()
            P.quick(scene)
            P.by_lantern(scene)
            materials()
            build(i)
            cam.data.type, cam.data.ortho_scale = "ORTHO", 1
            cam.location, cam.rotation_euler = (0.5, -3, 0.5), (math.pi / 2, 0, 0)
            scene.render.resolution_x = scene.render.resolution_y = 256
            scene.render.filepath = str(raw / f"drain{name}-{i}.png")
            bpy.ops.render.render(write_still=True)
