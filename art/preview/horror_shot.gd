extends Node
## Pictures of the horror mode as the players see it: menu, wheel, corridor, seal, wolf, friend.
## godot --path . res://art/preview/horror_shot.tscn -- FOLDER


func _ready() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	var game: Node3D = load("res://horror/horror.tscn").instantiate()
	game.name = "Horror"
	add_child(game)
	await _wait(1.0)
	await _save(folder, "1_menu")
	game._host("Test", true)
	await _wait(0.5)
	await _save(folder, "2_lobby")
	game.start_hunt(0)
	await _wait(1.6)
	await _save(folder, "3_wheel_turning")
	await _wait(2.6)
	await _save(folder, "4_wheel")
	await _wait(1.0)
	game.set_physics_process(false)

	var seal: Vector3 = game.map.seals[0].global_position
	await _look(game, seal + Vector3(0.0, 0.0, 2.2), seal + Vector3(0, 0.6, 0))
	await _save(folder, "5_seal")
	game.map.show_chains(0, 1)
	await _save(folder, "6_seal_cut")

	# Down the long corridor at the start, the wolf and a friend in the light.
	var start := HorrorMap.places("P")[0]
	var wolf: Dictionary = game._bodies[game.BOT]
	for far: float in [3.0, 6.0]:
		wolf.pos = start + Vector3(far, 0.0, 0.0)
		wolf.shown = wolf.pos
		wolf.yaw = atan2(far, 0.0)
		await _look(game, start, wolf.pos + Vector3(0, 0.8, 0))
		await _save(folder, "7_wolf_%d" % int(far))
	wolf.yaw += PI / 2
	wolf.pos = start + Vector3(3.0, 0.0, 0.0)
	await _look(game, start, wolf.pos + Vector3(0, 0.6, 0))
	await _wait(0.5)
	await _save(folder, "8_wolf_side")

	wolf.pos = Vector3(100, 0, 100)
	game._add_body(77, HorrorRules.Role.SURVIVOR, start)
	var friend: Dictionary = game._bodies[77]
	friend.pos = start + Vector3(2.6, 0.0, 0.0)
	friend.shown = friend.pos
	friend.yaw = PI / 2
	friend.flags = game.LIGHT
	await _look(game, start, friend.pos + Vector3(0, 1.1, 0))
	await _wait(0.5)
	await _save(folder, "9_friend")
	friend.state = HorrorRules.State.DOWNED
	await _wait(0.8)
	await _save(folder, "10_downed")

	# The same hunt through the wolf's eyes, with something heard and something smelled.
	game.set_physics_process(true)
	game._end_hunt()
	game.start_hunt(1)
	await _wait(5.0)
	game.set_physics_process(false)
	game._bodies[game.BOT].pos = start + Vector3(2.6, 0.0, 0.0)
	await _look(game, start, start + Vector3(3.0, 0.6, 0.0))
	game.ui.hud.noises.append({"at": start + Vector3(8.0, 1.0, 1.5), "left": 6.0, "loud": true})
	for i in 4:
		game.ui.hud.scents.append({"at": start + Vector3(2.0 + i, 0.15, -0.6), "left": 5.0})
	await _wait(0.3)
	await _save(folder, "11_wolf_view")
	get_tree().quit()


func _look(game: Node3D, from: Vector3, at: Vector3) -> void:
	game._body.teleport(from + Vector3.UP * 0.05)
	var way := at - (from + Vector3.UP * 1.62)
	game._yaw = atan2(-way.x, -way.z)
	game._pitch = atan2(way.y, Vector2(way.x, way.z).length())
	await _wait(0.7)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _save(folder: String, name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, name_])
