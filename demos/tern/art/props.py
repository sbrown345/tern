"""Tern's machines, tools and props as squat stand-ins."""
import math

import bpy
from mathutils import Matrix, Vector

import plants
import look as L
import machines
import parts as P
import plan as K
import things as T


def made(build):
    def with_materials():
        L.materials()
        build()
    return with_materials


def pupil(angry):
    T.ball((0, 0, 0), (1, 1, 1), "redlamp" if angry else "amberlamp")
    T.ball((-0.25, -0.8, 0.3), (0.35, 0.35, 0.35), "spark")


def turned(build, view):
    """A machine as the watch sees it from so many degrees round it, from its front on its left. The light stays with the viewer, so that a mirror image serves the other side."""
    def posed():
        L.materials()
        build()
        hub = bpy.data.objects.new("hub", None)
        bpy.context.scene.collection.objects.link(hub)
        for o in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
            o.parent = hub
        hub.rotation_euler.z = -math.radians(view)
        bpy.data.objects["sun"].rotation_euler = (math.radians(40), 0, 0)
    return posed


def medkit():
    L.plate(-0.5, 0.5, -0.4, 0.4, -0.3, 0.3, "enamel", 0.12, 0.03)
    P.box(-0.28, 0.28, -0.09, 0.09, -0.34, -0.2, "greenlamp", 0.01)
    P.box(-0.09, 0.09, -0.28, 0.28, -0.34, -0.2, "greenlamp", 0.01)


def cells():
    L.plate(-0.5, 0.5, -0.4, 0.12, -0.3, 0.3, "gunmetal", 0.1, 0.02)
    for i in range(4):
        P.rod(-0.33 + i * 0.22, 0.05, 0.34, 0.08, -0.08, "copper")
        P.rod(-0.33 + i * 0.22, 0.34, 0.42, 0.06, -0.08, "amberlamp")


def canister():
    P.rod(0, -0.68, 0.5, 0.36, 0, "enamel")
    for z in (-0.68, -0.05, 0.42):
        P.rod(0, z, z + 0.09, 0.39, 0, "gunmetal")
    P.rod(0, 0.1, 0.34, 0.37, 0, "redlamp")
    P.rod(0, 0.5, 0.6, 0.16, 0, "steel")
    P.box(-0.2, 0.2, 0.6, 0.66, -0.05, 0.05, "copper", 0.02)
    L.plate(-0.2, 0.2, -0.52, -0.16, -0.39, -0.2, "gunmetal", 0.06, 0.01)
    P.box(-0.1, 0.1, -0.42, -0.26, -0.41, -0.3, "amberlamp", 0.01)


def charges():
    """Three charges in a rack."""
    L.plate(-0.75, 0.75, -0.62, -0.28, -0.32, 0.32, "gunmetal", 0.1, 0.02)
    for x in (-0.48, 0.0, 0.48):
        P.rod(x, -0.3, 0.42, 0.19, 0, "enamel")
        P.rod(x, 0.0, 0.14, 0.2, 0, "copper")
        P.rod(x, 0.42, 0.56, 0.11, 0, "amberlamp")


def bench():
    P.box(-1.0, 1.0, 0.02, 0.14, -0.3, 0.3, "steel", 0.02)
    P.box(-1.0, 1.0, -0.02, 0.03, -0.32, -0.28, "copper", 0.01)
    for x in (-0.85, 0.85):
        P.box(x - 0.07, x + 0.07, -0.8, 0.02, -0.22, 0.22, "gunmetal", 0.02)
    P.box(-0.8, 0.8, -0.5, -0.44, -0.2, 0.2, "gunmetal", 0.01)
    L.plate(-0.62, -0.12, -0.44, -0.1, -0.2, 0.2, "enamel", 0.06)
    L.plate(0.1, 0.5, -0.44, -0.16, -0.2, 0.2, "copper", 0.06)
    P.rod(0.72, 0.14, 0.4, 0.03, 0.0, "gunmetal")
    T.ball((0.72, -0.04, 0.44), (0.14, 0.12, 0.09), "amberlamp")


def cup():
    P.rod(0, -0.4, 0.4, 0.34, 0, "enamel")
    P.rod(0, 0.38, 0.41, 0.28, 0, "black")
    bpy.ops.mesh.primitive_torus_add(location=(0.42, 0, 0), rotation=(math.pi / 2, 0, 0), major_radius=0.18, minor_radius=0.05)
    P.finish(bpy.context.object, "copper")
    P.rod(0, -0.12, 0.02, 0.35, 0, "copper")


def grip(free):
    """The handle that hangs from a zip line's cable, with a lamp for whether the way is free."""
    for s in (-1, 1):
        P.rod(s * 0.1, 0.74, 0.92, 0.16, -0.05, "steel")
    L.plate(-0.2, 0.2, 0.5, 0.86, -0.1, -0.04, "enamel", 0.08, 0.02)
    P.box(-0.05, 0.05, -0.5, 0.55, -0.05, 0.05, "gunmetal", 0.02)
    T.ball((0, -0.12, 0.66), (0.11, 0.08, 0.11), "greenlamp" if free else "redlamp")
    P.box(-0.62, 0.62, -0.66, -0.48, -0.09, 0.09, "gunmetal", 0.05)
    for s in (-1, 1):
        P.box(s * 0.42 - 0.18, s * 0.42 + 0.18, -0.7, -0.44, -0.12, 0.12, "copper", 0.06)


def hand():
    """A glove that presses."""
    L.plate(-0.34, 0.34, -0.7, 0.0, -0.1, 0.1, "enamel", 0.12, 0.05)
    P.box(-0.38, 0.38, -0.9, -0.68, -0.12, 0.12, "copper", 0.04)
    L.plate(-0.3, -0.08, -0.1, 0.78, -0.12, 0.08, "enamel", 0.09, 0.05)
    for x in (0.05, 0.26):
        L.plate(x - 0.11, x + 0.1, -0.1, 0.2, -0.12, 0.08, "enamel", 0.08, 0.05)
    o = L.plate(-0.62, -0.3, -0.5, -0.24, -0.1, 0.08, "enamel", 0.09, 0.05)
    o.rotation_euler.y = 0.0
    L.ring(-0.19, 0.86, 0.17, 0.035, -0.05, "greenlamp")


def spark(n):
    T.ball((0, 0, 0), (0.2, 0.2, 0.2), "spark")
    for i in range(9):
        a = i * 2 * math.pi / 9 + n * 0.35
        T.cone((0, 0, 0), (math.sin(a), 0, math.cos(a)), 0.09, 0.5 + 0.45 * ((i * 5 + n * 3) % 4) / 3, "spark")


def caged_lamp():
    """The lamp that falls down the pit."""
    T.ball((0, 0, 0), (0.42, 0.42, 0.42), "amberlamp")
    for z in (-0.35, 0.0, 0.35):
        bpy.ops.mesh.primitive_torus_add(location=(0, 0, z), major_radius=0.48 * math.cos(z), minor_radius=0.04)
        P.finish(bpy.context.object, "gunmetal")
    P.box(-0.25, 0.25, 0.42, 0.62, -0.25, 0.25, "gunmetal", 0.04)


def tread():
    """The top of a step."""
    P.box(-1, 1, -1, 1, 0, 0.1, "gunmetal", 0)
    for i in range(16):
        for j in range(10):
            o = P.box(-0.05, 0.05, -0.015, 0.015, -0.012, 0.02, "steel", 0)
            o.location.x, o.location.z = -0.94 + i * 0.125, -0.95 + j * 0.2 + 0.1 * (i % 2)
            o.rotation_euler.y = math.pi / 4 * (1 if (i + j) % 2 else -1)


def riser():
    P.box(-1, 1, -1, 1, 0.02, 0.1, "gunmetal", 0)
    P.box(-1, 1, 0.7, 1, -0.02, 0.1, "copper", 0.01)
    for i in range(6):
        P.box(-0.96 + i * 0.33, -0.7 + i * 0.33, -0.7, 0.45, 0.0, 0.1, "steel", 0.02)


def helmet():
    """The one from the approved sheet: pale, worn, with a dark visor."""
    T.ball((0, 0, 0.05), (0.72, 0.78, 0.76), "enamel")
    T.ball((0, -0.24, 0.08), (0.60, 0.60, 0.52), "gunmetal")
    T.ball((0, -0.30, 0.08), (0.53, 0.58, 0.45), "black")
    T.ball((-0.2, -0.80, 0.28), (0.10, 0.04, 0.06), "chalk")
    P.rod(0, -0.78, -0.52, 0.62, 0, "gunmetal")
    P.rod(0, -0.66, -0.58, 0.66, 0, "copper")
    for s in (-1, 1):
        bpy.ops.mesh.primitive_cylinder_add(radius=0.24, depth=0.16, location=(s * 0.72, 0.05, 0.0), rotation=(0, math.pi / 2, 0), vertices=28)
        P.finish(bpy.context.object, "steel", 0.02)
        bpy.ops.mesh.primitive_cylinder_add(radius=0.13, depth=0.2, location=(s * 0.74, 0.05, 0.0), rotation=(0, math.pi / 2, 0), vertices=28)
        P.finish(bpy.context.object, "copper", 0.02)


def chair():
    P.box(-0.5, 0.5, -0.12, 0.0, -0.5, 0.5, "copper", 0.05)
    P.box(-0.44, 0.44, 0.0, 0.08, -0.44, 0.44, "gunmetal", 0.04)
    for x in (-0.42, 0.42):
        for y in (-0.42, 0.42):
            P.box(x - 0.05, x + 0.05, -1.0, -0.1, y - 0.05, y + 0.05, "steel", 0.01)
        P.box(x - 0.05, x + 0.05, 0.0, 1.0, 0.4, 0.5, "steel", 0.01)
    P.box(-0.46, 0.46, 0.45, 0.98, 0.38, 0.48, "enamel", 0.05)


def chairdown():
    """On its back."""
    before = {*bpy.context.scene.objects}
    chair()
    turn = Matrix.Translation((0, 0, -0.5)) @ Matrix.Rotation(-math.pi / 2, 4, "X")
    bpy.context.view_layer.update()
    for o in {*bpy.context.scene.objects} - before:
        o.matrix_world = turn @ o.matrix_world


FRONT, MIDDLE, ASIDE = (0, -5, 0.2), (0, 0, 0.05), (0.9, -4, 1.5)
ALONG = (0, -5, 0)
MODELS = {**machines.BUILDS, **{name: (lambda pose, build=build: build()) for name, build in (("canister", canister), ("medkit", medkit), ("cells", cells), ("charges", charges), ("cup", cup), ("helmet", helmet), ("chair", chair), ("chairdown", chairdown))}, **{name: (lambda pose, build=build: (plants.materials(), build())) for name, build in (("bush", plants.bush), ("tree", plants.tree))}}
JOBS = {
    # Of what the engine knows by one picture but Tern has a model of, or has none of.
    **{name: (made(lambda: spark(0)), ALONG, (0, 0, 0), 2.2, (64, 64)) for name in ("drone0", "drone1", "brute0", "brute1", "brute2", "warden0", "warden1", "health", "ammo", "key", "barrel", "rockets")},
    **{f"{name}{n}-{v}": (turned(lambda build=build, n=n: build(n), v * 360 / K.MODELS[name].get("round", K.VIEWS_ROUND)), (0, -5, K.MODELS[name]["rise"]), (0, 0, 0), 2.1, (512, 512)) for name, build in MODELS.items() for n in range(K.MODELS[name].get("poses", 1)) for v in range(K.MODELS[name].get("first", 0), K.views(K.MODELS[name]))},
    **{f"eye{n}": (made(lambda n=n: pupil(n)), ALONG, (0, 0, 0), 2.2, (128, 128)) for n in (0, 1)},
    **{name: (made(T.JOBS[name][0]) if name[0] in "rt" else T.JOBS[name][0], *T.JOBS[name][1:]) for name in ("rocket0", "rocket1", "turned0", "turned1", *(f"boom{n}" for n in range(5)), "puff")},
    **{f"grip{n}": (made(lambda n=n: grip(n)), ALONG, (0, 0, 0), 2.2, (512, 512)) for n in (0, 1)},
    "hand": (made(hand), ALONG, (0, 0, 0), 2.2, (512, 512)),
    **{f"spark{n}": (made(lambda n=n: spark(n)), ALONG, (0, 0, 0), 2.2, (256, 256)) for n in (0, 1)},
    # No level of Tern has a fire, but the engine has a place for its pictures.
    **{f"brazier{n}": (made(lambda n=n: spark(n)), ALONG, (0, 0, 0), 2.2, (64, 64)) for n in range(3)},
    "lamp": (made(caged_lamp), (0, -5, -0.6), (0, 0, 0.05), 3.4, (512, 512)),
    "step-tread": (made(tread), ALONG, (0, 0, 0), 2.6, (512, 512)),
    "step-riser": (made(riser), ALONG, (0, 0, 0), 2.6, (512, 512)),
}
