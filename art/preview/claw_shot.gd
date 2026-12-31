extends Node
## The four blows of the wolf, one after the other: seen from before it and out of its own eyes.
## godot --path . --fixed-fps 60 res://art/preview/claw_shot.tscn -- FOLDER front|own [film]



func _ready() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	var view: String = OS.get_cmdline_user_args()[1]
	var film := OS.get_cmdline_user_args().size() > 2
	var every := 2 if film else 4
	var shots := 26 if film else 11
	var game: Node3D = load("res://horror/horror.tscn").instantiate()
	game.name = "Horror"
	add_child(game)
	await _frames(40)
	game._open_test_room()
	game._bot.frozen = true
	await _frames(60)
	var spot := HorrorMap.place(3, 5) + Vector3(0, 0.05, 0)
	if view == "own":
		game._restart_test(HorrorRules.Role.WOLF)
		game._bot.frozen = true
		await _frames(80)
		game._body.teleport(spot)
		game._yaw = -PI / 2
		game._pitch = -0.05
		game._bot.place(spot + Vector3(2.6, 0, 0))
		game._bodies[game.BOT].pos = spot + Vector3(2.6, 0, 0)
		game._bodies[game.BOT].shown = spot + Vector3(2.6, 0, 0)
	else:
		game._bot.place(spot)
		game._bodies[game.BOT].pos = spot
		game._bodies[game.BOT].shown = spot
		game._bodies[game.BOT].yaw = -PI / 2
		game._body.teleport(spot + Vector3(2.0, 0, 4.0))
		game._dev.on["bright"] = true
		game.ui.visible = false
		var lens := Camera3D.new()
		lens.fov = 48.0
		add_child(lens)
		lens.look_at_from_position(spot + Vector3(3.3, 1.35, 1.5), spot + Vector3(0.3, 1.1, 0))
		lens.make_current()
		var lamp := OmniLight3D.new()
		lamp.light_energy = 2.0
		lamp.omni_range = 7.0
		lamp.shadow_enabled = true
		add_child(lamp)
		lamp.global_position = spot + Vector3(2.4, 2.5, -1.2)
	await _frames(40)
	for blow in 4:
		if view == "own":
			game._claw_wait = 0.0
			game._click()
		else:
			game._bodies[game.BOT].creature.strike()
		for i in shots:
			await _frames(every)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%d_%02d.png" % [folder, view, blow, i])
		await _frames(24)
	print("CLAWS done ", view)
	get_tree().quit()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
