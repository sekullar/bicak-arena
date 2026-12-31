class_name HorrorHide
extends RefCounted
## Dresses the witch, the mimic and the survivors: a copy of their mesh that remembers where every point was before it moved,
## and the material that lays threads and pores over it by those places.

## In place of a kind: the survivors, all in cloth.
const SURVIVOR := -1

static var _meshes: Dictionary = {}
static var _skins: Dictionary = {}


## The mesh with its first places and normals in CUSTOM0 and CUSTOM1.
static func mesh_of(from: Mesh) -> Mesh:
	if _meshes.has(from):
		return _meshes[from]
	var made := ArrayMesh.new()
	for surface in from.get_surface_count():
		var arrays := from.surface_get_arrays(surface)
		remember(arrays)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: Variant = arrays[Mesh.ARRAY_BONES]
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags(bones != null and bones.size() == points.size() * 8))
		made.surface_set_material(surface, from.surface_get_material(surface))
	_meshes[from] = made
	return made


static func flags(eight_bones := false) -> int:
	return Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT \
			| (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if eight_bones else 0)


static func remember(arrays: Array) -> void:
	for pair: Array in [[Mesh.ARRAY_VERTEX, Mesh.ARRAY_CUSTOM0], [Mesh.ARRAY_NORMAL, Mesh.ARRAY_CUSTOM1]]:
		arrays[pair[1]] = (arrays[pair[0]] as PackedVector3Array).to_byte_array().to_float32_array()


## Made from the material the model came with.
static func skin_of(bare: StandardMaterial3D, kind: int) -> ShaderMaterial:
	if _skins.has(bare):
		return _skins[bare]
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://horror/hide.gdshader")
	var witch := kind == HorrorRules.Kind.WITCH
	var cloth := "burlap" if witch else "weave"
	skin.set_shader_parameter("colour", bare.albedo_texture)
	skin.set_shader_parameter("detail", bare.normal_texture)
	skin.set_shader_parameter("cloth_colour", load("res://horror/textures/%s_colour.jpg" % cloth))
	skin.set_shader_parameter("cloth_normal", load("res://horror/textures/%s_normal.jpg" % cloth))
	skin.set_shader_parameter("hide_colour", load("res://horror/textures/hide_colour.jpg"))
	skin.set_shader_parameter("hide_normal", load("res://horror/textures/hide_normal.jpg"))
	skin.set_shader_parameter("stains", load("res://horror/textures/wall_rough.jpg"))
	skin.set_shader_parameter("cloth_tiles", 6.0 if witch else 5.0)
	skin.set_shader_parameter("cloth_depth", 1.1 if witch else 1.3)
	skin.set_shader_parameter("bare", 0.0 if kind == SURVIVOR else 1.0)
	skin.set_shader_parameter("hide_tiles", 7.0)
	skin.set_shader_parameter("hide_depth", 1.6)
	skin.set_shader_parameter("hide_wet", 0.15 if witch else 0.8)
	_skins[bare] = skin
	return skin


## Puts both onto a part of a model.
static func dress(part: MeshInstance3D, kind: int) -> void:
	var from := part.mesh
	part.mesh = mesh_of(from)
	for i in from.get_surface_count():
		part.set_surface_override_material(i, skin_of(from.surface_get_material(i), kind))
