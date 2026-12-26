extends SceneTree
## Turns the file of hand_mesh.py into art/weapons/hands/*.res, for both sides.

const FOLDER := "res://art/weapons/hands"
const MIRROR := Basis(Vector3.LEFT, Vector3.UP, Vector3.BACK)


func _init() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for kind: String in ["plain", "claws"]:
		for left: bool in [false, true]:
			var shape := HandShape.new()
			for part: Dictionary in data[kind]:
				shape.meshes.append(_mesh(part, left))
			shape.rests = _rests(data.rests, left)
			var path := "%s/%s_%s.res" % [FOLDER, kind, "left" if left else "right"]
			print(path, " ", error_string(ResourceSaver.save(shape, path, ResourceSaver.FLAG_COMPRESS)))
	quit()


func _rests(frames: Array, left: bool) -> Array[Transform3D]:
	var rests: Array[Transform3D] = [Transform3D.IDENTITY]
	for frame: Dictionary in frames:
		var b: Array = frame.basis
		var basis := Basis(Vector3(b[0], b[3], b[6]), Vector3(b[1], b[4], b[7]), Vector3(b[2], b[5], b[8]))
		var at := Vector3(frame.at[0], frame.at[1], frame.at[2])
		if left:
			basis = MIRROR * basis * MIRROR
			at = MIRROR * at
		for length: float in frame.lengths:
			rests.append(Transform3D(basis, at))
			at -= basis.z * length
	return rests


func _mesh(part: Dictionary, left: bool) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tones := PackedColorArray()
	var places := PackedFloat32Array()
	var turn := MIRROR if left else Basis.IDENTITY
	for i: int in part.tone.size():
		var point := turn * Vector3(part.points[i * 3], part.points[i * 3 + 1], part.points[i * 3 + 2])
		points.append(point)
		normals.append(turn * Vector3(part.normals[i * 3], part.normals[i * 3 + 1], part.normals[i * 3 + 2]))
		tones.append(Color(part.tone[i], part.tone[i], part.tone[i]))
		places.append_array([point.x, point.y, point.z, 2.0])
	var index := PackedInt32Array(part.index)
	if left:
		index.reverse()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = tones
	arrays[Mesh.ARRAY_CUSTOM0] = places
	arrays[Mesh.ARRAY_BONES] = PackedInt32Array(part.bones)
	arrays[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(part.weights)
	arrays[Mesh.ARRAY_INDEX] = index
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return mesh
