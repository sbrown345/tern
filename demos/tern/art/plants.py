"""The Garden's walls, beds and plants: trays of leaves on steel frames, under a summer sky that is only paint on panels."""
import math
import random

import bmesh
import bpy
from mathutils import Matrix, Vector

import look as L
import parts as P
import plan as K

LEAVES = ("leafdark", "leaf", "leaflight", "leafyoung")
TRAYS = (0.24, 0.66, 1.08)


def materials():
    L.materials()
    for name, colour in (("leafdark", (0.09, 0.27, 0.13)), ("leaf", (0.20, 0.47, 0.17)), ("leaflight", (0.38, 0.64, 0.22)), ("leafyoung", (0.62, 0.78, 0.30)), ("earth", (0.20, 0.13, 0.09)), ("bark", (0.38, 0.27, 0.18)), ("vine", (0.24, 0.36, 0.14)), ("tomato", (0.88, 0.20, 0.10)), ("petal", (0.97, 0.62, 0.72)), ("lemon", (0.98, 0.80, 0.22)), ("stain", (0.20, 0.30, 0.31)), ("stainlow", (0.15, 0.24, 0.23)), ("rust", (0.36, 0.20, 0.11))):
        P.material(name, colour, 0.6, noise=0.15)
    for name, colour, glow in (("sky0", (0.70, 0.84, 0.88), 0.22), ("sky1", (0.56, 0.76, 0.88), 0.22), ("sky2", (0.45, 0.68, 0.86), 0.22), ("sky3", (0.36, 0.60, 0.83), 0.22), ("cloud", (0.98, 0.98, 0.96), 0.3), ("far", (0.56, 0.72, 0.74), 0.2), ("hill", (0.44, 0.64, 0.46), 0.15), ("wood", (0.27, 0.48, 0.29), 0.1), ("sunlight", (1.0, 0.94, 0.70), 1.1), ("night", (0.0, 0.0, 0.01), 0.1), ("bloom", (0.30, 0.95, 1.0), 1.3), ("bloomdeep", (0.62, 0.45, 1.0), 1.0)):
        P.material(name, colour, 1.0, glow=glow)


def leaves(spots, name):
    """Leaves as one mesh. Each has the place of its stem, which way it points, how long it is and how wide by that. They fold along the middle and droop."""
    m = bmesh.new()
    for at, way, long, wide in spots:
        way = Vector(way).normalized()
        across = way.cross(Vector((0, -1, 0.35))).normalized()
        up = across.cross(way).normalized()
        if up.y > 0:
            up = -up
        point = lambda u, v, lift: m.verts.new(Vector(at) + way * (u * long) + across * (v * wide * long) + up * (lift * long) + Vector((0, 0, -0.22 * u * u * long)))
        spine = [point(u, 0, 0) for u in (0, 0.3, 0.65, 1)]
        for side in (-1, 1):
            a, b = point(0.28, side * 0.5, 0.12), point(0.66, side * 0.36, 0.10)
            m.faces.new((spine[0], spine[1], a))
            m.faces.new((spine[1], spine[2], b, a))
            m.faces.new((spine[2], spine[3], b))
    data = bpy.data.meshes.new("leaves")
    m.to_mesh(data)
    m.free()
    o = bpy.data.objects.new("leaves", data)
    bpy.context.scene.collection.objects.link(o)
    return P.finish(o, name)


def bunch(chance, many, place, long, wide=0.42, darker=0.0):
    """Leaves of every shade at the places that `place` gives, each with its way. The lighter ones are nearer."""
    spots = {n: [] for n in LEAVES}
    for _ in range(many):
        at, way = place()
        shade = min(3, max(0, int(chance.gauss(1.5 - darker, 0.9))))
        spots[LEAVES[shade]].append(((at[0], at[1] - 0.012 * shade, at[2]), way, long * chance.uniform(0.7, 1.3), wide * chance.uniform(0.85, 1.15)))
    for name, some in spots.items():
        if some:
            leaves(some, name)


def trays(seed, bare=None):
    """Three trays of plants that go on beyond both edges, so that one square runs into the next."""
    chance = random.Random(seed)
    for row, z in enumerate(TRAYS):
        P.box(0, 1, z - 0.07, z + 0.03, -0.045, 0.1, "enamel", 0.012)
        P.box(0, 1, z - 0.035, z - 0.012, -0.052, 0.0, "copper", 0.003)
        stems = [(chance.random(), chance.uniform(0.0, 0.07), chance.uniform(0.02, 0.27)) for _ in range(80)]
        spots = [(x + turn, y, z + up) for x, y, up in stems for turn in (-1, 0, 1) if -0.2 < x + turn < 1.2 and not (bare and bare(x + turn, z + up))]
        ways = iter([(chance.uniform(-1, 1), chance.uniform(-0.9, -0.15), chance.uniform(-0.5, 0.75)) for _ in spots])
        where = iter(spots)
        bunch(chance, len(spots), lambda: (next(where), next(ways)), 0.17)
        for i in range(7):
            x, up = (i + 0.2 + 0.5 * chance.random()) / 7, chance.uniform(0.03, 0.24)
            if not (bare and bare(x, z + up)):
                P.stud(x, z + up, ("tomato", "lemon", "petal")[(row + seed) % 3], chance.uniform(0.018, 0.028), -0.1)


def bed(seed, bare=None):
    P.box(0, 1, 0, 1.5, 0.11, 0.12, "gunmetal", 0)
    L.skirting(0.14)
    P.box(0, 1, 1.43, 1.5, -0.01, 0.12, "gunmetal", 0.012)
    P.box(0, 1, 0.12, 1.45, 0.095, 0.11, "leafdark", 0)
    trays(seed, bare)
    for x in (0.0, 1.0):
        P.box(x - 0.022, x + 0.022, 0, 1.5, -0.03, 0.11, "steel", 0.006)


def green():
    bed(3)


def greens():
    each(lambda i: bed(3 + i))


def each(build, wide=2):
    for i in range(wide):
        before = {*bpy.context.scene.objects}
        build(i)
        bpy.context.view_layer.update()
        for o in {*bpy.context.scene.objects} - before:
            o.location.x += i
    P.squeezed(wide)


def ridge(low, high, waves, near, name):
    """Hills that begin at one edge as they end at the other."""
    top = [(i / 40, low + (high - low) * (0.5 + 0.5 * sum(a * math.sin(2 * math.pi * (n * i / 40 + shift)) for n, a, shift in waves))) for i in range(41)]
    L.slab([(0, 0), (1, 0), *top[::-1]], near, 0.1, name)


def mural(i=0):
    """The painted sky comes down to the plants, with hills on it. Its panels' seams show."""
    h = K.height("mural")
    for n, (z0, z1) in enumerate(((0, 0.5), (0.5, 1.0), (1.0, 1.5), (1.5, h))):
        P.box(0, 1, z0, z1, 0.08, 0.12, f"sky{n}", 0)
    for x, z, r in ((0.22, 1.12, 0.10), (0.36, 1.18, 0.14), (0.52, 1.13, 0.11), (0.66, 1.09, 0.07)) if i == 0 else ((0.55, 1.52, 0.09), (0.68, 1.57, 0.12), (0.82, 1.52, 0.08)):
        o = L.disc(x, z, r, 0.07, 0.08, "cloud")
        o.scale.y *= 0.62
    ridge(0.36, 0.72, ((1, 0.7, 0.1), (2, 0.3, 0.4)), 0.066, "far")
    ridge(0.20, 0.50, ((1, 0.6, 0.55), (3, 0.3, 0.2)), 0.058, "hill")
    ridge(0.10, 0.28, ((2, 0.4, 0.3), (7, 0.35, 0.1), (11, 0.25, 0.6)), 0.05, "wood")
    for z in (0.66, 1.33):
        P.box(0, 1, z - 0.006, z + 0.006, 0.045, 0.06, "sky3", 0)
    P.box(-0.006, 0.006, 0, h, 0.045, 0.06, "far", 0)
    P.box(0.994, 1.006, 0, h, 0.045, 0.06, "far", 0)
    P.box(0, 1, h - 0.05, h, 0.02, 0.12, "enamel", 0.01)


def murals():
    each(mural)


def hallgreen():
    def one(i):
        bed(3 + i)
        L.raised(lambda: mural(i), 1.5)
    each(one)


def planter():
    """A bed as high as the eye."""
    h = K.EYE
    P.box(0, 1, 0, h, 0.09, 0.1, "gunmetal", 0)
    L.plate(0.0, 1.0, 0.04, h - 0.05, 0.03, 0.1, "enamel", 0.05, 0.012)
    P.box(0, 1, 0, 0.08, 0.0, 0.1, "gunmetal", 0.01)
    P.box(0, 1, 0.27, 0.32, 0.012, 0.06, "copper", 0.006)
    P.box(0, 1, h - 0.09, h, -0.02, 0.1, "steel", 0.012)
    chance = random.Random(8)
    bunch(chance, 150, lambda: ((chance.uniform(-0.1, 1.1), 0.0, chance.uniform(h - 0.12, h - 0.02)), (chance.uniform(-0.7, 0.7), chance.uniform(-0.8, -0.3), chance.uniform(-1.0, 0.1))), 0.15)


def window(clear):
    """The round window in the gate: the night outside, in a ring with bolts."""
    L.disc(0.5, 0.84, 0.33, 0.015, 0.09, "night")
    if clear:
        chance = random.Random(4)
        for _ in range(26):
            a, r = chance.random() * 2 * math.pi, 0.31 * math.sqrt(chance.random())
            P.stud(0.5 + r * math.cos(a), 0.84 + r * math.sin(a), "star", chance.choice((0.005, 0.007, 0.011)), 0.0)
    L.ring(0.5, 0.84, 0.35, 0.045, 0.02, "steel")
    for i in range(10):
        a = i * math.pi / 5
        P.stud(0.5 + 0.35 * math.cos(a), 0.84 + 0.35 * math.sin(a), "copper", 0.017, -0.04)


def gate():
    P.box(0, 1, 0, 1.5, 0.09, 0.1, "black", 0)
    P.frame(0, 1, 0, 1.5, 0.06, "steel")
    L.plate(0.06, 0.94, 0.05, 1.45, 0.03, 0.09, "gunmetal", 0.12, 0.015)
    P.box(0.06, 0.94, 0.26, 0.34, 0.0, 0.06, "copper", 0.012)
    window(True)


def creeper(chance, x, z, long, way, thick=0.016):
    """One vine, in short lengths that wander, with leaves on both sides. Returns nothing once it leaves the wall."""
    spots = []
    for _ in range(int(long / 0.06)):
        x1, z1 = x + 0.06 * math.cos(way), z + 0.06 * math.sin(way)
        o = P.box(-0.035, 0.035, -thick / 2, thick / 2, -0.06, -0.03, "vine", 0.004)
        o.location.x, o.location.z, o.rotation_euler.y = (x + x1) / 2, (z + z1) / 2, -way
        for side in (-1, 1):
            spots.append(((x1, -0.06, z1), (math.cos(way + side * 1.1), -0.35, math.sin(way + side * 1.1))))
        x, z, way = x1, z1, way + chance.uniform(-0.45, 0.45)
    where = iter(spots)
    bunch(chance, len(spots), lambda: next(where), 0.10, 0.62)


def vines1():
    """Overgrown from side to side, with only a glint of the window between."""
    gate()
    chance = random.Random(21)
    for i in range(15):
        creeper(chance, i / 14, 1.5 if i % 3 else 0.0, chance.uniform(1.0, 1.5), (-1 if i % 3 else 1) * math.pi / 2 + chance.uniform(-0.35, 0.35))
    for i in range(4):
        creeper(chance, 0.0, 0.3 + i * 0.32, 1.1, chance.uniform(-0.3, 0.3))


def vines0():
    """They have pulled back to the frame."""
    gate()
    chance = random.Random(5)
    for x in (0.02, 0.09, 0.91, 0.98):
        creeper(chance, x, 1.5, 0.5, -math.pi / 2)
        creeper(chance, x, 0.0, 0.24, math.pi / 2)


def sunlamp():
    """A lamp as wide as an arm is long, on a yoke that turns, with its handle under it."""
    around = lambda x, z: math.hypot(x - 0.5, z - 0.98) < 0.36 or abs(x - 0.5) < 0.2 and z < 0.8
    bed(3, around)
    L.plate(0.32, 0.68, 0.12, 0.72, -0.04, 0.08, "gunmetal", 0.08, 0.012)
    L.disc(0.5, 0.98, 0.33, -0.06, 0.08, "gunmetal")
    L.ring(0.5, 0.98, 0.30, 0.04, -0.07, "copper")
    L.disc(0.5, 0.98, 0.27, -0.075, 0.0, "sunlight")
    L.disc(0.5, 0.98, 0.09, -0.10, 0.0, "steel")
    for x in (0.14, 0.86):
        P.box(x - 0.03, x + 0.03, 0.62, 1.04, -0.09, 0.0, "steel", 0.01)
    L.disc(0.5, 0.42, 0.13, -0.09, 0.0, "steel")
    L.ring(0.5, 0.42, 0.12, 0.022, -0.1, "copper")
    P.box(0.485, 0.515, 0.3, 0.54, -0.11, -0.08, "copper", 0.004)


def blooms(chance, many, x0, x1, z0, z1, y=-0.12):
    """Flowers that have learnt to glow, in twos and threes."""
    for _ in range(many):
        x, z = chance.uniform(x0, x1), chance.uniform(z0, z1)
        name = "bloom" if chance.random() < 0.75 else "bloomdeep"
        for _ in range(chance.randint(1, 3)):
            P.stud(x + chance.uniform(-0.05, 0.05), z + chance.uniform(-0.05, 0.05), name, chance.uniform(0.012, 0.026), y)


def jungle(chance, high, many, hang):
    """Big leaves all over, and vines that hang down in front of them."""
    place = lambda: ((chance.uniform(-0.1, 1.1), chance.uniform(-0.04, 0.05), high * chance.random() ** 0.8), (chance.uniform(-0.8, 0.8), chance.uniform(-0.9, -0.3), chance.uniform(-1.0, 0.5)))
    bunch(chance, many, place, 0.24, 0.5, darker=0.9)
    for _ in range(hang):
        creeper(chance, chance.uniform(0.04, 0.96), high, chance.uniform(0.35, 0.8) * high, -math.pi / 2 + chance.uniform(-0.2, 0.2), 0.022)


def wild(i=0):
    """The bed that nobody has cut for a long time."""
    chance = random.Random(41 + i)
    P.box(0, 1, 0, 1.5, 0.11, 0.12, "gunmetal", 0)
    for z in TRAYS:
        P.box(0, 1, z - 0.07, z + 0.03, -0.045, 0.1, "steel", 0.012)
    P.box(0, 1, 0, 1.5, 0.09, 0.11, "leafdark", 0)
    jungle(chance, 1.5, 230, 5)
    blooms(chance, 7, 0.05, 0.95, 0.15, 1.4)


def wilds():
    each(wild)


def gloom(i=0):
    """The painted sky, stained and torn, with the plants up over it."""
    h = K.height("mural")
    chance = random.Random(61 + i)
    for n, (z0, z1) in enumerate(((0, 0.66), (0.66, 1.33), (1.33, h))):
        P.box(0, 1, z0, z1, 0.08, 0.12, ("stainlow", "stain", "stain")[n], 0)
        P.box(0, 1, z1 - 0.008, z1 + 0.008, 0.045, 0.06, "gunmetal", 0)
    for _ in range(6):
        x, z = chance.uniform(0.1, 0.9), chance.uniform(0.4, h - 0.15)
        L.plate(x - chance.uniform(0.05, 0.16), x + chance.uniform(0.05, 0.16), z - 0.1, z + chance.uniform(0.05, 0.3), 0.06, 0.08, chance.choice(("rust", "gunmetal", "sky2")), 0.04, 0.004)
    P.box(0, 1, h - 0.05, h, 0.02, 0.12, "gunmetal", 0.01)
    bunch(chance, 90, lambda: ((chance.uniform(-0.1, 1.1), 0.0, 0.75 * chance.random() ** 2), (chance.uniform(-0.8, 0.8), chance.uniform(-0.9, -0.3), chance.uniform(-0.6, 0.9))), 0.24, 0.5, darker=1.0)
    for _ in range(5):
        creeper(chance, chance.uniform(0.04, 0.96), h, chance.uniform(0.5, 1.9), -math.pi / 2 + chance.uniform(-0.2, 0.2), 0.022)
    blooms(chance, 5, 0.05, 0.95, 0.1, h - 0.2)


def glooms():
    each(gloom)


def hallwild():
    def one(i):
        wild(i)
        L.raised(lambda: gloom(i), 1.5)
    each(one)


def wildbed():
    planter()
    chance = random.Random(17)
    h = K.EYE
    bunch(chance, 170, lambda: ((chance.uniform(-0.1, 1.1), -0.03, h * chance.random() ** 0.6), (chance.uniform(-0.7, 0.7), chance.uniform(-0.9, -0.3), chance.uniform(-1.2, 0.0))), 0.2, 0.5, darker=0.9)
    blooms(chance, 4, 0.1, 0.9, 0.1, h - 0.1)


def ivylamp():
    """The lamp is behind all that. Only a bit of its copper ring gives it away."""
    P.box(0, 1, 0, 1.5, 0.11, 0.12, "gunmetal", 0)
    P.box(0, 1, 0, 1.5, 0.09, 0.11, "leafdark", 0)
    L.disc(0.5, 0.98, 0.33, 0.0, 0.08, "gunmetal")
    L.ring(0.5, 0.98, 0.30, 0.04, -0.01, "copper")
    chance = random.Random(77)
    jungle(chance, 1.5, 210, 7)
    blooms(chance, 5, 0.05, 0.95, 0.15, 1.4)


def crown(chance, many, middle, wide, tall, long):
    """Leaves all over a ball that points outwards, and the dark between them."""
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.78, location=(0, 0, middle), scale=(wide, wide, tall))
    P.finish(bpy.context.object, "leafdark")
    def place():
        a, b, r = chance.random() * 2 * math.pi, chance.uniform(-1, 1), chance.uniform(0.78, 1.0)
        flat = math.sqrt(1 - b * b)
        way = Vector((flat * math.cos(a), flat * math.sin(a), b))
        return Vector((way.x * wide * r, way.y * wide * r, middle + way.z * tall * r)), way + Vector((0, 0, -0.2))
    bunch(chance, many, place, long, 0.45)


def fruit(chance, many, middle, wide, tall, name, size):
    """On the side that is seen."""
    for _ in range(many):
        a, b = chance.uniform(-0.8, 0.8), chance.uniform(-0.6, 0.8)
        out = wide * math.sqrt(1 - b * b)
        P.stud(out * math.sin(a), middle + tall * b, name, size, -out * math.cos(a) - size)


def bush():
    """What stands on a bed."""
    chance = random.Random(12)
    crown(chance, 520, -0.1, 0.8, 0.62, 0.26)
    fruit(chance, 9, -0.1, 0.8, 0.62, "petal", 0.06)


def tree():
    chance = random.Random(31)
    P.rod(0, -1.0, 0.1, 0.055, 0, "bark")
    crown(chance, 700, 0.42, 0.68, 0.55, 0.2)
    fruit(chance, 12, 0.42, 0.68, 0.55, "lemon", 0.05)
