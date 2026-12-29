"""Tern's walls in plain grey: off-white panels, dark steel, copper, cut-off corners and round lamps. Each is one square wide."""
import math

import bmesh
import bpy

import parts as P
import plan as K


def materials():
    for args in (
        ("enamel", (0.84, 0.83, 0.78), 0.55, 0.0, 0.0, 0.18), ("shade", (0.62, 0.62, 0.59), 0.6, 0.0, 0.0, 0.15), ("gunmetal", (0.25, 0.28, 0.33), 0.5, 0.25, 0.0, 0.2), ("steel", (0.44, 0.48, 0.54), 0.45, 0.3, 0.0, 0.15),
        ("copper", (0.80, 0.44, 0.25), 0.35, 0.45, 0.0, 0.15), ("black", (0.07, 0.08, 0.10), 0.8), ("blue", (0.10, 0.38, 0.95), 0.5), ("chalk", (0.95, 0.95, 0.90), 0.9), ("glass", (0.16, 0.22, 0.26), 0.2, 0.2),
        # What the parts of the shared rocket are made of.
        ("moss", (0.84, 0.83, 0.78), 0.55), ("rust", (0.80, 0.44, 0.25), 0.35, 0.45), ("dark", (0.25, 0.28, 0.33), 0.5, 0.25),
    ):
        P.material(*args)
    for name, colour, glow in (("amberlamp", (1.0, 0.66, 0.20), 1.4), ("greenlamp", (0.35, 1.0, 0.45), 1.4), ("redlamp", (1.0, 0.25, 0.12), 1.3), ("bluelamp", (0.35, 0.65, 1.0), 1.2), ("star", (1.0, 1.0, 0.95), 1.5), ("spark", (1.0, 0.95, 0.7), 2.5)):
        P.material(name, colour, glow=glow)


def slab(points, near, far, name, bevel=0.0):
    """A flat piece with these corners, each x and z."""
    m = bmesh.new()
    front = m.faces.new([m.verts.new((x, near, z)) for x, z in points])
    solid = bmesh.ops.extrude_face_region(m, geom=[front])
    bmesh.ops.translate(m, vec=(0, far - near, 0), verts=[v for v in solid["geom"] if isinstance(v, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(m, faces=m.faces)
    data = bpy.data.meshes.new("slab")
    m.to_mesh(data)
    m.free()
    o = bpy.data.objects.new("slab", data)
    bpy.context.scene.collection.objects.link(o)
    return P.finish(o, name, bevel)


def plate(x0, x1, z0, z1, near, far, name, cut=0.07, bevel=0.008):
    """A block with its four corners cut off."""
    slab([(x0 + cut, z0), (x1 - cut, z0), (x1, z0 + cut), (x1, z1 - cut), (x1 - cut, z1), (x0 + cut, z1), (x0, z1 - cut), (x0, z0 + cut)], near, far, name, bevel)


def disc(x, z, r, near, far, name):
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=far - near, location=(x, (near + far) / 2, z), rotation=(math.pi / 2, 0, 0), vertices=40)
    return P.finish(bpy.context.object, name, 0.006)


def ring(x, z, r, thick, near, name):
    bpy.ops.mesh.primitive_torus_add(location=(x, near, z), rotation=(math.pi / 2, 0, 0), major_radius=r, minor_radius=thick, major_segments=40)
    bpy.ops.object.shade_smooth()
    return P.finish(bpy.context.object, name)


def lamp(x, z, name, r=0.07):
    disc(x, z, r + 0.035, 0.0, 0.08, "gunmetal")
    disc(x, z, r, -0.015, 0.05, name)


def skirting(high=0.2):
    P.box(0, 1, 0, high, 0.0, 0.12, "gunmetal", 0.012)
    kick = P.box(0, 1, high, high + 0.05, 0.02, 0.1, "steel", 0.01)
    return kick


def base(h):
    P.box(0, 1, 0, h, 0.11, 0.12, "gunmetal", 0)


def panel(h=1.5):
    """Two plates of enamel on a steel frame, with a rail between them, and one more row for a wall that is higher."""
    base(h)
    skirting()
    P.box(0, 1, h - 0.1, h, 0.0, 0.12, "gunmetal", 0.012)
    rows = 1 if h < 1.2 else 2 if h < 2 else 3
    tall = (h - 0.1 - 0.26) / rows
    for i in range(rows):
        z = 0.26 + i * tall
        for x in ((0.0, 1.0),) if i == rows - 1 else ((0.0, 0.5), (0.5, 1.0)):
            plate(x[0] + 0.02, x[1] - 0.02, z + 0.015, z + tall - 0.015, 0.02, 0.11, "enamel", 0.08, 0.012)
            for a in (x[0] + 0.11, x[1] - 0.11):
                P.stud(a, z + 0.06, "steel", 0.013, 0.02)
                P.stud(a, z + tall - 0.06, "steel", 0.013, 0.02)


def ribs(h=1.5):
    """A thick rib of steel in the middle, copper beside it."""
    base(h)
    skirting()
    for x0, x1 in ((0.0, 0.27), (0.73, 1.0)):
        P.box(x0 + (0.01 if x0 else 0), x1 - (0.01 if x1 < 1 else 0), 0.27, h - 0.12, 0.04, 0.11, "enamel", 0.012)
    P.box(0, 1, h - 0.1, h, 0.0, 0.12, "gunmetal", 0.012)
    P.box(0.32, 0.68, 0, h, -0.0, 0.12, "gunmetal", 0.03)
    P.box(0.40, 0.60, 0.06, h - 0.06, -0.012, 0.05, "steel", 0.02)
    for x in (0.29, 0.71):
        P.rod(x, 0.2, h - 0.1, 0.025, 0.03, "copper")
    for i in range(int(h / 0.25)):
        P.stud(0.5, 0.15 + i * 0.25, "gunmetal", 0.02, -0.012)


def pipes(h=1.5):
    """Flat conduits, as a round pipe's edge shows as steps from near by. Few and wide, or they shimmer from afar."""
    base(h)
    skirting()
    P.box(0, 1, 0.27, h - 0.1, 0.09, 0.11, "shade", 0)
    P.box(0, 1, h - 0.1, h, 0.0, 0.12, "gunmetal", 0.012)
    for i in range(2 if h < 2 else 4):
        z = 0.38 + i * 0.54
        P.box(0, 1, z, z + 0.3, 0.035, 0.1, "steel" if i % 2 else "copper", 0.04)
    for x in (0.2, 0.8):
        P.box(x - 0.045, x + 0.045, 0.25, h - 0.1, 0.01, 0.1, "gunmetal", 0.015)


def shelves():
    P.box(0, 1, 0, 1.5, 0.13, 0.14, "black", 0)
    for z in (0.06, 0.52, 0.98, 1.42):
        P.box(0, 1, z, z + 0.06, 0.0, 0.13, "gunmetal", 0.01)
    for x0, x1 in ((0, 0.05), (0.95, 1)):
        P.box(x0, x1, 0, 1.5, -0.0, 0.13, "steel", 0.01)
    for z, some in ((0.12, ((0.1, 0.5, 0.3, "enamel"), (0.54, 0.9, 0.36, "copper"))), (0.58, ((0.08, 0.36, 0.34, "copper"), (0.42, 0.66, 0.22, "steel"), (0.7, 0.93, 0.32, "enamel"))), (1.04, ((0.1, 0.62, 0.26, "enamel"), (0.68, 0.9, 0.3, "steel")))):
        for x0, x1, tall, name in some:
            plate(x0, x1, z, z + tall, 0.03, 0.12, name, 0.04)
            P.box((x0 + x1) / 2 - 0.05, (x0 + x1) / 2 + 0.05, z + tall * 0.55, z + tall * 0.75, 0.018, 0.05, "gunmetal", 0.004)


def crate():
    h = K.EYE
    P.box(0, 1, 0, h, 0.07, 0.09, "gunmetal", 0)
    P.frame(0, 1, 0, h, 0.07, "gunmetal")
    plate(0.09, 0.91, 0.09, h - 0.09, 0.02, 0.08, "enamel", 0.1)
    P.box(0.0, 1.0, h / 2 - 0.04, h / 2 + 0.04, 0.008, 0.06, "copper", 0.008)


def door(lamp_name="bluelamp"):
    P.box(0, 1, 0, 1.5, 0.09, 0.1, "black", 0)
    P.frame(0, 1, 0, 1.5, 0.07, "steel")
    plate(0.06, 0.94, 0.05, 1.45, 0.03, 0.09, "gunmetal", 0.16, 0.015)
    plate(0.17, 0.83, 0.2, 0.68, 0.015, 0.08, "steel", 0.1)
    plate(0.17, 0.83, 0.86, 1.32, 0.015, 0.08, "steel", 0.1)
    P.box(0.06, 0.94, 0.72, 0.82, 0.0, 0.06, "copper", 0.012)
    ring(0.5, 0.77, 0.13, 0.025, -0.0, "enamel")
    disc(0.5, 0.77, 0.06, -0.01, 0.05, "enamel")


def crack(h=1.5):
    """A panel that has burst. The dark behind it shows through a rift from top to bottom, with bright lips."""
    panel(h)
    rift = [(0.60, 0.93, 0.004), (0.50, 0.87, 0.02), (0.57, 0.80, 0.03), (0.43, 0.70, 0.05), (0.54, 0.62, 0.075), (0.45, 0.53, 0.09), (0.57, 0.43, 0.07), (0.44, 0.34, 0.05), (0.52, 0.25, 0.035), (0.45, 0.17, 0.004)]
    splits = [((0.45, 0.70, 0.02), (0.31, 0.76, 0.014), (0.24, 0.73, 0.01), (0.12, 0.80, 0.002)), ((0.55, 0.62, 0.025), (0.69, 0.66, 0.018), (0.77, 0.60, 0.012), (0.92, 0.64, 0.002)), ((0.45, 0.53, 0.03), (0.30, 0.46, 0.018), (0.20, 0.49, 0.01), (0.08, 0.42, 0.002)), ((0.56, 0.43, 0.03), (0.70, 0.36, 0.018), (0.80, 0.38, 0.01), (0.90, 0.31, 0.002))]
    for line in (rift, *splits):
        for wider, near, far, name in ((0.012, 0.0, 0.03, "steel"), (0.0, -0.004, 0.0, "black")):
            across = (1, 0) if line is rift else (0, 1)
            edge = lambda side: [(x + side * (w + wider) * across[0], z * h + side * (w + wider) * across[1]) for x, z, w in line]
            slab([*edge(-1), *edge(1)[::-1]], near, far, name)


def hull(h=1.5):
    panel(h)
    P.box(0, 1, 0.66, 0.98, -0.004, 0.03, "blue", 0.004)
    P.box(0, 1, 0.79, 0.85, -0.008, 0.03, "enamel", 0.002)
    for x, z, turn in ((0.3, 0.8, 35), (0.42, 0.62, -30), (0.36, 1.05, -25)):
        o = P.box(x - 0.009, x + 0.009, z - 0.16, z + 0.16, -0.012, 0.0, "black", 0)
        o.rotation_euler.y = math.radians(turn)


def space(h=1.5):
    """The night outside, past the torn edge of a hole."""
    P.box(0, 1, 0, h, 0.05, 0.06, "black", 0)
    for i in range(34):
        P.box((i * 37 % 97) / 97, (i * 37 % 97) / 97 + 0.012 + 0.008 * (i % 3), (i * 61 % 89) / 89 * h, (i * 61 % 89) / 89 * h + 0.014 + 0.008 * (i % 3), 0.03, 0.045, "star", 0)
    for i in range(9):
        for x, way in ((0, 1), (1, -1)):
            o = P.box(x - 0.09, x + 0.09, i * h / 9, (i + 1) * h / 9, 0.0, 0.03, "gunmetal", 0)
            o.rotation_euler.y = math.radians((i * 47 % 60) - 30)


def mended(h=1.5):
    """What a machine puts over a hole."""
    panel(h)
    plate(0.08, 0.92, 0.3, 1.3, -0.012, 0.05, "steel", 0.2, 0.015)
    for i in range(14):
        a = i * 2 * math.pi / 14
        P.stud(0.5 + 0.35 * math.cos(a), 0.8 + 0.41 * math.sin(a), "copper", 0.022, -0.012)


def sign(lit, name="greenlamp"):
    """A wall with one round lamp in a steel housing."""
    panel()
    plate(0.24, 0.76, 0.72, 1.3, -0.01, 0.06, "gunmetal", 0.12, 0.012)
    disc(0.5, 1.01, 0.17, -0.03, 0.05, "steel")
    disc(0.5, 1.01, 0.13, -0.045, 0.05, name if lit else "black")


def way():
    sign(True)


def air1():
    sign(True, "bluelamp")
    P.box(0.3, 0.7, 0.5, 0.62, -0.006, 0.05, "blue", 0.004)


def air0():
    sign(False)
    P.box(0.3, 0.7, 0.5, 0.62, -0.006, 0.05, "blue", 0.004)


def fuse(whole):
    panel()
    plate(0.2, 0.8, 0.45, 1.25, -0.03, 0.06, "copper", 0.1, 0.012)
    plate(0.28, 0.72, 0.53, 1.17, -0.04, 0.05, "gunmetal", 0.07, 0.008)
    for i in range(3):
        P.rod(0.38 + i * 0.12, 0.62, 1.06, 0.032, -0.05, "amberlamp" if whole else "black")
    if not whole:
        for x, z, turn in ((0.42, 0.9, 40), (0.6, 0.75, -35), (0.5, 0.6, 15)):
            o = P.box(x - 0.02, x + 0.02, z - 0.15, z + 0.15, -0.075, -0.03, "steel", 0.004)
            o.rotation_euler.y = math.radians(turn)


def fuse1():
    fuse(True)


def fuse0():
    fuse(False)


def screen():
    """A cracked screen, of which only the upper half still lights."""
    panel()
    plate(0.06, 0.94, 0.4, 1.36, -0.02, 0.06, "gunmetal", 0.1, 0.012)
    P.box(0.13, 0.87, 0.48, 1.28, -0.026, 0.0, "black", 0)
    for i, (x1, name) in enumerate(((0.74, "amberlamp"), (0.8, "amberlamp"), (0.6, "amberlamp"))):
        P.box(0.2, x1, 1.13 - i * 0.12, 1.19 - i * 0.12, -0.032, -0.02, name, 0)
    for i in range(3):
        for j in range(4):
            if (i * 5 + j * 3) % 7 < 3:
                P.box(0.2 + j * 0.15, 0.26 + j * 0.15, 0.72 - i * 0.09, 0.745 - i * 0.09, -0.032, -0.02, "copper", 0)
    for x, z, long, turn in ((0.5, 0.78, 0.8, 62), (0.62, 0.7, 0.4, -20), (0.36, 0.62, 0.3, 10)):
        o = P.box(x - 0.007, x + 0.007, z - long / 2, z + long / 2, -0.036, -0.03, "shade", 0)
        o.rotation_euler.y = math.radians(turn)


def arrow():
    """Wren's chalk."""
    panel()
    for x, z, long, turn in ((0.48, 0.8, 0.5, 90), (0.66, 0.88, 0.26, -45), (0.66, 0.72, 0.26, 45)):
        o = P.box(x - 0.022, x + 0.022, z - long / 2, z + long / 2, 0.006, 0.03, "chalk", 0.004)
        o.rotation_euler.y = math.radians(turn)


def valve(shut):
    pipes()
    disc(0.5, 0.82, 0.08, -0.06, 0.05, "steel")
    ring(0.5, 0.82, 0.2, 0.035, -0.06, "redlamp" if not shut else "enamel")
    for i in range(3):
        o = P.box(0.485, 0.515, 0.62, 1.02, -0.07, -0.05, "enamel", 0.004)
        o.rotation_euler.y = i * math.pi / 3 + shut * math.pi / 6
    lamp(0.5, 1.25, "greenlamp" if shut else "redlamp", 0.06)


def valve1():
    valve(False)


def valve0():
    valve(True)


def button(lit):
    panel()
    plate(0.24, 0.76, 0.42, 1.24, -0.03, 0.06, "gunmetal", 0.1, 0.012)
    disc(0.5, 0.72, 0.15, -0.05, 0.05, "steel")
    disc(0.5, 0.72, 0.11, -0.08, 0.05, "greenlamp" if lit else "black")
    lamp(0.5, 1.08, "greenlamp" if lit else "redlamp", 0.05)


def button1():
    button(True)


def button0():
    button(False)


def lever(on):
    panel()
    plate(0.2, 0.8, 0.4, 1.3, -0.03, 0.06, "gunmetal", 0.1, 0.012)
    P.box(0.44, 0.56, 0.55, 1.05, -0.04, 0.0, "black", 0)
    z = 0.62 if on else 0.98
    P.box(0.46, 0.54, min(z, 0.8), max(z, 0.8), -0.08, -0.03, "steel", 0.01)
    disc(0.5, z, 0.08, -0.12, -0.03, "copper")
    lamp(0.34, 1.16, "greenlamp" if on else "redlamp", 0.045)


def lever1():
    lever(True)


def lever0():
    lever(False)


def upper():
    h = K.height("upper")
    base(h)
    P.box(0, 1, h - 0.1, h, 0.0, 0.12, "gunmetal", 0.012)
    P.box(0, 1, 0, 0.06, 0.0, 0.12, "gunmetal", 0.012)
    plate(0.02, 0.98, 0.09, h - 0.12, 0.02, 0.11, "enamel", 0.08, 0.012)


def beams(h):
    """What a loft has along its foot and its head."""
    base(h)
    P.box(0, 1, h - 0.14, h, -0.02, 0.12, "gunmetal", 0.015)
    P.box(0, 1, 0, 0.16, -0.05, 0.12, "gunmetal", 0.02)
    P.box(0, 1, 0.055, 0.105, -0.062, 0.0, "copper", 0.006)


def loft():
    """Over a wall in a hall: a wide duct, then a grille between two plates."""
    h = K.height("loft")
    beams(h)
    P.box(0, 1, 0.24, 0.74, -0.03, 0.1, "steel", 0.05)
    for x in (0.12, 0.88):
        P.box(x - 0.05, x + 0.05, 0.19, 0.79, -0.05, 0.1, "gunmetal", 0.012)
    P.box(0.3, 0.7, 0.86, h - 0.2, 0.07, 0.11, "black", 0)
    for i in range(5):
        z = 0.95 + i * 0.19
        P.box(0.3, 0.7, z, z + 0.07, 0.0, 0.1, "gunmetal", 0.008)
    for x0, x1 in ((0.02, 0.27), (0.73, 0.98)):
        plate(x0, x1, 0.86, h - 0.2, 0.0, 0.11, "enamel", 0.06, 0.012)


def loftribs():
    """The rib goes on up to the roof, and gets wider there to carry it."""
    h = K.height("loftribs")
    beams(h)
    for x0, x1 in ((0.0, 0.27), (0.73, 1.0)):
        P.box(x0 + (0.01 if x0 else 0), x1 - (0.01 if x1 < 1 else 0), 0.2, h - 0.18, 0.04, 0.11, "enamel", 0.012)
    P.box(0.32, 0.68, 0, h, -0.04, 0.12, "gunmetal", 0.03)
    P.box(0.40, 0.60, 0, h, -0.055, 0.05, "steel", 0.02)
    for i, wider in enumerate((0.08, 0.17, 0.28)):
        P.box(0.32 - wider, 0.68 + wider, h - 0.62 + i * 0.16, h - 0.46 + i * 0.16, -0.05 - i * 0.01, 0.1, "gunmetal", 0.015)
    for x in (0.29, 0.71):
        P.rod(x, 0.16, h - 0.6, 0.025, 0.03, "copper")


def loftwin():
    """A window of the office that looks down on the hall. Its light is on."""
    h = K.height("loftwin")
    beams(h)
    plate(0.03, 0.97, 0.22, 0.6, 0.0, 0.11, "enamel", 0.07, 0.012)
    P.box(0.04, 0.96, 0.7, h - 0.24, -0.02, 0.11, "gunmetal", 0.02)
    plate(0.1, 0.9, 0.78, h - 0.32, -0.03, 0.0, "amberlamp", 0.08, 0.006)
    for x in (0.37, 0.63):
        P.box(x - 0.022, x + 0.022, 0.76, h - 0.3, -0.045, 0.0, "gunmetal", 0.004)
    for i in range(4):
        z = h - 0.42 - i * 0.075
        P.box(0.1, 0.9, z, z + 0.035, -0.04, -0.025, "gunmetal", 0.003)


def racks():
    """The shelves go on up, with fewer and bigger crates."""
    h = K.height("racks")
    P.box(0, 1, 0, h, 0.13, 0.14, "black", 0)
    for z in (0.0, 0.62, 1.24, h - 0.06):
        P.box(0, 1, z, z + 0.06, 0.0, 0.13, "gunmetal", 0.01)
    for x0, x1 in ((0, 0.05), (0.95, 1)):
        P.box(x0, x1, 0, h, -0.0, 0.13, "steel", 0.01)
    for z, some in ((0.06, ((0.08, 0.6, 0.46, "copper"), (0.66, 0.92, 0.34, "enamel"))), (0.68, ((0.1, 0.44, 0.3, "steel"), (0.5, 0.92, 0.48, "enamel"))), (1.3, ((0.12, 0.74, 0.5, "enamel"),))):
        for x0, x1, tall, name in some:
            plate(x0, x1, z, z + tall, 0.03, 0.12, name, 0.05)
            P.box((x0 + x1) / 2 - 0.06, (x0 + x1) / 2 + 0.06, z + tall * 0.55, z + tall * 0.72, 0.018, 0.05, "gunmetal", 0.004)


def raised(build, by):
    before = {*bpy.context.scene.objects}
    build()
    bpy.context.view_layer.update()
    for o in {*bpy.context.scene.objects} - before:
        o.location.z += by


def panels():
    pair(panel)


def lofts():
    pair(loft)


def hallwalls():
    def one():
        panel()
        raised(loft, 1.5)
    pair(one)


def hallracks():
    def one():
        shelves()
        raised(racks, 1.5)
    pair(one)


def cut():
    """The panel for a wall across a square, 1.41 squares long, so that its plates are as wide as the others'."""
    h, long = 1.5, math.sqrt(2)
    P.box(0, long, 0, h, 0.11, 0.12, "gunmetal", 0)
    P.box(0, long, 0, 0.2, 0.0, 0.12, "gunmetal", 0.012)
    P.box(0, long, 0.2, 0.25, 0.02, 0.1, "steel", 0.01)
    P.box(0, long, h - 0.1, h, 0.0, 0.12, "gunmetal", 0.012)
    for z0, z1, many in ((0.275, 0.815, 3), (0.845, 1.385, 2)):
        for i in range(many):
            plate(i * long / many + 0.02, (i + 1) * long / many - 0.02, z0, z1, 0.02, 0.11, "enamel", 0.08, 0.012)
    P.squeezed(long)


def pair(build, wide=2):
    """A part so many squares wide, in the picture of one."""
    for i in range(wide):
        before = {*bpy.context.scene.objects}
        build()
        bpy.context.view_layer.update()
        for o in {*bpy.context.scene.objects} - before:
            o.location.x += i
    P.squeezed(wide)


def footing():
    """The side of a floor one square up."""
    P.box(0, 1, 0, 1, 0.12, 0.13, "black", 0)
    P.box(0, 1, 0.84, 1, 0.0, 0.12, "copper", 0.015)
    P.box(0, 1, 0, 0.14, 0.0, 0.12, "gunmetal", 0.015)
    plate(0.03, 0.97, 0.17, 0.81, 0.04, 0.12, "steel", 0.12)
    P.box(0.44, 0.56, 0.0, 0.84, -0.0, 0.12, "gunmetal", 0.015)


def flight():
    """The open side of steps up to a raised floor: three squares long, rising to the right."""
    for i in range(K.STEPS):
        x0, x1, top = i * 3 / K.STEPS, (i + 1) * 3 / K.STEPS, (i + 1) / K.STEPS
        # Past the picture's edges, as a rim that is half see-through leaves a crack beside the steps.
        x0, x1 = x0 - 0.15 * (i == 0), x1 + 0.15 * (i == K.STEPS - 1)
        P.box(x0, x1, -0.05, top, 0.0, 0.1, "steel", 0)
        P.box(x0, x1, top - 0.04, top, 0.0, 0.1, "copper", 0.004)
    P.squeezed(3)


def cabside():
    """Two squares of a closed wagon: a body, three windows, and wheels under it."""
    h = K.height("cabside")
    P.box(0.05, 1.95, 0.0, 0.3, 0.1, 0.11, "black", 0)
    for x in (0.32, 0.78, 1.22, 1.68):
        disc(x, 0.15, 0.145, 0.02, 0.1, "steel")
        disc(x, 0.15, 0.06, 0.0, 0.1, "gunmetal")
    P.box(0.12, 1.88, 0.13, 0.18, -0.0, 0.05, "copper", 0.008)
    plate(0.0, 2.0, 0.24, h, 0.03, 0.12, "enamel", 0.12, 0.02)
    P.box(0.0, 2.0, 0.3, 0.42, 0.012, 0.06, "gunmetal", 0.012)
    P.box(0.05, 1.95, h - 0.1, h - 0.03, 0.01, 0.06, "gunmetal", 0.012)
    for x0, x1 in ((0.14, 0.6), (0.74, 1.26), (1.4, 1.86)):
        plate(x0, x1, 0.72, 1.16, 0.01, 0.06, "gunmetal", 0.07)
        plate(x0 + 0.04, x1 - 0.04, 0.76, 1.12, 0.0, 0.05, "amberlamp" if x0 > 1 else "glass", 0.05, 0.004)
    P.box(0.0, 2.0, 0.54, 0.6, 0.01, 0.05, "copper", 0.006)
    P.squeezed()


def cabend(front):
    h = K.height("cabside")
    P.box(0.1, 0.9, 0.0, 0.3, 0.1, 0.11, "black", 0)
    for x in (0.2, 0.8):
        P.box(x - 0.06, x + 0.06, 0.0, 0.26, 0.0, 0.08, "steel", 0.02)
    plate(0.06, 0.94, 0.2, h, 0.02, 0.12, "enamel", 0.14, 0.02)
    P.box(0.06, 0.94, 0.24, 0.4, -0.0, 0.08, "gunmetal", 0.02)
    if front:
        plate(0.16, 0.84, 0.78, 1.2, 0.005, 0.06, "gunmetal", 0.09)
        plate(0.2, 0.8, 0.82, 1.16, -0.005, 0.05, "glass", 0.07, 0.004)
        disc(0.5, 0.58, 0.15, -0.03, 0.06, "gunmetal")
        disc(0.5, 0.58, 0.115, -0.05, 0.05, "amberlamp")
        for x in (0.2, 0.8):
            disc(x, 0.32, 0.05, -0.04, 0.05, "copper")
    else:
        plate(0.28, 0.72, 0.42, 1.22, 0.0, 0.06, "gunmetal", 0.09)
        plate(0.36, 0.64, 0.82, 1.14, -0.01, 0.05, "amberlamp", 0.05, 0.004)
        P.box(0.6, 0.66, 0.6, 0.72, -0.03, 0.02, "copper", 0.004)


def cabnose():
    cabend(True)


def cabback():
    cabend(False)


def model(part):
    if part in K.CELLAR:
        import lining
        lining.model(part)
        return
    if part in K.GARDEN:
        import plants
        plants.materials()
        getattr(plants, part)()
        return
    if part in K.WATCH:
        import watch
        watch.model(part)
        return
    if part in K.COOLANT or part == "hallcool":
        import coolmain
        coolmain.model(part)
        return
    if part in K.SKIN:
        import skin
        skin.model(part)
        return
    if part in K.WHITE:
        import rime
        rime.model(part)
        return
    if part in K.HEART:
        import heart
        heart.model(part)
        return
    if part in K.STARDECK or part in K.TWOS:
        import deck
        deck.model(part)
        return
    materials()
    globals()[part]()
