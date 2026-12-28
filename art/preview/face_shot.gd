extends Node3D
## The face of a character: from the front, then with the head turned and lowered. After `--`: file, model.


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	get_window().size = Vector2i(1500, 560)
	add_child(ArenaMap.new())
	var turns := [Vector3.ZERO, Vector3(0.0, 0.35, 0.0), Vector3(0.0, -0.35, 0.0), Vector3(-0.3, 0.0, 0.0), Vector3(0.25, 0.0, 0.0)]
	var camera := Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 0.56
	for i in 12:
		await get_tree().process_frame
	for i in turns.size():
		var model: CharacterModel = load("res://art/characters/%s_model.tscn" % arguments[1]).instantiate()
		add_child(model)
		model.position.x = (2 - i) * 0.30 * 1.0
		model.set_process(false)
		while model._sculpture == null:
			await get_tree().process_frame
			model._process(0.02)
		model._hips.rotation = Vector3.ZERO
		model._torso.rotation = Vector3.ZERO
		model._head.rotation = turns[i]
		model._sculpture.follow(0.0)
		var head := model._head.global_position
		camera.position = Vector3(head.x, head.y + 0.08, -4.0)
		camera.rotation = Vector3(0.0, PI, 0.0)
		for k in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var picture := get_viewport().get_texture().get_image().get_region(Rect2i(600, 0, 300, 560))
		picture.save_png("%s_%d.png" % [arguments[0], i])
		model.free()
	get_tree().quit()
