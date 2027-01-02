extends Node
## The witch, the mimic and the blood in the test room.
## godot --path . --fixed-fps 30 res://art/preview/fiend_shot.tscn -- FOLDER

var game: Node3D
var folder := ""


func _ready() -> void:
	Passage.hurried = true
	folder = OS.get_cmdline_user_args()[0]
	game = load("res://horror/horror.tscn").instantiate()
	game.name = "Horror"
	add_child(game)
	await _wait(0.5)
	game._open_test_room()
	var spot := HorrorMap.place(3, 5) + Vector3(0, 0.05, 0)
	for kind: String in ["witch", "mimic"]:
		game._on_dev("bot_" + kind)
		await _wait(0.4)
		game._bot.frozen = true
		game._light_on = true
		var it: Dictionary = game._bodies[game.BOT]
		if kind == "mimic":
			await _put(it, spot, 2.3)
			await _save("mimic_0mask")
			game._solo = false
			it.flags = 0
			await _wait(0.1)
			await _save("mimic_1split")
			await _wait(2.8)
		await _put(it, spot, 2.4)
		await _save(kind + "_2stand")
		it.creature.swipe = 0.0
		for i in 3:
			await _wait(0.12)
			await _save("%s_3swipe%d" % [kind, i])
		await _wait(0.8)
		it.creature.cry = 0.0
		await _wait(1.0)
		await _save(kind + "_4roar")
		await _wait(2.0)
		game._solo = false
		# Coming closer, on the wall, under the ceiling.
		await _put(it, spot, 5.5)
		for i in 24:
			it.pos.x -= 5.0 / 30.0
			await get_tree().process_frame
			if i == 16:
				await _save(kind + "_5run")
		it.pos = HorrorMap.place(4, 5) + Vector3(0, 1.2, -1.5 + HorrorWolfMove.GAP)
		it.flags = HorrorWolfMove.flags_of(Vector3.BACK)
		it.shown = it.pos
		for i in 24:
			it.pos.x -= 0.03
			await get_tree().process_frame
		await _save(kind + "_6wall")
		it.pos = HorrorMap.place(4, 5) + Vector3(0, 2.08, 0)
		it.flags = HorrorWolfMove.flags_of(Vector3.DOWN)
		it.shown = it.pos
		game._pitch = 0.35
		await _wait(0.7)
		await _save(kind + "_7ceiling")
		it.flags = 0
		game._solo = true
		if kind == "witch":
			await _put(it, spot, 5.5)
			game.rules.players[1].safe_until = 0.0
			game.powers._ready_at.clear()
			game.powers.act(game.BOT, "reach")
			await _wait(0.45)
			await _save("witch_8gather")
			await _wait(0.2)
			await _save("witch_8reach")
			await _wait(0.25)
			await _save("witch_9drag")
		else:
			game.rules.players[1].safe_until = 0.0
			it.pos = spot + Vector3(1.4, 0, 0)
			game.rules.pin(game.BOT, 1)
			await _wait(0.6)
		for i in 3:
			await _wait(0.6)
			await _save("%s_pin%d" % [kind, i])
		game._on_dev("heal")
		game.rules.players[game.BOT].prey = 0
	# Blood on somebody and on the walls, and the own hands.
	for kind: String in ["witch", "mimic", "wolf"]:
		game.forced_kind = -1
		game._on_dev(kind)
		await _wait(0.5)
		game._bot.frozen = true
		game._body.teleport(spot)
		game._yaw = -PI / 2
		game.powers.bare()
		var prey: Dictionary = game._bodies[game.BOT]
		prey.pos = spot + Vector3(2.0 if kind != "witch" else 5.0, 0, 0.4)
		prey.yaw = PI / 2
		game._bot.place(prey.pos)
		await _wait(0.5)
		await _save("own_%s_0" % kind)
		game.rules.players[game.BOT].safe_until = 0.0
		if kind == "witch":
			game.powers.press(KEY_E)
			await _wait(0.85)
			await _save("own_witch_1")
			await _wait(1.4)
			await _save("own_witch_2")
			await _wait(1.5)
			await _save("own_witch_3")
			continue
		game._claw_wait = 0.0
		game._click()
		await _wait(0.34)
		await _save("own_%s_1" % kind)
		await _wait(0.12)
		await _save("own_%s_2" % kind)
		await _wait(0.9)
		game._claw_wait = 0.0
		game._click()
		await _wait(0.4)
		await _save("own_%s_3" % kind)
		await _wait(2.0)
		await _save("own_%s_4" % kind)
	get_tree().quit()


func _put(it: Dictionary, spot: Vector3, far: float) -> void:
	game._body.teleport(spot)
	game._yaw = -PI / 2
	game._pitch = 0.0
	it.pos = spot + Vector3(far, 0, 0)
	it.shown = it.pos
	it.yaw = PI / 2
	game._bot.place(it.pos)
	await _wait(0.6)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _save(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, name_])
