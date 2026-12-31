extends Node
## The catch seen by others, the wall walk and the wolf's own hands.
## godot --path . --fixed-fps 60 res://art/preview/fight_shot.tscn -- FOLDER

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
	var wolf: Dictionary = game._bodies[game.BOT]

	# Walking sideways along a wall.
	var hall := HorrorMap.place(3, 5)
	_look(hall + Vector3(-0.5, 0.0, 1.4), HorrorMap.place(4, 5) + Vector3(0, 1.3, -1.1))
	wolf.pos = HorrorMap.place(3, 5) + Vector3(1.0, 1.3, -1.5 + HorrorWolfMove.GAP)
	wolf.shown = wolf.pos
	wolf.yaw = PI / 2
	wolf.flags = HorrorWolfMove.flags_of(Vector3.BACK)
	await _frames(20)
	for i in 3:
		for f in 22:
			wolf.pos.x += 2.4 / 60.0
			await get_tree().process_frame
		await _save("wall_%d" % i)

	# Somebody else torn at, from the side.
	wolf.flags = 0
	var victim := eye + Vector3(3.0, 0, 0.5)
	game._add_body(77, HorrorRules.Role.SURVIVOR, victim)
	var friend: Dictionary = game._bodies[77]
	friend.state = HorrorRules.State.PINNED
	wolf.pos = victim + Vector3(0.0, 0, -1.0)
	wolf.shown = wolf.pos
	game.rules.players[game.BOT].stunned_until = game.rules.clock + 100.0
	_look(victim + Vector3(-1.9, 0.6, 0.6), victim + Vector3(0, 0.3, 0.6))
	var passed := 0
	for at: Array in [[50, "side_pin"], [112, "side_bite"], [144, "side_slash1"], [172, "side_slash2"]]:
		await _frames(at[0] - passed)
		passed = at[0]
		await _save(at[1])
	game._forget(77)
	game.rules.players[game.BOT].stunned_until = 0.0

	# As the wolf: the strike, then astride its own prey.
	game._solo = true
	game._restart_test(HorrorRules.Role.WOLF)
	game._bot.frozen = true
	await _frames(100)
	game._dev.on["bright"] = false
	_look(eye, eye + Vector3(5, 1.0, 0))
	game._bodies[game.BOT].pos = eye + Vector3(1.4, 0, 0)
	game._bot.place(eye + Vector3(1.4, 0, 0))
	await _frames(30)
	game._click()
	await _frames(10)
	await _save("own_strike")
	await _frames(40)
	game.rules.players[game.BOT].safe_until = 0.0
	game.rules.players[1].stunned_until = 0.0
	game.rules.pin(1, game.BOT)
	passed = 0
	for at: Array in [[36, "own_pin"], [50, "own_bite"], [133, "own_slash"]]:
		await _frames(at[0] - passed)
		passed = at[0]
		await _save(at[1])
	get_tree().quit()


func _look(from: Vector3, at: Vector3) -> void:
	game._body.teleport(from)
	var way := at - (from + Vector3.UP * 1.6)
	game._yaw = atan2(-way.x, -way.z)
	game._pitch = atan2(way.y, Vector2(way.x, way.z).length())


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _save(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, name_])
