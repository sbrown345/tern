"""What stands about on Star Deck. Each is modelled round 0, with its front to the south and its feet at 0, in squares."""
import math

import bpy
from mathutils import Matrix

import plan as K
from shop import ball, bolt, box, caged_lamp, collar, disc, finish, pipe, plate, ring, round_, screw, slab


def tilted(o, turn):
    bpy.context.view_layer.update()
    o.matrix_world = turn @ o.matrix_world
    return o


def pedestal():
    """A squat plinth with a sloping face, three switches and an amber lamp."""
    box(-0.20, 0.20, 0.0, 0.05, -0.17, 0.17, "dark", 0.010)
    side = [(-0.150, 0.05), (0.150, 0.05), (0.150, 0.60), (-0.150, 0.43)]
    before = slab(side, -0.185, 0.185, "iron", 0.014)
    turned = Matrix.Rotation(math.radians(90), 4, "Z")
    tilted(before, turned)
    plate(-0.13, 0.13, 0.09, 0.36, -0.158, 0.0, "dark", 0.04, 0.010)
    for x in (-0.095, 0.095):
        for z in (0.125, 0.325):
            bolt(x, z, 0.012, -0.158)
    slope = Matrix.Translation((0, -0.150, 0.43)) @ Matrix.Rotation(-math.atan2(0.300, 0.17), 4, "X")
    made = [plate(-0.195, 0.195, -0.008, 0.345, -0.035, 0.03, "ivory", 0.045, 0.012), box(-0.150, 0.150, 0.095, 0.235, -0.043, 0.0, "dark", 0.008)]
    for i in range(3):
        x = -0.095 + i * 0.095
        made.append(box(x - 0.036, x + 0.036, 0.110, 0.220, -0.055, 0.0, "steel", 0.008))
        lever = box(x - 0.026, x + 0.026, 0.122 + 0.045 * (i != 1), 0.163 + 0.045 * (i != 1), -0.082, 0.0, "copper" if i == 1 else "ivory", 0.010)
        made.append(lever)
    for x in (-0.155, 0.155):
        for z in (0.030, 0.305):
            made.append(disc(x, z, 0.013, -0.041, 0.0, "steel", 0.003, 16))
    made.append(disc(0, 0.292, 0.026, -0.044, 0.0, "brass", 0.004))
    made.append(ball((0, -0.046, 0.292), (0.018, 0.012, 0.018), "hot"))
    for o in made:
        tilted(o, slope)
    for s in (-1, 1):
        pipe([(s * 0.205, 0.02, 0.0), (s * 0.205, 0.02, 0.36), (s * 0.205, 0.17, 0.40)], 0.017)
        collar((s * 0.205, 0.02, 0.16), (0, 0, 1), 0.026, 0.04)


def bench():
    """A long seat of dark slats on copper legs."""
    for i in range(3):
        y = -0.150 + i * 0.105
        box(-0.72, 0.72, 0.215, 0.255, y, y + 0.090, "iron", 0.010)
    for z, r in ((0.20, 0.015),):
        pipe([(-0.66, -0.10, z), (0.66, -0.10, z)], r)
        pipe([(-0.66, 0.10, z), (0.66, 0.10, z)], r)
    for x in (-0.52, 0.52):
        pipe([(x, -0.165, 0.0), (x, -0.125, 0.205), (x, 0.125, 0.205), (x, 0.165, 0.0)], 0.022, bend=0.05)
        for y in (-0.165, 0.165):
            round_((x, y, 0), (0, 0, 1), 0.040, 0.034, 0.022, "iron", 24, 0.004)
    for x in (-0.60, 0.0, 0.60):
        for y in (-0.105, 0.0, 0.105):
            round_((x, y, 0.253), (0, 0, 1), 0.012, 0.010, 0.006, "steel", 16)


def telescope():
    """A brass spyglass on a stand."""
    for i in range(3):
        a = math.radians(30 + i * 120)
        x, y = math.cos(a), math.sin(a)
        for s in (-0.018, 0.018):
            pipe([(x * 0.215 - y * s, y * 0.215 + x * s, 0.0), (x * 0.045 - y * s, y * 0.045 + x * s, 0.345)], 0.0125, "brass")
        pipe([(x * 0.135, y * 0.135, 0.16), (0, 0, 0.13)], 0.009, "iron")
        round_((x * 0.215, y * 0.215, 0), (0, 0, 1), 0.032, 0.026, 0.02, "iron", 20, 0.003)
    round_((0, 0, 0.325), (0, 0, 1), 0.068, 0.052, 0.045, "iron", 32, 0.006)
    round_((0, 0, 0.365), (0, 0, 1), 0.030, 0.030, 0.06, "brass", 24)
    for s in (-1, 1):
        box(s * 0.052 - 0.011, s * 0.052 + 0.011, 0.41, 0.545, -0.028, 0.028, "brass", 0.006)
        round_((s * 0.062, 0, 0.515), (s, 0, 0), 0.030, 0.030, 0.022, "copper", 28, 0.004)
    box(-0.06, 0.06, 0.405, 0.425, -0.032, 0.032, "brass", 0.006)
    up = Matrix.Translation((0, 0, 0.515)) @ Matrix.Rotation(math.radians(20), 4, "X")
    along = lambda y, r0, r1, long, name, bevel=0.003: tilted(round_((0, y, 0), (0, 1, 0), r0, r1, long, name, 40, bevel), up)
    along(-0.30, 0.017, 0.017, 0.07, "dark")
    along(-0.325, 0.029, 0.022, 0.032, "rubber")
    along(-0.24, 0.026, 0.026, 0.14, "brass")
    along(-0.115, 0.034, 0.034, 0.15, "brass")
    for y in (-0.245, -0.12, 0.028):
        along(y, 0.040, 0.040, 0.020, "copper")
    along(0.03, 0.043, 0.047, 0.25, "brass")
    along(0.27, 0.058, 0.060, 0.075, "copper", 0.006)
    along(0.342, 0.050, 0.050, 0.005, "glass")
    tilted(round_((0, -0.20, 0.050), (0, 1, 0), 0.010, 0.012, 0.17, "dark", 20, 0.002), up)
    for y in (-0.17, -0.06):
        tilted(round_((0, y, 0.025), (0, 0, 1), 0.006, 0.006, 0.03, "brass", 12), up)


def mug():
    """Somebody's mug: white enamel with a dark rim, worn through where it has been dropped."""
    import bmesh
    import bpy

    import shop
    m = bmesh.new()
    line = [(0.0, 0.0), (0.058, 0.0), (0.066, 0.008), (0.066, 0.140), (0.062, 0.145), (0.058, 0.140), (0.058, 0.014), (0.0, 0.010)]
    verts = [m.verts.new((x, 0, z)) for x, z in line]
    edges = [m.edges.new(pair) for pair in zip(verts, verts[1:])]
    bmesh.ops.spin(m, geom=verts + edges, cent=(0, 0, 0), axis=(0, 0, 1), angle=2 * math.pi, steps=48)
    bmesh.ops.remove_doubles(m, verts=m.verts, dist=0.0005)
    bmesh.ops.recalc_face_normals(m, faces=m.faces)
    data = bpy.data.meshes.new("mug")
    m.to_mesh(data)
    m.free()
    finish(shop.link(data), "enamel", smooth=True)
    pipe([(0.060, 0, 0.115), (0.125, 0, 0.115), (0.125, 0, 0.035), (0.060, 0, 0.035)], 0.0105, "enamel", 0.035)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.0625, minor_radius=0.0052, major_segments=48, minor_segments=8, location=(0, 0, 0.143))
    finish(bpy.context.object, "dark", smooth=True)


def lamp():
    caged_lamp(0.21)


PROPS = {f.__name__: f for f in (pedestal, bench, telescope, mug, lamp)}
