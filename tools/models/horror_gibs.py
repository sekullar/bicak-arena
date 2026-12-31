"""Cuts the survivor into the parts that can be torn off, each closed with a face of raw flesh and with
its origin at the joint it comes off at.

    blender -b -P tools/models/horror_gibs.py -- horror/models/kacan.glb horror/models/kacan_parca.glb
"""
import sys

import bmesh
import bpy
from mathutils import Matrix

source, out = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=source)
bpy.context.view_layer.update()
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
meshes = [o for o in bpy.data.objects if o.type == "MESH" and o.find_armature() == rig]
flesh = bpy.data.materials.new("flesh")
flesh.use_nodes = True
shader = flesh.node_tree.nodes["Principled BSDF"]
shader.inputs["Base Color"].default_value = (0.11, 0.004, 0.004, 1.0)
shader.inputs["Roughness"].default_value = 0.25
PARTS = {
    "head": ["head", "neck"],
    "arm_L": ["upper_arm_L", "forearm_L", "hand_L"],
    "arm_R": ["upper_arm_R", "forearm_R", "hand_R"],
    "leg_L": ["thigh_L", "shin_L", "foot_L"],
    "leg_R": ["thigh_R", "shin_R", "foot_R"],
}
JOINT = {"head": "neck", "arm_L": "upper_arm_L", "arm_R": "upper_arm_R", "leg_L": "thigh_L", "leg_R": "thigh_R"}
for part, bones in PARTS.items():
    joint = rig.matrix_world @ rig.data.bones[JOINT[part]].head_local
    made = []
    for body in meshes:
        piece = body.copy()
        piece.data = body.data.copy()
        bpy.context.scene.collection.objects.link(piece)
        wanted = {g.index for g in piece.vertex_groups if g.name in bones}
        mesh = bmesh.new()
        mesh.from_mesh(piece.data)
        deform = mesh.verts.layers.deform.verify()
        mesh.transform(body.matrix_world)
        gone = [v for v in mesh.verts if sum(w for g, w in v[deform].items() if g in wanted) < 0.5]
        bmesh.ops.delete(mesh, geom=gone, context="VERTS")
        if not mesh.faces:
            bpy.data.objects.remove(piece)
            continue
        bmesh.ops.remove_doubles(mesh, verts=mesh.verts, dist=0.0002)
        slot = len(piece.data.materials)
        piece.data.materials.append(flesh)
        filled = bmesh.ops.holes_fill(mesh, edges=[e for e in mesh.edges if e.is_boundary], sides=0)
        for face in filled["faces"]:
            face.material_index = slot
        mesh.transform(Matrix.Translation(-joint))
        mesh.to_mesh(piece.data)
        mesh.free()
        piece.parent = None
        piece.modifiers.clear()
        piece.vertex_groups.clear()
        piece.matrix_world = Matrix.Identity(4)
        made.append(piece)
    bpy.ops.object.select_all(action="DESELECT")
    for piece in made:
        piece.select_set(True)
    bpy.context.view_layer.objects.active = made[0]
    if len(made) > 1:
        bpy.ops.object.join()
    made[0].name = part
    print("PART", part, len(made[0].data.polygons))
for thing in list(bpy.data.objects):
    if thing.name not in PARTS:
        bpy.data.objects.remove(thing)
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animations=False, export_skins=False,
                          export_image_format="WEBP", export_image_quality=85)
