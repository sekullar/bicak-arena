extends Node3D
## Every character standing, running and striking, as others see it. After `--`: folder, names.


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	while not ClipPlayer.ensure_loaded():
		await get_tree().process_frame
	add_child(ArenaMap.new())
	var camera := Camera3D.new()
	add_child(camera)
	camera.fov = 40.0
	camera.make_current()
	camera.look_at_from_position(Vector3(-1.9, 1.5, -3.4), Vector3(0, 0.95, 0))
	for name_ in words.slice(1):
		var model: CharacterModel = load("res://art/characters/%s_model.tscn" % name_).instantiate()
		add_child(model)
		model.set_process(false)
		while model._sculpture == null:
			model._process(0.001)
			await get_tree().process_frame
		var shot := 0
		for job in [[0.0, -1, 1, 0], [8.0, -1, 3, 7], [12.0, -1, 2, 7], [0.0, 0, 6, 9], [8.0, 1, 6, 7]]:
			model.set_motion(job[0], true)
			for i in 60:
				model._process(1.0 / 60.0)
			if job[1] >= 0:
				model.set("_clip_blow", 1 - job[1])
				model.play_attack(false)
			for k in job[2]:
				for i in job[3]:
					model._process(1.0 / 60.0)
				for i in 2:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [words[0], name_, shot])
				shot += 1
		model.free()
	get_tree().quit()
