"""The Loop's walls: crew rooms with bunks and lockers, and a watch room that is screens up to the roof."""
from pathlib import Path

import bpy

import look as L
import parts as P
import plan as K

SHOWS = Path(__file__).resolve().parent / "watch"


def materials():
    L.materials()
    for args in (("amberwool", (0.72, 0.36, 0.08), 0.95), ("bluewool", (0.13, 0.24, 0.38), 0.95), ("linen", (0.78, 0.76, 0.70), 0.95)):
        P.material(*args)


def shown(x0, x1, z0, z1, near, name):
    """One of the pictures in `watch`, as bright as its screen makes it."""
    data = bpy.data.meshes.new(name)
    data.from_pydata([(x0, near, z0), (x1, near, z0), (x1, near, z1), (x0, near, z1)], [], [(0, 1, 2, 3)])
    uv = data.uv_layers.new()
    for i, at in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))):
        uv.data[i].uv = at
    o = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(o)
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    from_, out = n.new("ShaderNodeTexImage"), n.new("ShaderNodeEmission")
    from_.image = bpy.data.images.load(str(SHOWS / f"{name}.png"))
    out.inputs["Strength"].default_value = 1.7
    l.new(from_.outputs["Color"], out.inputs["Color"])
    l.new(out.outputs["Emission"], n["Material Output"].inputs["Surface"])
    data.materials.append(m)


def tube(z0, z1, name=None, x0=0.03, x1=0.97):
    """A screen in its housing, with a picture or dark."""
    L.plate(x0, x1, z0, z1, -0.015, 0.1, "gunmetal", 0.1, 0.015)
    L.plate(x0 + 0.045, x1 - 0.045, z0 + 0.045, z1 - 0.045, -0.03, 0.05, "copper", 0.08, 0.01)
    L.plate(x0 + 0.062, x1 - 0.062, z0 + 0.062, z1 - 0.062, -0.034, 0.05, "black", 0.07, 0.0)
    if name:
        shown(x0 + 0.08, x1 - 0.08, z0 + 0.08, z1 - 0.08, -0.036, name)


def desk_front():
    L.base(1.5)
    P.box(0, 1, 0, 0.36, 0.02, 0.12, "gunmetal", 0.012)
    L.plate(0.06, 0.94, 0.06, 0.30, 0.0, 0.06, "enamel", 0.05, 0.01)
    P.box(0, 1, 0.36, 0.42, -0.05, 0.12, "copper", 0.012)
    P.box(0, 1, 1.42, 1.5, 0.0, 0.12, "gunmetal", 0.012)


def watcha():
    desk_front()
    tube(0.45, 1.4, "mending")


def watchb():
    desk_front()
    tube(0.45, 1.4, "mended")


def live(lit):
    desk_front()
    tube(0.45, 1.4)
    L.disc(0.5, 0.18, 0.095, -0.03, 0.05, "steel")
    L.disc(0.5, 0.18, 0.068, -0.05, 0.05, "redlamp" if lit else "black")


def live1():
    live(True)


def live0():
    live(False)


def two(low, high):
    h = K.height("watchup")
    L.base(h)
    tube(0.03, 0.97, low)
    tube(1.0, 1.94, high)


def watchup():
    two("mended2", "mending2")


def watchclue():
    two("lamps", "twelve")


def bunk():
    """Two beds in the wall, one made and one left in a hurry."""
    L.base(1.5)
    P.box(0, 1, 0, 1.5, 0.1, 0.11, "shade", 0)
    for z, wool in ((0.14, "amberwool"), (0.82, "bluewool")):
        P.box(0, 1, z, z + 0.09, -0.02, 0.12, "gunmetal", 0.015)
        P.box(0.03, 0.97, z + 0.09, z + 0.2, 0.0, 0.12, "linen", 0.03)
        P.box(0.03, 0.72, z + 0.1, z + 0.24, -0.02, 0.12, wool, 0.04)
        L.plate(0.76, 0.96, z + 0.18, z + 0.31, 0.0, 0.1, "linen", 0.04, 0.02)
        L.lamp(0.86, z + 0.47, "amberlamp" if z < 0.5 else "bluelamp", 0.035)
    for x in (0.0, 0.94):
        P.box(x, x + 0.06, 0, 1.5, -0.03, 0.12, "steel", 0.012)
    P.box(0, 1, 1.42, 1.5, -0.02, 0.12, "copper", 0.012)


def locker():
    """Two tall doors with names on them that nobody can read from here."""
    L.base(1.5)
    L.skirting(0.12)
    for x0, x1, tag in ((0.02, 0.49, "amberwool"), (0.51, 0.98, "bluewool")):
        L.plate(x0, x1, 0.19, 1.42, 0.0, 0.11, "enamel", 0.05, 0.012)
        for i in range(4):
            P.box(x0 + 0.1, x1 - 0.1, 1.2 + i * 0.045, 1.22 + i * 0.045, -0.006, 0.05, "black", 0)
        P.box(x0 + 0.11, x1 - 0.11, 0.98, 1.08, -0.008, 0.05, tag, 0.004)
        P.box(x1 - 0.1, x1 - 0.06, 0.68, 0.86, -0.03, 0.05, "copper", 0.008)
    P.box(0, 1, 1.42, 1.5, 0.0, 0.12, "gunmetal", 0.012)


def table():
    """As high as the eye, so that no top has to be drawn."""
    h = K.EYE
    P.box(0, 1, 0, h, 0.09, 0.1, "gunmetal", 0)
    L.plate(0.05, 0.95, 0.05, h - 0.1, 0.03, 0.1, "enamel", 0.07, 0.012)
    P.box(0, 1, h - 0.09, h, -0.0, 0.1, "copper", 0.015)
    P.box(0, 1, 0, 0.06, 0.0, 0.1, "gunmetal", 0.01)


def model(part):
    materials()
    globals()[part]()
