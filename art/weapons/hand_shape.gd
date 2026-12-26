class_name HandShape
extends Resource
## Skin of a first-person hand, made by tools/models/hand_mesh.py: palm, fingers and fingertips.

@export var meshes: Array[ArrayMesh] = []
## Place of every bone in the open hand: palm, three per finger, two for the thumb.
@export var rests: Array[Transform3D] = []
