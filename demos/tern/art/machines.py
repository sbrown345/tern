"""The mechanic, a rigged body in mechanic.glb. Built with the front towards -y. What `MODELS` in plan.py says of them has to fit."""
import math
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

import plan as K

TALL, EYES = 1.76, 1.64
# Of a stride's frames in the file, which start it over at the last.
STRIDE, STEPS = 24.8, 6
# In metres from the top of the back, with the front towards -y: the gun's middle, and where each wrist goes for it. Then how long one of the gun's units is.
GUN, WRISTS, GUN_UNIT = (-0.08, -0.33, -0.30), {"RightForeArm": (-0.17, -0.20, -0.27), "LeftForeArm": (0.03, -0.41, -0.29)}, 0.30


def hold(rig):
    """Bends both arms to the gun. Returns that and where it goes."""
    back = rig.matrix_world @ rig.pose.bones["Spine"].tail
    for bone, at in WRISTS.items():
        wrist = bpy.data.objects.new(bone, None)
        bpy.context.scene.collection.objects.link(wrist)
        wrist.location = back + Vector(at)
        bend = rig.pose.bones[bone].constraints.new("IK")
        bend.target, bend.chain_count = wrist, 2
    with bpy.data.libraries.load(str(K.OUT / "raw" / "gun.blend")) as (_, wanted):
        wanted.objects = ["gun"]
    gun = wanted.objects[0]
    bpy.context.scene.collection.objects.link(gun)
    return gun, Matrix.Translation(back + Vector(GUN)) @ Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Scale(GUN_UNIT, 4)


def body(clip, frame, scale, lift, armed=True):
    """The mechanic as they are in one frame of a clip, as a plain mesh, so many units to a metre. The gun is from star/gun.py."""
    before = {*bpy.data.objects}
    bpy.ops.import_scene.gltf(filepath=str(Path(__file__).with_name("mechanic.glb")))
    new = {*bpy.data.objects} - before
    rig = next(o for o in new if o.type == "ARMATURE")
    for track in rig.animation_data.nla_tracks:
        track.mute = True
    rig.animation_data.action = bpy.data.actions[clip]
    rig.animation_data.action_slot = bpy.data.actions[clip].slots[0]
    bpy.context.scene.frame_set(int(frame), subframe=frame % 1)
    bpy.context.view_layer.update()
    hips = rig.matrix_world @ rig.pose.bones["Hips"].head
    size = Matrix.Translation((0, 0, lift)) @ Matrix.Scale(scale, 4) @ Matrix.Translation((-hips.x, -hips.y, 0))
    if armed:
        gun, at = hold(rig)
        gun.matrix_world = size @ at
    skin = max((o for o in new if o.type == "MESH"), key=lambda o: len(o.data.vertices))
    posed = skin.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = bpy.data.meshes.new_from_object(posed)
    mesh.transform(size @ posed.matrix_world)
    for o in new:
        bpy.data.objects.remove(o)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("mechanic", mesh))


def mechanic(pose, armed=False):
    """The player as a level opens, who is only ever seen from behind. Their eyes are at 0, 0, 0, and their feet on the floor."""
    scale = K.EYE / K.MODELS["mechanic"]["scale"] / EYES
    body("kneel", 58, scale, -EYES * scale, armed)


def person(pose):
    """The player on the cameras' screens, two units high: standing, then a stride."""
    body(*(("walk", (pose - 1) * STRIDE / STEPS) if pose else ("kneel", 58)), 2 / TALL, -1)


BUILDS = {"mechanic": mechanic, "armed": lambda pose: mechanic(pose, True), "you": person}
