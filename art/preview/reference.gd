extends Node3D
## Front, side and back of characters on plain grey. After `--`: output folder, character names.


func _ready() -> void:
	SkinnedBody.enabled = false
	var arguments := OS.get_cmdline_user_args()
	var map := ArenaMap.new()
	add_child(map)
	var camera := Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(0, 1.2, 9)
	get_window().size = Vector2i(1500, 760)
	for i in range(1, arguments.size()):
		var views: Array[Node3D] = []
		var wide := 3.0 if arguments[i] in ["bulli", "foxi"] else 2.4
		for v in 3:
			var model: CharacterModel = load("res://art/characters/%s_model.tscn" % arguments[i]).instantiate()
			add_child(model)
			model.position = Vector3((v - 1) * wide, 0, 0)
			model.rotation.y = PI + [0.0, 1.45, PI][v]
			views.append(model)
		camera.size = wide * 3.0 * 760.0 / 1500.0
		camera.position.y = camera.size * 0.5 - 0.35
		for frame in 30:
			await get_tree().process_frame
		map._world.environment.background_mode = Environment.BG_COLOR
		map._world.environment.background_color = Color(0.62, 0.63, 0.66)
		map._world.environment.fog_enabled = false
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [arguments[0], arguments[i]])
		for view in views:
			view.queue_free()
	get_tree().quit()
