extends Node3D
## Pictures of the reactions to blows, of falling bodies and of the slide, as others see them. After `--`: folder, names.
## With "goz" and a character number instead of names: slide, hit and kill through the own eyes.

const STEP := 1.0 / 60.0

var _camera := Camera3D.new()


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	if words.has("goz"):
		await _through_eyes(words[0], int(words[2]))
		get_tree().quit()
		return
	while not ClipPlayer.ensure_loaded():
		await get_tree().process_frame
	add_child(ArenaMap.new())
	var ground := StaticBody3D.new()
	var form := CollisionShape3D.new()
	form.shape = WorldBoundaryShape3D.new()
	ground.add_child(form)
	add_child(ground)
	var plate := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(40, 40)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.42, 0.40, 0.38)
	mesh.material = stone
	plate.mesh = mesh
	add_child(plate)
	add_child(_camera)
	_camera.fov = 40.0
	_camera.make_current()
	_camera.look_at_from_position(Vector3(-4.4, 1.7, -2.6), Vector3(0, 0.85, 0.2))
	for name_ in words.slice(1):
		var model: CharacterModel = load("res://art/characters/%s_model.tscn" % name_).instantiate()
		add_child(model)
		model.set_process(false)
		while Graphics.high and model._sculpture == null:
			model._process(0.001)
			await get_tree().process_frame
		# Blows from the front, the side and behind; the camera stands to the left in front.
		var ways := {"on": Vector3(0, 0, 1), "yan": Vector3(1, 0, 0), "arka": Vector3(0, 0, -1)}
		for way: String in ways:
			model.set_motion(0.0, true)
			_run(model, 60)
			model.play_hit(1.0, ways[way] * 13.0)
			for shot: int in [2, 4, 8]:
				_run(model, shot)
				await _shot("%s/%s_vur_%s_%d.png" % [words[0], name_, way, shot])
			_run(model, 60)
		for speed: float in [13.0]:
			model.set_motion(speed, true)
			_run(model, 40)
			model.set_sliding(true)
			for shot: int in [4, 6, 14, 14]:
				_run(model, shot)
				await _shot("%s/%s_kay_%02d.png" % [words[0], name_, roundi(model._slide_time * 60.0)])
			model.play_attack(false)
			_run(model, 9)
			await _shot("%s/%s_kay_vur.png" % [words[0], name_])
			model.set_sliding(false)
		model.set_motion(0.0, true)
		_run(model, 60)
		model.play_death(Vector3(9, 0, 9))
		for shot: int in [8, 12, 16]:
			_run(model, shot)
			await _shot("%s/%s_ol_%d.png" % [words[0], name_, shot])
		model.free()
	get_tree().quit()


func _through_eyes(folder: String, character: int) -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main._on_practice_requested("Sen", character, 0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var game: Match = main.get_node("Match")
	var local: LocalPlayer = main.get_node("LocalPlayer")
	var me := game.local_fighter()
	var bot: Fighter
	for fighter: Fighter in game.fighters.values():
		fighter.brain = null
		if fighter != me:
			bot = fighter
			fighter.teleport(Vector3(-20 + fighter.id, 0.1, 28))
	me.teleport(Vector3(0, 0.1, 9))
	local._yaw = 0.0
	local._pitch = 0.0
	await get_tree().create_timer(3.5).timeout
	await _shot("%s/goz%d_dur.png" % [folder, character])
	me.velocity = Vector3(0, 0, -17)
	me._slide_left = 0.75
	await get_tree().create_timer(0.3).timeout
	await _shot("%s/goz%d_kay.png" % [folder, character])
	await get_tree().create_timer(1.0).timeout
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(4, 4, 0.4)
	wall.add_child(shape)
	add_child(wall)
	for step: String in ["agir", "yeni"]:
		Feel.weighty = step == "agir"
		me.teleport(Vector3(0, 0.1, 9))
		bot.teleport(Vector3(6, 0.1, 0))
		wall.global_position = Vector3(0, 1.5, 7.5)
		await get_tree().create_timer(1.0).timeout
		local.press_attack(true)
		while local._viewmodel._freeze_left <= 0.0:
			await get_tree().process_frame
		for shot in 5:
			await _shot("%s/goz%d_duvar_%s_%d.png" % [folder, character, step, shot])
	wall.free()
	for step: String in ["agir", "yeni"]:
		Feel.weighty = step == "agir"
		me.teleport(Vector3(0, 0.1, 9))
		bot.teleport(Vector3(0.2, 0.1, 7.0))
		bot.look_yaw = PI
		bot.health = 1000
		await get_tree().create_timer(1.0).timeout
		bot.protected_until = 0.0
		var health := bot.health
		local.press_attack(false)
		while bot.health == health:
			await get_tree().physics_frame
		for shot in 5:
			await _shot("%s/goz%d_%s_%d.png" % [folder, character, step, shot])
	Feel.weighty = true
	me.teleport(Vector3(0, 0.1, 9))
	bot.teleport(Vector3(0, 0.1, 6.6))
	bot.look_yaw = PI
	bot.health = 1
	await get_tree().create_timer(1.2).timeout
	bot.protected_until = 0.0
	local.press_attack(true)
	while bot.alive:
		await get_tree().physics_frame
	for shot in 4:
		await _shot("%s/goz%d_oldur_%d.png" % [folder, character, shot])
		await get_tree().create_timer(0.07).timeout


func _run(model: CharacterModel, ticks: int) -> void:
	for i in ticks:
		model._process(STEP)


func _shot(path: String) -> void:
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
