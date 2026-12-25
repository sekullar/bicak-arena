class_name MeshMerger
## Joins parts that share a joint and a material into one mesh, which saves most
## draw calls of a character. The merged meshes are shared between all copies.

## Off only to measure the difference.
static var enabled := true

## Only this shader understands merged parts; others may need data that is dropped.
const TOON_SHADER := preload("res://art/toon/toon.gdshader")

static var _cache: Dictionary[String, ArrayMesh] = {}


## `key` names the kind of model; its parts must always be built in the same order.
static func merge(parts: Array[MeshInstance3D], key: String) -> Array[MeshInstance3D]:
	if not enabled:
		return parts
	var groups := {}
	var result: Array[MeshInstance3D] = []
	for part in parts:
		var material := part.material_override as ShaderMaterial
		if part.get_child_count() > 0 or material == null or material.shader != TOON_SHADER or not part.visible:
			result.append(part)
			continue
		var group := [part.get_parent(), part.material_override]
		if not groups.has(group):
			groups[group] = []
		groups[group].append(part)
	var index := 0
	for group: Array in groups:
		index += 1
		var members: Array = groups[group]
		if members.size() == 1:
			result.append(members[0])
			continue
		var name := "%s#%d" % [key, index]
		if not _cache.has(name):
			_cache[name] = _join(members)
		var merged := MeshInstance3D.new()
		merged.name = "Merged%d" % index
		merged.mesh = _cache[name]
		merged.material_override = group[1]
		(group[0] as Node).add_child(merged)
		result.append(merged)
		for member: MeshInstance3D in members:
			member.get_parent().remove_child(member)
			member.free()
	return result


static func _join(members: Array) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var origins := PackedFloat32Array()
	var indices := PackedInt32Array()
	for member: MeshInstance3D in members:
		var place := member.transform
		var turn := place.basis.inverse().transposed()
		var mirrored := place.basis.determinant() < 0.0
		for surface in member.mesh.get_surface_count():
			var arrays := member.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var point_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var tints: Variant = arrays[Mesh.ARRAY_COLOR]
			var corners: Variant = arrays[Mesh.ARRAY_INDEX]
			var first := vertices.size()
			for i in points.size():
				vertices.append(place * points[i])
				normals.append((turn * point_normals[i]).normalized())
				colors.append(tints[i] if tints != null else Color.WHITE)
				origins.append_array([points[i].x, points[i].y, points[i].z, 1.0])
			var list: PackedInt32Array = corners if corners != null else PackedInt32Array(range(points.size()))
			for i in range(0, list.size(), 3):
				indices.append(first + list[i])
				indices.append(first + list[i + (2 if mirrored else 1)])
				indices.append(first + list[i + (1 if mirrored else 2)])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_CUSTOM0] = origins
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
			Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return mesh
