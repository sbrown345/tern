"""The wall with the coolant main: whole, burst, filled with liquid metal, and frozen shut. In the Star Deck's style."""
import math
import random

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

import deck as D
import shop as S
from shop import ball, bolt, box, collar, disc, plate, round_

# The middle of the main, how thick it is, and how much of that stands out of the wall.
UP, THICK, DEEP = 0.86, 0.27, 0.11
# How wide the hole in it is, from its middle.
TORN = 0.23


def flat(build, *args):
    """Something round, pressed into the wall as far as its picture can show without steps at its edge."""
    before = {*bpy.context.scene.objects}
    build(*args)
    bpy.context.view_layer.update()
    for o in {*bpy.context.scene.objects} - before:
        o.matrix_world = Matrix.Translation((0, 0.10, 0)) @ Matrix.Diagonal((1, DEEP / THICK, 1, 1)) @ o.matrix_world


def main(x0, x1, thick=THICK, name="ivory"):
    flat(lambda: round_((x0, 0, UP), (1, 0, 0), thick, thick, x1 - x0, name, 72, 0.012))


def band(x, wide=0.07, more=0.035, name="copper"):
    main(x - wide / 2, x + wide / 2, THICK + more, name)


def behind():
    """What is over and under the main."""
    D.back()
    box(0, 1, 0.30, 1.46, 0.10, 0.14, "dark", 0)
    for z in (0.37, 1.35):
        S.pipe([(-0.02, 0.045, z), (1.02, 0.045, z)], 0.036, "copper")
        for x in (0.25, 0.75):
            collar((x, 0.045, z), (1, 0, 0), 0.046, 0.05, "brass")
    box(0, 1, 1.42, 1.47, -0.002, 0.14, "iron", 0.010)


def coolpipe():
    behind()
    main(-0.05, 1.05)
    band(0.5, 0.11, 0.045, "iron")
    for a in (0.45, 0.55):
        band(a, 0.02, 0.055, "steel")
    for x in (0.0, 1.0):
        band(x, 0.05)
    for a in (-0.7, 0.0, 0.7):
        bolt(0.5, UP + math.sin(a) * 0.30, 0.020, -0.018 + 0.03 * a * a)


def burst():
    """Torn open in the middle, its edges bent out."""
    behind()
    chance = random.Random(4)
    main(-0.05, 0.5 - TORN)
    main(0.5 + TORN, 1.05)
    main(0.2, 0.8, THICK * 0.80, "black")
    for x in (0.38, 0.5, 0.62):
        band(x, 0.03, -0.045, "dark")
    for x in (0.0, 1.0):
        band(x, 0.05)
    for s in (-1, 1):
        band(0.5 + s * (TORN + 0.05), 0.05, 0.02, "steel")
        for i in range(7):
            a = -1.25 + i * 2.5 / 6
            z = UP + math.sin(a) * THICK
            long = chance.uniform(0.07, 0.17)
            tall = 0.055
            o = S.slab([(0, -tall), (0, tall), (-s * long, chance.uniform(-0.02, 0.02))], -0.008, 0.008, "steel" if i % 2 else "iron", 0.004)
            o.matrix_world = Matrix.Translation((0.5 + s * TORN, 0.10 - math.cos(a) * DEEP, z)) @ Matrix.Rotation(-s * chance.uniform(0.15, 0.5), 4, "Z") @ Matrix.Rotation(-s * a * 0.5, 4, "Y")


def skin(name, balls, flat=1.0):
    """One skin over balls that run into each other, each x, y, z and how thick."""
    data = bpy.data.metaballs.new("skin")
    data.resolution, data.threshold = 0.014, 0.3
    for x, y, z, r in balls:
        e = data.elements.new()
        e.co, e.radius = (x, y / flat, z), r
    o = bpy.data.objects.new("skin", data)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.update()
    mesh = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    for v in mesh.vertices:
        rough = noise.noise(v.co * 9) * 0.012 + noise.noise(v.co * 23) * 0.004
        v.co = Vector((v.co.x, v.co.y * flat - rough, v.co.z + rough))
    return S.finish(S.link(mesh), name, smooth=True)


def fill(name):
    """What closes the hole: as round as the main, a little proud of it, and run over its lip."""
    chance = random.Random(2)
    balls = []
    for i in range(9):
        a = -1.35 + i * 2.7 / 8
        for k in range(6):
            x = 0.5 + (k - 2.5) * 0.092
            out = 1.0 - 0.16 * abs(k - 2.5) / 2.5
            balls.append((x + chance.uniform(-0.012, 0.012), 0.10 - math.cos(a) * DEEP * out, UP + math.sin(a) * THICK * 0.93, chance.uniform(0.075, 0.10)))
    for x, long in ((0.36, 0.13), (0.47, 0.27), (0.60, 0.19)):
        for i in range(9):
            balls.append((x, 0.035, UP - THICK * 0.86 - long * i / 8, 0.055 - 0.0022 * i if i < 8 else 0.056))
    return skin(name, balls, 0.6)


def leak():
    """Empty, with a last drop at its lip."""
    burst()
    S.plain("mirror", (0.90, 0.92, 0.95), 0.06, 1.0)
    for x, long in ((0.42, 0.10), (0.58, 0.17)):
        ball((x, -0.005, UP - THICK * 0.80 - long / 2), (0.018, 0.014, long / 2 + 0.02), "mirror")
        ball((x, -0.005, UP - THICK * 0.80 - long), (0.028, 0.022, 0.034), "mirror")


def leakfull():
    burst()
    S.plain("mirror", (0.90, 0.92, 0.95), 0.06, 1.0)
    fill("mirror")


def leakcold():
    """Ice on the metal and on the main beside it."""
    burst()
    chance = random.Random(2)
    S.plain("ice", (0.70, 0.88, 1.0), 0.34, 0.35)
    fill("ice")
    frost = []
    for i in range(150):
        s = chance.choice((-1, 1))
        off = TORN + 0.30 * chance.random() ** 1.7
        a = chance.uniform(-1.2, 1.35)
        frost.append((0.5 + s * off, 0.105 - math.cos(a) * (DEEP + 0.004), UP + math.sin(a) * (THICK + 0.012), chance.uniform(0.022, 0.05) * (1.35 - 2 * (off - TORN))))
    skin("ice", frost, 0.35)
    for i in range(11):
        x = 0.10 + i * 0.08 + chance.uniform(-0.02, 0.02)
        round_((x, 0.02, UP - THICK * 0.9), (0, 0, -1), 0.020, 0.002, chance.uniform(0.07, 0.24) * (1.2 - abs(x - 0.5)), "ice", 12)


def lofty():
    """What of the plain wall is over the main."""
    those = bpy.context.scene.objects
    before = {*those}
    D.deck()
    bpy.context.view_layer.update()
    for o in {*those} - before:
        tops = [(o.matrix_world @ Vector(c)).z for c in o.bound_box]
        if o.type != "MESH":
            if sum(tops) / 8 < D.LOW:
                bpy.data.objects.remove(o)
            continue
        m = bmesh.new()
        m.from_mesh(o.data)
        m.transform(o.matrix_world)
        bmesh.ops.bisect_plane(m, geom=[*m.verts, *m.edges, *m.faces], plane_co=(0, 0, D.LOW), plane_no=(0, 0, 1), clear_inner=True)
        m.to_mesh(o.data)
        m.free()
        o.matrix_world = Matrix.Identity(4)


def hallcool():
    """Two squares of the main, and of the wall over it."""
    def one():
        coolpipe()
        lofty()
    D.pair(one)


def model(part):
    S.materials()
    if "sun" in bpy.data.objects:
        D.light()
    globals()[part]()
