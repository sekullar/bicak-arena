extends Node
## Pictures of the horror mode in its test room: gallop, wall, ceiling, pounce, the catch and the dev view.
## godot --path . res://art/preview/horror_shot.tscn -- FOLDER

var game: Node3D
var folder := ""


func _ready() -> void:
	folder = OS.get_cmdline_user_args()[0]
	game = load("res://horror/horror.tscn").instantiate()
	game.name = "Horror"
	add_child(game)
	await _wait(1.0)
	await _save("01_menu")
	game._open_test_room()
	game._bot.frozen = true
	await _wait(1.5)
	var eye := HorrorMap.place(3, 5) + Vector3(0, 0.05, 0)
	var wolf: Dictionary = game._bodies[game.BOT]
	await _look(eye, eye + Vector3(5, 1.1, 0))

	# Gallop towards the eye.
	await _wolf_at(eye + Vector3(5.0, 0, 0), eye)
	for i in 40:
		wolf.pos.x -= 4.0 / 60.0
		await get_tree().process_frame
		if i == 24:
			await _save("02_gallop")

	# The pounce, frame by frame.
	await _wolf_at(eye + Vector3(4.2, 0, 0), eye)
	await _wait(0.4)
	wolf.creature.pounce = 0.0
	var clock := 0.0
	for moment: Array in [[0.26, "03_windup"], [0.47, "04_takeoff"], [0.66, "05_flight"]]:
		while wolf.creature.pounce >= 0.0 and wolf.creature.pounce < moment[0]:
			clock += get_process_delta_time()
			if wolf.creature.pounce > 0.3:
				wolf.pos.x = maxf(wolf.pos.x - 10.0 * get_process_delta_time(), eye.x + 1.6)
			await get_tree().process_frame
		await _save(moment[1])

	# On the wall and on the ceiling. The frozen bot would keep wiping the hold, so nobody drives it.
	game._solo = false
	await _wait(0.6)
	var hall := HorrorMap.place(3, 5)
	await _look(hall + Vector3(-1.0, 0.05, 1.4), HorrorMap.place(4, 5) + Vector3(0, 1.3, -1.1))
	wolf.pos = HorrorMap.place(4, 5) + Vector3(0, 1.2, -1.5 + HorrorWolfMove.GAP)
	wolf.yaw = PI / 2
	wolf.flags = HorrorWolfMove.flags_of(Vector3.BACK)
	wolf.shown = wolf.pos + Vector3(0.3, 0, 0)
	wolf.creature.heading = Vector3.LEFT
	await _wait(0.8)
	await _save("06_wall")
	wolf.pos = hall + Vector3(3.0, 2.08, 0)
	wolf.flags = HorrorWolfMove.flags_of(Vector3.DOWN)
	wolf.yaw = PI / 2
	wolf.shown = wolf.pos
	await _look(hall + Vector3(-1.0, 0.05, 0), wolf.pos + Vector3(0, 0.6, 0))
	await _wait(0.8)
	await _save("07_ceiling")

	game._solo = true

	# Caught: what the victim sees.
	wolf.flags = 0
	wolf.pos = eye + Vector3(1.5, 0, 0)
	await _look(eye, eye + Vector3(3, 1.6, 0))
	game.rules.players[1].safe_until = 0.0
	game.rules.pin(game.BOT, 1)
	for i in 3:
		await _wait(0.45)
		await _save("08_pinned_%d" % i)
	game._on_dev("heal")
	game.rules.players[game.BOT].prey = 0
	await _wait(0.5)

	# Somebody else caught, seen from the side.
	var victim := eye + Vector3(3.0, 0, 0)
	game._add_body(77, HorrorRules.Role.SURVIVOR, victim)
	var friend: Dictionary = game._bodies[77]
	friend.state = HorrorRules.State.PINNED
	friend.yaw = 0.0
	wolf.pos = victim + Vector3(0.0, 0, -1.0)
	game.rules.players[game.BOT].stunned_until = game.rules.clock + 100.0
	await _look(eye + Vector3(0.8, 0, 1.0), victim + Vector3(0, 0.4, 0))
	await _wait(0.9)
	await _save("09_maul_side")
	game._forget(77)
	game.rules.players[game.BOT].stunned_until = 0.0

	# A seal struck and shattered.
	var seal: Vector3 = game.map.seals[0].global_position
	await _look(seal + Vector3(0.0, 0.05, 2.4) if seal.z < 0 else seal + Vector3(0.0, 0.05, -2.4), seal + Vector3(0, 1.0, 0))
	game._event("chain", [0, 0, false])
	await _wait(0.18)
	await _save("10_shatter")

	# The panel, full light and the view through walls.
	game._dev.on["bright"] = true
	game._dev.on["xray"] = true
	game._dev.toggle()
	wolf.pos = HorrorMap.place(9, 8)
	await _look(eye, eye + Vector3(5, 1.0, 1.0))
	await _wait(0.5)
	await _save("11_dev")

	# The big ward: one room of each use and a corridor.
	game._dev.on["bright"] = false
	game._dev.on["xray"] = false
	game._dev.toggle()
	HorrorMap.plan = HorrorMap.HUNT_PLAN
	game._restart_test(0)
	game._bot.frozen = true
	await _wait(1.0)
	var seen := {}
	for room: Array in HorrorWardPlan.ROOMS:
		if seen.has(room[4]) or room[2] < 5:
			continue
		seen[room[4]] = true
		var corner := HorrorMap.place(room[0], room[1]) + Vector3(0.3, 0.05, 0.3)
		await _look(corner, HorrorMap.place(room[0] + 3, room[1] + 3) + Vector3(0, 0.7, 0))
		await _wait(0.5)
		await _save("12_room_%s" % room[4])
	await _look(HorrorMap.place(21, 41) + Vector3(-9.0, 0.05, 0), HorrorMap.place(21, 41) + Vector3(0, 1.4, 0))
	await _wait(0.5)
	await _save("13_corridor")
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	await _wait(2.0)
	print("WARD ms: gpu ", RenderingServer.viewport_get_measured_render_time_gpu(view), " cpu ",
			RenderingServer.viewport_get_measured_render_time_cpu(view), " script ",
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, " cap ", Engine.max_fps)
	print("WARD FPS ", Engine.get_frames_per_second(), "  draw calls ",
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()


func _wolf_at(spot: Vector3, facing: Vector3) -> void:
	var wolf: Dictionary = game._bodies[game.BOT]
	wolf.pos = spot
	wolf.shown = spot
	wolf.yaw = atan2(spot.x - facing.x, spot.z - facing.z)
	wolf.flags = 0
	await get_tree().process_frame


func _look(from: Vector3, at: Vector3) -> void:
	game._body.teleport(from)
	var way := at - (from + Vector3.UP * 1.6)
	game._yaw = atan2(-way.x, -way.z)
	game._pitch = atan2(way.y, Vector2(way.x, way.z).length())
	await _wait(0.5)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _save(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, name_])
