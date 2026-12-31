"""Gathers chosen Mixamo clips on one skeleton, for art/characters/clip_player.gd to read.

    blender -b --factory-startup -P mixamo_arena.py -- FOLDER OUT.glb

FOLDER holds the unpacked "Great Sword Pack" (with its X Bot.fbx). Neither it nor OUT.glb belong in the
public repository. The character's mesh is left out: one unseen triangle keeps the skeleton a skeleton.
"""

import os
import sys

import bpy

CLIPS = {
    "great sword slash": "GS_Chop",
    "great sword slash (3)": "GS_Sweep",
    "great sword jump attack": "GS_Jump",
    "great sword high spin attack": "GS_Spin",
}


def main():
    folder, out = sys.argv[sys.argv.index("--") + 1:]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 30
    bpy.ops.import_scene.fbx(filepath=os.path.join(folder, "X Bot.fbx"))
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    for obj in [o for o in bpy.data.objects if o.type == "MESH"]:
        bpy.data.objects.remove(obj, do_unlink=True)
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)
    mesh = bpy.data.meshes.new("stub")
    mesh.from_pydata([(0, 0, 0), (0.1, 0, 0), (0, 0.1, 0)], [], [(0, 1, 2)])
    stub = bpy.data.objects.new("stub", mesh)
    bpy.context.scene.collection.objects.link(stub)
    stub.parent = rig
    stub.modifiers.new("rig", "ARMATURE").object = rig
    stub.vertex_groups.new(name="mixamorig:Hips").add([0, 1, 2], 1.0, "REPLACE")

    data = rig.animation_data or rig.animation_data_create()
    for stem, name in CLIPS.items():
        objects = set(bpy.data.objects)
        actions = set(bpy.data.actions)
        bpy.ops.import_scene.fbx(filepath=os.path.join(folder, stem + ".fbx"))
        action = next(a for a in bpy.data.actions if a not in actions)
        action.name = name
        for obj in [o for o in bpy.data.objects if o not in objects]:
            bpy.data.objects.remove(obj, do_unlink=True)
        track = data.nla_tracks.new()
        track.name = name
        strip = track.strips.new(name, int(action.frame_range[0]), action)
        if action.slots:
            strip.action_slot = action.slots[0]
    data.action = None
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animation_mode="NLA_TRACKS",
                              export_force_sampling=True)
    print("CLIPS", list(CLIPS.values()))


main()
