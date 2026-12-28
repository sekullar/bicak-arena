extends Node3D
## Horror mode: the rules alone, the map, the rigged models and a solo hunt.

var _failed := false


func _ready() -> void:
	_test_rules()
	_test_map()
	await _test_models()
	await _test_solo()
	get_tree().quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	_failed = _failed or not ok


func _step(rules: HorrorRules, seconds: float) -> void:
	for i in int(seconds * 10.0):
		rules.tick(0.1)


func _test_rules() -> void:
	var random := RandomNumberGenerator.new()
	var roles := HorrorRules.draw_roles([1, 5, 9, 12, 20], 2, random)
	_check(roles.values().count(HorrorRules.Role.WOLF) == 2 and roles.size() == 5, "the drawn number of wolves")
	_check(HorrorRules.draw_roles([1, 2], 5, random).values().count(HorrorRules.Role.WOLF) == 1, "somebody stays to be hunted")

	var wolf := HorrorRules.Role.WOLF
	var man := HorrorRules.Role.SURVIVOR
	var rules := HorrorRules.new({1: wolf, 2: man, 3: man, 4: man, 5: man}, 2)
	_check(rules.needed() == 2, "half of four have to get out")

	rules.pin(1, 2)
	_check(rules.state_of(2) == HorrorRules.State.PINNED and not rules.can_pin(1, 3), "a pinned prey holds the wolf")
	rules.strike_wolf(3, 1)
	_check(rules.state_of(2) == HorrorRules.State.UP and not rules.can_pin(1, 3), "a knife frees and stuns")
	_step(rules, 3.5)

	rules.pin(1, 2)
	_step(rules, HorrorRules.PIN_SECONDS + 0.2)
	_check(rules.state_of(2) == HorrorRules.State.DOWNED, "nobody helps: downed")
	_check(not rules.can_pin(1, 2), "the downed are left alone")
	for i in 30:
		rules.revive(3, 2, 0.1)
	rules.stop_reviving(2)
	_check(rules.state_of(2) == HorrorRules.State.DOWNED, "letting go starts over")
	for i in 52:
		rules.revive(3, 2, 0.1)
	_check(rules.state_of(2) == HorrorRules.State.UP, "five seconds lift a friend")
	_step(rules, 3.0)
	rules.pin(1, 2)
	_step(rules, HorrorRules.PIN_SECONDS + 0.2)
	_check(rules.state_of(2) == HorrorRules.State.DEAD, "the second catch kills")
	rules.pin(1, 5)
	_step(rules, HorrorRules.PIN_SECONDS + HorrorRules.DOWN_SECONDS + 0.5)
	_check(rules.state_of(5) == HorrorRules.State.DEAD, "the downed bleed out")

	rules.events.clear()
	rules.cut(3, 0)
	_check(rules.events == [["chain", 0, 2, false]], "a first cut is quiet")
	rules.cut(3, 0)
	_check(rules.seals[0].chains == 2, "one swing cuts one chain")
	_step(rules, 1.0)
	rules.cut(3, 0)
	_check(rules.events.back() == ["chain", 0, 1, true], "a quick second cut rings")
	_step(rules, 3.0)
	rules.cut(3, 0)
	_check(rules.events.back() == ["chain", 0, 0, false], "a patient cut stays quiet")
	for i in 3:
		_step(rules, 3.0)
		rules.cut(4, 1)
	_check(rules.phase == HorrorRules.Phase.SIREN, "the last seal starts the siren")
	rules.escape(3)
	_check(rules.state_of(3) == HorrorRules.State.UP, "the gate is still shut")
	_step(rules, HorrorRules.SIREN_SECONDS + 0.2)
	rules.escape(3)
	rules.escape(4)
	_check(rules.phase == HorrorRules.Phase.OVER and rules.survivors_won, "two of four out: the survivors win")

	var lost := HorrorRules.new({1: wolf, 2: man, 3: man}, 1)
	for id: int in [2, 3]:
		lost.pin(1, id)
		_step(lost, HorrorRules.PIN_SECONDS + 0.2)
	_check(lost.phase == HorrorRules.Phase.OVER and not lost.survivors_won, "everyone down: the wolf wins")


func _test_map() -> void:
	var width := HorrorMap.PLAN[0].length()
	_check(HorrorMap.PLAN.all(func(row: String) -> bool: return row.length() == width), "every row is as wide")
	var from := HorrorMap.PLAN.size() - 4
	var start := Vector2i(HorrorMap.PLAN[from].find("P"), from)
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := at + step
			if not seen.has(next) and HorrorMap.PLAN[next.y][next.x] != "#":
				seen[next] = true
				queue.append(next)
	var open := 0
	for row in HorrorMap.PLAN:
		open += width - row.count("#")
	_check(seen.size() == open, "every floor can be reached (%d of %d)" % [seen.size(), open])
	_check(HorrorMap.places("S").size() >= 4, "enough places for seals")
	_check(HorrorMap.places("W").size() == 1 and HorrorMap.places("E").size() == 1, "one wolf start and one way out")


func _test_models() -> void:
	for is_wolf: bool in [false, true]:
		var creature := HorrorCreature.new(is_wolf)
		add_child(creature)
		var name_ := "wolf" if is_wolf else "survivor"
		_check(creature.has_skeleton(), "the %s has a skeleton" % name_)
		creature.speed = 4.0
		for i in 8:
			await get_tree().process_frame
		var skeleton: Skeleton3D = creature.find_children("*", "Skeleton3D", true, false)[0]
		var thigh := skeleton.find_bone("thigh_L")
		_check(thigh >= 0 and not skeleton.get_bone_pose_rotation(thigh).is_equal_approx(
				skeleton.get_bone_rest(thigh).basis.get_rotation_quaternion()), "the %s moves its legs" % name_)
		creature.queue_free()


func _test_solo() -> void:
	var game: Node3D = load("res://horror/horror.tscn").instantiate()
	add_child(game)
	game._host("Test", true)
	game.start_hunt(0)
	_check(game.map != null and game.map.seals.size() == 4, "a hunt has four seals")
	_check(game._bodies.size() == 2 and game.rules.is_wolf(game.BOT), "alone there is a wolf to practise with")
	var bot_start: Vector3 = game._bodies[game.BOT].pos
	for i in 60 * 16:
		await get_tree().physics_frame
	_check(game._body.global_position.y > -0.5, "the body stands on the floor")
	_check(game._bodies[game.BOT].pos.distance_to(bot_start) > 1.0, "the practice wolf wanders")

	# Cut the first seal through the knife, standing next to it.
	var seal: Vector3 = game.map.seals[0].global_position
	var spot := seal + Vector3(0.0, 0.05, 1.4)
	game.rules.players[game.BOT].stunned_until = 1000.0
	game._body.teleport(spot)
	game._yaw = 0.0
	game._bodies[1].pos = spot
	game._bodies[1].yaw = 0.0
	game._act("knife", 0)
	_check(game.rules.seals[0].chains == 2, "the knife cuts a chain")

	# The practice wolf catches somebody in front of its nose.
	game.rules.players[game.BOT].stunned_until = 0.0
	game._bodies[game.BOT].pos = spot + Vector3(0.0, 0.0, 2.0)
	for i in 60 * 3:
		await get_tree().physics_frame
		if game.rules.state_of(1) != HorrorRules.State.UP:
			break
	_check(game.rules.state_of(1) == HorrorRules.State.PINNED, "the practice wolf pounces")

	for i in game.rules.seals.size():
		for j in 3:
			game.rules.seals[i].last = -100.0
			game.rules.players[1].state = HorrorRules.State.UP
			game.rules.cut(1, i)
	_check(game.rules.phase == HorrorRules.Phase.SIREN, "all seals: siren")
	game.rules.players[game.BOT].stunned_until = 1000.0
	for i in 60 * 16:
		await get_tree().physics_frame
	_check(game.rules.phase == HorrorRules.Phase.OPEN, "the gate opens")
	var way_out := HorrorMap.places("E")[0]
	game._body.teleport(way_out)
	for i in 10:
		await get_tree().physics_frame
	_check(not game._in_hunt and game.map == null, "walking out ends the hunt")
	game.queue_free()
