extends Node3D
## Horror mode: the rules alone, the map, the rigged models and a solo hunt.

var _failed := false


func _ready() -> void:
	_test_rules()
	_test_leaving()
	_test_claws()
	_test_alone()
	_test_map()
	_test_seal_choice()
	_test_sounds()
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or "prey" in only:
		await _test_prey_bot()
	if "prey" in only:
		get_tree().quit(1 if _failed else 0)
		return
	await _test_models()
	await _test_solo()
	await _test_room()
	get_tree().quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	_failed = _failed or not ok


func _step(rules: HorrorRules, seconds: float) -> void:
	for i in int(seconds * 10.0):
		rules.tick(0.1)


func _test_leaving() -> void:
	var wolf := HorrorRules.Role.WOLF
	var man := HorrorRules.Role.SURVIVOR
	var rules := HorrorRules.new({1: wolf, 2: man, 3: man}, 2)
	rules.leave(3)
	_check(rules.phase == HorrorRules.Phase.HUNT, "one of two survivors leaving keeps the hunt")
	rules.leave(1)
	_check(rules.phase == HorrorRules.Phase.OVER and rules.survivors_won and not rules.ended_by.is_empty(),
			"the only wolf leaving ends the hunt")
	rules = HorrorRules.new({1: wolf, 2: man}, 2)
	rules.leave(2)
	_check(rules.phase == HorrorRules.Phase.OVER and not rules.survivors_won, "the last survivor leaving ends the hunt")


func _test_alone() -> void:
	var wolf := HorrorRules.Role.WOLF
	var man := HorrorRules.Role.SURVIVOR
	var rules := HorrorRules.new({1: man, 2: wolf}, 2)
	rules.lone = true
	rules.claw(2, 1)
	_step(rules, 1.0)
	rules.claw(2, 1)
	_step(rules, 1.0)
	rules.pin(2, 1)
	_step(rules, HorrorRules.STRUGGLE_SECONDS + 0.2)
	_check(rules.state_of(1) == HorrorRules.State.UP and rules.players[1].hits == 3 and not rules.can_pin(2, 1)
			and rules.phase == HorrorRules.Phase.HUNT, "alone the first catch is fought off, at a price")
	_step(rules, 4.0)
	rules.pin(2, 1)
	_step(rules, HorrorRules.PIN_SECONDS + 0.2)
	_check(rules.state_of(1) == HorrorRules.State.DEAD and rules.phase == HorrorRules.Phase.OVER, "the second one is the end")
	# Who got out and then left still counts.
	rules = HorrorRules.new({1: wolf, 2: man, 3: man}, 1)
	for i in 3:
		_step(rules, 3.0)
		rules.cut(2, 0)
	_step(rules, HorrorRules.SIREN_SECONDS + 0.2)
	rules.escape(2)
	rules.leave(2)
	rules.leave(3)
	_check(rules.phase == HorrorRules.Phase.OVER and rules.survivors_won and rules.events.back()[2] == 1,
			"an escape counts after leaving")


func _test_claws() -> void:
	var rules := HorrorRules.new({1: HorrorRules.Role.WOLF, 2: HorrorRules.Role.SURVIVOR, 3: HorrorRules.Role.SURVIVOR}, 2)
	rules.claw(1, 2)
	rules.claw(1, 2)
	_check(rules.players[2].hits == 1, "a second strike right away does not land")
	for i in 2:
		_step(rules, 1.0)
		rules.claw(1, 2)
	_check(rules.state_of(2) == HorrorRules.State.UP, "three strikes leave it standing")
	_step(rules, 1.0)
	rules.claw(1, 2)
	_check(rules.state_of(2) == HorrorRules.State.DEAD, "the fourth kills")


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
	var width := HorrorMap.plan[0].length()
	_check(HorrorMap.plan.all(func(row: String) -> bool: return row.length() == width), "every row is as wide")
	var from := HorrorMap.plan.size() - 4
	var start := Vector2i(HorrorMap.plan[from].find("P"), from)
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := at + step
			if not seen.has(next) and HorrorMap.plan[next.y][next.x] != "#":
				seen[next] = true
				queue.append(next)
	var open := 0
	for row in HorrorMap.plan:
		open += width - row.count("#")
	_check(seen.size() == open, "every floor can be reached (%d of %d)" % [seen.size(), open])
	_check(HorrorMap.places("S").size() >= 4, "enough places for seals")
	_check(HorrorMap.places("W").size() == 1 and HorrorMap.places("E").size() == 1, "one wolf start and one way out")


## The host decides how many seals there are, or leaves it to the number of survivors.
func _test_seal_choice() -> void:
	_check([1, 2, 3, 4, 7].map(HorrorRules.seals_for) == [2, 3, 3, 4, 4], "the fewer survivors, the fewer seals")
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var places := HorrorMap.places("S")
	for count in range(1, HorrorUI.MOST_SEALS + 1):
		var chosen := HorrorMap.draw_seals(count, random)
		var closest := INF
		for a in chosen.size():
			for b in a:
				closest = minf(closest, places[chosen[a]].distance_to(places[chosen[b]]))
		_check(chosen.size() == count and closest > 40.0, "%d seals find their places, %.0f m apart" % [count, closest])
	var ui := HorrorUI.new()
	add_child(ui)
	ui.show_lobby(["A", "B"], true, 1, "?")
	_check(ui._seals.visible and ui.seals() == 0 and ui._seals.item_count == HorrorUI.MOST_SEALS + 1, "the host sees the choice")
	ui.show_lobby(["A", "B"], false, 1, "?")
	_check(not ui._seals.visible, "a guest does not")
	ui.queue_free()


func _test_sounds() -> void:
	var step := HorrorSounds.get_sound(&"step") as AudioStreamRandomizer
	var paw := HorrorSounds.get_sound(&"paw") as AudioStreamRandomizer
	_check(step != null and step.streams_count == 5 and paw != null and paw.streams_count == 4, "recorded footsteps load")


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
	game.forced_kind = HorrorRules.Kind.WOLF
	game.ui._seals.selected = 4
	game.start_hunt(0)
	_check(game.map != null and game.map.seals.size() == 4, "a hunt has as many seals as the host chose")
	_check(game._bodies.size() == 2 and game.rules.is_wolf(game.BOT), "alone there is a wolf to practise with")
	var bot_start: Vector3 = game._bodies[game.BOT].pos
	var sounds_before := game.get_child_count()
	for i in 60 * 16:
		await get_tree().physics_frame
	_check(game._body.global_position.y > -0.5, "the body stands on the floor")
	_check(game._bodies[game.BOT].pos.distance_to(bot_start) > 1.0, "the practice wolf wanders")
	_check(game.map.seals.all(func(seal: Node3D) -> bool: return seal.has_meta("hum")), "a survivor hears the seals")
	var signs := 0
	var blocks := {}
	for words: Label3D in game.map.find_children("*", "Label3D", true, false):
		if words.text.contains("BLO"):
			signs += 1
			blocks[HorrorMap.block_of(words.position)] = true
	_check(signs > 60 and blocks.size() == HorrorMap.BLOCKS.size(), "signs in every block (%d in %d)" % [signs, blocks.size()])
	game._pause(true)
	_check(get_tree().paused, "alone the menu stops the hunt")
	game._pause(false)
	_check(not get_tree().paused, "and lets it go on")
	_check(game._strides.has(game.BOT) and game.get_child_count() >= sounds_before, "footfalls are followed")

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


## Hunting alone is only a hunt when the prey can win: it finds the seals, breaks them and leaves.
func _test_prey_bot() -> void:
	var longest := 0.0
	for turn in 3:
		seed(40 + turn)
		var game: Node3D = load("res://horror/horror.tscn").instantiate()
		add_child(game)
		game._host("Test", true)
		# Once with what is right for one survivor, then with the full four.
		game.ui._seals.selected = 0 if turn == 0 else 4
		game.start_hunt(1)
		_check(game.rules.seals.size() == (2 if turn == 0 else 4), "%d seals to break" % game.rules.seals.size())
		_check(game.rules.is_wolf(1) and not game.rules.is_wolf(game.BOT), "alone as the hunter there is prey")
		game.set_physics_process(false)
		game.set_process(false)
		var rings := 0
		var stuck := 0.0
		var most_stuck := 0.0
		# A quarter of an hour at most, step by step without waiting for the clock.
		for i in 15 * 60 * 20:
			var was: Vector3 = game._bot.at
			game._run_rules(0.05)
			for event: Array in game.rules.events:
				if event[0] == "chain" and event[3]:
					rings += 1
			game.rules.events.clear()
			stuck = 0.0 if game._bot.at.distance_to(was) > 0.01 or game._bot.mood in ["mühür kırıyor", "kapıyı bekliyor"] else stuck + 0.05
			most_stuck = maxf(most_stuck, stuck if game.rules.clock > game.bot_delay else 0.0)
			if game.rules.phase == HorrorRules.Phase.OVER:
				break
		_check(game.rules.survivors_won, "left in peace the prey wins, after %.0f s" % game.rules.clock)
		_check(rings == 0, "in peace it breaks the seals quietly (%d loud)" % rings)
		_check(most_stuck < 6.0, "it never stands about for long (%.1f s)" % most_stuck)
		longest = maxf(longest, game.rules.clock)
		game.queue_free()
		await get_tree().process_frame
	print("prey bot: longest hunt %.0f s" % longest)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


## The test room: the wolf on walls and ceiling, and a bot that hunts.
func _test_room() -> void:
	var game: Node3D = load("res://horror/horror.tscn").instantiate()
	add_child(game)
	game._open_test_room()
	await _frames(20)
	_check(game._test and game._dev != null and HorrorMap.plan == HorrorMap.TEST_PLAN, "the test room opens with its panel")
	_check(game.map.seals.size() == 4 and game.rules.is_wolf(game.BOT), "with seals and a wolf bot")

	# The hunting bot reaches somebody standing still and takes them.
	var caught := false
	# It may stroll about first; a caught player ends the wait.
	for i in 60 * 120:
		await get_tree().physics_frame
		if game.rules.state_of(1) != HorrorRules.State.UP:
			caught = true
			break
	_check(caught, "the bot hunts down somebody standing still (%s)" % game._bot.mood)

	# As the wolf: onto a wall, up it, onto the ceiling and off again.
	game._dev.on["freeze"] = true
	game._on_dev("freeze")
	game._on_dev("wolf")
	await _frames(30)
	_check(game._role == HorrorRules.Role.WOLF and not game.rules.is_wolf(game.BOT), "the panel makes the player the wolf")
	var spot := HorrorMap.place(1, 5)
	game._body.teleport(spot + Vector3(-1.0, 0.05, 0.0))
	await _frames(10)
	game._yaw = PI / 2
	var wall := HorrorWolfMove.find_wall(game._body, game._yaw)
	_check(wall == Vector3.RIGHT, "a wall in reach is found (%s)" % wall)
	game._cling = wall
	for i in 80:
		game._cling = HorrorWolfMove.step(game._body, game._cling, Vector2(0, 1),
				Basis(Vector3.UP, game._yaw) * Basis(Vector3.RIGHT, 0.6) * Vector3.FORWARD, 5.0, 1.0 / 60.0) \
				if game._cling != Vector3.ZERO else Vector3.ZERO
		if game._cling == Vector3.DOWN:
			break
	_check(game._cling == Vector3.DOWN and game._body.global_position.y > 1.8, "climbing the wall ends on the ceiling")
	_check(HorrorWolfMove.cling_of(HorrorWolfMove.flags_of(Vector3.LEFT)) == Vector3.LEFT
			and HorrorWolfMove.cling_of(HorrorWolfMove.flags_of(Vector3.DOWN)) == Vector3.DOWN
			and HorrorWolfMove.cling_of(HorrorWolfMove.flags_of(Vector3.ZERO)) == Vector3.ZERO, "the surface travels in the flags")
	game._cling = Vector3.ZERO
	await _frames(60)
	_check(game._body.global_position.y < 0.3, "letting go drops to the floor")

	# The pounce off a wall carries far.
	game._body.teleport(spot + Vector3(-1.05, 1.0, 0.0))
	game._cling = Vector3.RIGHT
	game._yaw = -PI / 2
	game._pitch = -0.2
	var before: Vector3 = game._body.global_position
	game._launch()
	await _frames(30)
	_check(game._body.global_position.distance_to(before) > 2.5 and game._cling == Vector3.ZERO, "a pounce leaves the wall")

	game._on_dev("break")
	_check(game.rules.phase == HorrorRules.Phase.SIREN, "the panel breaks the seals")
	game._drop("")
	_check(HorrorMap.plan == HorrorMap.HUNT_PLAN and not game._test, "leaving puts the hunt map back")
	_check_ward(game)
	game.queue_free()


func _check_ward(game: Node3D) -> void:
	var draw := RandomNumberGenerator.new()
	draw.seed = 5
	var seal_spots := HorrorMap.places("S")
	var closest := INF
	var draws := {}
	for n in 40:
		var chosen := HorrorMap.draw_seals(4, draw)
		draws[chosen] = true
		for i in chosen.size():
			for j in i:
				closest = minf(closest, seal_spots[chosen[i]].distance_to(seal_spots[chosen[j]]))
	_check(closest >= HorrorMap.APART and draws.size() > 30, "seals lie far apart and elsewhere every time (%.0f m)" % closest)
	var began := Time.get_ticks_usec()
	var through: Array[Vector3] = game._way(HorrorMap.places("P")[0], HorrorMap.place(1, 1))
	_check(through.size() > 90, "a way leads through the whole map (%d cells, %.1f ms)" % [through.size(), (Time.get_ticks_usec() - began) / 1000.0])
