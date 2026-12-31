extends Node3D
## Bulli's and Fismo's blows with the older clips (left) and with Mixamo's (right).
## godot --path . --write-movie OUT.avi --fixed-fps 30 res://art/preview/arena_mixamo_shot.tscn


## Sets which clips the model after it in the tree gets.
class Switch extends Node:
	var plain := false

	func _process(_delta: float) -> void:
		ClipPlayer.plain = plain


func _ready() -> void:
	add_child(ArenaMap.new())
	var camera := Camera3D.new()
	add_child(camera)
	camera.fov = 40.0
	camera.make_current()
	camera.look_at_from_position(Vector3(-0.9, 1.7, -5.2), Vector3(0, 1.0, 0))
	var title := Label3D.new()
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title.no_depth_test = true
	title.position = Vector3(0, 0.15, -1.0)
	title.font_size = 56
	add_child(title)
	for name_: String in ["bulli", "fismo"]:
		var made: Array[Node] = []
		var models: Array[CharacterModel] = []
		for old: bool in [true, false]:
			var switch := Switch.new()
			switch.plain = old
			add_child(switch)
			var model: CharacterModel = load("res://art/characters/%s_model.tscn" % name_).instantiate()
			add_child(model)
			model.position.x = 1.25 if old else -1.25
			var label := Label3D.new()
			label.text = "ESKI" if old else "YENI (Mixamo)"
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.position = Vector3(model.position.x, 2.55, 0)
			label.font_size = 56
			add_child(label)
			made.append_array([switch, model, label])
			models.append(model)
		title.text = name_.to_upper() + ": DURUS"
		for i in 600:
			await get_tree().process_frame
			if models[1]._sculpture != null and ClipPlayer.ensure_loaded():
				break
		for model in models:
			model.set_motion(0.0, true)
		await _wait(45)
		# [label, heavy, which of the two quick blows]
		for blow: Array in [["HIZLI 1", false, 1], ["HIZLI 2", false, 0], ["AGIR", true, 0]]:
			for round_ in 2:
				title.text = "%s: %s" % [name_.to_upper(), blow[0]]
				for model in models:
					model.set("_clip_blow", blow[2])
					model.play_attack(blow[1])
					model.set("_clip_blow", blow[2])
				await _wait(75 if blow[1] else 60)
		for node in made:
			node.queue_free()
		await get_tree().process_frame
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
