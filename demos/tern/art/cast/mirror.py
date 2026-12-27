"""Photographs the liquid metal as directions: each pixel is where the light that it mirrors comes from, as the camera sees it.

blender -b --factory-startup --python demos/tern/art/cast/mirror.py
"""
import math
import sys
from pathlib import Path

import bpy

sys.path[:0] = [str(Path(__file__).resolve().parent), str(Path(__file__).resolve().parents[1])]
import render
import silver
import silver_sheets as S

FINER = 4
OUT = silver.RAW.parent / "mirror"


def directions():
    m = bpy.data.materials.new("directions")
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    n.clear()
    out, light, geo = n.new("ShaderNodeOutputMaterial"), n.new("ShaderNodeEmission"), n.new("ShaderNodeNewGeometry")
    back, bounce, turn = n.new("ShaderNodeVectorMath"), n.new("ShaderNodeVectorMath"), n.new("ShaderNodeVectorTransform")
    back.operation, bounce.operation = "SCALE", "REFLECT"
    back.inputs["Scale"].default_value = -1
    turn.vector_type, turn.convert_from, turn.convert_to = "VECTOR", "WORLD", "CAMERA"
    l.new(geo.outputs["Incoming"], back.inputs[0])
    l.new(back.outputs[0], bounce.inputs[0])
    l.new(geo.outputs["Normal"], bounce.inputs[1])
    l.new(bounce.outputs[0], turn.inputs["Vector"])
    l.new(turn.outputs[0], light.inputs["Color"])
    l.new(light.outputs[0], out.inputs[0])
    return m


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    scene, cam = render.studio()
    for o in [o for o in scene.objects if o.type == "LIGHT"]:
        bpy.data.objects.remove(o)
    # One ray through the middle of each pixel, as the average of two directions is neither. The sheet averages the colours that they see.
    scene.cycles.samples, scene.cycles.use_denoising = 1, False
    scene.cycles.pixel_filter_type, scene.cycles.filter_width = "BOX", 0.01
    scene.view_settings.view_transform = "Raw"
    shot = scene.render.image_settings
    shot.file_format, shot.color_mode, shot.color_depth = "OPEN_EXR", "RGBA", "32"
    metal = directions()
    cam.data.sensor_width = 36
    for pose, views in S.POSES.items():
        o = silver.build(pose, metal)
        silver.aim(cam, pose[0])
        scene.render.resolution_x = scene.render.resolution_y = FINER * round(S.frame(pose[0]) * S.GRAIN)
        for v in views:
            o.rotation_euler.z = -math.radians(v)
            scene.render.filepath = str(OUT / f"{pose[0]}{pose[1]}-{v:g}.exr")
            bpy.ops.render.render(write_still=True)
        bpy.data.objects.remove(o)


main()
