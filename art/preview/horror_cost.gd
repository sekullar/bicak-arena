extends Node
## What the program of the horror mode costs per frame, without any drawing: middle and slow (95 of 100) call in milliseconds.
## godot --headless --path . res://art/preview/horror_cost.tscn

const CALLS := 240


func _ready() -> void:
	for kind in 3:
		var game: Node3D = load("res://horror/horror.tscn").instantiate()
		add_child(game)
		game._host("Test", true)
		game.forced_kind = kind
		game.start_hunt(0)
		game.ui.hud.skip_wheel()
		game._locked = 0.0
		for i in 30:
			await get_tree().process_frame
		var nodes: Array[Node] = [game]
		for node: Node in game.find_children("*", "", true, false):
			if node.get_script() != null and (node.has_method("_process") or node.has_method("_physics_process")):
				nodes.append(node)
		print("COST against kind %d: %d nodes, %d with a program" % [kind, game.find_children("*", "", true, false).size(), nodes.size()])
		var sums := {}
		for node in nodes:
			for call_: String in ["_process", "_physics_process"]:
				if not is_instance_valid(node) or not node.has_method(call_):
					continue
				if call_ == "_process" and not node.is_processing() or call_ == "_physics_process" and not node.is_physics_processing():
					continue
				var taken: Array[float] = []
				for i in CALLS:
					var from := Time.get_ticks_usec()
					node.call(call_, 1.0 / 60.0)
					taken.append((Time.get_ticks_usec() - from) / 1000.0)
				taken.sort()
				var key := "%s %s" % [(node.get_script() as Script).resource_path.get_file(), call_]
				var was: Array = sums.get(key, [0, 0.0, 0.0])
				sums[key] = [was[0] + 1, was[1] + taken[CALLS / 2], was[2] + taken[CALLS * 95 / 100]]
		for key: String in sums:
			print("COST   %-40s x%-3d %7.3f  %7.3f" % ([key] + sums[key]))
		game.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	get_tree().quit()
