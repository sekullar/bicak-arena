extends Node3D
## Close pictures of a character through a normal camera on the real map.
## After `--`: output folder, character name, then movement@moment (idle, run, quick, heavy).

const VIEWS := {"yuz": [Vector3(0.12, 1.72, -1.0), Vector3(0, 1.66, 0), 32.0], "el": [Vector3(0.55, 1.25, -1.25), Vector3(0.05, 1.05, -0.2), 36.0],
		"on": [Vector3(1.0, 1.4, -3.2), Vector3(0, 0.95, 0), 42.0], "arka": [Vector3(-1.4, 1.6, 3.0), Vector3(0, 0.95, 0), 42.0]}


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	add_child(ArenaMap.new())
	var ground := MeshInstance3D.new()
	ground.mesh = BoxMesh.new()
	ground.mesh.size = Vector3(40, 0.1, 40)
	ground.position.y = -0.05
	ground.material_override = ArenaMap._slab_material(Color(0.62, 0.55, 0.47))
	add_child(ground)
	var movement := arguments[2].split("@")
	var model: CharacterModel = load("res://art/characters/%s_model.tscn" % arguments[1]).instantiate()
	add_child(model)
	model.set_process(false)
	model.set_motion(12.0 if movement[0] == "run" else 0.0, true)
	for i in 60:
		model._process(1.0 / 60.0)
	if movement[0] in ["quick", "heavy"]:
		model.play_attack(movement[0] == "heavy")
	elif movement[0] == "crow":
		model.set_crow(true)
	elif movement[0] not in ["idle", "run"]:
		model.play_gesture(StringName(movement[0]), 0.6, 0.25)
	for i in int(float(movement[1]) * 60.0):
		model._process(1.0 / 60.0)
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	for view: String in VIEWS:
		var place: Array = VIEWS[view]
		camera.fov = place[2]
		camera.look_at_from_position(place[0], place[1])
		for frame in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [arguments[0], view])
	get_tree().quit()
