"""The mechanic, a rigged body in mechanic.glb. Built with the front towards -y. What `MODELS` in plan.py says of them has to fit."""
from pathlib import Path

import bpy
from mathutils import Matrix

import plan as K

TALL, EYES = 1.76, 1.64
# Of a stride's frames in the file, which start it over at the last.
STRIDE, STEPS = 24.8, 6


def body(clip, frame, scale, lift):
    """The mechanic as they are in one frame of a clip, as a plain mesh, so many units to a metre."""
    before = {*bpy.data.objects}
    bpy.ops.import_scene.gltf(filepath=str(Path(__file__).with_name("mechanic.glb")))
    new = {*bpy.data.objects} - before
    rig = next(o for o in new if o.type == "ARMATURE")
    for track in rig.animation_data.nla_tracks:
        track.mute = True
    rig.animation_data.action = bpy.data.actions[clip]
    rig.animation_data.action_slot = bpy.data.actions[clip].slots[0]
    bpy.context.scene.frame_set(int(frame), subframe=frame % 1)
    skin = max((o for o in new if o.type == "MESH"), key=lambda o: len(o.data.vertices))
    posed = skin.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = bpy.data.meshes.new_from_object(posed)
    mesh.transform(Matrix.Translation((0, 0, lift)) @ Matrix.Scale(scale, 4) @ posed.matrix_world)
    for o in new:
        bpy.data.objects.remove(o)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("mechanic", mesh))


def mechanic(pose):
    """The player as a level opens, who is only ever seen from behind. Their eyes are at 0, 0, 0, and their feet on the floor."""
    scale = K.EYE / K.MODELS["mechanic"]["scale"] / EYES
    body("kneel", 58, scale, -EYES * scale)


def person(pose):
    """The player on the cameras' screens, two units high: standing, then a stride."""
    body(*(("walk", (pose - 1) * STRIDE / STEPS) if pose else ("kneel", 58)), 2 / TALL, -1)


BUILDS = {"mechanic": mechanic, "you": person}
