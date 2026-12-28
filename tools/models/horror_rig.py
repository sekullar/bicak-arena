"""Turn a raw TRELLIS model of the horror mode into a light, skinned GLB.

blender -b -P horror_rig.py -- kurt|kacan raw.glb out.glb

Joint places are in the model's own measure (x sideways, -y forward, z up), read off horror_look.py.
The weights are found on a clean voxel copy of the model, where bone heat works, and carried over.
"""
import sys

import bmesh
import bpy
from mathutils import Vector

who, source, target = sys.argv[sys.argv.index('--') + 1:]

# name: (parent, head, tail). Limbs are given for the left side (+x) and mirrored.
RIGS = {
    'kurt': {
        'hips': (None, (0, 0.22, 0.11), (0, 0.04, 0.13)),
        'spine': ('hips', (0, 0.04, 0.13), (0, -0.10, 0.13)),
        'chest': ('spine', (0, -0.10, 0.13), (0, -0.23, 0.15)),
        'neck': ('chest', (0, -0.23, 0.16), (0, -0.33, 0.21)),
        'head': ('neck', (0, -0.33, 0.21), (0, -0.48, 0.20)),
        'jaw': ('head', (0, -0.35, 0.16), (0, -0.45, 0.11)),
        'tail1': ('hips', (0, 0.28, 0.13), (0.02, 0.38, 0.0)),
        'tail2': ('tail1', (0.02, 0.38, 0.0), (0.06, 0.49, -0.13)),
        'upper_arm_L': ('chest', (0.085, -0.18, 0.09), (0.11, -0.11, -0.05)),
        'forearm_L': ('upper_arm_L', (0.11, -0.11, -0.05), (0.12, -0.19, -0.25)),
        'hand_L': ('forearm_L', (0.12, -0.19, -0.25), (0.14, -0.27, -0.32)),
        'thigh_L': ('hips', (0.07, 0.22, 0.08), (0.10, 0.21, -0.09)),
        'shin_L': ('thigh_L', (0.10, 0.21, -0.09), (0.11, 0.35, -0.18)),
        'foot_L': ('shin_L', (0.11, 0.35, -0.18), (0.13, 0.28, -0.32)),
    },
    'kacan': {
        'hips': (None, (0, 0.01, -0.04), (0, 0.01, 0.07)),
        'spine': ('hips', (0, 0.01, 0.07), (0, 0.01, 0.18)),
        'chest': ('spine', (0, 0.01, 0.18), (0, 0.01, 0.31)),
        'neck': ('chest', (0, 0.01, 0.31), (0, 0.0, 0.37)),
        'head': ('neck', (0, 0.0, 0.37), (0, 0.0, 0.49)),
        'upper_arm_L': ('chest', (0.11, 0.015, 0.27), (0.175, 0.025, 0.14)),
        'forearm_L': ('upper_arm_L', (0.175, 0.025, 0.14), (0.245, -0.005, 0.01)),
        'hand_L': ('forearm_L', (0.245, -0.005, 0.01), (0.285, -0.03, -0.09)),
        'thigh_L': ('hips', (0.055, 0.01, -0.04), (0.075, -0.03, -0.23)),
        'shin_L': ('thigh_L', (0.075, -0.03, -0.23), (0.095, 0.025, -0.42)),
        'foot_L': ('shin_L', (0.095, 0.025, -0.42), (0.10, -0.07, -0.47)),
    },
}

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=source)
scene = bpy.context.scene
meshes = [o for o in scene.objects if o.type == 'MESH']
bpy.ops.object.select_all(action='DESELECT')
for o in meshes:
    o.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
if len(meshes) > 1:
    bpy.ops.object.join()
body = bpy.context.view_layer.objects.active
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for o in list(scene.objects):
    if o != body:
        bpy.data.objects.remove(o)


def apply(obj, kind, **settings):
    bpy.context.view_layer.objects.active = obj
    modifier = obj.modifiers.new(kind, kind)
    for key, value in settings.items():
        setattr(modifier, key, value)
    bpy.ops.object.modifier_apply(modifier=modifier.name)


def triangles(obj):
    return sum(len(p.vertices) - 2 for p in obj.data.polygons)


apply(body, 'WELD', merge_threshold=0.00005)
apply(body, 'DECIMATE', ratio=min(1.0, 40000 / triangles(body)))
print('TRIANGLES', triangles(body))

for image in bpy.data.images:
    if image.size[0] > 1024:
        image.scale(1024, 1024)
        image.pack()

armature = bpy.data.armatures.new('rig')
rig = bpy.data.objects.new('rig', armature)
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='EDIT')
joints = {}
for name, (parent, head, tail) in RIGS[who].items():
    for side in ([1, -1] if name.endswith('_L') else [1]):
        own = name if side > 0 else name[:-2] + '_R'
        bone = armature.edit_bones.new(own)
        bone.head = Vector((head[0] * side, head[1], head[2]))
        bone.tail = Vector((tail[0] * side, tail[1], tail[2]))
        if parent:
            above = parent if side > 0 or not parent.endswith('_L') else parent[:-2] + '_R'
            bone.parent = armature.edit_bones[above]
bpy.ops.object.mode_set(mode='OBJECT')

proxy = body.copy()
proxy.data = body.data.copy()
proxy.data.materials.clear()
scene.collection.objects.link(proxy)
apply(proxy, 'REMESH', mode='VOXEL', voxel_size=0.006)
apply(proxy, 'DECIMATE', ratio=min(1.0, 30000 / triangles(proxy)))
# Loose tufts of fur and cloth would make bone heat give up: keep the body alone.
mesh = bmesh.new()
mesh.from_mesh(proxy.data)
islands, seen = [], set()
for start in mesh.verts:
    if start in seen:
        continue
    island, stack = [start], [start]
    seen.add(start)
    while stack:
        for edge in stack.pop().link_edges:
            for vertex in edge.verts:
                if vertex not in seen:
                    seen.add(vertex)
                    island.append(vertex)
                    stack.append(vertex)
    islands.append(island)
biggest = max(islands, key=len)
bmesh.ops.delete(mesh, geom=[v for i in islands if i is not biggest for v in i], context='VERTS')
mesh.to_mesh(proxy.data)
mesh.free()
bpy.ops.object.select_all(action='DESELECT')
proxy.select_set(True)
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
weighted = sum(1 for v in proxy.data.vertices if v.groups)
print('WEIGHTED', weighted, 'of', len(proxy.data.vertices))
assert weighted > len(proxy.data.vertices) * 0.9, 'bone heat failed'

for group in proxy.vertex_groups:
    body.vertex_groups.new(name=group.name)
bpy.context.view_layer.objects.active = body
transfer = body.modifiers.new('weights', 'DATA_TRANSFER')
transfer.object = proxy
transfer.use_vert_data = True
transfer.data_types_verts = {'VGROUP_WEIGHTS'}
transfer.vert_mapping = 'POLYINTERP_NEAREST'
transfer.layers_vgroup_select_src = 'ALL'
transfer.layers_vgroup_select_dst = 'NAME'
bpy.ops.object.modifier_apply(modifier=transfer.name)
bpy.data.objects.remove(proxy)

# A vertex without weight would stay behind: give it to the nearest bone.
names = [g.name for g in body.vertex_groups]
for vertex in body.data.vertices:
    if sum(g.weight for g in vertex.groups) < 0.001:
        def gap(bone):
            along = bone.tail_local - bone.head_local
            t = max(0.0, min(1.0, (vertex.co - bone.head_local).dot(along) / along.length_squared))
            return (vertex.co - bone.head_local - along * t).length
        body.vertex_groups[min(armature.bones, key=gap).name].add([vertex.index], 1.0, 'REPLACE')

bpy.ops.object.select_all(action='DESELECT')
body.select_set(True)
bpy.context.view_layer.objects.active = body
bpy.ops.object.vertex_group_limit_total(group_select_mode='ALL', limit=4)
bpy.ops.object.vertex_group_normalize_all(group_select_mode='ALL', lock_active=False)
body.parent = rig
body.modifiers.new('rig', 'ARMATURE').object = rig
body.name = 'body'
rig.select_set(True)
bpy.ops.export_scene.gltf(filepath=target, export_format='GLB', use_selection=True, export_animations=False,
                          export_image_format='WEBP', export_image_quality=85)
print('SAVED', target)
