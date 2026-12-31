extends Node3D
## Pictures of a parry on one sheet each. After `--`: folder, then "govde" for all bodies as others see them,
## or "goz" and character numbers for the own hands: calm, held up, blades meet, hanging low.

const STEP := 1.0 / 60.0
const NAMES: Array[String] = ["windy", "bulli", "foxi", "fismo", "morvi", "drak", "zappi", "hanz", "shad"]


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	if words[1] == "govde":
		await _bodies(words[0])
	else:
		await _hands(words[0], words.slice(2))
	get_tree().quit()


func _picture() -> Image:
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _bodies(folder: String) -> void:
	while not ClipPlayer.ensure_loaded():
		await get_tree().process_frame
	add_child(ArenaMap.new())
	var camera := Camera3D.new()
	add_child(camera)
	camera.fov = 32.0
	camera.make_current()
	camera.look_at_from_position(Vector3(-1.7, 1.5, -4.0), Vector3(0, 0.95, 0))
	var sheet: Image
	for index in NAMES.size():
		var model: CharacterModel = load("res://art/characters/%s_model.tscn" % NAMES[index]).instantiate()
		add_child(model)
		model.set_process(false)
		while Graphics.high and model._sculpture == null:
			model._process(0.001)
			await get_tree().process_frame
		var shots: Array[Callable] = [func() -> void: pass, func() -> void: model.raise_weapon(1.0), func() -> void: model.lower_weapon(1.0),
				func() -> void:
					model.set_motion(8.0, true)
					model.raise_weapon(1.0)]
		for shot in shots.size():
			model.set_motion(0.0, true)
			for i in 40:
				model._process(STEP)
			shots[shot].call()
			for i in 12:
				model._process(STEP)
			await get_tree().process_frame
			var picture := await _picture()
			var part := picture.get_region(Rect2i(picture.get_width() / 2 - 180, picture.get_height() / 2 - 300, 360, 600))
			part.resize(180, 300)
			if sheet == null:
				sheet = Image.create(180 * NAMES.size(), 300 * shots.size(), false, part.get_format())
			sheet.blit_rect(part, Rect2i(0, 0, 180, 300), Vector2i(180 * index, 300 * shot))
		model.free()
	sheet.save_png("%s/govde.png" % folder)


func _hands(folder: String, numbers: Array) -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var game: Match = main.get_node("Match")
	var local: LocalPlayer = main.get_node("LocalPlayer")
	var sheet: Image
	for row in numbers.size():
		main._on_practice_requested("Sen", int(numbers[row]), 0)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		game.bots_frozen = true
		main.get_node("Hints").hide()
		for i in 70:
			await get_tree().physics_frame
		var weapon: ViewmodelBase = local._viewmodel
		var shots: Array[Callable] = [func() -> void: pass, func() -> void: weapon.raise_weapon(1.0), func() -> void: weapon.meet_blade(),
				func() -> void: weapon.lower_weapon(1.0)]
		for shot in shots.size():
			shots[shot].call()
			for i in 3 if shot == 2 else 14:
				await get_tree().physics_frame
			var picture := await _picture()
			picture.resize(480, 270)
			if sheet == null:
				sheet = Image.create(480 * shots.size(), 270 * numbers.size(), false, picture.get_format())
			sheet.blit_rect(picture, Rect2i(0, 0, 480, 270), Vector2i(480 * shot, 270 * row))
		main._leave("", false)
		await get_tree().process_frame
	sheet.save_png("%s/goz_%s.png" % [folder, "".join(numbers)])
