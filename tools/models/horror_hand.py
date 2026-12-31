"""The survivor's right hand: the rigged CC0 arm from OpenGameArt ("FPS arms rigged only") closed
around Poly Haven's fish knife, with a cloth sleeve (ambientCG Fabric030).

    blender -b -P tools/models/horror_hand.py -- ARMS.blend ARMS_DIFFUSE.png KNIFE.gltf CLOTH_DIR OUT.glb

The result has its origin in the grip, the blade going up and the forearm going back to the viewer.
"""
import math
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

arms_path, skin_path, knife_path, cloth_dir, out = sys.argv[sys.argv.index("--") + 1:]

bpy.ops.wm.open_mainfile(filepath=arms_path)
rig = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
body = next(o for o in bpy.context.scene.objects if o.type == "MESH")
for other in [o for o in bpy.context.scene.objects if o not in (rig, body)]:
    bpy.data.objects.remove(other)


def head(name):
    return rig.matrix_world @ rig.pose.bones[name].head


def tail(name):
    return rig.matrix_world @ rig.pose.bones[name].tail


def turn(name, axis, angle):
    """Turns a bone and all after it around a world axis through its own head."""
    bpy.context.view_layer.update()
    bone = rig.pose.bones[name]
    pivot = bone.head.copy()
    spin = Matrix.Rotation(angle, 4, rig.matrix_world.to_3x3().inverted() @ axis)
    bone.matrix = Matrix.Translation(pivot) @ spin @ Matrix.Translation(-pivot) @ bone.matrix
    bpy.context.view_layer.update()


bpy.context.view_layer.update()
wrist = head("hand.R")
across = (head("f_index.01.R") - head("f_pinky.01.R")).normalized()
palm = (head("f_index.01.R") - wrist).cross(head("f_pinky.01.R") - wrist).normalized()
if palm.z > 0:
    palm = -palm

# The four fingers close around something as thick as a knife handle.
for finger, extra in [("index", -0.08), ("middle", 0.0), ("ring", 0.05), ("pinky", 0.1)]:
    for joint, degrees in [("01", 62), ("02", 88), ("03", 62)]:
        name = "f_%s.%s.R" % (finger, joint)
        way = (tail(name) - head(name)).normalized()
        turn(name, way.cross(palm).normalized(), math.radians(degrees) * (1.0 + extra))
# The thumb comes over from the side.
for joint, degrees in [("01", 30), ("02", 34), ("03", 30)]:
    name = "thumb.%s.R" % joint
    way = (tail(name) - head(name)).normalized()
    towards = (head("f_index.02.R") - head(name)).normalized() + palm * 0.4
    turn(name, way.cross(towards).normalized(), math.radians(degrees))

grip = (head("f_middle.01.R") + head("f_middle.02.R") + head("f_middle.03.R") + tail("f_middle.03.R")) / 4.0
elbow = head("forearm.R")

# Freeze the pose into the mesh and throw the left arm away.
for name in [m.name for m in body.modifiers if m.type == "ARMATURE"]:
    bpy.context.view_layer.objects.active = body
    body.select_set(True)
    bpy.ops.object.modifier_apply(modifier=name)
groups = {g.index: g.name for g in body.vertex_groups}
mesh = bmesh.new()
mesh.from_mesh(body.data)
mesh.transform(body.matrix_world)
body.matrix_world = Matrix.Identity(4)
bmesh.ops.delete(mesh, geom=[v for v in mesh.verts if v.co.x < 0.0], context="VERTS")
mesh.to_mesh(body.data)
mesh.free()
body.parent = None
# The points are in the world already: no turn of the object may stay on top of them.
body.matrix_basis = Matrix.Identity(4)
bpy.data.objects.remove(rig)


def material(name, colour, rough, normal=None, tint=None):
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    tree = made.node_tree
    shader = tree.nodes["Principled BSDF"]

    def image(path, plain):
        node = tree.nodes.new("ShaderNodeTexImage")
        node.image = bpy.data.images.load(path)
        if plain:
            node.image.colorspace_settings.name = "Non-Color"
        node.image.pack()
        return node

    picture = image(colour, False)
    if tint:
        # Baked into the picture: the export keeps no node maths.
        pixels = list(picture.image.pixels)
        for i in range(0, len(pixels), 4):
            for k in range(3):
                pixels[i + k] *= tint[k]
        picture.image.pixels = pixels
        picture.image.pack()
    tree.links.new(picture.outputs["Color"], shader.inputs["Base Color"])
    if isinstance(rough, str):
        tree.links.new(image(rough, True).outputs["Color"], shader.inputs["Roughness"])
    else:
        shader.inputs["Roughness"].default_value = rough
    if normal:
        bump = tree.nodes.new("ShaderNodeNormalMap")
        tree.links.new(image(normal, True).outputs["Color"], bump.inputs["Color"])
        tree.links.new(bump.outputs["Normal"], shader.inputs["Normal"])
    return made


body.data.materials.clear()
body.data.materials.append(material("skin", skin_path, 0.55, tint=(0.82, 0.76, 0.74)))

# The sleeve: the arm up to past the middle of the forearm, puffed out a little.
along = wrist - elbow
sleeve = body.copy()
sleeve.data = body.data.copy()
sleeve.name = "sleeve"
bpy.context.scene.collection.objects.link(sleeve)
mesh = bmesh.new()
mesh.from_mesh(sleeve.data)
bmesh.ops.delete(mesh, geom=[v for v in mesh.verts if (v.co - elbow).dot(along) / along.length_squared > 0.8],
                 context="VERTS")
mesh.normal_update()
for vert in mesh.verts:
    t = (vert.co - elbow).dot(along) / along.length_squared
    fold = 0.025 * math.sin(t * 34.0 + vert.co.x * 3.0) * math.sin(vert.co.z * 5.0)
    # Widest at the cuff, so that it reads as cloth over an arm.
    vert.co += vert.normal * (0.07 + fold + 0.07 * max(0.0, 1.0 - abs(t - 0.76) * 9.0))
layer = mesh.loops.layers.uv.verify()
axis = along.normalized()
side = axis.orthogonal().normalized()
other = axis.cross(side)
for face in mesh.faces:
    middle = face.calc_center_median() - elbow
    base = math.atan2(middle.dot(other), middle.dot(side))
    for loop in face.loops:
        at = loop.vert.co - elbow
        angle = math.atan2(at.dot(other), at.dot(side))
        angle += math.tau * round((base - angle) / math.tau)
        loop[layer].uv = (angle / math.tau * 3.0, at.dot(axis) * 0.7)
mesh.to_mesh(sleeve.data)
mesh.free()
sleeve.data.materials.clear()
sleeve.data.materials.append(material("sleeve", cloth_dir + "/colour.jpg", cloth_dir + "/rough.jpg",
                                      cloth_dir + "/normal.jpg", tint=(0.62, 0.66, 0.56)))

# The knife, its handle in the fist.
before = set(bpy.context.scene.objects)
bpy.ops.import_scene.gltf(filepath=knife_path)
bpy.context.view_layer.update()
parts = [o for o in bpy.context.scene.objects if o not in before and o.type == "MESH"]
for part in parts:
    world = part.matrix_world.copy()
    part.parent = None
    part.data = part.data.copy()
    part.data.transform(world)
    part.matrix_world = Matrix.Identity(4)
points = [v.co.copy() for part in parts for v in part.data.vertices]
low = Vector([min(p[i] for p in points) for i in range(3)])
high = Vector([max(p[i] for p in points) for i in range(3)])
long = max(range(3), key=lambda i: high[i] - low[i])
thin = min(range(3), key=lambda i: high[i] - low[i])
size = high[long] - low[long]


def breadth(from_, to):
    """How far the knife spreads sideways in a part of its length."""
    wide = 3 - long - thin
    band = [p[wide] for p in points if from_ <= (p[long] - low[long]) / size <= to]
    return max(band) - min(band)


# The handle is the broad end, the blade tapers to the point.
tip_up = breadth(0.0, 0.25) > breadth(0.75, 1.0)
blade_axis = Vector((0, 0, 0))
blade_axis[long] = 1.0 if tip_up else -1.0
flat_axis = Vector((0, 0, 0))
flat_axis[thin] = 1.0
handle = (low + high) / 2.0
handle[long] = (low[long] + 0.27 * size) if tip_up else (high[long] - 0.27 * size)
# About as long as the hand and a half again.
scale = (head("f_middle.01.R") - wrist).length * 0 if False else 3.1 / size
edge = across.cross(palm).normalized()
source = Matrix((blade_axis, flat_axis, blade_axis.cross(flat_axis))).transposed()
target = Matrix((across, palm, across.cross(palm))).transposed()
placing = Matrix.Translation(grip) @ (target @ source.inverted()).to_4x4() @ Matrix.Scale(scale, 4) @ Matrix.Translation(-handle)
for part in parts:
    part.data.transform(placing)

# Everything about the grip: blade up, forearm towards the viewer (-Y in Blender).
up = across
back = elbow - grip
back = (back - up * back.dot(up)).normalized()
frame = Matrix((up.cross(back).normalized(), -back, up)).transposed()
if frame.determinant() < 0:
    frame = Matrix((-up.cross(back).normalized(), -back, up)).transposed()
moving = frame.inverted().to_4x4() @ Matrix.Translation(-grip)
for thing in [body, sleeve] + parts:
    thing.data.transform(moving)
for thing in [o for o in bpy.context.scene.objects if o not in [body, sleeve] + parts]:
    bpy.data.objects.remove(thing)

bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=88)
print("HAND", out, "knife length", round(size * scale, 2), "tip up", tip_up)
