"""The werewolf's own arms for the eyes of the one who plays it, cut out of horror/models/kurt.glb.

    blender -b -P tools/models/horror_wolf_arms.py -- horror/models/kurt.glb horror/models/kurt_kollar.glb

Each arm has its origin at the elbow and reaches forward with the palm down, and keeps its finger bones.
"""
import sys

import bmesh
import bpy
import numpy
from mathutils import Matrix, Vector

source, out = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=source)
bpy.context.view_layer.update()
rig = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.find_armature() == rig]
for side, name in [("L", "arm_left"), ("R", "arm_right")]:
    wanted = {"forearm_" + side, "hand_" + side, "upper_arm_" + side, "fore2_" + side, "fore3_" + side}
    # The witch's arm keeps the joints it stretches at.
    long = {n + side for n in ("fore2_", "fore3_", "hand_")} if rig.data.bones.get("fore2_" + side) else set()
    elbow = rig.matrix_world @ rig.data.bones["forearm_" + side].head_local
    wrist = rig.matrix_world @ rig.data.bones["hand_" + side].head_local
    made = []
    for body in meshes:
        piece = body.copy()
        piece.data = body.data.copy()
        bpy.context.scene.collection.objects.link(piece)
        names = {g.index: g.name for g in piece.vertex_groups}
        world = body.matrix_world.copy()
        mesh = bmesh.new()
        mesh.from_mesh(piece.data)
        deform = mesh.verts.layers.deform.verify()
        mesh.transform(world)
        length = (wrist - elbow).length
        along = (wrist - elbow).normalized()
        gone = [v for v in mesh.verts
                if sum(w for g, w in v[deform].items() if names[g] in wanted or names[g].startswith("finger")) < 0.55
                # A little of the upper arm stays, so that the cut is never in sight.
                or (v.co - elbow).dot(along) < -length * 0.7]
        bmesh.ops.delete(mesh, geom=gone, context="VERTS")
        if not mesh.verts:
            bpy.data.objects.remove(piece)
            continue
        mesh.to_mesh(piece.data)
        mesh.free()
        piece.parent = None
        piece.modifiers.clear()
        piece.matrix_world = Matrix.Identity(4)
        made.append(piece)
    points = numpy.array([v.co for p in made for v in p.data.vertices if (v.co - wrist).dot(wrist - elbow) > 0])
    values, vectors = numpy.linalg.eigh(numpy.cov((points - points.mean(axis=0)).T))
    flat = Vector(vectors[:, 0])
    forward = (Vector(points.mean(axis=0)) - elbow).normalized()
    up = (flat - forward * flat.dot(forward)).normalized()
    if up.z < 0:
        up = -up
    frame = Matrix((forward.cross(up), forward, up)).transposed()
    moving = frame.inverted().to_4x4() @ Matrix.Translation(-elbow)
    bpy.ops.object.select_all(action="DESELECT")
    for piece in made:
        piece.data.transform(moving)
        # Only the fingers move; all the rest of the arm goes with one bone.
        fingers = {g.index: g.name[:-2] for g in piece.vertex_groups
                   if g.name.startswith("finger") and g.name.endswith("_" + side) or g.name in long}
        kept = []
        for v in piece.data.vertices:
            own = [(fingers[g.group], g.weight) for g in v.groups if g.group in fingers]
            kept.append(own)
        piece.vertex_groups.clear()
        groups = {}
        for v, own in zip(piece.data.vertices, kept):
            rest = max(1.0 - sum(w for _, w in own), 0.0)
            for bone, weight in own + [("arm", rest)]:
                if weight > 0.0:
                    groups.get(bone) or groups.setdefault(bone, piece.vertex_groups.new(name=bone))
                    groups[bone].add([v.index], weight, "REPLACE")
        piece.select_set(True)
    bpy.context.view_layer.objects.active = made[0]
    bpy.ops.object.join()
    made[0].name = name
    # A skeleton of its own: the arm, and the finger joints where they were.
    data = bpy.data.armatures.new(name + "_rig")
    skeleton = bpy.data.objects.new(name + "_rig", data)
    bpy.context.scene.collection.objects.link(skeleton)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = skeleton
    skeleton.select_set(True)
    joints = []
    for bone in rig.data.bones:
        if bone.name.startswith("finger") and bone.name.endswith("_" + side) or bone.name in long:
            turn = moving.to_3x3() @ rig.matrix_world.to_3x3()
            joints.append((bone.name[:-2], bone.parent.name, moving @ rig.matrix_world @ bone.head_local,
                           moving @ rig.matrix_world @ bone.tail_local, turn @ bone.matrix_local.to_3x3().col[2]))
    bpy.ops.object.mode_set(mode="EDIT")
    root = data.edit_bones.new("arm")
    root.head = (0, 0, 0)
    root.tail = (0, 0.1, 0)
    order = {"fore2": 0, "fore3": 1, "hand": 2}
    for joint, above, head, tail, up in sorted(joints, key=lambda j: (order.get(j[0], 3), j[0])):
        bone = data.edit_bones.new(joint)
        bone.head = head
        bone.tail = tail
        bone.align_roll(up)
        bone.parent = data.edit_bones["arm" if above not in long and not above.startswith("finger") else above[:-2]]
    bpy.ops.object.mode_set(mode="OBJECT")
    made[0].parent = skeleton
    made[0].modifiers.new("Armature", "ARMATURE").object = skeleton
    print("ARM", name, len(made[0].data.polygons), "reach", round(max(v.co.y for v in made[0].data.vertices), 3))
for thing in [o for o in bpy.context.scene.objects if not o.name.startswith("arm_")]:
    bpy.data.objects.remove(thing)
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animations=False, export_image_format="WEBP", export_image_quality=88)
