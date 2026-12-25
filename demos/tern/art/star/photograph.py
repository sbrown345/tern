"""Photographs each part of the walls at every slant in even light, as MJ Kitbash's art/parts.py does, and once straight on.

blender -b --factory-startup --python demos/tern/art/star/photograph.py -- [part ...]
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy
from mathutils import Matrix, Vector

import kit
import plan as K
import room
import shop as S


def even_light():
    """From above and in front, as from lamps in a ceiling, with enough all round to shine in the copper."""
    scene = bpy.context.scene
    n = scene.world.node_tree
    N, L = n.nodes, n.links
    ramp = N.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[0].color = 0.30, (0.16, 0.16, 0.17, 1)
    ramp.color_ramp.elements[1].position, ramp.color_ramp.elements[1].color = 0.95, (1.5, 1.5, 1.5, 1)
    split = N.new("ShaderNodeSeparateXYZ")
    half = N.new("ShaderNodeMapRange")
    half.inputs["From Min"].default_value = -1
    L.new(N.new("ShaderNodeTexCoord").outputs["Generated"], split.inputs[0])
    L.new(split.outputs["Z"], half.inputs["Value"])
    L.new(half.outputs[0], ramp.inputs[0])
    L.new(ramp.outputs[0], N["Background"].inputs[0])
    N["Background"].inputs[1].default_value = 0.85
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy, sun.angle, sun.color = 3.1, 0.35, (1, 0.985, 0.96)
    o = bpy.data.objects.new("sun", sun)
    o.rotation_euler = Vector((0.10, 1, -1.15)).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(o)


def flight():
    """The whole side of the stairs with its handrail, turned to stand as a wall."""
    room.flight()
    before = set(bpy.context.scene.objects)
    room.handrail(5)
    room.steps()
    bpy.context.view_layer.update()
    x0, y0, x1, y1 = K.STAIRS
    back = Matrix.Rotation(math.radians(-90), 4, "Z") @ Matrix.Translation((-x1, -y0, 0))
    for o in set(bpy.context.scene.objects) - before:
        o.matrix_world = back @ o.matrix_world


def model(part):
    build = lambda name: flight() if name == "flight" else kit.PARTS[name]()
    wide = K.WIDTHS.get(part, 1.0)
    S.link(S.gather(part, build, part))
    left, right = K.BESIDE.get(part, (part, part))
    for name, at in ((left, -1), (right, 1)):
        for one in name.split("+") if name else ():
            S.link(S.gather(one, build, one), Matrix.Translation((-K.WIDTHS.get(one, 1.0) if at < 0 else wide, 0, 0)))


def photograph(scene, part, slant, path):
    """Frames the wall so that its right edge is `slant` times farther than its left one. The picture holds all that a level line through it needs."""
    f = K.framing(part, slant)
    ahead, right = Vector((f["turn"], f["across"], 0)), Vector((f["across"], -f["turn"], 0))
    cam = scene.camera
    cam.matrix_world = Matrix.Translation(Vector((K.WIDTHS.get(part, 1.0) / 2, 0, K.EYE)) - ahead * f["depth"]) @ Matrix((right, (0, 0, 1), -ahead)).transposed().to_4x4()
    high, low, span = f["high"], f["low"], f["right"] - f["left"]
    lens = cam.data
    lens.type, lens.lens, lens.clip_start = "PERSP", K.SENSOR / span, 0.01
    lens.shift_x, lens.shift_y = (f["left"] + f["right"]) / 2 / span, (high + low) / 2 / span
    r = scene.render
    columns = K.SIZES[0] * K.OVER
    rows = max(8, round((high - low) * f["near"] * K.ROWS_PER_SQUARE[0] * K.OVER))
    aspect = (high - low) * columns / (rows * span)
    r.pixel_aspect_x, r.pixel_aspect_y = max(1, 1 / aspect), max(1, aspect)
    S.shoot(path, columns, rows)


if __name__ == "__main__":
    K.RAW.mkdir(parents=True, exist_ok=True)
    asked = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for part in asked or K.HEIGHTS:
        scene = S.fresh(64)
        even_light()
        model(part)
        scene.render.film_transparent = True
        scene.render.image_settings.color_mode = "RGBA"
        for i, slant in enumerate(K.SLANTS):
            photograph(scene, part, slant, K.RAW / f"part-{part}-{i:02d}.png")
        scene.render.pixel_aspect_x = scene.render.pixel_aspect_y = 1
        wide, tall = K.WIDTHS.get(part, 1.0), K.HEIGHTS[part]
        room.flat(scene.camera, (wide / 2, 0, K.FOOT.get(part, 0) + tall / 2), (1, 0, 0), (0, 0, 1), wide)
        S.shoot(K.RAW / f"even-{part}.png", round(48 * wide), round(48 * tall))
