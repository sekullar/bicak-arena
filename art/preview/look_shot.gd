extends Node
## Pictures of the game in the current graphics quality (BICAK_GRAFIK=yuksek or dusuk).
## After `--`: output folder, map number, optionally "yetenek" for pictures of abilities.

var _folder := ""


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	_folder = arguments[0]
	var map := int(arguments[1])
	if arguments.has("hud"):
		pass
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main._on_practice_requested("Sen", 0, map)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var game: Match = main.get_node("Match")
	var local: LocalPlayer = main.get_node("LocalPlayer")
	for i in 3:
		game._admit(-100 - i, "Bot", 4 + i)
	var me := game.local_fighter()
	var index := 0
	for fighter: Fighter in game.fighters.values():
		fighter.brain = null
		if fighter != me:
			fighter.teleport(Vector3(-4.5 + index * 1.8, 0, 3.0))
			fighter.get("visual")
			index += 1
	main.get_node("Hints").hide()
	main.get_node("Hints/MapName").hide()
	main.get_node("Hints/MapName").modulate.a = 0.0
	if arguments.has("goz"):
		# Own abilities and blows through the own eyes, one character after the other.
		var abilities: Abilities = main.get_node("Abilities")
		var target: Fighter = game.fighters.values().filter(func(f: Fighter) -> bool: return f != me)[0]
		for pick: Array in [[3, 3, 0.9], [5, 3, 0.35], [6, 2, 0.75], [2, 3, 0.75], [4, 3, 0.5], [1, 1, 0.4]]:
			main._leave("", false)
			await get_tree().create_timer(0.2).timeout
			main._on_practice_requested("Sen", pick[0], map)
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			me = game.local_fighter()
			for fighter: Fighter in game.fighters.values():
				fighter.brain = null
				if fighter != me:
					target = fighter
					fighter.teleport(Vector3(-3.4 + fighter.id % 3, 0, 3.5))
			me.teleport(Vector3(-9, 0, 9))
			local._yaw = -0.8
			local._pitch = -0.05
			await get_tree().create_timer(0.7).timeout
			abilities._perform(me.id, Abilities.LOADOUT[pick[0]][pick[1]], me.global_position,
					-Basis.from_euler(Vector3(0, -0.8, 0)).z, target.global_position)
			await get_tree().create_timer(pick[2]).timeout
			await _shot("goz%d_%d" % [pick[0], map])
		HighFx.strike(game, target.global_position + Vector3.UP * 1.2, Vector3.FORWARD, true, Color(1.0, 0.62, 0.22))
		await get_tree().create_timer(0.05).timeout
		await _shot("goz_vurus_%d" % map)
	elif not arguments.has("yetenek"):
		for view: Array in [[Vector3(0, 0, 8.2), 0.0, -0.06], [Vector3(-9, 0, 9), -0.8, 0.02]]:
			me.teleport(view[0])
			local._yaw = view[1]
			local._pitch = view[2]
			await get_tree().create_timer(1.2).timeout
			await _shot("harita%d_%d" % [map, roundi(absf(view[1]) * 10.0)])
	else:
		var abilities: Abilities = main.get_node("Abilities")
		var show_list := [[&"ground_slam", 6.0], [&"lava_burst", 3.5], [&"thunder_strike", 3.0], [&"big_tornado", 7.0],
				[&"orb_burst", 3.5], [&"scythe_quake", 5.0], [&"claw_circle", 3.0], [&"decoy_burst", 2.0]]
		for fighter: Fighter in game.fighters.values():
			if fighter != me:
				fighter.teleport(Vector3(-18, 0, 20))
		me.teleport(Vector3(-9, 0, 9))
		local._yaw = -0.8
		local._pitch = -0.08
		await get_tree().create_timer(0.8).timeout
		for entry: Array in show_list:
			abilities._effect(entry[0], Vector3(-3.4, 0.02, 3.5), Vector3.FORWARD, 1.5 if entry[0] == &"big_tornado" else 0.0, entry[1])
			await get_tree().create_timer(0.6 if entry[0] == &"big_tornado" else 0.1).timeout
			await _shot("e%d_%s_a" % [map, entry[0]])
			await get_tree().create_timer(0.3).timeout
			await _shot("e%d_%s_b" % [map, entry[0]])
			await get_tree().create_timer(2.0).timeout
	get_tree().quit()


func _shot(picture: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_folder, picture], 0.9)
