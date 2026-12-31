extends Node
## The big ward: how long it takes to build, how fast it runs along its corridors, and pictures of it.
## godot --path . res://art/preview/ward_shot.tscn -- FOLDER


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var folder := OS.get_cmdline_user_args()[0]
	var game: Node3D = load("res://horror/horror.tscn").instantiate()
	add_child(game)
	game._host("Test", true)
	game.forced_kind = HorrorRules.Kind.WOLF
	var before := Time.get_ticks_msec()
	game.start_hunt(0)
	print("WARD built in %d ms, %d nodes, %d lamps" % [Time.get_ticks_msec() - before,
			game.map.find_children("*", "", true, false).size(), game.map._lamps.size()])
	game.ui.hud.skip_wheel()
	game._locked = 0.0
	game._bot.frozen = true
	game._bot.place(Vector3.ZERO)
	await get_tree().create_timer(1.0).timeout
	var width := HorrorMap.plan[0].length()
	var rows := HorrorMap.plan.size()
	# Corridor cells that see far, spread over the map.
	var spots: Array[Array] = []
	for row in range(1, rows - 3):
		for column in range(1, width - 1):
			for way: Vector2i in [Vector2i.RIGHT, Vector2i.UP]:
				var open := 0
				var at := Vector2i(column, row)
				while HorrorMap.plan[at.y][at.x] != "#" and HorrorMap._room_at(at.x, at.y) < 0:
					open += 1
					at += way
				if open >= 9:
					spots.append([Vector2i(column, row), way])
	seed(3)
	spots.shuffle()
	var all: Array[float] = []
	var worst := 1000.0
	for i in mini(spots.size(), 24):
		var spot: Array = spots[i]
		game._body.teleport(HorrorMap.place(spot[0].x, spot[0].y) + Vector3(0, 0.05, 0))
		game._yaw = -PI / 2 if spot[1] == Vector2i.RIGHT else 0.0
		await get_tree().create_timer(0.25).timeout
		var from := Time.get_ticks_usec()
		for k in 60:
			await get_tree().process_frame
		var fps := 60.0e6 / (Time.get_ticks_usec() - from)
		all.append(fps)
		worst = minf(worst, fps)
		if i < 8:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/ward_%d.png" % [folder, i])
	all.sort()
	print("WARD %d views, median %.0f fps, worst %.0f fps" % [all.size(), all[all.size() / 2], worst])
	get_tree().quit()
