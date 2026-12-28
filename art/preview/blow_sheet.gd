extends Node3D
## The stance and the three blows of characters as seen by an opponent, one row each. After `--`: folder, names.

const SHARES := [0.0, 0.15, 0.3, 0.5, 0.75, 0.97]


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	add_child(ArenaMap.new())
	var camera := Camera3D.new()
	add_child(camera)
	camera.fov = 40.0
	camera.make_current()
	camera.look_at_from_position(Vector3(-1.1, 1.5, -3.3), Vector3(0, 1.0, 0))
	for name_: String in arguments.slice(1):
		var model: CharacterModel = load("res://art/characters/%s_model.tscn" % name_).instantiate()
		add_child(model)
		model.set_process(false)
		for i in 600:
			model._process(0.001)
			if model._sculpture != null and ClipPlayer.ensure_loaded():
				break
			await get_tree().process_frame
		for blow in 3:
			model.reset_pose()
			model.set_motion(0.0, true)
			for i in 60:
				model._process(1.0 / 60.0)
			model.set("_clip_blow", 1 - blow if blow < 2 else 0)
			model.play_attack(blow == 2)
			var length: float = model._get_attack_duration(blow == 2)
			var time := 0.0
			for shot in SHARES.size():
				while time < length * SHARES[shot]:
					model._process(1.0 / 120.0)
					time += 1.0 / 120.0
				for i in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s_%d_%d.png" % [arguments[0], name_, blow, shot])
		model.free()
	get_tree().quit()
