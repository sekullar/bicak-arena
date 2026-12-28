"""Orthographic front, side and top views of a raw model with a grid, to read joint places off.

blender -b -P horror_look.py -- model.glb out_prefix
"""
import sys

import bpy
from mathutils import Vector

source, prefix = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=source)
meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
low = Vector([min(c[i] for c in corners) for i in range(3)])
high = Vector([max(c[i] for c in corners) for i in range(3)])
print('BOUNDS', [round(v, 3) for v in low], [round(v, 3) for v in high])

scene = bpy.context.scene
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.color_type = 'TEXTURE'
scene.render.resolution_x = scene.render.resolution_y = 900
scene.render.film_transparent = True
camera = bpy.data.cameras.new('c')
camera.type = 'ORTHO'
camera.ortho_scale = 1.1
eye = bpy.data.objects.new('c', camera)
scene.collection.objects.link(eye)
scene.camera = eye
# Blender has z up; the imported model looks towards -y.
for name, at, turn in [('front', (0, -3, 0), (1.5708, 0, 0)), ('side', (3, 0, 0), (1.5708, 0, 1.5708)),
                       ('top', (0, 0, 3), (0, 0, 0))]:
    eye.location = at
    eye.rotation_euler = turn
    scene.render.filepath = f'{prefix}_{name}.png'
    bpy.ops.render.render(write_still=True)
