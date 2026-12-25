extends Node
## Finds out which scripts cost time: runs a full match and switches off one kind of node after the other.
## Run in a window or headless, without --fixed-fps. The table shows milliseconds per frame and what each kind saves.

var _nodes := {}


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main._on_practice_requested("Sen", 1, 0)
	var game: Match = main.get_node("Match")
	for i in 8:
		game._admit(-100 - i, "Kalabalık", i % Match.CHARACTERS.size())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var index := 0
	for fighter: Fighter in game.fighters.values():
		fighter.brain = null
		fighter.teleport(Vector3(0, 0, 14) if fighter == game.local_fighter() else Vector3(-10 + index * 2, 0, -2 + index % 3))
		index += 1
	await get_tree().create_timer(2.0).timeout
	_collect(get_tree().root)
	var all := await _measure()
	print("all %.2f ms , draw calls %d" % [all, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	if OS.get_cmdline_user_args().has("parts"):
		var parts: Array = []
		for child in main.get_children():
			parts.append([str(child.name), [child]])
			if child.name in ["Match", "Hud", "LocalPlayer", "Abilities", "Hints", "Menus"]:
				for grandchild in child.get_children():
					if grandchild is not Fighter:
						parts.append(["%s/%s" % [child.name, grandchild.name], [grandchild]])
		parts.append(["fighters", game.fighters.values()])
		parts.append(["models", game.fighters.values().map(func(fighter: Fighter) -> Node: return fighter.model).filter(func(model: Node) -> bool: return model != null)])
		var found: Array = []
		for part: Array in parts:
			var nodes: Array = []
			for i in part[1].size():
				if is_instance_valid(part[1][i]):
					nodes.append(part[1][i])
			var modes: Array = []
			var before := await _measure()
			for i in nodes.size():
				modes.append(nodes[i].process_mode if is_instance_valid(nodes[i]) else 0)
				if is_instance_valid(nodes[i]):
					nodes[i].process_mode = Node.PROCESS_MODE_DISABLED
			var after := await _measure()
			for i in nodes.size():
				if is_instance_valid(nodes[i]):
					nodes[i].process_mode = modes[i]
			found.append([before - after, part[0]])
		found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for row: Array in found.slice(0, 16):
			print("%6.2f ms  %s" % row)
		get_tree().quit()
		return
	var game_only := all
	# The whole: every script, all bodies out of sight, the physics.
	for part: String in ["scripts", "bodies", "hud", "physics"]:
		match part:
			"scripts": main.process_mode = Node.PROCESS_MODE_DISABLED
			"bodies":
				for fighter: Fighter in game.fighters.values():
					if fighter.model != null:
						fighter.model.hide()
			"hud":
				for layer: Node in main.find_children("*", "CanvasLayer", true, false):
					(layer as CanvasLayer).hide()
			"physics": Engine.physics_ticks_per_second = 5
		var left := await _measure()
		print("%6.2f ms  saved by also switching off: %s (%d draw calls)" % [game_only - left, part, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		game_only = left
	print("%6.2f ms  left" % game_only)
	get_tree().quit()
	return
	var rows: Array = []
	for kind: String in _nodes:
		for node: Variant in _nodes[kind]:
			if is_instance_valid(node):
				node.set_process(false)
		var without := await _measure()
		for node: Variant in _nodes[kind]:
			if is_instance_valid(node):
				node.set_process(true)
		rows.append([all - without, kind, _nodes[kind].size()])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for row: Array in rows:
		print("%6.2f ms  %3d x %s" % [row[0], row[2], row[1]])
	get_tree().quit()


func _collect(node: Node) -> void:
	if node.is_processing() and node.get_script() != null and node != self:
		var kind: String = node.get_script().resource_path.get_file()
		if kind.ends_with("_model.gd"):
			kind = "all models"
		if not _nodes.has(kind):
			_nodes[kind] = []
		_nodes[kind].append(node)
	for child in node.get_children():
		_collect(child)


## Middle of the frame times, in milliseconds.
func _measure() -> float:
	var times: Array[int] = []
	for i in 3:
		await get_tree().process_frame
	var last := Time.get_ticks_usec()
	for i in 31:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		times.append(now - last)
		last = now
	times.sort()
	return times[15] / 1000.0
