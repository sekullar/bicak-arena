extends Node
## What every part of the game costs per frame with 12 fighters in view: the frame time without it.
## Run in a window, without --fixed-fps. Argument: number of the map.

var _main: Node


func _ready() -> void:
	Graphics.display.vsync = false
	Graphics.display.limit = 0
	Graphics.display.apply()
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	var arguments := OS.get_cmdline_user_args()
	_main._on_practice_requested("Sen", 1, int(arguments[0]) if not arguments.is_empty() else 0)
	var game: Match = _main.get_node("Match")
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
	_main.get_node("LocalPlayer")._yaw = 0.0
	if arguments.has("models"):
		await _open_models(game)
		get_tree().quit()
		return
	if arguments.has("short"):
		await get_tree().create_timer(3.0).timeout
		for i in 4:
			await _measure("everything")
		get_tree().quit()
		return
	for second in 9:
		await _measure("second %d" % (second + 1))
	var models := game.fighters.values().filter(func(f: Fighter) -> bool: return f.model != null).map(func(f: Fighter) -> Node: return f.model)
	# Twice, as the computer has its moods.
	for round_ in 2:
		await _measure("everything")
		await _without("without the models (script and bones)", models)
		await _measure("everything")
		await _without("without Hud, Hints, Menus", [_main.get_node("Hud"), _main.get_node("Hints"), _main.get_node("Menus")])
		await _without("without Abilities", [_main.get_node("Abilities")])
		await _without("without CombatEffects, voices, music", ["CombatEffects", "VoiceLines", "Music", "Announcer"].map(func(n: String) -> Node: return _main.get_node(n)))
		await _without("without LocalPlayer", [_main.get_node("LocalPlayer")])
		await _measure("everything")
	for part: Node in models + [game, _main.get_node("Hud"), _main.get_node("Hints")]:
		part.hide()
		if part is not CharacterModel:
			await _measure("also hidden: " + part.name)
	get_tree().quit()


## The parts of a body one after another, each on top of the ones before.
func _open_models(game: Match) -> void:
	await get_tree().create_timer(3.0).timeout
	var models := game.fighters.values().filter(func(f: Fighter) -> bool: return f.model != null).map(func(f: Fighter) -> CharacterModel: return f.model)
	for round_ in 2:
		await _measure("everything")
		for model: CharacterModel in models:
			model.set_process(false)
		await _measure("bodies stand still")
		for step in 3:
			var move := func() -> void:
				var delta := get_process_delta_time()
				for model: CharacterModel in models:
					model._apply_pose(delta)
					if step > 0 and model._fx != null:
						model._fx.advance(delta)
					if step > 1 and model._sculpture != null:
						model._sculpture.follow(delta)
			get_tree().process_frame.connect(move)
			await _measure(["+ pose", "+ effects", "+ bones and capes"][step])
			get_tree().process_frame.disconnect(move)
		for model: CharacterModel in models:
			model.set_process(true)


func _without(label: String, nodes: Array) -> void:
	var before := nodes.map(func(node: Node) -> int: return node.process_mode)
	for node: Node in nodes:
		node.process_mode = Node.PROCESS_MODE_DISABLED
	await _measure(label)
	for i in nodes.size():
		nodes[i].process_mode = before[i]


func _measure(label: String) -> void:
	await get_tree().create_timer(0.2).timeout
	var start := Time.get_ticks_usec()
	var frames := 0
	while Time.get_ticks_usec() - start < 700_000:
		await get_tree().process_frame
		frames += 1
	print("COST %5.2f ms  %s" % [(Time.get_ticks_usec() - start) / 1000.0 / frames, label])
