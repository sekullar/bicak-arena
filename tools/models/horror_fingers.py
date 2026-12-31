"""Gives the werewolf's hands finger bones. The sculpt has five separate fingers on each hand; they are
found as the pieces that are left beyond the knuckles, and each gets two joints.

    blender -b -P tools/models/horror_fingers.py -- horror/models/kurt.glb horror/models/kurt.glb

Bones are finger<1..5><a|b>_<L|R> under hand_<L|R>. A positive turn about a bone's x bends it to the palm.
"""
import sys

import bmesh
import bpy
import numpy
from mathutils import Vector
from mathutils.kdtree import KDTree

source, out = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=source)
bpy.context.view_layer.update()
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
body = next(o for o in bpy.data.objects if o.type == "MESH" and o.find_armature() == rig)
if rig.data.bones.get("finger1a_L"):
    sys.exit("already has fingers")
world = body.matrix_world.copy()
back = rig.matrix_world.inverted()


def smooth(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


for side in "LR":
    hand = body.vertex_groups["hand_" + side].index
    wrist = rig.matrix_world @ rig.data.bones["hand_" + side].head_local
    mesh = bmesh.new()
    mesh.from_mesh(body.data)
    mesh.transform(world)
    bmesh.ops.remove_doubles(mesh, verts=mesh.verts, dist=0.0004)
    deform = mesh.verts.layers.deform.verify()
    verts = [v for v in mesh.verts if v[deform].get(hand, 0.0) > 0.5]
    centre = sum((v.co for v in verts), Vector()) / len(verts)
    along = (centre - wrist).normalized()
    far = max((v.co - wrist).dot(along) for v in verts)
    keep = {v for v in verts if (v.co - wrist).dot(along) > far * 0.5}
    seen = set()
    parts = []
    for start in keep:
        if start in seen:
            continue
        stack = [start]
        seen.add(start)
        part = []
        while stack:
            a = stack.pop()
            part.append(a)
            for edge in a.link_edges:
                b = edge.other_vert(a)
                if b in keep and b not in seen:
                    seen.add(b)
                    stack.append(b)
        parts.append(part)
    parts.sort(key=len, reverse=True)
    assert len(parts) >= 5, [len(p) for p in parts]

    fingers = []
    for part in parts[:5]:
        tip = max(part, key=lambda v: (v.co - wrist).length).co.copy()
        near = sorted(part, key=lambda v: (v.co - tip).length, reverse=True)[:6]
        root = sum((v.co for v in near), Vector()) / len(near)
        knuckle = root - (tip - root) * 0.3
        fingers.append((knuckle, tip))
    # The palm faces the way the claws already lean.
    points = numpy.array([v.co for v in verts])
    _, vectors = numpy.linalg.eigh(numpy.cov((points - points.mean(axis=0)).T))
    palm = Vector(vectors[:, 0])
    knuckles = sum((k for k, _ in fingers), Vector()) / 5
    out_way = (knuckles - wrist).normalized()
    lean = sum(((tip - k) - out_way * (tip - k).dot(out_way)).dot(palm) for k, tip in fingers)
    if lean < 0.0:
        palm = -palm
    mesh.free()

    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    parent = rig.data.edit_bones["hand_" + side]
    for i, (knuckle, tip) in enumerate(fingers, 1):
        mid = knuckle.lerp(tip, 0.5)
        below = parent
        for letter, head, tail in (("a", knuckle, mid), ("b", mid, tip)):
            bone = rig.data.edit_bones.new("finger%d%s_%s" % (i, letter, side))
            bone.head = back @ head
            bone.tail = back @ tail
            bone.parent = below
            bone.align_roll(back.to_3x3() @ palm)
            below = bone
    bpy.ops.object.mode_set(mode="OBJECT")

    # Which finger each welded point belongs to, then over to the file's own split vertices.
    tree = KDTree(sum(len(p) for p in parts[:5]))
    owner = []
    mesh = bmesh.new()
    mesh.from_mesh(body.data)
    mesh.transform(world)
    spots = []
    for v in mesh.verts:
        best = None
        for i, (knuckle, tip) in enumerate(fingers):
            axis = tip - knuckle
            t = (v.co - knuckle).dot(axis) / axis.length_squared
            off = (v.co - knuckle - axis * min(max(t, 0.0), 1.0)).length
            if best is None or off < best[0]:
                best = (off, i, t)
        spots.append(best)
    mesh.free()
    groups = {(i, l): body.vertex_groups.new(name="finger%d%s_%s" % (i + 1, l, side)) for i in range(5) for l in "ab"}
    moved = 0
    for vertex, (off, i, t) in zip(body.data.vertices, spots):
        have = next((g.weight for g in vertex.groups if g.group == hand), 0.0)
        if have <= 0.0 or off > 0.022 or t < -0.1:
            continue
        outer = smooth(0.38, 0.62, t)
        inner = (1.0 - outer) * smooth(-0.1, 0.25, t)
        body.vertex_groups[hand].add([vertex.index], have * max(1.0 - outer - inner, 0.0), "REPLACE")
        if inner > 0.0:
            groups[i, "a"].add([vertex.index], have * inner, "REPLACE")
        if outer > 0.0:
            groups[i, "b"].add([vertex.index], have * outer, "REPLACE")
        moved += 1
    print("FINGERS", side, [round((t - k).length, 3) for k, t in fingers], "verts", moved)

bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animations=False, export_image_format="WEBP",
                          export_image_quality=88, export_tangents=True)
