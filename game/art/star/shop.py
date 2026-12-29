"""Materials and shapes that everything on Star Deck is built from. A wall is modelled as seen from in front: x to the right, z up, and depth going into it from its face at 0."""
import math

import bmesh
import bpy
import plan as K
from mathutils import Matrix, Vector

MADE = {}


def linear(colour):
    return tuple(c ** 2.2 for c in colour) + (1,)


class Nodes:
    """Short names for building a material."""

    def __init__(self, name):
        self.material = bpy.data.materials.new(name)
        self.material.use_nodes = True
        self.tree = self.material.node_tree
        self.shader = self.tree.nodes["Principled BSDF"]
        self.where = self.add("TexCoord").outputs["Object"]

    def add(self, kind, **inputs):
        node = self.tree.nodes.new(f"ShaderNode{kind}")
        for key, value in inputs.items():
            self.put(node, key, value)
        return node

    def put(self, node, key, value):
        socket = node.inputs[int(key[1:]) if key[0] == "_" else key.replace("_", " ")]
        if isinstance(value, bpy.types.NodeSocket):
            self.tree.links.new(value, socket)
        else:
            socket.default_value = value

    def math(self, how, a, b=0.0, c=0.0):
        node = self.add("Math")
        node.operation = how
        for i, value in enumerate((a, b, c)):
            self.put(node, f"_{i}", value)
        return node.outputs[0]

    def noise(self, scale, detail=5.0, rough=0.55, stretch=(1, 1, 1), shift=0.0):
        place = self.add("Mapping", Vector=self.where, Scale=stretch, Location=(shift, shift * 0.7, shift * 1.3))
        return self.add("TexNoise", Vector=place.outputs[0], Scale=scale, Detail=detail, Roughness=rough).outputs[0]

    def ramp(self, value, low, high, to_low=0.0, to_high=1.0):
        node = self.add("MapRange", Value=value, From_Min=low, From_Max=high, To_Min=to_low, To_Max=to_high)
        node.interpolation_type = "SMOOTHSTEP"
        return node.outputs[0]

    def mix(self, part, a, b):
        node = self.add("Mix")
        node.data_type = "RGBA"
        for i, value in ((0, part), (6, a), (7, b)):
            self.put(node, f"_{i}", value)
        return node.outputs[2]

    def edges(self, radius):
        """1 on sharp edges, 0 on flats."""
        bevel = self.add("Bevel", Radius=radius)
        bevel.samples = 6
        true = self.add("NewGeometry").outputs["Normal"]
        dot = self.add("VectorMath")
        dot.operation = "DOT_PRODUCT"
        self.put(dot, "_0", bevel.outputs[0])
        self.put(dot, "_1", true)
        return self.math("SUBTRACT", 1.0, dot.outputs["Value"])

    def bump(self, height, strength, distance=0.004):
        self.put(self.shader, "Normal", self.add("Bump", Height=height, Strength=strength, Distance=distance).outputs[0])


def painted(name, colour, under, chip=0.5, grime=0.5, size=0.014):
    """Old enamel, chipped to the metal at its edges and grey where hands and water have been."""
    n = Nodes(name)
    edge = n.math("MULTIPLY", n.ramp(n.edges(size), 0.010, 0.11), n.ramp(n.noise(0.30 / size, 6, 0.72), 0.36, 0.66))
    chips = n.ramp(edge, 0.70 - chip * 0.5, 0.76 - chip * 0.5)
    spots = n.ramp(n.noise(17, 7, 0.72, shift=3), 0.715, 0.73)
    bare = n.math("MAXIMUM", n.math("MULTIPLY", chips, n.ramp(n.noise(9, 4, shift=5), 0.40, 0.50)), spots)
    base = n.mix(n.ramp(n.noise(5, 6, 0.6), 0.35, 0.72), linear(colour), linear([c * 0.86 for c in colour]))
    streak = n.ramp(n.noise(10, 5, 0.6, (1, 1, 0.12), 2), 0.48, 0.78, 0, grime * 0.62)
    shut = n.add("AmbientOcclusion", Distance=0.06)
    shut.samples = 8
    dirt = n.math("MULTIPLY", n.ramp(shut.outputs["AO"], 0.35, 0.95, 1, 0), 0.75 * grime + 0.2)
    dirty = n.mix(n.math("MAXIMUM", streak, dirt), base, linear((0.30, 0.25, 0.19)))
    n.put(n.shader, "Base Color", n.mix(bare, dirty, linear(under)))
    n.put(n.shader, "Metallic", n.math("MULTIPLY", bare, 0.7))
    n.put(n.shader, "Roughness", n.ramp(n.noise(12, 5, 0.6, shift=8), 0.3, 0.75, 0.34, 0.62))
    n.bump(n.math("SUBTRACT", n.math("MULTIPLY", n.noise(60, 3), 0.12), bare), 0.55, 0.003)
    MADE[name] = n.material


def metal(name, colour, worn, rough=(0.32, 0.6), much=0.85, wear=0.6, grain=(1, 1, 1), edged=True):
    """Bare or browned metal, rubbed bright at its edges."""
    n = Nodes(name)
    edge = n.math("MULTIPLY", n.ramp(n.edges(0.018), 0.005, 0.10), n.ramp(n.noise(20, 6, 0.7), 0.25, 0.6, 0.35, 1.0)) if edged else 0.0
    rubbed = n.ramp(edge, 0.10, 0.75, 0, wear)
    scratch = n.ramp(n.noise(34, 6, 0.75, (1, 1, 0.10), 4), 0.60, 0.72, 0, wear * 0.35)
    base = n.mix(n.ramp(n.noise(7, 7, 0.65, grain), 0.35, 0.7), linear(colour), linear([c * 0.70 for c in colour]))
    shut = n.add("AmbientOcclusion", Distance=0.05)
    shut.samples = 8
    dark = n.mix(n.ramp(shut.outputs["AO"], 0.3, 0.9, 0.72, 0), base, linear((0.10, 0.08, 0.07)))
    n.put(n.shader, "Base Color", n.mix(n.math("MAXIMUM", rubbed, scratch), dark, linear(worn)))
    n.put(n.shader, "Metallic", much)
    n.put(n.shader, "Roughness", n.ramp(n.noise(16, 6, 0.65, grain, 6), 0.3, 0.7, *rough))
    n.bump(n.noise(70, 4, 0.6), 0.18, 0.002)
    MADE[name] = n.material


def deck(name, colour, treads):
    """Floor slabs of dark steel: scuffed, polished along where people walk, and some with raised treads."""
    n = Nodes(name)
    base = n.mix(n.ramp(n.noise(2.3, 7, 0.65), 0.35, 0.7), linear(colour), linear([c * 0.66 for c in colour]))
    scuff = n.ramp(n.noise(9, 8, 0.75, (1, 0.22, 1), 3), 0.56, 0.76, 0, 0.30)
    n.put(n.shader, "Base Color", n.mix(scuff, base, linear([min(1, c * 1.5) for c in colour])))
    n.put(n.shader, "Metallic", 0.55)
    n.put(n.shader, "Roughness", n.ramp(n.noise(5, 7, 0.7, shift=6), 0.3, 0.72, 0.20, 0.50))
    n.bump(n.noise(40, 5, 0.65), 0.16, 0.003)
    if treads:
        n.put(n.shader, "Roughness", n.ramp(n.noise(5, 7, 0.7, shift=6), 0.3, 0.72, 0.30, 0.52))
    MADE[name] = n.material


def light(name, colour, strength):
    n = Nodes(name)
    n.put(n.shader, "Base Color", linear(colour))
    n.put(n.shader, "Emission Color", linear(colour))
    n.put(n.shader, "Emission Strength", strength)
    MADE[name] = n.material


def lens(name, colour, strength):
    """Lit glass, hottest in the middle."""
    n = Nodes(name)
    facing = n.add("LayerWeight", Blend=0.5).outputs["Facing"]
    n.put(n.shader, "Base Color", linear(colour))
    n.put(n.shader, "Roughness", 0.15)
    n.put(n.shader, "Emission Color", n.mix(n.ramp(facing, 0.0, 0.75), (1.0, 0.62, 0.22, 1), linear(colour)))
    n.put(n.shader, "Emission Strength", n.ramp(facing, 0.0, 0.9, strength, strength * 0.35))
    MADE[name] = n.material


def plain(name, colour, rough=0.5, much=0.0):
    n = Nodes(name)
    n.put(n.shader, "Base Color", linear(colour))
    n.put(n.shader, "Roughness", rough)
    n.put(n.shader, "Metallic", much)
    MADE[name] = n.material


def materials():
    MADE.clear()
    painted("ivory", (0.80, 0.75, 0.645), (0.27, 0.20, 0.16), 0.95, 0.40, 0.022)
    painted("cream", (0.84, 0.77, 0.645), (0.25, 0.17, 0.13), 1.12, 0.55, 0.028)
    metal("gunmetal", (0.33, 0.315, 0.305), (0.66, 0.62, 0.57), (0.30, 0.52), 0.75, 0.75)
    painted("ceiling", (0.60, 0.585, 0.54), (0.24, 0.20, 0.17), 0.45, 0.65)
    painted("enamel", (0.86, 0.84, 0.78), (0.16, 0.14, 0.13), 0.62, 0.25, 0.006)
    metal("iron", (0.30, 0.295, 0.29), (0.56, 0.53, 0.49), (0.38, 0.62), 0.75, 0.62)
    metal("dark", (0.20, 0.195, 0.195), (0.40, 0.38, 0.36), (0.42, 0.65), 0.7, 0.5)
    metal("steel", (0.46, 0.45, 0.44), (0.74, 0.72, 0.68), (0.28, 0.5), 0.9, 0.6)
    metal("copper", (0.76, 0.47, 0.345), (0.98, 0.72, 0.56), (0.22, 0.42), 1.0, 0.65, edged=False)
    metal("brass", (0.62, 0.50, 0.32), (0.86, 0.73, 0.50), (0.24, 0.45), 1.0, 0.6, edged=False)
    plain("rubber", (0.11, 0.105, 0.10), 0.7)
    plain("black", (0.03, 0.03, 0.035), 0.8)
    plain("glass", (0.04, 0.05, 0.06), 0.06)
    lens("lamp", (1.0, 0.52, 0.12), 3.4)
    light("amber", (1.0, 0.50, 0.08), 3)
    light("hot", (1.0, 0.74, 0.06), 3.2)
    light("green", (0.10, 1.0, 0.22), 2.2)
    light("bluelight", (0.35, 0.65, 1.0), 4)
    deck("slab", (0.27, 0.30, 0.345), False)
    deck("tread", (0.25, 0.27, 0.305), True)


def finish(o, name, bevel=0.0, segments=2, smooth=False):
    o.data.materials.append(MADE[name])
    if bevel:
        m = o.modifiers.new("bevel", "BEVEL")
        m.width, m.segments, m.limit_method, m.angle_limit = bevel, segments, "ANGLE", math.radians(35)
        m.harden_normals = True
    if smooth or bevel:
        for f in o.data.polygons:
            f.use_smooth = True
    return o


def link(data, matrix=None):
    o = bpy.data.objects.new(data.name, data)
    bpy.context.scene.collection.objects.link(o)
    if matrix:
        o.matrix_world = matrix
    return o


def slab(points, near, far, name, bevel=0.008, segments=2):
    """A flat shape of corners (x, z), as thick as from `near` to `far`."""
    if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(points, points[1:] + points[:1])) < 0:
        points = points[::-1]
    m = bmesh.new()
    front = [m.verts.new((x, near, z)) for x, z in points]
    back = [m.verts.new((x, far, z)) for x, z in points]
    m.faces.new(front)
    m.faces.new(back[::-1])
    for i in range(len(points)):
        j = (i + 1) % len(points)
        m.faces.new((front[j], front[i], back[i], back[j]))
    bmesh.ops.recalc_face_normals(m, faces=m.faces)
    data = bpy.data.meshes.new("slab")
    m.to_mesh(data)
    m.free()
    return finish(link(data), name, bevel, segments)


def box(x0, x1, z0, z1, near, far, name, bevel=0.008):
    return slab([(x0, z0), (x1, z0), (x1, z1), (x0, z1)], near, far, name, bevel)


def plate(x0, x1, z0, z1, near, far, name, cut=0.06, bevel=0.010):
    """A panel with its four corners cut off."""
    return slab([(x0 + cut, z0), (x1 - cut, z0), (x1, z0 + cut), (x1, z1 - cut), (x1 - cut, z1), (x0 + cut, z1), (x0, z1 - cut), (x0, z0 + cut)], near, far, name, bevel)


def ramped(x0, x1, z0, z1, near, top, far, name, bevel=0.008):
    """A plate that leans back: its foot is at `near` and its top at `top`."""
    o = box(x0, x1, z0, z1, near, far, name, bevel)
    for v in o.data.vertices:
        if v.co.z > (z0 + z1) / 2 and v.co.y < (near + far) / 2:
            v.co.y = top
    return o


def round_(at, way, r0, r1, long, name, sides=40, bevel=0.0):
    """A cylinder or a cone from a point, along a direction."""
    m = bmesh.new()
    bmesh.ops.create_cone(m, cap_ends=True, segments=sides, radius1=r0, radius2=r1, depth=long)
    data = bpy.data.meshes.new("round")
    m.to_mesh(data)
    m.free()
    way = Vector(way).normalized()
    o = link(data, Matrix.Translation(Vector(at) + way * long / 2) @ way.to_track_quat("Z", "Y").to_matrix().to_4x4())
    finish(o, name, bevel)
    for f in data.polygons:
        f.use_smooth = len(f.vertices) == 4
    return o


def disc(x, z, r, near, far, name, bevel=0.006, sides=48):
    return round_((x, far, z), (0, -1, 0), r, r, far - near, name, sides, bevel)


def ring(x, z, r, thick, depth, name, flat=1.0):
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=thick, major_segments=56, minor_segments=14, location=(x, depth, z), rotation=(math.pi / 2, 0, 0))
    o = bpy.context.object
    o.scale.z = flat
    return finish(o, name, smooth=True)


def ball(at, size, name):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1, location=at, segments=40, ring_count=24)
    o = bpy.context.object
    o.scale = size
    return finish(o, name, smooth=True)


def bolt(x, z, r=0.016, depth=0.0, name="steel"):
    """A domed bolt on its washer."""
    disc(x, z, r * 1.35, depth - r * 0.25, depth + 0.01, "iron", 0.0, 20)
    ball((x, depth - r * 0.2, z), (r, r * 0.75, r), name)


def screw(x, z, r=0.017, depth=0.0, turn=0.6):
    """A flat screw sunk in a panel, with its slot."""
    disc(x, z, r * 1.25, depth - 0.0015, depth + 0.01, "dark", 0.0, 20)
    disc(x, z, r, depth - 0.004, depth + 0.01, "steel", 0.002, 20)
    o = box(-r * 0.8, r * 0.8, -r * 0.17, r * 0.17, -0.0052, 0.002, "black", 0)
    o.matrix_world = Matrix.Translation((x, depth, z)) @ Matrix.Rotation(turn, 4, "Y")


def pipe(points, r, name="copper", bend=0.09, sides=10):
    """A pipe through some points, with round corners."""
    curve = bpy.data.curves.new("pipe", "CURVE")
    curve.dimensions, curve.bevel_depth, curve.bevel_resolution, curve.use_fill_caps = "3D", r, sides, True
    line = curve.splines.new("POLY")
    path = [Vector(p) for p in points]
    round_path = [path[0]]
    for a, b, c in zip(path, path[1:], path[2:]):
        into, out = (a - b), (c - b)
        reach = min(bend, into.length * 0.49, out.length * 0.49)
        start, end = b + into.normalized() * reach, b + out.normalized() * reach
        for i in range(9):
            t = i / 8
            round_path.append(start * (1 - t) ** 2 + b * 2 * t * (1 - t) + end * t ** 2)
    round_path.append(path[-1])
    line.points.add(len(round_path) - 1)
    for p, at in zip(line.points, round_path):
        p.co = (*at, 1)
        p.radius = 1
    line.use_smooth = True
    o = bpy.data.objects.new("pipe", curve)
    bpy.context.scene.collection.objects.link(o)
    curve.materials.append(MADE[name])
    return o


def collar(at, way, r, long=0.04, name="copper"):
    way = Vector(way).normalized()
    return round_(Vector(at) - way * long / 2, way, r, r, long, name, 32, 0.004)


def caged_lamp(r=0.17):
    """The round lamp of every room on Tern, hanging down from 0."""
    round_((0, 0, 0), (0, 0, -1), r * 1.22, r * 1.22, 0.028, "iron", 56, 0.006)
    round_((0, 0, -0.026), (0, 0, -1), r * 1.16, r * 1.02, 0.045, "brass", 56, 0.006)
    m = bmesh.new()
    bmesh.ops.create_uvsphere(m, u_segments=48, v_segments=24, radius=1)
    data = bpy.data.meshes.new("lens")
    m.to_mesh(data)
    m.free()
    o = finish(link(data), "lamp", smooth=True)
    o.matrix_world = Matrix.Translation((0, 0, -0.06)) @ Matrix.Diagonal((r * 0.93, r * 0.93, r * 0.52, 1))
    deep = lambda t: -0.062 - r * 0.60 * math.cos(t * math.pi / 2)
    for i in range(8):
        a = i * math.pi / 4 + 0.2
        pipe([(math.cos(a) * r * 0.985 * math.sin(t * math.pi / 2 + 0.0), math.sin(a) * r * 0.985 * math.sin(t * math.pi / 2), deep(t)) for t in [j / 10 for j in range(3, 11)]], r * 0.032, "iron", 0.02, 3)
    for t, thick in ((0.3, 0.036), (0.68, 0.036), (1.0, 0.06)):
        bpy.ops.mesh.primitive_torus_add(major_radius=r * 0.985 * math.sin(t * math.pi / 2), minor_radius=r * thick, major_segments=56, minor_segments=8, location=(0, 0, deep(t)))
        finish(bpy.context.object, "iron", smooth=True)


def joined(name, before):
    """Makes one mesh of everything that was modelled since `before`, and takes it out of the scene."""
    scene = bpy.context.scene
    made = [o for o in scene.objects if o not in before]
    seen = bpy.context.evaluated_depsgraph_get()
    out, slots = bmesh.new(), []
    for o in made:
        data = bpy.data.meshes.new_from_object(o.evaluated_get(seen), preserve_all_data_layers=True, depsgraph=seen)
        data.transform(o.matrix_world)
        known = []
        for m in data.materials:
            if m not in slots:
                slots.append(m)
            known.append(slots.index(m))
        for f in data.polygons:
            f.material_index = known[f.material_index]
        out.from_mesh(data)
        bpy.data.meshes.remove(data)
    whole = bpy.data.meshes.new(name)
    out.to_mesh(whole)
    out.free()
    for m in slots:
        whole.materials.append(m)
    for o in made:
        bpy.data.objects.remove(o)
    return whole


def gather(name, build, *args):
    before = set(bpy.context.scene.objects)
    build(*args)
    bpy.context.view_layer.update()
    return joined(name, before)


def graphics_card():
    """Turns on NVIDIA's card or a Mac's, and says which. Without either, Cycles renders on the processor."""
    prefs = bpy.context.preferences.addons["cycles"].preferences
    for kind in ("OPTIX", "METAL"):
        try:
            prefs.compute_device_type = kind
        except TypeError:
            continue
        prefs.get_devices()
        if any(d.type == kind for d in prefs.devices):
            for d in prefs.devices:
                d.use = d.type == kind
            return kind
    return None


def fresh(samples=64):
    """An empty scene for Cycles."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.preferences.addon_enable(module="cycles")
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    kind = graphics_card()
    c = scene.cycles
    c.device, c.samples, c.use_denoising = "GPU" if kind else "CPU", samples, True
    c.denoiser = "OPTIX" if kind == "OPTIX" else "OPENIMAGEDENOISE"
    c.sample_clamp_indirect = 6
    scene.render.use_persistent_data = True
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.render.image_settings.file_format = "PNG"
    scene.world = bpy.data.worlds.new("world")
    scene.world.use_nodes = True
    scene.camera = link_camera()
    materials()
    return scene


def link_camera():
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    bpy.context.scene.collection.objects.link(cam)
    cam.data.sensor_fit, cam.data.sensor_width, cam.data.clip_start = "HORIZONTAL", K.SENSOR, 0.02
    return cam


def area(at, toward, size, colour, watts):
    data = bpy.data.lights.new("area", "AREA")
    data.shape, data.size, data.energy, data.color = "DISK", size, watts, colour
    o = bpy.data.objects.new("area", data)
    bpy.context.scene.collection.objects.link(o)
    o.matrix_world = Matrix.Translation(at) @ (Vector(toward) - Vector(at)).to_track_quat("-Z", "Y").to_matrix().to_4x4()
    return o


def backdrop(colour, strength):
    b = bpy.context.scene.world.node_tree.nodes["Background"]
    b.inputs[0].default_value, b.inputs[1].default_value = (*colour, 1), strength


def shoot(path, wide, high):
    r = bpy.context.scene.render
    r.resolution_x, r.resolution_y, r.resolution_percentage, r.filepath = wide, high, 100, str(path)
    bpy.ops.render.render(write_still=True)
