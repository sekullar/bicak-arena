extends Node
## Frame time with 12 fighters in view. Run in a window, without --fixed-fps.


func _ready() -> void:
	MeshMerger.enabled = not OS.get_cmdline_user_args().has("unmerged")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var map := 0
	for argument in OS.get_cmdline_user_args():
		if argument.is_valid_int():
			map = int(argument)
	main._on_practice_requested("Sen", 1, map)
	var game: Match = main.get_node("Match")
	for i in 8:
		game._admit(-100 - i, "Kalabalık", i % Match.CHARACTERS.size())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var index := 0
	for fighter: Fighter in game.fighters.values():
		fighter.brain = null
		if fighter == game.local_fighter():
			fighter.teleport(Vector3(0, 0, 14))
		else:
			fighter.teleport(Vector3(-10 + index * 2, 0, -2 + index % 3))
			index += 1
	main.get_node("LocalPlayer")._yaw = 0.0
	await get_tree().create_timer(2.0).timeout
	var start := Time.get_ticks_usec()
	var worst := 0
	var last := start
	var frames := 0
	var abilities: Abilities = main.get_node("Abilities")
	var next_use := 0.0
	var slot := 0
	while Time.get_ticks_usec() - start < 5_000_000:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxi(worst, now - last)
		last = now
		frames += 1
		if OS.get_cmdline_user_args().has("abilities") and now - start > next_use:
			next_use += 1_000_000.0
			for fighter: Fighter in game.fighters.values():
				if fighter != game.local_fighter():
					abilities._perform(fighter.id, Abilities.LOADOUT[fighter.character][slot % 4],
							fighter.global_position, Vector3.BACK, Vector3(20, 0, 5))
			slot += 1
	print("fighters %d, %.0f fps, worst frame %.1f ms, draw calls %d, %s" % [
			game.fighters.size(), frames / 5.0, worst / 1000.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), DisplayServer.window_get_size()])
	get_tree().quit()
