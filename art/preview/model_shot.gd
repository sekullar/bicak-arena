extends Node3D
## A model file beside the present character on the real map, from four sides.
## After `--`: output folder, path of a .glb, name of the character, optionally the turn of the file in degrees.

const NAMES: Array[String] = ["on", "yan", "arka", "capraz"]


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	add_child(ArenaMap.new())
	var ground := MeshInstance3D.new()
	ground.mesh = BoxMesh.new()
	ground.mesh.size = Vector3(40, 0.1, 40)
	ground.position.y = -0.05
	ground.material_override = ArenaMap._slab_material(Color(0.62, 0.55, 0.47))
	add_child(ground)
	var present: CharacterModel
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(arguments[1], state)
	assert(error == OK, "The model file cannot be read")
	var file := document.generate_scene(state)
	var fresh := Node3D.new()
	add_child(fresh)
	fresh.add_child(file)
	var box := _bounds(file)
	print("MODEL box ", box, " triangles ", _triangles(file))
	var size := 1.95 / box.size.y
	file.scale = Vector3.ONE * size
	file.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z) * size
	var turn := deg_to_rad(float(arguments[3]) if arguments.size() > 3 else 180.0)
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0, 1.35, 4.2)
	camera.rotation.x = -0.07
	camera.fov = 40
	camera.make_current()
	for i in 4:
		var angle: float = [PI, PI * 0.5, 0.0, PI * 0.82][i]
		if present:
			present.queue_free()
		present = load("res://art/characters/%s_model.tscn" % arguments[2]).instantiate()
		add_child(present)
		present.position = Vector3(-0.85, 0, 0)
		present.rotation.y = angle
		fresh.position = Vector3(0.85, 0, 0)
		fresh.rotation.y = angle + turn
		for frame in 40:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [arguments[0], NAMES[i]])
	get_tree().quit()


func _bounds(root: Node) -> AABB:
	var box := AABB()
	var first := true
	for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var part := node.transform * node.get_aabb()
		box = part if first else box.merge(part)
		first = false
	return box


func _triangles(root: Node) -> int:
	var count := 0
	for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for surface in node.mesh.get_surface_count():
			count += node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX].size() / 3
	return count
