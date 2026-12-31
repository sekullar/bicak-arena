"""Turn a raw TRELLIS model of the horror mode into a light, skinned GLB.

blender -b -P horror_rig.py -- kurt|kacan|cadi|taklitci raw.glb out.glb

Joint places are in the model's own measure (x sideways, -y forward, z up), read off horror_look.py.
The weights are found on a clean voxel copy of the model, where bone heat works, and carried over.
"""
import sys

import bmesh
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

who, source, target = sys.argv[sys.argv.index('--') + 1:]
TRIANGLES = {'kurt': 110000, 'kacan': 40000, 'cadi': 90000, 'taklitci': 80000}
FULL_DETAIL = {'kurt', 'howl'}
SOURCE_SCALE = {'howl': 0.5}
VOXEL = {'howl': 0.008, 'kurt': 0.011, 'kacan': 0.006, 'cadi': 0.006, 'taklitci': 0.006}
# Side of the baked textures, and how far a raw model stands off the middle.
TEXTURE = {'cadi': 4096, 'taklitci': 4096}
SHIFT = {'taklitci': (0.028, 0.0, 0.0)}
# Vertex colour for the game: red where an eye is, green where blood gathers (hands and mouth).
# Each eye: place on the left side and radius. Each mouth: place and radius.
EYES = {'cadi': ((0.021, -0.085, 0.412), 0.011), 'taklitci': ((0.021, -0.07, 0.435), 0.012)}
MOUTH = {'cadi': ((0.0, -0.085, 0.365), 0.03), 'taklitci': ((0.0, -0.07, 0.385), 0.055)}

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
    # Joints measured on the two metre model; SOURCE_SCALE brings it to the size of the others.
    'howl': {
        'hips': (None, (0, 0.11, 0.05), (0, 0.14, 0.13)),
        'spine': ('hips', (0, 0.14, 0.13), (0, 0.125, 0.26)),
        'chest': ('spine', (0, 0.125, 0.26), (0, 0.03, 0.37)),
        'neck': ('chest', (0, 0.0, 0.38), (0, -0.17, 0.385)),
        'head': ('neck', (0, -0.17, 0.385), (0, -0.28, 0.33)),
        'jaw': ('head', (0, -0.185, 0.335), (0, -0.235, 0.28)),
        'upper_arm_L': ('chest', (0.17, 0.07, 0.395), (0.38, 0.24, 0.32)),
        'forearm_L': ('upper_arm_L', (0.38, 0.24, 0.32), (0.50, 0.17, 0.17)),
        'hand_L': ('forearm_L', (0.50, 0.17, 0.17), (0.53, 0.11, 0.07)),
        'thigh_L': ('hips', (0.09, 0.10, 0.06), (0.16, -0.065, -0.15)),
        'shin_L': ('thigh_L', (0.16, -0.065, -0.15), (0.115, 0.22, -0.285)),
        'foot_L': ('shin_L', (0.115, 0.22, -0.285), (0.135, 0.09, -0.455)),
        'toe_L': ('foot_L', (0.135, 0.09, -0.455), (0.145, 0.0, -0.485)),
    },
    # No legs: a robe that trails after the hips.
    'cadi': {
        'hips': (None, (0, 0.02, 0.02), (0, 0.02, 0.10)),
        'spine': ('hips', (0, 0.02, 0.10), (0, 0.02, 0.20)),
        'chest': ('spine', (0, 0.02, 0.20), (0, 0.015, 0.31)),
        'neck': ('chest', (0, 0.015, 0.31), (0, -0.015, 0.37)),
        'head': ('neck', (0, -0.015, 0.37), (0, -0.03, 0.49)),
        'upper_arm_L': ('chest', (0.115, 0.04, 0.285), (0.215, 0.04, 0.14)),
        # Three joints between elbow and wrist: pulled apart, the arm stretches evenly for metres.
        'forearm_L': ('upper_arm_L', (0.215, 0.04, 0.14), (0.25, 0.0, 0.0933)),
        'fore2_L': ('forearm_L', (0.25, 0.0, 0.0933), (0.285, -0.04, 0.0467)),
        'fore3_L': ('fore2_L', (0.285, -0.04, 0.0467), (0.32, -0.08, 0.0)),
        'hand_L': ('fore3_L', (0.32, -0.08, 0.0), (0.36, -0.125, -0.09)),
        'robe1': ('hips', (0, 0.02, 0.02), (0, 0.02, -0.18)),
        'robe2': ('robe1', (0, 0.02, -0.18), (0, 0.025, -0.35)),
        'robe3': ('robe2', (0, 0.025, -0.35), (0, 0.03, -0.49)),
    },
    'taklitci': {
        'hips': (None, (0, 0.01, -0.04), (0, 0.01, 0.07)),
        'spine': ('hips', (0, 0.01, 0.07), (0, 0.01, 0.18)),
        'chest': ('spine', (0, 0.01, 0.18), (0, 0.015, 0.30)),
        'neck': ('chest', (0, 0.015, 0.30), (0, 0.0, 0.36)),
        'head': ('neck', (0, 0.0, 0.36), (0, 0.0, 0.49)),
        'upper_arm_L': ('chest', (0.125, 0.025, 0.265), (0.195, 0.03, 0.14)),
        'forearm_L': ('upper_arm_L', (0.195, 0.03, 0.14), (0.27, -0.03, 0.01)),
        'hand_L': ('forearm_L', (0.27, -0.03, 0.01), (0.29, -0.06, -0.07)),
        'thigh_L': ('hips', (0.06, 0.015, -0.04), (0.08, -0.015, -0.24)),
        'shin_L': ('thigh_L', (0.08, -0.015, -0.24), (0.105, 0.03, -0.42)),
        'foot_L': ('shin_L', (0.105, 0.03, -0.42), (0.115, -0.07, -0.475)),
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
body.scale = body.scale * SOURCE_SCALE.get(who, 1.0)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
if who in SHIFT:
    for vertex in body.data.vertices:
        vertex.co += Vector(SHIFT[who])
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


# The wolf is seen from a hand's breadth away: it keeps every triangle and its own texture. Only
# the seams are welded, which leaves the texture layout alone.
if who in FULL_DETAIL:
    apply(body, 'WELD', merge_threshold=0.00002)
    print('TRIANGLES', triangles(body))
else:
    # Collapsing the raw triangles tears its thousands of tiny UV islands apart. So the light body is
    # the same surface with its seams welded, simplified, given a layout of its own, and colour and
    # surface detail are baked onto it. (A voxel skin punches holes into this open, thin surface.)
    high = body
    low = high.copy()
    low.data = high.data.copy()
    low.data.materials.clear()
    low.name = 'low'
    scene.collection.objects.link(low)
    print('RAW', triangles(low))
    apply(low, 'WELD', merge_threshold=0.0004)
    while low.data.uv_layers:
        low.data.uv_layers.remove(low.data.uv_layers[0])
    apply(low, 'DECIMATE', ratio=min(1.0, TRIANGLES[who] / triangles(low)))
    print('TRIANGLES', triangles(low))
    bpy.ops.object.select_all(action='DESELECT')
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    bpy.ops.object.shade_smooth()
    try:
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    except RuntimeError:
        pass
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.002)
    bpy.ops.object.mode_set(mode='OBJECT')

    # The raw colour is emitted, so that no light gets into the baked texture.
    for material in high.data.materials:
        tree = material.node_tree
        shader = next(n for n in tree.nodes if n.type == 'BSDF_PRINCIPLED')
        out = next(n for n in tree.nodes if n.type == 'OUTPUT_MATERIAL')
        emit = tree.nodes.new('ShaderNodeEmission')
        colour = shader.inputs['Base Color']
        if colour.is_linked:
            tree.links.new(colour.links[0].from_socket, emit.inputs['Color'])
        material['surface'] = shader.name
        tree.links.new(emit.outputs['Emission'], out.inputs['Surface'])

    skin = bpy.data.materials.new('skin')
    skin.use_nodes = True
    low.data.materials.append(skin)
    tree = skin.node_tree
    shader = next(n for n in tree.nodes if n.type == 'BSDF_PRINCIPLED')
    shader.inputs['Roughness'].default_value = 0.75

    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 8
    preferences = bpy.context.preferences.addons['cycles'].preferences
    for backend in ('OPTIX', 'CUDA'):
        try:
            preferences.compute_device_type = backend
            preferences.get_devices()
            for device in preferences.devices:
                device.use = True
            scene.cycles.device = 'GPU'
            break
        except TypeError:
            pass


    def bake(name, kind, data):
        image = bpy.data.images.new(name, TEXTURE.get(who, 2048), TEXTURE.get(who, 2048), alpha=False)
        if data:
            image.colorspace_settings.name = 'Non-Color'
        node = tree.nodes.new('ShaderNodeTexImage')
        node.image = image
        tree.nodes.active = node
        bpy.ops.object.select_all(action='DESELECT')
        high.select_set(True)
        low.select_set(True)
        bpy.context.view_layer.objects.active = low
        bpy.ops.object.bake(type=kind, use_selected_to_active=True, cage_extrusion=0.006, max_ray_distance=0.02, margin=8)
        image.pack()
        print('BAKED', name)
        return node


    colour = bake(who + '_colour', 'EMIT', False)
    # Surface detail is read from the shaded surface, not from the emission.
    for material in high.data.materials:
        out = next(n for n in material.node_tree.nodes if n.type == 'OUTPUT_MATERIAL')
        material.node_tree.links.new(material.node_tree.nodes[material['surface']].outputs['BSDF'], out.inputs['Surface'])
    detail = bake(who + '_detail', 'NORMAL', True)
    tree.links.new(colour.outputs['Color'], shader.inputs['Base Color'])
    bend = tree.nodes.new('ShaderNodeNormalMap')
    tree.links.new(detail.outputs['Color'], bend.inputs['Color'])
    tree.links.new(bend.outputs['Normal'], shader.inputs['Normal'])
    bpy.data.objects.remove(high)
    body = low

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
apply(proxy, 'REMESH', mode='VOXEL', voxel_size=VOXEL[who])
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
print('ISLANDS', len(islands), sorted((len(i) for i in islands), reverse=True)[:8])
# These two are open cloth and flesh, whose hands come out as islands of their own.
least = 60 if who in EYES else len(biggest)
bmesh.ops.delete(mesh, geom=[v for i in islands if i is not biggest and len(i) < least for v in i], context='VERTS')
mesh.to_mesh(proxy.data)
mesh.free()
bpy.ops.object.select_all(action='DESELECT')
proxy.select_set(True)
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
weighted = sum(1 for v in proxy.data.vertices if v.groups)
for name in ('hand_L', 'hand_R', 'forearm_L', 'head'):
    print('  ', name, sum(1 for v in proxy.data.vertices for g in v.groups if g.group == proxy.vertex_groups[name].index and g.weight > 0.5))
print('WEIGHTED', weighted, 'of', len(proxy.data.vertices))
if who in EYES:
    # What bone heat could not see goes by its distance to the bones.
    for vertex in proxy.data.vertices:
        if not vertex.groups:
            def far(bone):
                along = bone.tail_local - bone.head_local
                t = max(0.0, min(1.0, (vertex.co - bone.head_local).dot(along) / along.length_squared))
                return (vertex.co - bone.head_local - along * t).length
            proxy.vertex_groups[min(armature.bones, key=far).name].add([vertex.index], 1.0, 'REPLACE')
else:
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
reach = BVHTree.FromObject(proxy, bpy.context.evaluated_depsgraph_get())
bpy.data.objects.remove(proxy)

# Where the voxel copy has no body near (it lost a paw, a jaw, a tuft) the carried weight is a
# guess. There the weights of the trusted surface spread along the mesh instead.
bm = bmesh.new()
bm.from_mesh(body.data)
bm.verts.ensure_lookup_table()
layer = bm.verts.layers.deform.verify()
trusted = [v.index for v in bm.verts if sum(v[layer].values()) > 0.5 and reach.find_nearest(v.co)[3] < VOXEL[who] * 1.3]
print('TRUSTED', len(trusted), 'of', len(bm.verts))
done = set(trusted)
front = list(trusted)
while front:
    later = []
    for index in front:
        for edge in bm.verts[index].link_edges:
            other = edge.other_vert(bm.verts[index])
            if other.index not in done:
                done.add(other.index)
                other[layer].clear()
                for group, weight in bm.verts[index][layer].items():
                    other[layer][group] = weight
                later.append(other.index)
    front = later
# Specks hanging in the air near a paw or the jaw would swing about on their own: drop them.
seen, specks = set(), []
for start in bm.verts:
    if start in seen:
        continue
    piece, stack = [start], [start]
    seen.add(start)
    while stack:
        for edge in stack.pop().link_edges:
            for vertex in edge.verts:
                if vertex not in seen:
                    seen.add(vertex)
                    piece.append(vertex)
                    stack.append(vertex)
    if len(piece) < 60 and min(reach.find_nearest(v.co)[3] for v in piece) > 0.006:
        specks.extend(piece)
# Its fur is made of small loose cards: nothing is to be dropped.
if who == 'howl':
    specks = []
print('SPECKS', len(specks))
dropped = {v.index for v in specks}
bmesh.ops.delete(bm, geom=specks, context='VERTS')
bm.verts.index_update()
bm.verts.ensure_lookup_table()
kept = [i for i in range(len(seen)) if i not in dropped]
renumber = {old: new for new, old in enumerate(kept)}
trusted = [renumber[i] for i in trusted if i in renumber]
done = {renumber[i] for i in done if i in renumber}

# Loose pieces follow the nearest trusted point.
near = KDTree(len(trusted))
for index in trusted:
    near.insert(bm.verts[index].co, index)
near.balance()
for vertex in bm.verts:
    if vertex.index not in done:
        source_vertex = bm.verts[near.find(vertex.co)[1]]
        vertex[layer].clear()
        for group, weight in source_vertex[layer].items():
            vertex[layer][group] = weight
bm.to_mesh(body.data)
bm.free()

# A vertex without weight would stay behind: give it to the nearest bone.
names = [g.name for g in body.vertex_groups]
for vertex in body.data.vertices:
    if sum(g.weight for g in vertex.groups) < 0.001:
        def gap(bone):
            along = bone.tail_local - bone.head_local
            t = max(0.0, min(1.0, (vertex.co - bone.head_local).dot(along) / along.length_squared))
            return (vertex.co - bone.head_local - along * t).length
        body.vertex_groups[min(armature.bones, key=gap).name].add([vertex.index], 1.0, 'REPLACE')

if who == 'cadi':
    # Along the forearm the weight passes from joint to joint in a straight line.
    for side in 'LR':
        chain = [body.vertex_groups[n + side].index for n in ('forearm_', 'fore2_', 'fore3_', 'hand_')]
        elbow, wrist = armature.bones['forearm_' + side].head_local, armature.bones['hand_' + side].head_local
        for vertex in body.data.vertices:
            own = {g.group: g.weight for g in vertex.groups if g.group in chain}
            total = sum(own.values())
            t = (vertex.co - elbow).dot(wrist - elbow) / (wrist - elbow).length_squared * 3.0
            if total <= 0.0 or t < 0.0 or t >= 3.0:
                continue
            for i, group in enumerate(chain):
                body.vertex_groups[group].add([vertex.index], total * max(0.0, 1.0 - abs(t - i)), 'REPLACE')
if who == 'taklitci':
    # The open jacket hangs from the chest: its front must not fly up with an arm.
    arms = {body.vertex_groups[n + s].index for n in ('upper_arm_', 'forearm_', 'hand_') for s in 'LR'}
    for vertex in body.data.vertices:
        inside = max(0.0, min(1.0, (0.135 - abs(vertex.co.x)) / 0.025)) * max(0.0, min(1.0, (0.27 - vertex.co.z) / 0.04))
        if inside <= 0.0:
            continue
        moved = 0.0
        for g in list(vertex.groups):
            if g.group in arms and g.weight > 0.0:
                moved += g.weight * inside
                body.vertex_groups[g.group].add([vertex.index], g.weight * (1.0 - inside), 'REPLACE')
        if moved > 0.0:
            body.vertex_groups['chest' if vertex.co.z > 0.18 else 'spine'].add([vertex.index], moved, 'ADD')

bpy.ops.object.select_all(action='DESELECT')
body.select_set(True)
bpy.context.view_layer.objects.active = body
bpy.ops.object.vertex_group_limit_total(group_select_mode='ALL', limit=4)
bpy.ops.object.vertex_group_normalize_all(group_select_mode='ALL', lock_active=False)
if who in EYES:
    paint = body.data.color_attributes.new('Color', 'BYTE_COLOR', 'POINT')
    body.data.color_attributes.active_color = paint
    hands = {g.index for g in body.vertex_groups if g.name.startswith('hand')}
    arms = {g.index for g in body.vertex_groups if g.name.startswith('forearm')}
    (eye, wide), (mouth, open_) = EYES[who], MOUTH[who]
    for vertex in body.data.vertices:
        off = (Vector((abs(vertex.co.x), vertex.co.y, vertex.co.z)) - Vector(eye)).length
        lips = (vertex.co - Vector(mouth)).length
        touched = sum(g.weight * (1.0 if g.group in hands else 0.55) for g in vertex.groups if g.group in hands | arms)
        paint.data[vertex.index].color = (max(0.0, min(1.0, 2.0 - 2.0 * off / wide)),
                                          max(min(touched, 1.0), max(0.0, min(1.0, 1.6 - lips / open_))), 0.0, 1.0)
body.parent = rig
body.modifiers.new('rig', 'ARMATURE').object = rig
body.name = 'body'
rig.select_set(True)
bpy.ops.export_scene.gltf(filepath=target, export_format='GLB', use_selection=True, export_animations=False,
                          export_image_format='WEBP', export_image_quality=88,
                          export_vertex_color='ACTIVE' if who in EYES else 'NONE',
                          export_tangents=True)
print('SAVED', target)
