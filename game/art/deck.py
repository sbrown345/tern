"""The Star Deck's walls and its window, 3.5 squares high, made of the parts of ../art/star. A wall is modelled in one piece, and its lower part and its loft are each a picture of a part of that."""
import importlib
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix

STAR = str(Path(__file__).resolve().parent / "star")


def starry(name):
    """A module of the star's own. Some have the names of Kitbash's or of Tern's."""
    kept = {n: sys.modules.pop(n) for n in ("plan", "kit") if n in sys.modules}
    sys.path.insert(0, STAR)
    try:
        return importlib.import_module(name)
    finally:
        sys.path.remove(STAR)
        for n in ("plan", "kit"):
            sys.modules.pop(n, None)
        sys.modules.update(kept)


kit = starry("kit")
import shop as S
from shop import ball, bolt, box, caged_lamp, collar, disc, gather, link, pipe, plate, ramped, ring, screw, slab

LOW, HIGH = 1.5, 3.5
SILL, HEAD = 0.46, 3.02
POST = 0.085
TILES = 3


def raised(build, by, *args):
    before = {*bpy.context.scene.objects}
    build(*args)
    bpy.context.view_layer.update()
    for o in {*bpy.context.scene.objects} - before:
        o.matrix_world = Matrix.Translation((0, 0, by)) @ o.matrix_world


def back():
    box(0, 1, 0, HIGH, 0.125, 0.14, "black", 0)
    kit.foot()
    raised(kit.crown, HIGH - 2.5)
    box(0, 1, 0.34, 3.03, 0.075, 0.13, "dark", 0)


def deck():
    back()
    for x in (0.0, 0.5):
        kit.panel(x, x + 0.5, 0.36, 1.27)
    kit.panel(0.0, 1.0, 1.27, 2.10)
    box(0, 1, 2.12, 2.20, 0.0, 0.12, "iron", 0.012)
    pipe([(-0.02, -0.004, 2.16), (1.02, -0.004, 2.16)], 0.020)
    for x in (0.0, 0.5):
        kit.panel(x, x + 0.5, 2.22, 3.02)


def deckrib():
    """A post up to the roof, with a lamp as high as a head."""
    back()
    for x0, x1 in ((0.0, 0.25), (0.75, 1.0)):
        for z0, z1 in ((0.36, 1.27), (1.27, 2.10), (2.22, 3.02)):
            kit.panel(x0, x1, z0, z1, 0.035)
    slab([(0.27, 0.0), (0.73, 0.0), (0.70, 0.40), (0.70, 2.55), (0.88, 3.36), (0.12, 3.36), (0.30, 2.55), (0.30, 0.40)], 0.0, 0.13, "iron", 0.016)
    for z0, z1 in ((0.10, 0.72), (1.56, 2.14), (2.20, 2.78)):
        plate(0.365, 0.635, z0, z1, -0.016, 0.05, "dark", 0.045, 0.012)
        for z in (z0 + 0.06, z1 - 0.06):
            for x in (0.415, 0.585):
                bolt(x, z, 0.017, -0.016)
    plate(0.335, 0.665, 0.78, 1.46, -0.012, 0.05, "iron", 0.06, 0.014)
    disc(0.5, 1.12, 0.160, -0.024, 0.05, "brass", 0.010)
    link(gather("walllamp", caged_lamp, 0.125), Matrix.Translation((0.5, -0.008, 1.12)) @ Matrix.Rotation(math.radians(-90), 4, "X"))
    for x in (0.27, 0.73):
        pipe([(x, 0.03, 0.34), (x, 0.03, 3.0)], 0.024)


def deckpipe():
    """Copper in a dark recess, with a valve and a gauge."""
    kit.pipes()
    box(0, 1, 1.94, 3.05, 0.115, 0.14, "dark", 0)
    for x0, x1 in ((0, 0.055), (0.945, 1)):
        box(x0, x1, 1.9, 3.03, 0.02, 0.13, "iron", 0.010)
    for x, r in ((0.17, 0.058), (0.345, 0.058), (0.52, 0.040), (0.86, 0.040)):
        pipe([(x, 0.052, 1.9), (x, 0.052, 3.10)], r)
        collar((x, 0.052, 2.62), (0, 0, 1), r + 0.010, 0.06)
    for z in (2.02, 2.80):
        box(0.05, 0.95, z, z + 0.06, -0.004, 0.13, "iron", 0.010)
    raised(kit.crown, HIGH - 2.5)


def post(m):
    """Half of one of the window's posts, from the square's side in, and the braces at its foot and its head."""
    span = lambda a, b: sorted((m(a), m(b)))
    a, b = span(-0.02, POST)
    box(a, b, SILL - 0.05, HEAD + 0.05, 0.02, 0.24, "iron", 0.010)
    a, b = span(-0.02, 0.034)
    box(a, b, SILL, HEAD, -0.004, 0.1, "steel", 0.008)
    for z, way in ((SILL, 1), (HEAD, -1)):
        slab([(m(x), z + way * up) for x, up in ((-0.02, -0.02), (0.46, -0.02), (0.40, 0.045), (0.14, 0.42), (-0.02, 0.50))], 0.03, 0.22, "iron", 0.010)
        slab([(m(x), z + way * up) for x, up in ((0.44, 0.0), (0.49, 0.0), (0.155, 0.47), (0.09, 0.47))], 0.01, 0.2, "steel", 0.006)
        for x, up in ((0.10, 0.06), (0.24, 0.05), (0.09, 0.24)):
            bolt(m(x), z + way * up, 0.016, 0.03)
    for z in (1.1, 1.75, 2.4):
        a, b = span(-0.02, POST + 0.018)
        box(a, b, z - 0.05, z + 0.05, -0.012, 0.2, "dark", 0.010)
        bolt(m(0.05), z, 0.014, -0.012)


def glass(m):
    """A square of the window: two squares go between one post and the next. Below it is a step to sit on, above it what its shutter rolls up into."""
    box(0, 1, 0.0, 0.20, 0.014, 0.3, "dark", 0.004)
    box(0, 1, 0.20, 0.235, 0.0, 0.3, "iron", 0.006)
    pipe([(-0.02, 0.012, 0.222), (1.02, 0.012, 0.222)], 0.0145)
    plate(0.05, 0.95, 0.04, 0.18, 0.004, 0.05, "iron", 0.02, 0.006)
    for x in (0.0, 0.5):
        plate(x + 0.008, x + 0.492, 0.243, SILL - 0.05, 0.07, 0.3, "ivory", 0.03, 0.010)
        for a in (x + 0.055, x + 0.445):
            screw(a, 0.33, 0.015, 0.07)
    box(0, 1, SILL - 0.05, SILL, 0.05, 0.3, "steel", 0.008)
    post(m)
    box(0, 1, HEAD, HEAD + 0.035, 0.05, 0.3, "steel", 0.007)
    for i in range(3):
        z = HEAD + 0.04 + i * 0.07
        ramped(0, 1, z, z + 0.066, 0.06 - i * 0.02, 0.075 - i * 0.02, 0.3, "dark", 0.006)
    box(0, 1, 3.27, HIGH, -0.02, 0.3, "iron", 0.010)
    pipe([(-0.02, -0.02, 3.30), (1.02, -0.02, 3.30)], 0.030)
    for i in range(4):
        bolt((i + 0.5) / 4, 3.42, 0.015, -0.02)


def glassl():
    glass(lambda x: x)


def glassr():
    glass(lambda x: 1 - x)


def switch(on):
    """The desk by the wall that works half of the shutters: a breaker in its slot, and a lamp."""
    deck()
    plate(0.10, 0.90, 0.30, 1.36, -0.05, 0.08, "iron", 0.09, 0.016)
    plate(0.16, 0.84, 0.36, 1.30, -0.068, 0.0, "ivory", 0.07, 0.012)
    plate(0.33, 0.67, 0.42, 1.04, -0.080, 0.0, "dark", 0.05, 0.010)
    box(0.455, 0.545, 0.50, 0.96, -0.084, 0.0, "black", 0.004)
    z = 0.60 if on else 0.88
    pipe([(0.40, -0.16, z), (0.60, -0.16, z)], 0.040, "copper")
    for x in (0.44, 0.56):
        pipe([(x, -0.16, z), (x, -0.06, 0.74)], 0.014, "steel", 0.01)
    disc(0.5, 1.17, 0.085, -0.090, 0.0, "brass", 0.008)
    ball((0.5, -0.088, 1.17), (0.062, 0.035, 0.062), "green" if on else "hot")
    for x in (0.23, 0.77):
        for z in (0.44, 1.22):
            screw(x, z, 0.018, -0.068)


def deckswitch1():
    switch(False)


def deckswitch0():
    switch(True)


def pair(build):
    """Two squares of it in the picture of one."""
    those = bpy.context.scene.objects
    before = {*those}
    build()
    bpy.context.view_layer.update()
    for o in {*those} - before:
        o.matrix_world = Matrix.Translation((1, 0, 0)) @ o.matrix_world
    build()
    bpy.context.view_layer.update()
    half = Matrix.Diagonal((0.5, 1, 1, 1))
    for o in [o for o in those if o.type in ("MESH", "CURVE")]:
        o.data.transform(half @ o.matrix_world)
        o.matrix_world = Matrix.Identity(4)


WHOLE = {"deck": deck, "deckrib": deckrib, "deckpipe": deckpipe, "glassl": glassl, "glassr": glassr, "deckswitch1": deckswitch1, "deckswitch0": deckswitch0}


def light():
    """From above and in front, with enough all round to shine in the copper."""
    scene = bpy.context.scene
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    n = scene.world.node_tree
    N, L = n.nodes, n.links
    ramp = N.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[0].color = 0.30, (0.16, 0.16, 0.17, 1)
    ramp.color_ramp.elements[1].position, ramp.color_ramp.elements[1].color = 0.95, (1.5, 1.5, 1.5, 1)
    split, half = N.new("ShaderNodeSeparateXYZ"), N.new("ShaderNodeMapRange")
    half.inputs["From Min"].default_value = -1
    L.new(N.new("ShaderNodeTexCoord").outputs["Generated"], split.inputs[0])
    L.new(split.outputs["Z"], half.inputs["Value"])
    L.new(half.outputs[0], ramp.inputs[0])
    L.new(ramp.outputs[0], N["Background"].inputs[0])
    N["Background"].inputs[1].default_value = 0.95
    sun = bpy.data.objects["sun"]
    sun.data.energy, sun.data.angle, sun.data.color = 3.6, 0.35, (1, 0.985, 0.96)
    sun.rotation_euler = S.Vector((0.10, 1, -1.15)).to_track_quat("-Z", "Y").to_euler()


def model(part):
    S.materials()
    # relief.py has lamps of its own.
    if "sun" in bpy.data.objects:
        light()
    if part == "halldeck":
        pair(deck)
    elif part == "decks":
        pair(deck)
    elif part == "deckups":
        pair(lambda: raised(deck, -LOW))
    elif part == "halldeckrib":
        pair(deckrib)
    elif part.endswith("up"):
        raised(WHOLE[part[:-2]], -LOW)
    else:
        WHOLE[part]()


def slabs(which):
    """A square of the floor: smooth, smooth, and with treads."""
    box(-0.1, 1.1, -0.1, 1.1, 0.02, 0.05, "black", 0)
    name = "tread" if which == 2 else "slab"
    box(0.009, 0.991, 0.009, 0.991, 0.0, 0.03, name, 0.009)
    for x in (0.07, 0.93):
        for z in (0.07, 0.93):
            disc(x, z, 0.028, -0.002, 0.01, "steel", 0.002, 20)
    if which == 1:
        box(0.0, 1.0, 0.485, 0.515, -0.001, 0.03, "black", 0)
    if which == 2:
        for i in range(7):
            for j in range(7):
                o = box(-0.045, 0.045, -0.011, 0.011, -0.006, 0.004, "steel", 0.003)
                o.matrix_world = Matrix.Translation((0.14 + i * 0.12, 0, 0.14 + j * 0.12)) @ Matrix.Rotation(math.radians(45 if (i + j) % 2 else -45), 4, "Y")


def plates(which):
    """A square of the ceiling."""
    box(-0.1, 1.1, -0.1, 1.1, 0.045, 0.06, "black", 0)
    for x0, x1, z0, z1 in ((0, 0.5, 0, 1), (0.5, 1, 0, 0.5), (0.5, 1, 0.5, 1)) if which != 1 else ((0, 1, 0, 0.5), (0, 1, 0.5, 1)):
        plate(x0 + 0.011, x1 - 0.011, z0 + 0.011, z1 - 0.011, 0.0, 0.05, "ceiling", 0.05, 0.010)
        for x in (x0 + 0.075, x1 - 0.075):
            for z in (z0 + 0.075, z1 - 0.075):
                screw(x, z, 0.024, 0.0, x * 9)
    if which == 2:
        pipe([(-0.05, 0.0, 0.5), (1.05, 0.0, 0.5)], 0.045)


def tiles(raw):
    """Photographs the floor's and the ceiling's squares from straight before them."""
    import parts as P
    for name, build in (("floor", slabs), ("ceiling", plates)):
        for i in range(TILES):
            scene, cam = P.stage()
            P.quick(scene)
            S.materials()
            for shader in (S.MADE[n].node_tree.nodes["Principled BSDF"] for n in ("slab", "tread", "steel")):
                # Seen from straight above, polished steel shows only what is dark behind the camera.
                for link_ in list(shader.inputs["Metallic"].links):
                    shader.id_data.links.remove(link_)
                shader.inputs["Metallic"].default_value = 0.0
            light()
            build(i)
            cam.data.type, cam.data.ortho_scale = "ORTHO", 1
            cam.location, cam.rotation_euler = (0.5, -3, 0.5), (math.pi / 2, 0, 0)
            scene.render.resolution_x = scene.render.resolution_y = 256
            scene.render.filepath = str(raw / f"deck{name}-{i}.png")
            bpy.ops.render.render(write_still=True)
