extends Node3D
## The scene of the wolf tearing at its prey: both bodies laid together, seen from inside, and nothing of it left behind.
## The clips are not in the repository: without them the older poses have to do, and that is checked in any case.

var _failed := false


func _ready() -> void:
	if ResourceLoader.exists(HorrorCreature.TAKEDOWN % "kurt"):
		await _test_prey()
		await _test_wolf()
		await _test_walls()
	else:
		print("SKIP  no clips of the takedown here")
	await _test_without()
	get_tree().quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	_failed = _failed or not ok


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _open(role: int) -> Node3D:
	var game: Node3D = load("res://horror/horror.tscn").instantiate()
	game.name = "Horror"
	add_child(game)
	game._open_test_room()
	await _frames(5)
	if role == HorrorRules.Role.WOLF:
		game._restart_test(1)
		await _frames(5)
	game._bot.passive = true
	game._bot.frozen = true
	return game


func _close(game: Node3D) -> void:
	game._drop("")
	game.queue_free()
	await _frames(3)


func _pin(game: Node3D, wolf: int, prey: int, spot: Vector3, from: Vector3) -> void:
	var mine := spot if prey == 1 else from
	var other := from if prey == 1 else spot
	game._body.teleport(mine)
	game._bot.place(other)
	for key: String in ["pos", "shown"]:
		game._bodies[game.BOT][key] = other
		game._bodies[1][key] = mine
	await _frames(3)
	game.rules.players[prey].safe_until = 0.0
	game.rules.players[wolf].stunned_until = 0.0
	game.rules.pin(wolf, prey)
	await _frames(3)


## Runs on until the scene has reached that second.
func _until(game: Node3D, prey: int, second: float) -> void:
	for i in 400:
		if not game.takedown.holds(prey) or game.takedown._scenes[prey].t >= second:
			return
		await get_tree().process_frame


func _test_prey() -> void:
	var game := await _open(HorrorRules.Role.SURVIVOR)
	var spot := HorrorMap.place(3, 5) + Vector3(0, 0.05, 0)
	await _pin(game, game.BOT, 1, spot, spot + Vector3(-1.5, 0, 0))
	var scenes: HorrorTakedown = game.takedown
	_check(scenes.holds(1) and scenes.mine() and scenes._own.visible, "the prey is in the scene and has a body of its own")
	await _until(game, 1, 1.9)
	var wolf: HorrorCreature = game._bodies[game.BOT].creature
	var gap := wolf.head_point().distance_to(scenes._own.joint("neck").origin)
	_check(gap < 0.45, "the muzzle is at the neck while it bites (%.2f m)" % gap)
	var away: float = game._camera.global_position.distance_to(scenes._own.joint("head").origin)
	_check(away < 0.45, "the prey sees it from its own head (%.2f m)" % away)
	_check(game._camera.global_position.y < 0.9, "lying on the floor")
	var torch: Node = scenes._scenes[1].torch
	game.rules.lone = false
	game.rules._release(1, game.BOT)
	game.rules.players[1].state = HorrorRules.State.UP
	await _frames(30)
	_check(not scenes.mine() and not scenes._own.visible and wolf.scene < 0.0, "freed, the scene is over")
	_check(not is_instance_valid(torch), "the torch on the floor is gone")
	_check(game._camera.position.y > 1.2 or game._camera.global_position.y > 1.2, "and the view stands again")
	await _close(game)


func _test_wolf() -> void:
	var game := await _open(HorrorRules.Role.WOLF)
	var spot := HorrorMap.place(3, 5) + Vector3(0, 0.05, 0)
	await _pin(game, 1, game.BOT, spot, spot + Vector3(-1.5, 0, 0))
	var scenes: HorrorTakedown = game.takedown
	_check(scenes.holds(game.BOT) and scenes._own.visible and not game._claws.visible, "the wolf sees its own body instead of the claws")
	var glow: OmniLight3D = game._camera.get_node("Sense")
	var bright := glow.light_energy
	await _until(game, game.BOT, 1.9)
	var prey: HorrorCreature = game._bodies[game.BOT].creature
	var gap := scenes._own.head_point().distance_to(prey.joint("neck").origin)
	_check(gap < 0.45, "its muzzle is at the neck (%.2f m)" % gap)
	game.rules._release(game.BOT, 1)
	game.rules.players[game.BOT].state = HorrorRules.State.UP
	await _frames(20)
	_check(not scenes.mine() and game._claws.visible and prey.scene < 0.0, "let go, it has its claws again")
	_check(glow.light_energy < bright * 0.6 and glow.position == Vector3.ZERO, "and sees as before")
	await _pin(game, 1, game.BOT, spot, spot + Vector3(-1.5, 0, 0))
	await _until(game, game.BOT, 0.6)
	var lie: Vector3 = scenes._scenes[game.BOT].lie
	var lay: Vector3 = prey.joint("head").origin
	# Another one is still standing: with the last prey the hunt would end.
	game._add_body(77, HorrorRules.Role.SURVIVOR, spot + Vector3(0, 0, 20))
	game.rules.players[77] = game.rules.players[game.BOT].duplicate(true)
	game.rules.players[77].state = HorrorRules.State.UP
	game.rules._release(game.BOT, 1)
	game.rules.players[game.BOT].state = HorrorRules.State.DOWNED
	game.rules.players[game.BOT].left = 20.0
	var turned := 0.0
	for i in 40:
		await get_tree().process_frame
		turned = maxf(turned, prey.joint("head").origin.distance_to(lay))
	_check(prey.heading.angle_to(lie) < 0.02, "left for dead, it has rolled over onto its belly")
	_check(turned < 0.6, "and its head never leaves the spot (%.2f m)" % turned)
	await _close(game)


## Wherever the prey stands and wherever the wolf comes from, it does not come to lie inside a wall.
func _test_walls() -> void:
	var game := await _open(HorrorRules.Role.SURVIVOR)
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var tried := 0
	var inside := 0
	for row in HorrorMap.plan.size():
		for column in HorrorMap.plan[row].length():
			var at := HorrorMap.place(column, row)
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3(0.01, 1.5, 0), 1)).is_empty() \
					or HorrorMap.plan[row][column] in ["#", " "]:
				continue
			for turn in 4:
				var lie: Vector3 = game.takedown._room_for(at, Vector3.FORWARD.rotated(Vector3.UP, turn * TAU / 4.0))
				var from := at + Vector3.UP * 0.45
				tried += 1
				inside += int(not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + lie * 1.9, 1)).is_empty())
	_check(tried > 40 and inside == 0, "room to lie in at every spot of the test map (%d of %d in a wall)" % [inside, tried])
	await _close(game)


func _test_without() -> void:
	var game := await _open(HorrorRules.Role.SURVIVOR)
	for body: HorrorCreature in [game.takedown._own, game._bodies[game.BOT].creature]:
		if body._clips != null:
			body._clips._animations.erase("maul")
			body._clips._animations.erase("mauled")
	var spot := HorrorMap.place(3, 5) + Vector3(0, 0.05, 0)
	await _pin(game, game.BOT, 1, spot, spot + Vector3(-1.5, 0, 0))
	await _frames(60)
	_check(game.rules.state_of(1) == HorrorRules.State.PINNED and not game.takedown.mine()
			and not game.takedown._own.visible and game._bodies[game.BOT].creature.mauling, "without the clips the older mauling plays")
	await _close(game)
