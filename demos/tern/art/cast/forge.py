"""What Tern's machines are made of: worn materials, and plates, pipes and turned pieces with rounded edges.

Pieces are placed through `at`, so a pose moves a whole group, and belong to the layer that `layer` names, so that a render can keep one and cut out the rest.
"""
import math
from contextlib import contextmanager

import bmesh
import bpy
from mathutils import Matrix, Vector

PLACE = [Matrix()]
LAYER = ["body"]
MATERIALS = {}


@contextmanager
def at(matrix):
    PLACE.append(PLACE[-1] @ matrix)
    yield
    PLACE.pop()


@contextmanager
def layer(name):
    LAYER.append(name)
    yield
    LAYER.pop()


def shift(x=0, y=0, z=0):
    return Matrix.Translation((x, y, z))


def turn(degrees, axis):
    return Matrix.Rotation(math.radians(degrees), 4, axis)


def material(name, colour, worn, rough=0.5, metal=0.0, wear=0.5, chips=0.0, bevel=0.020, grime=0.75, stains=0.0):
    """`worn` shows on the edges, by `wear`, and in flakes near them, by `chips`. Hollows are darker by `grime`."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    b = n["Principled BSDF"]

    def add(kind, **inputs):
        node = n.new(f"ShaderNode{kind}")
        for key, value in inputs.items():
            socket = node.inputs[int(key[1:]) if key[0] == "i" and key[1:].isdigit() else key.replace("_", " ")]
            if isinstance(value, bpy.types.NodeSocket):
                l.new(value, socket)
            else:
                socket.default_value = value
        return node

    def maths(how, a, c, d=0.0):
        node = add("Math", i0=a, i1=c, i2=d)
        node.operation = how
        node.use_clamp = how != "MULTIPLY_ADD"
        return node.outputs[0]

    def mix(part, a, c):
        node = add("MixRGB", i0=part, i1=a, i2=c)
        return node.outputs[0]

    where = add("TexCoord").outputs["Object"]
    rim = add("AmbientOcclusion", Distance=bevel)
    rim.inside, rim.samples = True, 12
    edge = maths("MULTIPLY", maths("SUBTRACT", 0.93, rim.outputs["AO"]), 2.6)
    blotch = add("TexNoise", Vector=where, Scale=5.0, Detail=5.0, Roughness=0.6).outputs[0]
    flake = add("TexNoise", Vector=where, Scale=21.0, Detail=4.0, Roughness=0.65).outputs[0]
    streak = add("TexNoise", Vector=add("VectorMath", i0=where, i1=(9.0, 9.0, 1.3)).outputs[0], Scale=2.2, Detail=3.0).outputs[0]
    streak.node.inputs["Vector"].links[0].from_node.operation = "MULTIPLY"
    base = mix(maths("MULTIPLY_ADD", blotch, 1.9, -0.45), (*[c * 0.70 for c in colour], 1), (*[min(1, c * 1.18) for c in colour], 1))
    base = mix(maths("MULTIPLY", maths("SUBTRACT", streak, 0.52), 1.6 * stains), base, (colour[0] * 0.42, colour[1] * 0.30, colour[2] * 0.20, 1))
    base = mix(maths("MULTIPLY", edge, maths("MULTIPLY_ADD", flake, wear * 1.8, wear * 0.15)), base, (*worn, 1))
    if chips:
        near = maths("ADD", maths("MULTIPLY", edge, 0.13), flake)
        base = mix(maths("MULTIPLY", maths("SUBTRACT", near, 0.74 - 0.08 * chips), 16.0), base, (0.085, 0.030, 0.014, 1))
    for far, much in ((0.05, 0.9), (0.30, 0.55)):
        hollow = add("AmbientOcclusion", Distance=far)
        hollow.samples = 12
        dirt = maths("SUBTRACT", 1.0, maths("MULTIPLY", maths("SUBTRACT", 1.0, hollow.outputs["AO"]), grime * much * 1.7))
        base = mix(dirt, (colour[0] * 0.09, colour[1] * 0.075, colour[2] * 0.06, 1), base)
    l.new(base, b.inputs["Base Color"])
    b.inputs["Metallic"].default_value, b.inputs["Roughness"].default_value = metal, rough
    MATERIALS[name] = m
    return m


def light(name, core, rim, strength):
    """A lamp's glass, hotter in its middle."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    n.clear()
    out, glow, face, ramp = (n.new(f"ShaderNode{t}") for t in ("OutputMaterial", "Emission", "LayerWeight", "ValToRGB"))
    face.inputs["Blend"].default_value = 0.35
    ramp.color_ramp.elements[0].color, ramp.color_ramp.elements[1].color = (*core, 1), (*rim, 1)
    ramp.color_ramp.elements[1].position = 0.75
    glow.inputs["Strength"].default_value = strength
    l.new(face.outputs["Facing"], ramp.inputs["Fac"])
    l.new(ramp.outputs["Color"], glow.inputs["Color"])
    l.new(glow.outputs["Emission"], out.inputs["Surface"])
    MATERIALS[name] = m


def materials():
    MATERIALS.clear()
    material("enamel", (0.60, 0.465, 0.305), (0.88, 0.75, 0.55), 0.5, wear=0.7, chips=0.5, stains=0.5, bevel=0.012)
    material("plate", (0.66, 0.52, 0.345), (0.92, 0.80, 0.60), 0.45, wear=0.8, chips=0.3, stains=0.35, bevel=0.010)
    material("steel", (0.040, 0.033, 0.028), (0.26, 0.17, 0.105), 0.5, 0.3, wear=0.75, bevel=0.009)
    material("iron", (0.066, 0.055, 0.046), (0.36, 0.25, 0.165), 0.45, 0.35, wear=0.75, bevel=0.009)
    material("tread", (0.060, 0.049, 0.041), (0.40, 0.28, 0.185), 0.55, 0.25, wear=0.8, bevel=0.010)
    material("copper", (0.50, 0.170, 0.075), (0.95, 0.50, 0.27), 0.33, 0.8, wear=0.8, stains=0.5)
    material("arch", (0.36, 0.125, 0.060), (0.86, 0.42, 0.24), 0.5, 0.35, wear=1.0, chips=0.3, stains=0.5)
    material("rivet", (0.20, 0.135, 0.095), (0.80, 0.60, 0.42), 0.35, 0.5, wear=0.8, bevel=0.005)
    material("dull", (0.075, 0.055, 0.038), (0.20, 0.15, 0.10), 0.18, 0.0, wear=0.2)
    material("inside", (0.095, 0.050, 0.027), (0.2, 0.12, 0.08), 0.7, 0.1, wear=0.2)
    light("bulb", (1.0, 0.70, 0.26), (0.95, 0.34, 0.045), 1.25)


def finish(o, name, bevel=0.0, segments=2, smooth=True):
    o.matrix_world = PLACE[-1] @ o.matrix_world
    o.data.materials.clear()
    o.data.materials.append(MATERIALS[name])
    o["layer"] = LAYER[-1]
    if bevel:
        b = o.modifiers.new("bevel", "BEVEL")
        b.width, b.segments, b.limit_method, b.angle_limit = bevel, segments, "ANGLE", math.radians(40)
        b.harden_normals = True
    if smooth:
        o.data.shade_smooth()
        o.data.set_sharp_from_angle(angle=math.radians(38))
    return o


def solid(verts, faces, name, bevel=0.0, segments=2):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    b = bmesh.new()
    b.from_mesh(data)
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    b.to_mesh(data)
    b.free()
    o = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(o)
    return finish(o, name, bevel, segments)


def box(centre, size, name, bevel=0.01):
    x, y, z = (s / 2 for s in size)
    v = [Vector(centre) + Vector((a * x, b * y, c * z)) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
    return solid(v, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], name, bevel)


def slab(outline, low, high, name, bevel=0.01, axis="X"):
    """An outline given as (y, z), (x, z) or (x, y), drawn out along `axis`."""
    place = {"X": lambda p, d: (d, p[0], p[1]), "Y": lambda p, d: (p[0], d, p[1]), "Z": lambda p, d: (p[0], p[1], d)}[axis]
    n = len(outline)
    v = [place(p, d) for d in (low, high) for p in outline]
    return solid(v, [tuple(range(n)), tuple(range(n, 2 * n)), *[(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]], name, bevel)


def cut(w, h, c, at_=(0, 0)):
    """A rectangle without its corners."""
    x, y = w / 2, h / 2
    return [(at_[0] + a, at_[1] + b) for a, b in ((-x + c, -y), (x - c, -y), (x, -y + c), (x, y - c), (x - c, y), (-x + c, y), (-x, y - c), (-x, -y + c))]


def lathe(profile, name, bevel=0.0, sides=48, start=0.0, sweep=360.0):
    """A turned piece about the z axis, from (radius, height) pairs that go round its section. Part of a turn makes a closed segment."""
    whole = sweep >= 360
    steps = sides if whole else max(2, round(sides * sweep / 360))
    v, n = [], len(profile)
    for i in range(steps if whole else steps + 1):
        a = math.radians(start + sweep * i / steps)
        v += [(r * math.sin(a), -r * math.cos(a), z) for r, z in profile]
    f = [(i * n + j, i * n + (j + 1) % n, (i + 1) % steps * n + (j + 1) % n if whole else (i + 1) * n + (j + 1) % n, ((i + 1) % steps if whole else i + 1) * n + j) for i in range(steps) for j in range(n)]
    if not whole:
        f += [tuple(range(n)), tuple(range(steps * n, (steps + 1) * n))]
    o = solid(v, f, name, bevel)
    return o


def turned(profile, name, bevel=0.0, sides=48):
    """A turned piece that is solid to its axis."""
    return lathe([(0.0005, profile[0][1]), *profile, (0.0005, profile[-1][1])], name, bevel, sides)


def disc(centre, axis, r, thick, name, bevel=0.008, sides=40):
    with at(shift(*centre) @ Vector(axis).to_track_quat("Z", "Y").to_matrix().to_4x4()):
        return turned([(r, -thick / 2), (r, thick / 2)], name, bevel, sides)


def rivet(where, way, r=0.013):
    with at(shift(*where) @ Vector(way).to_track_quat("Z", "Y").to_matrix().to_4x4()):
        turned([(r, -0.004), (r * 0.95, r * 0.4), (r * 0.6, r * 0.8)], "rivet", 0, 12)


def ball(centre, size, name):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1, segments=40, ring_count=24)
    o = bpy.context.object
    o.matrix_world = shift(*centre) @ Matrix.Diagonal((*size, 1))
    return finish(o, name)


def smooth(points, radius):
    """The corners of a line rounded off."""
    points = [Vector(p) for p in points]
    out = [points[0]]
    for a, b, c in zip(points, points[1:], points[2:]):
        r = min(radius, (a - b).length / 2, (c - b).length / 2)
        p, q = b + (a - b).normalized() * r, b + (c - b).normalized() * r
        out += [p.lerp(b, t / 6).lerp(b.lerp(q, t / 6), t / 6) for t in range(7)]
    return [*out, points[-1]]


def curve(points, steps=10):
    """A line that swings through all its points."""
    p = [Vector(q) for q in points]
    p = [2 * p[0] - p[1], *p, 2 * p[-1] - p[-2]]
    out = []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        for i in range(steps):
            t = i / steps
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return [*out, p[-2]]


def frames(points, side=None):
    """At each point the way on, and two ways across it. `side` is the first of those all along, for a line in a plane."""
    points = [Vector(p) for p in points]
    ways = [(b - a).normalized() for a, b in zip([points[0], *points], [*points[1:], points[-1]])]
    ways[0], ways[-1] = (points[1] - points[0]).normalized(), (points[-1] - points[-2]).normalized()
    u = Vector(side) if side else ways[0].orthogonal().normalized()
    out = []
    for p, w in zip(points, ways):
        if not side:
            u = (u - w * u.dot(w)).normalized()
        out.append((p, w, u, w.cross(u).normalized()))
    return out


def sweep(line, section, name, bevel=0.0):
    """A section of (across, over) pairs drawn along frames."""
    n = len(section)
    v = [p + u * a + w * b for p, _, u, w in line for a, b in section]
    f = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(len(line) - 1) for j in range(n)]
    f += [tuple(range(n)), tuple(range((len(line) - 1) * n, len(line) * n))]
    return solid(v, f, name, bevel)


def pipe(points, r, name="copper", corner=0.05, sides=14):
    line = frames(smooth(points, corner) if corner else points)
    return sweep(line, [(r * math.cos(i * math.tau / sides), r * math.sin(i * math.tau / sides)) for i in range(sides)], name)


def collar(a, b, r, thick, name="steel"):
    """A band round a pipe at `a`, whose way is towards `b`."""
    disc(a, Vector(b) - Vector(a), r, thick, name, 0.005, 20)


def belt(x, circles, half, links, on=0.0):
    """A track round wheels given as (y, z, r), each as wide as `half` to both sides of `x`. `on` is how much of a link it has moved."""
    points = sorted((y + r * math.cos(a), z + r * math.sin(a)) for y, z, r in circles for a in (i * math.tau / 90 for i in range(90)))
    rim = []
    for run in (points, points[::-1]):
        side = []
        for p in run:
            while len(side) > 1 and (side[-1][0] - side[-2][0]) * (p[1] - side[-2][1]) - (side[-1][1] - side[-2][1]) * (p[0] - side[-2][0]) <= 0:
                side.pop()
            side.append(p)
        rim += side[:-1]
    loop = [Vector((0, *p)) for p in [*rim, rim[0]]]
    slab([(p.y, p.z) for p in loop[:-1]], x - half, x + half, "steel", 0.004)
    whole = sum((b - a).length for a, b in zip(loop, loop[1:]))
    k = half / 0.062
    for i in range(links):
        to = whole * (i + on) / links
        for a, b in zip(loop, loop[1:]):
            step = (b - a).length
            if to <= step:
                break
            to -= step
        way = (b - a).normalized()
        with at(shift(x, 0, 0) @ shift(*(a + way * to)) @ turn(math.degrees(math.atan2(way.z, way.y)), "X")):
            for side in (-1, 1):
                box((side * 0.0445 * k, 0, -0.012), (0.085 * k, whole / links * 0.93, 0.040), "tread", 0.007)
