extends Node
## The hands on screen: the survivor's knife, the wolf's arms in a leap and the clouds of noise.
## godot --path . res://art/preview/hand_shot.tscn -- FOLDER

var game: Node3D
var folder := ""


func _ready() -> void:
	folder = OS.get_cmdline_user_args()[0]
	game = load("res://horror/horror.tscn").instantiate()
	game.name = "Horror"
	add_child(game)
	await _wait(1.0)
	game._open_test_room()
	game._bot.frozen = true
	await _wait(1.5)
	game._dev.on["god"] = true
	var eye := HorrorMap.place(3, 5) + Vector3(0, 0.05, 0)
	await _look(eye, eye + Vector3(5, 1.4, 0))
	await _wait(0.6)
	await _save("knife_rest")
	game._knife.slash()
	for moment: Array in [[0.3, "knife_up"], [0.5, "knife_cut"]]:
		while game._knife._slash >= 0.0 and game._knife._slash < moment[0]:
			await get_tree().process_frame
		await _save(moment[1])

	game._restart_test(HorrorRules.Role.WOLF)
	game._bot.frozen = true
	await _wait(1.5)
	await _look(eye, eye + Vector3(5, 1.0, 0))
	await _wait(0.6)
	await _save("wolf_rest")
	game.ui.hud.noises.append({"at": eye + Vector3(7, 1, 2), "left": 7.0, "loud": false, "seed": 1.0})
	game.ui.hud.noises.append({"at": eye + Vector3(-7, 1, 2), "left": 7.0, "loud": true, "seed": 4.0})
	await _wait(0.5)
	await _save("wolf_noise")
	game._leap_in = game.POUNCE_GROWL
	await _wait(0.17)
	await _save("wolf_windup")
	while not game._body.is_forced():
		await get_tree().process_frame
	await _wait(0.14)
	await _save("wolf_flight")
	await _wait(0.5)
	await _save("wolf_land")

	# A leap at the eye, seen from the front.
	game._restart_test(HorrorRules.Role.SURVIVOR)
	game._bot.frozen = true
	await _wait(1.5)
	game._dev.on["god"] = true
	var wolf: Dictionary = game._bodies[game.BOT]
	await _look(eye, eye + Vector3(5, 1.0, 0))
	wolf.pos = eye + Vector3(4.5, 0, 1.6)
	wolf.shown = wolf.pos
	wolf.yaw = PI / 2
	await _wait(0.6)
	wolf.creature.pounce = 0.0
	for moment: Array in [[0.18, "leap_1"], [0.34, "leap_2"], [0.47, "leap_3"], [0.62, "leap_4"], [0.78, "leap_5"]]:
		while wolf.creature.pounce >= 0.0 and wolf.creature.pounce < moment[0]:
			if wolf.creature.pounce > 0.22 and wolf.creature.pounce < 0.72:
				wolf.pos.x = maxf(wolf.pos.x - 5.0 * get_process_delta_time(), eye.x + 2.2)
			await get_tree().process_frame
		await _save(moment[1])
	get_tree().quit()


func _look(from: Vector3, at: Vector3) -> void:
	game._body.teleport(from)
	var way := at - (from + Vector3.UP * 1.6)
	game._yaw = atan2(-way.x, -way.z)
	game._pitch = atan2(way.y, Vector2(way.x, way.z).length())
	await _wait(0.4)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _save(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, name_])
