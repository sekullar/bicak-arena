extends Node
## A claw strike seen by others and by the wolf itself, then the kill and what is left.
## godot --path . --fixed-fps 60 res://art/preview/gore_shot.tscn -- FOLDER

var game: Node3D
var folder := ""


func _ready() -> void:
	folder = OS.get_cmdline_user_args()[0]
	game = load("res://horror/horror.tscn").instantiate()
	game.name = "Horror"
	add_child(game)
	await _frames(60)
	game._open_test_room()
	game._bot.frozen = true
	await _frames(100)
	game._solo = false
	game._dev.on["bright"] = true
	var eye := HorrorMap.place(3, 5) + Vector3(0, 0.05, 0)

	# The strike from the side, as another player sees it.
	var wolf: Dictionary = game._bodies[game.BOT]
	wolf.pos = eye + Vector3(2.6, 0, 0)
	wolf.shown = wolf.pos
	wolf.yaw = -PI / 2
	_look(eye + Vector3(2.9, 0, 2.3), wolf.pos + Vector3(0, 1.0, 0))
	await _frames(50)
	wolf.creature.swipe = 0.0
	wolf.creature.swipe_hand = 1.0
	var passed := 0
	for at: Array in [[10, "wind"], [16, "contact"], [23, "through"], [36, "back"]]:
		await _frames(at[0] - passed)
		passed = at[0]
		await _save("1_" + at[1])

	# Its own eyes.
	game._solo = true
	game._restart_test(HorrorRules.Role.WOLF)
	game._bot.frozen = true
	await _frames(100)
	game._dev.on["bright"] = true
	_look(eye, eye + Vector3(5, 1.2, 0))
	var prey := eye + Vector3(1.5, 0, 0)
	game._bot.place(prey)
	game._bodies[game.BOT].pos = prey
	await _frames(30)
	await _save("2_hands_rest")
	game._claw_wait = 0.0
	game._click()
	passed = 0
	for at: Array in [[10, "wind"], [16, "contact"], [24, "through"]]:
		await _frames(at[0] - passed)
		passed = at[0]
		await _save("2_" + at[1])

	# Three more blows kill; look at what is left.
	for i in 3:
		await _frames(70)
		game.rules.players[game.BOT].safe_until = 0.0
		game._claw_wait = 0.0
		game._claw_ready.clear()
		_look(eye, eye + Vector3(5, 1.2, 0))
		game._click()
		await _frames(30)
		print("blow ", i, " state ", game.rules.state_of(game.BOT), " hits ", game.rules.players[game.BOT].hits, " at ", game._bodies[game.BOT].pos, " me ", game._body.global_position)
	passed = 0
	for at: Array in [[24, "kill"], [50, "falling"], [110, "settled"], [360, "after"]]:
		await _frames(at[0] - passed)
		passed = at[0]
		_look(eye, prey + Vector3(0, 0.3, 0))
		await _frames(2)
		passed += 2
		if at[1] == "after":
			_look(prey + Vector3(-1.9, 0, 0.8), prey + Vector3(0, 0.1, 0))
			await _frames(30)
		await _save("3_" + at[1])
	get_tree().quit()


func _look(from: Vector3, at: Vector3) -> void:
	game._body.teleport(from)
	var way := at - (from + Vector3.UP * 1.3)
	game._yaw = atan2(-way.x, -way.z)
	game._pitch = atan2(way.y, Vector2(way.x, way.z).length())


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _save(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, name_])
