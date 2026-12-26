"""The breaching gun: two ivory jaws round a glowing drum, a ribbed neck, a boxy body and a copper handle on top. It points north, and its drum is about 1.5 long lengths ahead of 0.

blender -b --factory-startup --python demos/tern/art/star/gun.py -- [look | held | charge | spent | lying]
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bmesh
import bpy
from mathutils import Matrix, Vector

import shop as S
from shop import MADE, ball, bolt, box, collar, disc, finish, link, pipe, plate, round_, slab

FLAT = Matrix.Rotation(math.radians(-90), 4, "X")


def deck(o, up, back=0.0):
    """Lays what was modelled as a wall on its back, facing up, `up` above the middle of the gun."""
    bpy.context.view_layer.update()
    o.matrix_world = Matrix.Translation((0, back, up)) @ FLAT @ o.matrix_world
    return o


def loft(outlines, name, bevel=0.010):
    """A solid through some outlines of as many corners, each at its own distance ahead."""
    m = bmesh.new()
    rows = [[m.verts.new((x, y, z)) for x, z in line] for y, line in outlines]
    for a, b in zip(rows, rows[1:]):
        for i in range(len(a)):
            j = (i + 1) % len(a)
            m.faces.new((a[i], a[j], b[j], b[i]))
    m.faces.new(rows[0][::-1])
    m.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(m, faces=m.faces)
    data = bpy.data.meshes.new("loft")
    m.to_mesh(data)
    m.free()
    return finish(link(data), name, bevel, 3)


def hull(wide, low, high, cut):
    """Eight corners of a box that is `wide` to either side."""
    return [(-wide + cut, low), (wide - cut, low), (wide, low + cut), (wide, high - cut), (wide - cut, high), (-wide + cut, high), (-wide, high - cut), (-wide, low + cut)]


def on_top(x0, x1, y0, y1, up, thick, name, cut, bevel=0.008):
    """A panel on the gun's back."""
    return deck(plate(x0, x1, y0, y1, -thick, 0.02, name, cut, bevel), up)


def stud(x, y, up, r=0.013):
    deck(disc(x, y, r * 1.45, -0.004, 0.01, "dark", 0.002, 24), up)
    deck(disc(x, y, r, -0.011, 0.01, "steel", 0.003, 6), up)


def jaw(side):
    """One of the two claws, from above the drum round to its side."""
    r0, r1 = 0.200, 0.305
    arc = [math.radians(a) for a in range(16, 86, 7)] + [math.radians(86)]
    point = lambda r, a: (side * r * math.sin(a), r * math.cos(a))
    line = [point(r1, a) for a in arc] + [point(r0, a) for a in arc[::-1]]
    line[0] = (side * 0.050, 0.297)
    line[-1] = (side * 0.050, 0.198)
    o = slab(line, -0.085, 0.115, "cream", 0.020, 4)
    o.matrix_world = Matrix.Translation((0, 1.42, 0)) @ o.matrix_world
    inner = [point(r0 + 0.012, a) for a in arc] + [point(r0 - 0.026, a) for a in arc[::-1]]
    o = slab(inner, -0.060, 0.135, "gunmetal", 0.006)
    o.matrix_world = Matrix.Translation((0, 1.42, 0)) @ o.matrix_world
    for a in (28, 66):
        x, z = point(0.254, math.radians(a))
        o = disc(x, z, 0.026, -0.094, 0.0, "dark", 0.004, 32)
        o.matrix_world = Matrix.Translation((0, 1.42, 0)) @ o.matrix_world
        o = disc(x, z, 0.018, -0.106, 0.0, "steel", 0.005, 6)
        o.matrix_world = Matrix.Translation((0, 1.42, 0)) @ o.matrix_world


def drum():
    """The glowing end, seen from behind."""
    at = 1.40
    back = lambda o: setattr(o, "matrix_world", Matrix.Translation((0, at, 0)) @ o.matrix_world)
    back(disc(0, 0, 0.190, 0.0, 0.18, "gunmetal", 0.012, 72))
    back(disc(0, 0, 0.163, -0.010, 0.05, "ember", 0.006, 72))
    for r, thick, name in ((0.176, 0.0095, "copper"), (0.142, 0.0065, "hot")):
        back(S.ring(0, 0, r, thick, -0.010, name))
    for z, half in ((0.078, 0.078), (0.026, 0.104), (-0.026, 0.104)):
        o = box(-half, half, z - 0.0105, z + 0.0105, -0.024, 0.0, "hot", 0.009)
        back(o)


def body():
    neck = lambda y, r, long, name, bevel=0.006, sides=48: round_((0, y, -0.015), (0, 1, 0), r, r, long, name, sides, bevel)
    neck(1.02, 0.120, 0.38, "dark")
    for i in range(3):
        neck(1.085 + i * 0.075, 0.150 - i * 0.004, 0.045, "gunmetal", 0.010)
    for s in (-1, 1):
        pipe([(s * 0.318, 1.45, 0.175), (s * 0.180, 1.07, 0.02)], 0.017, "gunmetal")
        pipe([(s * 0.300, 1.45, 0.02), (s * 0.170, 1.07, -0.07)], 0.017, "gunmetal")
    neck(1.045, 0.178, 0.034, "copper", 0.010)
    for i in range(10):
        a = i * math.pi / 5
        o = box(-0.018, 0.018, -0.030, 0.030, -0.0, 0.17, "dark", 0.008)
        o.matrix_world = Matrix.Translation((math.sin(a) * 0.150, 1.09, -0.015 + math.cos(a) * 0.150)) @ Matrix.Rotation(a, 4, "Y") @ o.matrix_world
    loft([(0.60, hull(0.205, -0.24, 0.135, 0.075)), (0.97, hull(0.190, -0.22, 0.130, 0.070)), (1.05, hull(0.150, -0.18, 0.095, 0.060))], "cream", 0.014)
    loft([(-0.45, hull(0.170, -0.26, 0.105, 0.060)), (0.64, hull(0.170, -0.24, 0.105, 0.060))], "gunmetal", 0.012)
    loft([(-0.45, hull(0.142, 0.0, 0.158, 0.050)), (0.26, hull(0.140, 0.0, 0.158, 0.050)), (0.33, hull(0.118, 0.0, 0.110, 0.045))], "cream", 0.014)
    on_top(-0.092, 0.092, -0.10, 0.225, 0.158, 0.014, "cream", 0.030, 0.007)
    for x in (-0.066, 0.066):
        for y in (-0.05, 0.188):
            stud(x, y, 0.172)
    on_top(-0.098, 0.098, 0.795, 0.975, 0.130, 0.014, "cream", 0.030, 0.007)
    for x in (-0.072, 0.072):
        stud(x, 0.830, 0.144, 0.010)
    deck(box(-0.045, 0.045, 0.925, 0.950, -0.030, 0.0, "dark", 0.008), 0.130)
    on_top(-0.120, 0.120, 0.625, 0.765, 0.133, 0.003, "gunmetal", 0.022, 0.006)
    for i in range(6):
        x = -0.080 + i * 0.032
        deck(box(x - 0.0085, x + 0.0085, 0.650, 0.742, -0.006, 0.0, "black", 0.004), 0.133)
    for s in (-1, 1):
        flank = lambda y0, y1, wide0, wide1, z0, z1: loft([(y0, [(s * 0.15, z0), (s * wide0, z0 + 0.03), (s * wide0, z1 - 0.06), (s * (wide0 - 0.055), z1), (s * 0.15, z1)]), (y1, [(s * 0.15, z0), (s * wide1, z0 + 0.03), (s * wide1, z1 - 0.06), (s * (wide1 - 0.055), z1), (s * 0.15, z1)])], "cream", 0.013)
        flank(-0.45, 0.10, 0.262, 0.258, -0.26, 0.065)
        flank(0.40, 0.60, 0.246, 0.236, -0.24, 0.085)
        plate_ = deck(plate(s * 0.215 - 0.022, s * 0.215 + 0.022, 0.43, 0.56, -0.004, 0.02, "gunmetal", 0.012, 0.004), 0.083)
        box_ = box(s * 0.205 - 0.062, s * 0.205 + 0.062, -0.10, 0.135, 0.125, 0.300, "gunmetal", 0.016)
        box(s * 0.205 - 0.046, s * 0.205 + 0.046, 0.130, 0.158, 0.145, 0.280, "dark", 0.010)
        o = disc(s * 0.205, 0.045, 0.030, 0.113, 0.16, "dark", 0.004, 32)
        o = disc(s * 0.205, 0.045, 0.021, 0.102, 0.16, "steel", 0.005, 6)
    pipe([(-0.205, 0.212, 0.10), (-0.205, 0.212, 0.262), (0.205, 0.212, 0.262), (0.205, 0.212, 0.10)], 0.040, "copper", 0.115, 16)
    for s in (-1, 1):
        collar((s * 0.098, 0.212, 0.262), (1, 0, 0), 0.0475, 0.024)
        collar((s * 0.205, 0.212, 0.172), (0, 0, 1), 0.0475, 0.024)
    pipe([(0.150, 0.985, 0.0), (0.262, 0.955, 0.045), (0.262, 0.62, 0.045), (0.215, 0.50, -0.02)], 0.032, "copper", 0.09, 14)
    for at, way in (((0.262, 0.86, 0.045), (0, 1, 0)), ((0.262, 0.70, 0.045), (0, 1, 0))):
        collar(at, way, 0.040, 0.030, "gunmetal")


def glowing(name, base, colour, strength):
    n = S.Nodes(name)
    n.put(n.shader, "Base Color", S.linear(base))
    n.put(n.shader, "Roughness", 0.4)
    n.put(n.shader, "Emission Color", S.linear(colour))
    n.put(n.shader, "Emission Strength", strength)
    MADE[name] = n.material


def gun(drum_="held"):
    for name, glow in DRUMS[drum_].items():
        glowing(name, *glow)
    body()
    before = set(bpy.context.scene.objects)
    for side in (-1, 1):
        jaw(side)
    drum()
    bpy.context.view_layer.update()
    lift = Matrix.Translation((0, 0.02, 0.085)) @ Matrix.Translation((0, 1.42, 0)) @ Matrix.Rotation(math.radians(-14), 4, "X") @ Matrix.Scale(1.16, 4) @ Matrix.Translation((0, -1.42, 0))
    for o in set(bpy.context.scene.objects) - before:
        o.matrix_world = lift @ o.matrix_world


# Where the eye is over the gun, what it looks at, and the lens, for the picture that lies on the screen's lower edge.
EYE, AT, LENS, SIZE = (0.0, -0.74, 0.86), (0.0, 1.0, 0.02), 1.60, (320, 300)


# As it is held in the game: low on the right, pointing at the middle.
HELD = (-0.34, -0.95, 0.80), (-0.16, 1.0, 0.06)
HELD_SIZE = 1360, 960
# What its drum is made of: the colour, the glow and how strong that is.
DRUMS = {
    "held": dict(ember=((0.36, 0.17, 0.06), (1.0, 0.50, 0.08), 0.30)),
    "charge": dict(ember=((0.20, 0.08, 0.36), (0.62, 0.20, 1.0), 0.40), hot=((0.8, 0.6, 1.0), (0.86, 0.66, 1.0), 2.4)),
    # Takes on the colour of any weapon as the watch tints it.
    "white": dict(ember=((0.24, 0.24, 0.24), (1.0, 1.0, 1.0), 0.34), hot=((0.95, 0.95, 0.95), (1.0, 1.0, 1.0), 2.4)),
    "spent": dict(ember=((0.05, 0.04, 0.06), (0.62, 0.20, 1.0), 0.01), hot=((0.14, 0.12, 0.16), (0.86, 0.66, 1.0), 0.03)),
}


def aim(cam, eye=EYE, at=AT):
    cam.matrix_world = Matrix.Translation(eye) @ (Vector(at) - Vector(eye)).to_track_quat("-Z", "Y").to_matrix().to_4x4()
    cam.data.lens = LENS * S.K.SENSOR


LOOKS = {
    # Each light: where it is, how wide, its colour and its watts. Then the light all round and how strong that is.
    "amber": ([((-1.6, 0.6, 1.8), 0.9, (1.0, 0.72, 0.42), 62), ((1.7, 2.6, 0.9), 0.8, (0.42, 0.66, 1.0), 46), ((0.5, -1.2, 1.7), 0.8, (1.0, 0.86, 0.70), 13)], (0.46, 0.46, 0.50), 0.32),
    "blue": ([((1.2, 2.8, 1.7), 1.4, (0.50, 0.74, 1.0), 118), ((-1.8, 0.2, 1.4), 0.7, (1.0, 0.68, 0.36), 34), ((0.0, -1.2, 1.7), 0.8, (0.82, 0.88, 1.0), 11)], (0.34, 0.45, 0.66), 0.24),
    "dark": ([((-1.8, 1.0, 1.6), 0.6, (1.0, 0.64, 0.34), 17), ((1.8, 2.4, 0.8), 0.7, (0.36, 0.56, 1.0), 14)], (0.30, 0.34, 0.45), 0.10),
}


def lit(look):
    lights, colour, strength = LOOKS[look]
    for at, size, tint, watts in lights:
        S.area(at, (0, 0.9, 0), size, tint, watts)
    S.area((0, 1.20, 0.02), (0, 0.6, 0.12), 0.22, (1.0, 0.45, 0.10), 1.6)
    S.backdrop(colour, strength)


def lying():
    """On the floor, from the sides that `MODELS` in ../plan.py asks of it."""
    folder = S.K.OUT.parent / "tern" / "raw"
    for view in range(9):
        scene = S.fresh(64)
        gun()
        hub = bpy.data.objects.new("hub", None)
        scene.collection.objects.link(hub)
        for o in [o for o in scene.objects if o.type in ("MESH", "CURVE")]:
            o.matrix_world = Matrix.Translation((0, -0.6, 0)) @ o.matrix_world
            o.parent = hub
        hub.rotation_euler.z = -view * math.pi / 8
        for x in (-1, 1):
            S.area((x * 2.2, -2.4, 3.0), (0, 0, 0), 1.4, (1.0, 0.88, 0.74), 120)
        S.backdrop((0.5, 0.5, 0.54), 0.5)
        aim(scene.camera, (0, -5, 1.4), (0, 0, 0))
        scene.camera.data.lens = 2.1 * S.K.SENSOR
        scene.render.film_transparent = True
        S.shoot(folder / f"gunlying0-{view}.png", 512, 512)


if __name__ == "__main__":
    import plan as K
    K.RAW.mkdir(parents=True, exist_ok=True)
    asked = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not asked or "lying" in asked:
        lying()
    for look in [a for a in asked if a != "lying"] if asked else [*LOOKS, *DRUMS]:
        in_hand = look in DRUMS
        scene = S.fresh(160)
        gun(look if in_hand else "held")
        lit("amber" if in_hand else look)
        aim(scene.camera, *(HELD if in_hand else ()))
        scene.render.film_transparent = True
        if in_hand:
            # Room on the right for all that the round screen shows, at the same size.
            scene.camera.data.lens *= 960 / HELD_SIZE[0]
            scene.camera.data.shift_x = (HELD_SIZE[0] - 960) / 2 / HELD_SIZE[0]
        S.shoot(K.RAW / f"gun-{look}.png", *(HELD_SIZE if in_hand else (SIZE[0] * 4, SIZE[1] * 4)))
