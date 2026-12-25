"""Builds and lights Star Deck's room, then photographs it.

blender -b --factory-startup --python demos/tern/art/star/room.py -- views|planes|walls|props [name ...]
"""
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy
from mathutils import Matrix, Vector

import kit
import plan as K
import props
import shop as S
from shop import MADE, box, disc, gather, link, pipe, plate, screw, slab

FLAT = Matrix.Rotation(math.radians(-90), 4, "X")
OVER = Matrix.Rotation(math.radians(90), 4, "X")
OPEN = [(x, y) for y, row in enumerate(K.MAP) for x, c in enumerate(row) if c in ".◥"]


def stood(at, way, up=0.0):
    """Where a wall goes: its left end, and the way it runs."""
    right = Vector((*way, 0))
    into = Vector((-way[1], way[0], 0))
    return Matrix.Translation((*at, up)) @ Matrix((right, into, (0, 0, 1))).transposed().to_4x4()


def floor_slab(treaded):
    """One square of floor, its top at 0, modelled as a wall and laid down."""
    box(0, 1, 0, 1, 0.02, 0.05, "black", 0)
    name = "tread" if treaded else "slab"
    box(0.007, 0.993, 0.007, 0.993, 0.0, 0.03, name, 0.007)
    for x in (0.055, 0.945):
        for z in (0.055, 0.945):
            disc(x, z, 0.021, -0.001, 0.01, "dark", 0.0, 20)
            disc(x, z, 0.015, -0.003, 0.01, "steel", 0.002, 20)
    if treaded:
        many = 13
        for i in range(many):
            for j in range(many):
                x, z = 0.12 + i * 0.76 / (many - 1), 0.12 + j * 0.76 / (many - 1)
                o = box(-0.0235, 0.0235, -0.0055, 0.0055, -0.0045, 0.004, name, 0.003)
                o.matrix_world = Matrix.Translation((x, 0, z)) @ Matrix.Rotation(math.radians(45 if (i + j) % 2 else -45), 4, "Y")


def ceiling_slab():
    box(0, 1, 0, 1, 0.045, 0.06, "black", 0)
    for x0, x1, z0, z1 in ((0, 0.5, 0, 1), (0.5, 1, 0, 0.5), (0.5, 1, 0.5, 1)):
        plate(x0 + 0.008, x1 - 0.008, z0 + 0.008, z1 - 0.008, 0.0, 0.05, "ceiling", 0.045, 0.010)
        for x in (x0 + 0.06, x1 - 0.06):
            for z in (z0 + 0.055, z1 - 0.055):
                screw(x, z, 0.017, 0.0, x * 9)


def floors():
    kinds = [gather(f"floor{i}", floor_slab, i == 1) for i in (0, 1)]
    treaded = {(3, 3), (4, 3), (3, 4), (8, 2), (9, 2), (9, 3), (6, 6), (7, 6), (1, 1), (10, 1), (5, 8), (4, 9), (8, 5), (5, 1), (6, 1), (3, 8), (2, 10)}
    left, foot, right, top = K.GALLERY
    for x, y in OPEN:
        up = K.RAISED if left <= x < right and foot <= y < top else 0
        turn = Matrix.Translation((0.5, 0.5, 0)) @ Matrix.Rotation(math.radians(90 * ((x * 7 + y * 3) % 4)), 4, "Z") @ Matrix.Translation((-0.5, -0.5, 0))
        link(kinds[(x, y) in treaded], Matrix.Translation((x, y, up)) @ turn @ FLAT).name = "floor"


def ceilings():
    piece = gather("ceiling", ceiling_slab)
    for x, y in OPEN:
        link(piece, Matrix.Translation((x, y + 1, K.ROOF)) @ Matrix.Translation((0, 0, 0)) @ OVER).name = "ceiling"
    before = set(bpy.context.scene.objects)
    end = lambda y: min(11, 15.88 - y)
    for y in (4, 8):
        o = box(1, end(y), y - 0.09, y + 0.09, -0.075, 0.0, "iron", 0.012)
        o.matrix_world = Matrix.Translation((0, 0, K.ROOF)) @ Matrix.Rotation(math.radians(90), 4, "X") @ Matrix.Diagonal((1, 1, -1, 1))
    for y in (4, 8):
        pipe([(1, y - 0.16, K.ROOF - 0.045), (end(y), y - 0.16, K.ROOF - 0.045)], 0.036)
    pipe([(4.5, 3.84, K.ROOF - 0.045), (4.5, 7.84, K.ROOF - 0.045)], 0.030)
    pipe([(1.0, 1.5, K.ROOF - 0.045), (8.5, 1.5, K.ROOF - 0.045), (8.5, 3.84, K.ROOF - 0.045)], 0.030)
    for o in set(bpy.context.scene.objects) - before:
        o.name = "ceiling"


def steps():
    x0, y0, x1, y1 = K.STAIRS
    deep, rise = (y1 - y0) / K.STEPS, K.RAISED / K.STEPS
    for i in range(K.STEPS):
        top, near = (i + 1) * rise, y0 + i * deep
        place = Matrix.Translation((x0, near, 0))
        made = [box(0, x1 - x0, 0, top - 0.036, 0.018, 0.4, "dark", 0.004), box(0, x1 - x0, top - 0.036, top, 0.0, deep + 0.03, "gunmetal", 0.006), pipe([(0, 0.006, top - 0.014), (x1 - x0, 0.006, top - 0.014)], 0.014)]
        for k in range(2):
            made.append(plate(k + 0.08, k + 0.92, top - 0.135, top - 0.050, 0.010, 0.05, "iron", 0.02, 0.005))
        bpy.context.view_layer.update()
        for o in made:
            o.matrix_world = place @ o.matrix_world
            o.name = "steps"


def flight():
    """The open side of the stairs, seen from the east: its foot is at the right end's far side."""
    x0, y0, x1, y1 = K.STAIRS
    long = y1 - y0
    line = [(0, 0), (long, 0), (long, 1.0), (long - 0.02, 1.02)]
    slab([(0, 0), (0.22, 0), (long, 0), (long, 1.03), (long - 0.10, 1.03), (0, 0.20)], 0.0, 0.05, "iron", 0.012)
    slab([(0.62, 0.05), (long - 0.06, 0.05), (long - 0.06, 0.80)], -0.010, 0.02, "dark", 0.010)
    pipe([(0.0, 0.0, 0.205), (long - 0.10, 0.0, 1.035), (long, 0.0, 1.035)], 0.016, bend=0.03)
    for i in range(4):
        x = 0.36 + i * 0.68
        z = 0.20 + (x / (long - 0.1)) * 0.83 - 0.17
        plate(x - 0.052, x + 0.052, z - 0.050, z + 0.050, -0.014, 0.02, "steel", 0.014, 0.004)
        box(x - 0.034, x + 0.034, z - 0.032, z + 0.032, -0.019, 0.0, "amber", 0.004)


def handrail(posts):
    x0, y0, x1, y1 = K.STAIRS
    at = x1 - 0.03
    for up in (0.40, 0.21):
        pipe([(at, y0 + 0.05, 0.12 + up), (at, y1, K.RAISED + up)], 0.021 if up > 0.3 else 0.013, bend=0.02)
    for i in range(posts):
        t = (i + 0.10) / (posts - 0.6)
        y, z = y0 + 0.05 + t * (y1 - y0), 0.12 + t * (K.RAISED - 0.12)
        pipe([(at, y, z - 0.10), (at, y, z + 0.40)], 0.016)


def sky(strength):
    """The planet and the stars, as they look from anywhere: far away. They light the room more than they show."""
    n = bpy.context.scene.world.node_tree
    N, L = n.nodes, n.links
    N.clear()
    heading, up = (math.radians(a) for a in K.PLANET_AT)
    ahead = Vector((math.sin(heading) * math.cos(up), math.cos(heading) * math.cos(up), math.sin(up)))
    right = Vector((math.cos(heading), -math.sin(heading), 0))
    top = right.cross(ahead)
    where = N.new("ShaderNodeTexCoord").outputs["Generated"]

    def dot(v):
        d = N.new("ShaderNodeVectorMath")
        d.operation = "DOT_PRODUCT"
        d.inputs[1].default_value = v
        L.new(where, d.inputs[0])
        return d.outputs["Value"]

    def calc(how, *values):
        m = N.new("ShaderNodeMath")
        m.operation = how
        for i, v in enumerate(values):
            if isinstance(v, (int, float)):
                m.inputs[i].default_value = v
            else:
                L.new(v, m.inputs[i])
        return m.outputs[0]

    a, r, t = dot(ahead), dot(right), dot(top)
    off = calc("ARCCOSINE", a)
    side = calc("SQRT", calc("ADD", calc("MULTIPLY", r, r), calc("ADD", calc("MULTIPLY", t, t), 1e-9)))
    far = calc("DIVIDE", calc("DIVIDE", off, math.radians(K.SKY_REACH) * 2), side)
    xyz = N.new("ShaderNodeCombineXYZ")
    L.new(calc("MULTIPLY_ADD", r, far, 0.5), xyz.inputs[0])
    L.new(calc("MULTIPLY_ADD", t, far, 0.5), xyz.inputs[1])
    image = N.new("ShaderNodeTexImage")
    image.image = bpy.data.images.load(str(K.RAW / "planet.png"))
    image.extension = "CLIP"
    L.new(xyz.outputs[0], image.inputs[0])
    far_off = N.new("ShaderNodeTexEnvironment")
    far_off.image = bpy.data.images.load(str(K.RAW / "stars.png"))
    L.new(where, far_off.inputs[0])
    both = N.new("ShaderNodeMix")
    both.data_type, both.blend_type = "RGBA", "ADD"
    both.inputs[0].default_value = 1
    L.new(image.outputs[0], both.inputs[6])
    brighter = N.new("ShaderNodeVectorMath")
    brighter.operation = "SCALE"
    brighter.inputs["Scale"].default_value = 3.5
    L.new(far_off.outputs[0], brighter.inputs[0])
    L.new(brighter.outputs[0], both.inputs[7])
    path = N.new("ShaderNodeLightPath")
    seen = N.new("ShaderNodeMapRange")
    L.new(path.outputs["Is Camera Ray"], seen.inputs["Value"])
    seen.inputs["To Min"].default_value, seen.inputs["To Max"].default_value = strength, 0.92
    shine = N.new("ShaderNodeBackground")
    L.new(both.outputs[2], shine.inputs[0])
    L.new(seen.outputs[0], shine.inputs[1])
    L.new(shine.outputs[0], N.new("ShaderNodeOutputWorld").inputs[0])


def shell():
    """Keeps the light outside from coming in at the joints."""
    for z0, z1 in ((-0.2, -0.055), (K.ROOF + 0.062, K.ROOF + 0.2)):
        o = slab([(0.5, 0.5), (11.4, 0.5), (11.4, 4.95), (4.95, 11.4), (0.5, 11.4)], -z1, -z0, "black", 0)
        o.matrix_world = OVER.inverted() @ Matrix.Diagonal((1, 1, 1, 1)) @ o.matrix_world
    for x, y in K.WINDOW:
        off = 0.10
        S.round_((x + off * (0.42 if x == 5 else 0.95), y + off * (0.95 if x == 5 else 0.42), 0), (0, 0, 1), 0.092, 0.092, K.ROOF, "dark", 24)


def lamps():
    piece = gather("lamp", props.lamp)
    for x, y, z in K.LAMPS:
        link(piece, Matrix.Translation((x, y, z))).name = "lamp"
        data = bpy.data.lights.new("lamp", "SPOT")
        data.energy, data.color, data.shadow_soft_size, data.spot_size, data.spot_blend = 105, (1.0, 0.63, 0.32), 0.16, math.radians(168), 0.8
        o = bpy.data.objects.new("lamplight", data)
        o.location = (x, y, z - 0.24)
        bpy.context.scene.collection.objects.link(o)
        data = bpy.data.lights.new("halo", "POINT")
        data.energy, data.color, data.shadow_soft_size = 9, (1.0, 0.62, 0.30), 0.05
        o = bpy.data.objects.new("lamplight", data)
        o.location = (x, y, z - 0.26)
        bpy.context.scene.collection.objects.link(o)


def daylight():
    """What the planet throws through the window, low enough to reach far over the floor."""
    data = bpy.data.lights.new("day", "SUN")
    data.energy, data.color, data.angle = 5.2, (0.46, 0.70, 1.0), math.radians(5)
    o = bpy.data.objects.new("day", data)
    heading, down = math.radians(K.PLANET_AT[0] + 180 + 6), math.radians(25)
    way = Vector((math.sin(heading) * math.cos(down), math.cos(heading) * math.cos(down), -math.sin(down)))
    o.rotation_euler = way.to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(o)


def wall_light(at, way, colour, watts, out, up, size=0.06):
    into = Vector((-way[1], way[0], 0))
    p = Vector((*at, 0)) + Vector((*way, 0)) * 0.5 - into * out
    data = bpy.data.lights.new("wall", "POINT")
    data.energy, data.color, data.shadow_soft_size = watts, colour, size
    o = bpy.data.objects.new("lamplight", data)
    o.location = (p.x, p.y, up)
    bpy.context.scene.collection.objects.link(o)


def build(with_props=True):
    parts = {name: gather(name, f) for name, f in kit.PARTS.items()}
    for name, at, way, long in K.faces():
        link(parts[name], stood(at, way, 0)).name = f"wall-{name}"
        if name == "ribbed":
            wall_light(at, way, (1.0, 0.62, 0.30), 8.0, 0.22, 1.64)
        if name == "door":
            wall_light(at, way, (0.18, 1.0, 0.32), 0.9, 0.13, 1.835, 0.04)
    for at, way in K.ledges():
        link(parts["ledge"], stood(at, way, 0)).name = "wall-ledge"
        link(parts["railing"], stood(at, way, K.RAISED)).name = "wall-railing"
    floors()
    ceilings()
    steps()
    x0, y0, x1, y1 = K.STAIRS
    link(gather("flight", flight), stood((x1, y0), (0, 1), 0)).name = "flight"
    link(gather("handrail", handrail, 5)).name = "handrail"
    if with_props:
        made = {name: gather(name, f) for name, f in props.PROPS.items() if name != "lamp"}
        turned = lambda at, degrees, up=0.0: Matrix.Translation((*at, up)) @ Matrix.Rotation(math.radians(degrees), 4, "Z")
        for at in K.PEDESTALS:
            link(made["pedestal"], turned(at, -45)).name = "prop"
        for at in K.BENCHES:
            link(made["bench"], turned(at, -45)).name = "prop"
        link(made["telescope"], turned(K.TELESCOPE, -62, K.RAISED)).name = "prop"
        link(made["mug"], turned(K.MUG[:2], 40, K.MUG[2]) @ Matrix.Rotation(math.radians(24), 4, "Y") @ Matrix.Rotation(math.radians(16), 4, "X")).name = "prop"
    shell()
    sky(6.0)
    lamps()
    daylight()


def eye(cam, x, y, heading, up, wide=1.0):
    """The engine's camera: level, and 90 degrees from side to side."""
    a = math.radians(heading)
    ahead, right = Vector((math.sin(a), math.cos(a), 0)), Vector((math.cos(a), -math.sin(a), 0))
    cam.data.type, cam.data.lens = "PERSP", K.SENSOR * 0.5 / wide
    cam.matrix_world = Matrix.Translation((x, y, up)) @ Matrix((right, (0, 0, 1), -ahead)).transposed().to_4x4()


def views(names):
    scene = S.fresh(400)
    scene.view_settings.exposure = K.EXPOSURE
    build()
    scene.render.film_transparent = False
    for name, x, y, heading, up in K.VIEWS:
        if names and name not in names:
            continue
        eye(scene.camera, x, y, heading, up + K.EYE)
        S.shoot(K.RAW / f"view-{name}.png", K.SCREEN * 2, K.SCREEN * 2)


def only(wanted):
    """Hides everything else from the camera. It still gives light and shadow."""
    for o in bpy.context.scene.objects:
        o.visible_camera = o.name.split(".")[0] in wanted


def lit_room(samples):
    scene = S.fresh(samples)
    scene.view_settings.exposure = K.EXPOSURE
    build()
    scene.render.film_transparent = True
    scene.render.image_settings.color_mode = "RGBA"
    return scene


def flat(cam, middle, right, up, size):
    ahead = Vector(up).cross(Vector(right))
    cam.data.type, cam.data.ortho_scale, cam.data.shift_x, cam.data.shift_y = "ORTHO", size, 0, 0
    cam.matrix_world = Matrix.Translation(Vector(middle) - ahead * 0.9) @ Matrix((right, up, -ahead)).transposed().to_4x4()


def planes(names):
    """The floors from above and the ceiling from below, west to the left and south at the foot."""
    scene = lit_room(400)
    for name in ("slab", "tread"):
        # From straight above, polished steel shows only the dark ceiling. A duller one keeps the light that falls on it.
        shader = MADE[name].node_tree.nodes["Principled BSDF"]
        for key, value in (("Metallic", 0.0), ("Roughness", 0.6)):
            for link_ in list(shader.inputs[key].links):
                MADE[name].node_tree.links.remove(link_)
            shader.inputs[key].default_value = value
    wide = 1200
    for o in scene.objects:
        if o.name.startswith("floor") and o.location.z > 0.5:
            o.name = "upstairs"
    for name, keep, up in (("floor", "floor", 0.0), ("raised", "upstairs", K.RAISED), ("ceiling", "ceiling", K.ROOF)):
        if names and name not in names:
            continue
        only((keep,))
        flat(scene.camera, (6, 6, up), (1, 0, 0), (0, 1, 0), 12)
        if name == "ceiling":
            scene.camera.matrix_world = Matrix.Translation((6, 6, up - 0.9)) @ Matrix(((1, 0, 0), (0, -1, 0), (0, 0, -1))).to_4x4()
        S.shoot(K.RAW / f"plane-{name}.png", wide, wide)


def walls(names):
    """Each piece of wall as it is lit where it stands, seen straight on. Only its colours are wanted, so it is small."""
    scene = lit_room(128)
    alone = {}
    for o in scene.objects:
        alone.setdefault(o.name.split(".")[0], []).append(o)
    kinds = {"flight": ("flight", "handrail", "steps")}
    share, many = (int(n) for n in names) if names else (0, 1)
    for i, (name, at, way, long, foot) in enumerate(K.runs()):
        if i % many != share:
            continue
        tall = K.HEIGHTS[name]
        base = foot + K.FOOT.get(name, 0)
        middle = Vector((*at, 0)) + Vector((*way, 0)) * long / 2
        only(kinds.get(name, (f"wall-{name}",)))
        flat(scene.camera, (middle.x, middle.y, base + tall / 2), (*way, 0), (0, 0, 1), long)
        scene.camera.data.clip_end = 1.35
        S.shoot(K.RAW / f"lit-{i:02d}.png", round(48 * long), round(48 * tall))


def props_(names):
    """What stands about, from all the sides it is seen from, in the light where it stands."""
    scene = lit_room(200)
    here = [o for o in scene.objects if o.name.split(".")[0] in ("prop", "lamp")]
    for name, (at, up, far, turns, tall, wide) in K.SHOTS.items():
        if names and name not in names:
            continue
        near = min(here, key=lambda o: (o.matrix_world.translation - Vector((*at[:2], up))).length)
        for o in scene.objects:
            o.visible_camera = o == near
        for i, degrees in enumerate(turns):
            a = math.radians(degrees)
            stand = Vector((at[0] - math.sin(a) * far, at[1] - math.cos(a) * far, 0))
            eye(scene.camera, stand.x, stand.y, degrees, up + K.EYE - (1.0 if name == "telescope" and i % 2 else 0), wide / far / 2)
            cam = scene.camera.data
            foot = scene.camera.location.z
            cam.shift_y = ((up + K.LOW.get(name, 0) + tall / 2 - foot) / far) / (wide / far)
            S.shoot(K.RAW / f"prop-{name}-{i:02d}.png", 384, round(384 * tall / wide))
            cam.shift_y = 0


if __name__ == "__main__":
    what, *names = sys.argv[sys.argv.index("--") + 1:]
    K.RAW.mkdir(parents=True, exist_ok=True)
    {"views": views, "planes": planes, "walls": walls, "props": props_}[what](names)
