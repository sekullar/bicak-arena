extends Node
## Eight bots fight on one map for a simulated minute. Arguments after `--`: map index and,
## in a window, a folder for screenshots. Reports falls and bots that got stuck.


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	var map := int(arguments[0])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main._on_practice_requested("Sen", map % 2, map)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var game: Match = main.get_node("Match")
	for i in 7:
		game._admit(-100 - i, "Bot %d" % (i + 4), i % 2).brain = BotBrain.new()
	main.get_node("LocalPlayer").autopilot = BotBrain.new()
	var falls := [0]
	var deaths := [0]
	game.fighter_died.connect(func(victim: Fighter, _attacker: Fighter) -> void:
		deaths[0] += 1
		if victim.global_position.y < game.arena.map.kill_height + 2.0:
			falls[0] += 1)
	var anchor := {}
	var still := {}
	var stuck: Array[String] = []
	for second in 60:
		for i in 60:
			await get_tree().physics_frame
		if arguments.size() > 1 and second in [4, 12, 20]:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/map%d_%d.jpg" % [arguments[1], map, second])
			if second == 20:
				get_tree().quit()
				return
		for fighter: Fighter in game.fighters.values():
			var at := fighter.global_position
			if not fighter.alive or at.distance_to(anchor.get(fighter.id, Vector3.INF)) > 1.5:
				anchor[fighter.id] = at
				still[fighter.id] = 0
			else:
				still[fighter.id] += 1
				if still[fighter.id] == 6:
					stuck.append("%s at %.1v" % [fighter.player_name, at])
	print("MAP %d %s: deaths %d, falls %d, stuck %s" % [map, MapList.MAPS[map].name, deaths[0], falls[0], stuck])
	get_tree().quit()
