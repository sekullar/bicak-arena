extends Node
## Real game, scripted: Bulli lands a heavy and a quick hit on a still target,
## then gets hit. Prints whether the camera moved.


func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main._on_practice_requested("Sen", 1)
	var game: Match = main.get_node("Match")
	var local: LocalPlayer = main.get_node("LocalPlayer")
	var me := game.local_fighter()
	var target := game.fighters[-1]
	for fighter: Fighter in game.fighters.values():
		fighter.brain = null
		if fighter != me and fighter != target:
			fighter.teleport(Vector3(30, 5, -30))
	for heavy: bool in [true, false]:
		me.teleport(Vector3(0, 0, 2.2))
		target.teleport(Vector3.ZERO)
		local._yaw = 0.0
		target.protected_until = 0.0
		me.weapon_timer.reset()
		me.attack_ready_at = 0.0
		for i in 20:
			await get_tree().physics_frame
		print("frame %d: swing heavy=%s health=%d" % [Engine.get_process_frames(), heavy, target.health])
		me.weapon_timer.try_start(me.stats.weapon, heavy)
		me.swing_heavy = heavy
		game.start_attack(heavy)
		local._viewmodel.play_attack(heavy)
		var largest := 0.0
		for i in 80:
			await get_tree().process_frame
			largest = maxf(largest, local._kick.length())
		print("health=%d, largest camera kick %.1f degrees" % [target.health, rad_to_deg(largest)])
	get_tree().quit()
