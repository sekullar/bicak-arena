extends "res://tests/test_drak.gd"
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_zappi.tscn
## Abilities and combos of Zappi. Exit code is the failure count.


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_match = _main.get_node("Match")
	_abilities = _main.get_node("Abilities")
	_local = _main.get_node("LocalPlayer")
	await _begin(6)
	await _test_orb()
	await _test_dash()
	await _test_lightning()
	await _test_bolt()
	await _test_conductor()
	await _test_rod()
	await _test_circuit()
	await _test_all_gone()
	await _test_courses()
	await _test_bots_play()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


## A victim with much health, so that sums can be read off.
func _tough(victim: Fighter, health := 100) -> void:
	_face(victim, PI)
	victim.stats.max_health = health
	victim.health = health


func _test_orb() -> void:
	var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 4))
	_tough(who[1])
	_check(_abilities.use(who[0], C), "Zappi C starts")
	_check(_lost(who[1]) == 0, "the orb needs time")
	await _wait(0.7)
	_check(_lost(who[1]) == 15 and who[1].has_status(&"slow"), "orb takes 15 and slows", _lost(who[1]))
	_check(who[1].speed_scale < 0.7, "slowed", who[1].speed_scale)
	await _wait(1.6)
	_check(who[1].has_status(&"slow"), "still slow after 2 s")
	await _wait(0.8)
	_check(not who[1].has_status(&"slow") and _abilities.zappi._orbs.is_empty(), "for 2.5 s")
	# On the floor beside the victim, inside and outside the circle.
	for row: Array in [[2.5, 15], [6.0, 0]]:
		who = await _start(Vector3(0, 0, 14), Vector3(row[0], 0, 8), 0.0, -0.35)
		_tough(who[1])
		_abilities.use(who[0], C)
		await _wait(0.8)
		_check(_lost(who[1]) == row[1], "burst on the floor %s" % [row], _lost(who[1]))
	who = await _start(Vector3(0, 0, 28.5), Vector3(0, 0, 31.5), PI)
	_tough(who[1])
	_abilities.use(who[0], C)
	await _wait(0.8)
	_check(_lost(who[1]) == 0, "walls protect", _lost(who[1]))


func _test_dash() -> void:
	var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 9))
	_tough(who[1])
	_check(_abilities.use(who[0], Q), "Zappi Q starts")
	await _wait(0.25)
	var flown := 14.0 - who[0].global_position.z
	_check(flown > 9.5 and flown < 12.5, "10 m through the enemy", who[0].global_position)
	await _wait(0.2)
	_check(_lost(who[1]) == 15 and who[1].has_status(&"charged"), "takes 15 and charges", _lost(who[1]))
	_check(not who[0].hands_busy() and not who[0].is_disabled(), "free at once")
	await _wait(2.3)
	_check(who[1].has_status(&"charged"), "charged after 2.7 s")
	await _wait(0.6)
	_check(not who[1].has_status(&"charged"), "for 3 s")
	who = await _start(Vector3(0, 0, 14), Vector3(3, 0, 9))
	_tough(who[1])
	_abilities.use(who[0], Q)
	await _wait(0.5)
	_check(_lost(who[1]) == 0 and not who[0].is_disabled(), "a miss costs nothing")
	# Beyond the end of the dash.
	who = await _start(Vector3(0, 0, 14), Vector3(0, 0, 1.2))
	_tough(who[1])
	_abilities.use(who[0], Q)
	await _wait(0.5)
	_check(_lost(who[1]) == 0, "no farther than 10 m", _lost(who[1]))
	who = await _start(Vector3(0, 6, 14), Vector3(20, 0, 0))
	who[0].teleport(Vector3(0, 6, 14))
	await _wait(0.05)
	_check(_abilities.use(who[0], Q), "also in the air")
	who = await _start(Vector3(0, 0, 28.0), Vector3(0, 0, 31.5), PI)
	_tough(who[1])
	_abilities.use(who[0], Q)
	await _wait(0.5)
	_check(who[0].global_position.z < 30.0 and _lost(who[1]) == 0, "a wall stops it", who[0].global_position)


func _test_lightning() -> void:
	var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 2))
	_tough(who[1])
	_check(_abilities.use(who[0], E), "Zappi E starts")
	await _wait(0.4)
	_check(_lost(who[1]) == 0, "a warning first")
	await _wait(0.2)
	_check(_lost(who[1]) == 35, "lightning takes 35 after 0.5 s", _lost(who[1]))
	who = await _start(Vector3(0, 0, 14), Vector3(0, 0, 2))
	_tough(who[1])
	_abilities.use(who[0], E)
	await _wait(0.2)
	who[1].teleport(Vector3(5, 0, 2))
	await _wait(0.5)
	_check(_lost(who[1]) == 0, "who runs is safe", _lost(who[1]))
	# Marked place without an enemy in the crosshair.
	who = await _start(Vector3(0, 0, 14), Vector3(1.8, 0, 9.4), 0.0, -0.35)
	_tough(who[1])
	_abilities.use(who[0], E)
	await _wait(0.7)
	_check(_lost(who[1]) == 35, "strikes around the marked place", _lost(who[1]))
	for row: Array in [[3.1, 35], [4.2, 0]]:
		who = await _start(Vector3(0, 0, 14), Vector3(8, 0, 2))
		_tough(who[1])
		_abilities.zappi._strike(who[0], who[1].global_position + Vector3(row[0], 0, 0), ZappiKit.THUNDER_RADIUS)
		_check(_lost(who[1]) == row[1], "lightning reaches %s" % [row], _lost(who[1]))


func _test_bolt() -> void:
	var who := await _start(Vector3(0, 0, 14), Vector3(1.5, 0, 4))
	_tough(who[1], 200)
	_abilities.dev_mode = false
	who[0].ultimate_charge = 299
	_check(not _abilities.use(who[0], X), "needs 6 points")
	who[0].ultimate_charge = 300
	_check(_abilities.use(who[0], X), "Zappi X starts")
	await _wait(0.3)
	_check(_lost(who[1]) == 0 and who[0].ultimate_charge == 0, "winds up and is paid")
	_check(who[0].global_position.distance_to(Vector3(0, 0, 14)) < 0.3, "not under way yet")
	await _wait(0.4)
	_check(who[0].global_position.z < 5.0 and who[0].is_riding() and who[0].hands_busy(), "flies himself", who[0].global_position)
	_abilities._set_status(1, &"airborne", 1.0)
	_match.hurt(who[0], who[1], 5, Vector3.UP * 20.0)
	_check(not who[0].is_disabled(), "nothing throws him off course")
	_check(_lost(who[1]) == 35 and who[1].has_status(&"slow"), "35 on the way out", _lost(who[1]))
	await _wait(2.2)
	_check(_lost(who[1]) == 70, "70 in all", _lost(who[1]))
	_check(who[0].ultimate_charge == 0, "gives no points for itself", who[0].ultimate_charge)
	_check(_abilities.zappi._bolts.is_empty(), "and is over")
	_check(who[0].global_position.distance_to(Vector3(0, 0, 14)) < 0.3 and not who[0].is_riding() and not who[0].hands_busy()
			and not who[0].is_forced(), "back where he started, free", who[0].global_position)
	_check(who[0].velocity.length() < 1.0, "and standing", who[0].velocity)
	# Leaving after the first hit.
	who = await _start(Vector3(0, 0, 14), Vector3(0, 0, 4))
	_tough(who[1], 200)
	_abilities.use(who[0], X)
	await _wait(0.7)
	who[1].teleport(Vector3(8, 0, 4))
	await _wait(2.0)
	_check(_lost(who[1]) == 35, "the way back can be avoided", _lost(who[1]))
	# Dying on the way ends it.
	who = await _start(Vector3(0, 0, 14), Vector3(8, 0, 4))
	_abilities.use(who[0], X)
	await _wait(0.6)
	_match.hurt(who[0], who[1], 500, Vector3.ZERO)
	await _wait(0.1)
	_check(not who[0].alive and not who[0].is_riding() and _abilities.zappi._bolts.is_empty(), "death ends the flight")
	# Looking at the floor in front: he slides on instead of stopping there.
	var middle := Vector3(0, ZappiKit.BODY_MIDDLE, 14)
	var path := _abilities.zappi.trace_path(middle, Vector3(0, -0.5, -1).normalized(), Vector3(0, 0, -1))
	_check(FlightPath.length(path) > 15.0, "slides along the floor", path)
	_check(FlightPath.along(path, 0.0) == path[0] and FlightPath.along(path, 999.0) == path[path.size() - 1], "path ends")
	path = _abilities.zappi.trace_path(middle, Vector3.DOWN, Vector3(0, 0, -1))
	_check(FlightPath.length(path) > 15.0, "even straight down", path)
	# In every direction: never below the floor, outside the map or inside a wall.
	var good := true
	for i in 72:
		var yaw := TAU * i / 24.0
		path = _abilities.zappi.trace_path(middle, Melee.aim_direction(yaw, [-0.6, 0.0, 0.5][i % 3]), Melee.aim_direction(yaw, 0.0))
		for step in 40:
			var at := FlightPath.along(path, FlightPath.length(path) * step / 39.0)
			var flat := Vector3(at.x, 0, at.z)
			var inside := _match.arena.map.keep_inside(flat).distance_to(flat) < 0.02
			if at.y < 0.9 or not inside or not _abilities._ray(at, at + Vector3.UP * 0.4).is_empty():
				good = false
				print("  bad way ", rad_to_deg(yaw), " ", at)
	_check(good, "stays in the open in every direction")
	# A far wall is reached, the sky is not chased.
	path = _abilities.zappi._course(Vector3(-38, 0, 8.5), -PI * 0.5, 0.0)
	print("  across the map: ", FlightPath.length(path), " ends ", path[path.size() - 1])
	path = _abilities.zappi._course(Vector3(0, 0, 14), 0.0, 1.4)
	_check(absf(FlightPath.length(path) - 45.0) < 0.5, "the sky sends him back after 45 m", FlightPath.length(path))
	path = _abilities.zappi._within_map(PackedVector3Array([Vector3(0, 1, 0), Vector3(0, -60, 0)]))
	_check(path[path.size() - 1].y > _match.arena.map.kill_height, "turns round above the void", path)


func _test_conductor() -> void:
	# [combos on, seconds between C and Q, dash is renewed]
	for row: Array in [[true, 0.9, true], [true, 3.4, false], [false, 0.9, false]]:
		_abilities.combos.enabled = row[0]
		var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 9))
		_abilities.dev_mode = false
		_tough(who[1])
		who[0].cooldowns = [0.0, 0.0, 0.0]
		who[0].ability_ready_at = [0.0, 0.0, 0.0]
		_check(_abilities.use(who[0], C), "C first")
		await _wait(row[1])
		_check(_abilities.use(who[0], Q), "then Q")
		await _wait(0.4)
		_check(_lost(who[1]) == 30, "orb and dash", _lost(who[1]))
		_check((who[0].cooldowns[1] == 0.0) == row[2], "conductor %s" % [row], who[0].cooldowns[1])
		if row[2]:
			# Back through the same enemy: damage, but no third dash.
			_local._yaw = PI
			await _wait(0.1)
			_check(_abilities.use(who[0], Q), "a second dash at once")
			await _wait(0.4)
			_check(_lost(who[1]) == 45 and who[0].cooldowns[1] > 9.0, "not renewed twice within 4 s", [_lost(who[1]), who[0].cooldowns[1]])
	_abilities.combos.enabled = true


func _test_rod() -> void:
	for on: bool in [true, false]:
		_abilities.combos.enabled = on
		var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 9))
		_tough(who[1])
		_abilities.use(who[0], Q)
		await _wait(0.5)
		_local._yaw = PI
		await _wait(0.2)
		_check(_abilities.use(who[0], E), "E after Q")
		await _wait(0.1)
		_check(_lost(who[1]) == (61 if on else 15), "lightning rod at once, combos %s" % on, _lost(who[1]))
		await _wait(0.7)
		_check(_lost(who[1]) == (61 if on else 50), "in all, combos %s" % on, _lost(who[1]))
		_check(who[1].has_status(&"charged") != on, "the charge is used up")
		if on:
			_abilities._use_gap = 0.0
			_abilities.use(who[0], E)
			await _wait(0.1)
			_check(_lost(who[1]) == 61, "a second one waits again", _lost(who[1]))
	_abilities.combos.enabled = true


func _test_circuit() -> void:
	# [combos on, health, points afterwards]: 3 points back and 2 for the kill.
	for row: Array in [[true, 60, 250], [true, 30, 100], [false, 60, 100]]:
		_abilities.combos.enabled = row[0]
		var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 4))
		_tough(who[1], row[1])
		_abilities.dev_mode = false
		who[0].ultimate_charge = 300
		_abilities.use(who[0], X)
		await _wait(2.8)
		_check(who[1].deaths > 0 and who[0].ultimate_charge == row[2], "short circuit %s" % [row], who[0].ultimate_charge)
	_abilities.combos.enabled = true


func _test_all_gone() -> void:
	var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 4))
	_tough(who[1], 200)
	_abilities.use(who[0], X)
	await _wait(0.5)
	_abilities._clear()
	await _wait(0.3)
	for effect: String in ["ElectricOrb", "BounceBolt", "Charged", "ThunderMark"]:
		_check(_main.find_children(effect + "*", "", true, false).is_empty(), "nothing stays: " + effect)


## Flights from every spawn point of every map: the body never gets into a wall, out of the map or too deep.
func _test_courses() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.28
	shape.height = 0.95
	var query := PhysicsShapeQueryParameters3D.new()
	var wide := CapsuleShape3D.new()
	wide.radius = 0.48
	wide.height = 1.5
	query.collision_mask = Melee.WORLD_MASK
	for index in range(MapList.MAPS.size() - 1, -1, -1):
		_match.arena.load_map(index)
		await _wait(0.2)
		var map: ArenaMap = _match.arena.map
		var bad := 0
		var longest := 0.0
		var early := 0
		var open := 0
		for spawn in map.spawn_points:
			for i in 24:
				var yaw := TAU * i / 24.0
				var path := _abilities.zappi._course(spawn, yaw, [0.0, -0.5, 0.4][i % 3])
				var length := FlightPath.length(path)
				longest = maxf(longest, length)
				# Turns round at a wall, or in the open after 45 m or at the border.
				var last := path[path.size() - 1]
				var way := (last - path[path.size() - 2]).normalized()
				# Touches something with a body that is a little wider.
				query.shape = wide
				query.transform.origin = last + way * 0.05
				if map.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
					open += 1
					var next := last + way * 1.0
					var flat_next := Vector3(next.x, 0, next.z)
					if absf(length - 45.0) > 0.1 and map.keep_inside(flat_next).distance_to(flat_next) < 0.01 and next.y > map.kill_height + 4.0:
						early += 1
						print("  early at ", last, " from ", spawn, " length ", length)
				query.shape = shape
				for step in 25:
					var at := FlightPath.along(path, length * step / 24.0)
					query.transform.origin = at
					var flat := Vector3(at.x, 0, at.z)
					if at.y < map.kill_height + 3.0 or map.keep_inside(flat).distance_to(flat) > 0.05 \
							or not map.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
						bad += 1
						if bad < 4:
							print("  bad at ", at, " from ", spawn, " yaw ", rad_to_deg(yaw))
						break
		_check(bad == 0 and longest > 20.0, "free courses on %s" % MapList.MAPS[index].name, [bad, longest])
		_check(early == 0, "never turns round early on %s" % MapList.MAPS[index].name, [early, open])


func _test_bots_play() -> void:
	await _start(Vector3.ZERO, Vector3(5, 0, 0))
	for i in 6:
		_match._admit(-50 - i, "Ek %d" % i, 6 if i < 3 else i - 3).brain = BotBrain.new()
	for fighter: Fighter in _match.fighters.values():
		if fighter.id != 1:
			fighter.brain = BotBrain.new()
		_abilities._bot_wait[fighter.id] = randf_range(0.5, 2.0)
	var seen := {}
	for i in 3600:
		if i >= 1200 and seen.size() == 5:
			break
		await _wait(0.05)
		for fighter: Fighter in _match.fighters.values():
			fighter.ultimate_charge = maxi(fighter.ultimate_charge, 200)
			for status: StringName in [&"spark", &"bolt", &"charged", &"slow"]:
				if fighter.has_status(status):
					seen[status] = true
		if not _abilities.zappi._strikes.is_empty():
			seen[&"lightning"] = true
	_check(seen.size() == 5, "bots play Zappi", seen.keys())
