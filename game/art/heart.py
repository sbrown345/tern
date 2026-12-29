"""The Reactor's core: a glass column in copper coils up to the roof, dark and lit, and the lever on it."""
import math

import bpy

import deck as D
import shop as S
from shop import ball, bolt, box, disc, pipe, plate, round_, slab

MIDDLE, THICK = 0.105, 0.26


def glow(name, colours, strength):
    """Light that gets paler towards the middle of the column."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    n.clear()
    out, light, face, ramp = (n.new(f"ShaderNode{k}") for k in ("OutputMaterial", "Emission", "LayerWeight", "ValToRGB"))
    face.inputs["Blend"].default_value = 0.5
    ramp.color_ramp.elements[0].color, ramp.color_ramp.elements[1].color = ((*c, 1) for c in colours)
    ramp.color_ramp.elements[1].position = 0.8
    light.inputs["Strength"].default_value = strength
    l.new(face.outputs["Facing"], ramp.inputs["Fac"])
    l.new(ramp.outputs["Color"], light.inputs["Color"])
    l.new(light.outputs["Emission"], out.inputs["Surface"])
    S.MADE[name] = m


def core(lit):
    high = D.HIGH
    box(0, 1, 0, high, 0.125, 0.14, "black", 0)
    glow("column", ((1.0, 0.40, 0.07), (0.75, 0.11, 0.01)) if lit else ((0.045, 0.040, 0.036), (0.010, 0.009, 0.009)), 1.6 if lit else 1.0)
    round_((0.5, MIDDLE, 0.3), (0, 0, 1), THICK * 0.80, THICK * 0.80, high - 0.5, "column", 48)
    # Coils round it.
    for i in range(11):
        z = 0.52 + i * 0.27
        round_((0.5, MIDDLE, z), (0, 0, 1), THICK, THICK, 0.055, "copper", 48, 0.014)
        for s in (-1, 1):
            box(0.5 + s * 0.27 - 0.03, 0.5 + s * 0.27 + 0.03, z - 0.012, z + 0.067, -0.03, 0.12, "steel", 0.008)
    # Posts, with the cables that feed it.
    for s in (-1, 1):
        x = 0.5 + s * 0.40
        box(x - 0.11, x + 0.11, 0, high, 0.0, 0.13, "iron", 0.014)
        for z0, z1 in ((0.42, 1.20), (1.62, 2.40), (2.50, 3.10)):
            plate(x - 0.075, x + 0.075, z0, z1, -0.024, 0.04, "ivory", 0.03, 0.010)
            for z in (z0 + 0.06, z1 - 0.06):
                bolt(x, z, 0.016, -0.024)
        pipe([(x - s * 0.085, -0.012, 0.3), (x - s * 0.085, -0.012, high - 0.2)], 0.020, "copper")
    # Its foot and its head, with a hazard stripe between bolts.
    for z0, z1 in ((0.0, 0.34), (1.40, 1.56), (high - 0.28, high)):
        box(-0.02, 1.02, z0, z1, -0.045, 0.13, "iron", 0.016)
        for i in range(4):
            bolt((i + 0.5) / 4, (z0 + z1) / 2, 0.020, -0.045)
    box(-0.02, 1.02, 0.34, 0.39, -0.055, 0.13, "copper", 0.008)


def lever(on):
    """What starts it: a bar as wide as two hands."""
    core(on)
    plate(0.14, 0.86, 0.42, 1.38, -0.085, 0.06, "iron", 0.09, 0.016)
    plate(0.20, 0.80, 0.48, 1.32, -0.104, 0.0, "ivory", 0.07, 0.012)
    for x in (0.36, 0.64):
        box(x - 0.035, x + 0.035, 0.56, 1.18, -0.110, 0.0, "black", 0.004)
    z = 0.62 if on else 1.10
    for x in (0.36, 0.64):
        pipe([(x, -0.22, z), (x, -0.08, 0.86)], 0.022, "steel", 0.01)
    pipe([(0.25, -0.22, z), (0.75, -0.22, z)], 0.050, "copper")
    disc(0.5, 0.86, 0.075, -0.118, 0.0, "brass", 0.008)
    ball((0.5, -0.115, 0.86), (0.052, 0.035, 0.052), "green" if on else "hot")


BUILDS = {"core0": lambda: core(False), "core1": lambda: core(True), "corelever0": lambda: lever(False), "corelever1": lambda: lever(True)}


def model(part):
    S.materials()
    if "sun" in bpy.data.objects:
        D.light()
    if part.endswith("up"):
        D.raised(BUILDS[part[:-2]], -D.LOW)
    else:
        BUILDS[part]()
