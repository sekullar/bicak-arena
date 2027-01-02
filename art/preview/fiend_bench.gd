extends Node
## Frame times of the horror mode: each hunter close by, then with a blow of blood twice a second.


func _ready() -> void:
	Passage.hurried = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var game: Node3D = load("res://horror/horror.tscn").instantiate()
	add_child(game)
	game._open_test_room()
	for kind: String in ["wolf", "witch", "mimic"]:
		game._on_dev("bot_" + kind)
		await get_tree().create_timer(0.5).timeout
		game._bot.frozen = true
		game._yaw = -PI / 2
		game._body.teleport(HorrorMap.place(3, 5) + Vector3(0, 0.05, 0))
		game._bot.place(HorrorMap.place(4, 5))
		if kind == "mimic":
			game._bot._bare_until = 1e9
		await get_tree().create_timer(1.0).timeout
		for bleeding: bool in [false, true]:
			var times: Array[float] = []
			var clock := 0.0
			var next := 0.0
			while clock < 4.0:
				await get_tree().process_frame
				var step := get_process_delta_time()
				clock += step
				times.append(step)
				if bleeding and clock > next:
					next += 0.5
					game.blood.hit(HorrorMap.place(4, 5) + Vector3(0, 1.1, 0), Vector3(-1, 0.2, 0.3), 1.2)
			times.sort()
			print("BENCH %s %s: %.0f fps, slowest 1%% %.1f ms" % [kind, "blood" if bleeding else "calm",
					times.size() / clock, times[int(times.size() * 0.99)] * 1000.0])
	get_tree().quit()
