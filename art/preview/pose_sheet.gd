extends Node3D
## Every row one movement of a character model, every column one moment. After `--`: output file, model name,
## degrees of turn, then rows such as guard:0.5:0.25@0.1,0.3 (gesture:length:hold@moments), quick@.., heavy@.., run@.., idle@..


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	var map := ArenaMap.new()
	add_child(map)
	var rows := arguments.slice(3)
	var widest := 1
	for r in rows.size():
		var moments := rows[r].split("@")[1].split(",")
		widest = maxi(widest, moments.size())
		for c in moments.size():
			_place(arguments[1], rows[r].split("@")[0], float(moments[c]), Vector3(c * 2.3, -r * 2.7, 0.0), deg_to_rad(float(arguments[2])))
	var camera := Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = rows.size() * 2.7
	camera.position = Vector3((widest - 1) * 1.15, 1.15 - (rows.size() - 1) * 1.35, 12.0)
	get_window().size = Vector2i(widest * 260, rows.size() * 305) * maxi(1, int(OS.get_environment("BICAK_BUYUK")))
	# Images of a dash fade; hold them for the picture.
	Engine.time_scale = 0.01
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(arguments[0])
	get_tree().quit()


func _place(model_name: String, movement: String, moment: float, at: Vector3, turn: float) -> void:
	var model: CharacterModel = load("res://art/characters/%s_model.tscn" % model_name).instantiate()
	var place := Node3D.new()
	add_child(place)
	place.add_child(model)
	place.position = at
	place.rotation.y = PI + turn
	model.set_process(false)
	model.set_physics_process(false)
	var parts := movement.split(":")
	model.set_motion(12.0 if parts[0] == "run" else 0.0, true)
	for i in 60:
		model._process(1.0 / 60.0)
	match parts[0]:
		"quick", "heavy":
			model.play_attack(parts[0] == "heavy")
		"back", "third", "fourth":
			for cut in ["back", "third", "fourth"].find(parts[0]) + 2:
				for i in 26:
					model._process(1.0 / 60.0)
				model.play_attack(false)
		"parry":
			model.play_gesture(&"guard", 0.5, 0.25)
			for i in 30:
				model._process(1.0 / 60.0)
			model.parry()
		"death":
			model.play_death()
		"run", "idle", "dash":
			pass
		_:
			model.play_gesture(StringName(parts[0]), float(parts[1]), float(parts[2]) if parts.size() > 2 else -1.0)
	for i in roundi(moment * 60.0):
		if parts[0] == "dash":
			# The last step ends at the place in the sheet.
			model.get_parent().position = at + Vector3(-(roundi(moment * 60.0) - 1 - i) * 0.45, 0.0, 0.0)
		model._process(1.0 / 60.0)
