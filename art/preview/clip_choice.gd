extends Node3D
## Sheets of a character making candidate blows. After `--`: folder, character, then CLIP:speed[:m]. Without clips: a list.


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	while not ClipPlayer.ensure_loaded():
		await get_tree().process_frame
	if words.size() < 3:
		for src in ClipPlayer._sources:
			for clip in src.player.get_animation_list():
				if clip.contains("Attack") or clip.contains("Sword") or clip.contains("Melee") or clip.contains("GS_") or clip.contains("Throw"):
					print("CLIP %s %.2f peak %.2f" % [clip, src.player.get_animation(clip).length, src.peak(clip)])
		get_tree().quit()
		return
	add_child(ArenaMap.new())
	var camera := Camera3D.new()
	add_child(camera)
	camera.fov = 40.0
	camera.make_current()
	camera.look_at_from_position(Vector3(-1.6, 1.5, -3.6), Vector3(0, 0.95, 0))
	var model: CharacterModel = load("res://art/characters/%s_model.tscn" % words[1]).instantiate()
	add_child(model)
	model.set_process(false)
	while model._sculpture == null:
		model._process(0.001)
		await get_tree().process_frame

	for word in words.slice(2):
		var parts := word.split(":")
		ClipPlayer.trial = [parts[0], float(parts[1]), parts.size() > 2, false]
		model.reset_pose()
		for i in 60:
			model._process(1.0 / 60.0)
		model.play_attack(false)
		for shot in 10:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [words[0], word.replace(":", "-"), shot])
			for i in (2 if shot < 5 else 5):
				model._process(1.0 / 60.0)
	get_tree().quit()
