"""A rigged body in mechanic.glb, for the figure that the liquid metal takes. Built with the front towards -y."""
from pathlib import Path

import bpy
from mathutils import Matrix

TALL = 1.76
# Of a stride's frames in the file, which start it over at the last.
STRIDE = 24.8


def body(clip, frame, scale, lift):
    """The body as it is in one frame of a clip, as a plain mesh, so many units to a metre."""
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
    skin = max((o for o in new if o.type == "MESH"), key=lambda o: len(o.data.vertices))
    posed = skin.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = bpy.data.meshes.new_from_object(posed)
    mesh.transform(size @ posed.matrix_world)
    for o in new:
        bpy.data.objects.remove(o)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("mechanic", mesh))
