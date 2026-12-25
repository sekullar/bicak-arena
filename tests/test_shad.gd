extends "res://tests/test_zappi.gd"
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_shad.tscn
## Abilities and combos of Shad. Exit code is the failure count.


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_match = _main.get_node("Match")
	_abilities = _main.get_node("Abilities")
	_local = _main.get_node("LocalPlayer")
	await _begin(8)
	await _test_whirl()
	await _test_shade()
	await _test_sharpen()
	await _test_hunt()
	await _test_prey()
	await _test_shade_kill()
	await _test_bots_play()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


func _test_whirl() -> void:
	var who := await _start(Vector3.ZERO, Vector3(0, 0, 2.6))
	_tough(who[1])
	_check(_abilities.use(who[0], C), "Shad C starts")
	await _wait(0.55)
	_check(_lost(who[1]) == 15 and who[0].health == 90, "15, behind as well, costs nothing", [_lost(who[1]), who[0].health])
	_check(who[0].cooldowns[0] == 0.0 and who[0].has_status(&"chain"), "ready again after a hit", who[0].cooldowns[0])
	who[1].teleport(Vector3(0, 0, -2))
	await _wait(0.2)
	_check(_abilities.use(who[0], C), "second C")
	await _wait(0.55)
	_check(_lost(who[1]) == 32, "17 the second time", _lost(who[1]))
	_check(who[0].cooldowns[0] > 9.0, "no third by hand", who[0].cooldowns[0])
	who[1].teleport(who[0].global_position + Vector3(0, 0, -2))
	await _wait(0.55)
	_check(_lost(who[1]) == 50, "the third comes by itself with 18", _lost(who[1]))
	await _wait(1.0)
	_check(_lost(who[1]) == 50, "and no fourth", _lost(who[1]))
	who = await _start(Vector3.ZERO, Vector3(0, 0, 4.4))
	_tough(who[1])
	_abilities.use(who[0], C)
	await _wait(0.6)
	_check(_lost(who[1]) == 0 and who[0].cooldowns[0] > 10.0, "a miss is not renewed", who[0].cooldowns[0])
	who = await _start(Vector3.ZERO, Vector3(0, 0, 2.6))
	_tough(who[1])
	_abilities.use(who[0], C)
	await _wait(4.8)
	_check(who[0].cooldowns[0] > 5.0 and not who[0].has_status(&"chain"), "the chance passes after 4 s", who[0].cooldowns[0])
	# A second one that misses ends the chain.
	who = await _start(Vector3.ZERO, Vector3(0, 0, 2.6))
	_tough(who[1])
	_abilities.use(who[0], C)
	await _wait(0.6)
	who[1].teleport(Vector3(0, 0, 9))
	await _wait(0.2)
	_abilities.use(who[0], C)
	await _wait(0.6)
	who[1].teleport(who[0].global_position + Vector3(0, 0, 2))
	await _wait(1.0)
	_check(_lost(who[1]) == 15, "no third after a miss", _lost(who[1]))
	who = await _start(Vector3(0, 0, 28.5), Vector3(0, 0, 31.0))
	_tough(who[1])
	_abilities.use(who[0], C)
	await _wait(0.6)
	_check(_lost(who[1]) == 0, "walls protect", _lost(who[1]))


func _test_shade() -> void:
	var who := await _start(Vector3(0, 0, 14), Vector3(1.5, 0, 6), 0.0, -0.2)
	_tough(who[1])
	_check(_abilities.use(who[0], Q), "Shad Q starts")
	await _wait(0.3)
	_check(_abilities.shad._shades.has(who[0].id), "the shadow stands")
	var place: Vector3 = _abilities.shad._shades[who[0].id].at
	_check(place.y < 0.3 and place.z < 9.0 and place.z > 3.0 and absf(place.x) < 0.1, "where he looked", place)
	_check(_abilities.use(who[0], C), "C through the shadow")
	await _wait(0.6)
	_check(_lost(who[1]) == 15 and who[0].cooldowns[0] > 10.0 and not who[0].has_status(&"chain"), "hits there and is not renewed", [_lost(who[1]), who[0].cooldowns[0]])
	_check(who[0].global_position.z > 13.0, "he stays where he is")
	# He whirls together with his shadow, and both cut.
	who[0].cooldowns[0] = 0.0
	who[1].teleport(who[0].global_position + Vector3(0, 0, -2.0))
	await _wait(0.3)
	var before := who[1].health
	_check(_abilities.use(who[0], C) and who[0].has_status(&"whirl"), "whirls himself as well")
	await _wait(0.6)
	_check(before - who[1].health == 15 and not who[0].has_status(&"chain"), "his own whirl cuts, not renewed", before - who[1].health)
	_check(_abilities.use(who[0], Q), "Q again")
	await _wait(0.1)
	_check(who[0].global_position.distance_to(place) < 0.4, "jumps to the shadow", who[0].global_position)
	_check(not _abilities.shad._shades.has(who[0].id) and who[0].cooldowns[1] > 5.0, "the shadow is used up", who[0].cooldowns[1])
	who = await _start(Vector3(0, 0, 14), Vector3(8, 0, 0), 0.0, -0.2)
	_abilities.use(who[0], Q)
	await _wait(5.7)
	_check(_abilities.shad._shades.size() == 1, "still there after 5.7 s")
	await _wait(0.5)
	_check(_abilities.shad._shades.is_empty() and not who[0].has_status(&"umbral"), "for 6 s")
	# At a wall it stays on this side.
	who = await _start(Vector3(0, 0, 24.0), Vector3(8, 0, 0), PI)
	_check(_abilities.use(who[0], Q), "against a wall")
	await _wait(0.2)
	_check(_abilities.shad._shades[who[0].id].at.z < 30.0, "in front of it", _abilities.shad._shades[who[0].id].at)
	await _wait(0.2)
	_abilities.use(who[0], Q)
	await _wait(0.2)
	_check(who[0]._is_free(who[0].global_position), "room to stand", who[0].global_position)


func _blow(who: Array[Fighter]) -> int:
	var before := who[1].health
	_match.start_attack(false)
	await _wait(who[0].stats.weapon.windup(false))
	_match.strike(who[0])
	await _wait(0.5)
	return before - who[1].health


func _test_sharpen() -> void:
	var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 12.4))
	_tough(who[1], 300)
	var plain := await _blow(who)
	who = await _start(Vector3(0, 0, 14), Vector3(0, 0, 12.4))
	_tough(who[1], 300)
	_check(plain == 18, "plain blow", plain)
	_check(_abilities.use(who[0], E), "Shad E starts")
	await _wait(0.6)
	var sharp := await _blow(who)
	_check(sharp == 30, "65 % more", sharp)
	await _wait(5.4)
	_check(who[0].has_status(&"sharp"), "still sharp after 6.5 s")
	await _wait(0.8)
	_check(not who[0].has_status(&"sharp"), "for 7 s")


func _test_hunt() -> void:
	var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, -2))
	_tough(who[1], 200)
	who[0].ultimate_charge = 1000
	_check(_abilities.use(who[0], 3), "Shad X starts")
	await _wait(0.2)
	_check(_abilities.shad._packs.has(who[0].id) and _abilities.shad._packs[who[0].id].figures.size() == 3, "three shadows")
	_check(_lost(who[1]) == 0, "a warning first")
	await _wait(0.3)
	_check(who[0].is_safe(_match.clock()), "himself a shadow on the way")
	await _wait(1.0)
	_check(_lost(who[1]) == 72, "four cuts of 18", _lost(who[1]))
	_check(who[0].global_position.z < -2.5 and who[0].global_position.distance_to(who[1].global_position) < 4.0, "ends behind the victim", who[0].global_position)
	await _wait(0.2)
	_check(not who[0].hands_busy() and not who[0].is_safe(_match.clock()) and _abilities.shad._packs.is_empty(), "everything back to normal", who[0].statuses.keys())
	who = await _start(Vector3(0, 0, 14), Vector3(9, 0, 6))
	who[0].ultimate_charge = 1000
	_check(not _abilities.use(who[0], 3), "needs somebody under the crosshair")
	who = await _start(Vector3(0, 0, 14), Vector3(0, 0, -2))
	_tough(who[1])
	who[0].ultimate_charge = 600
	_abilities.use(who[0], 3)
	await _wait(0.1)
	who[1].protected_until = _match.clock() + 5.0
	await _wait(0.6)
	_check(_lost(who[1]) == 0 and who[0].ultimate_charge >= 300 and not who[0].hands_busy(), "kept if nobody can be reached", who[0].ultimate_charge)
	who[1].protected_until = 0.0


func _test_prey() -> void:
	var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 8))
	_tough(who[1], 400)
	who[0].ultimate_charge = 1000
	_abilities.use(who[0], 3)
	await _wait(1.4)
	_abilities.use(who[0], E)
	await _wait(0.6)
	who[0].teleport(who[1].global_position + Vector3(0, 0, 1.6))
	_local._yaw = 0.0
	_local._pitch = 0.0
	await _wait(0.25)
	var blow := await _blow(who)
	_check(blow == 33, "85 % more against the prey", blow)


func _test_shade_kill() -> void:
	# Through the shadow, after the jump, and an ordinary kill.
	for way: String in ["shade", "step", "plain"]:
		var who := await _start(Vector3(0, 0, 14), Vector3(1.5, 0, 6), 0.0, -0.2)
		_tough(who[1])
		who[1].health = 10
		if way != "plain":
			_abilities.use(who[0], Q)
			await _wait(0.3)
			if way == "step":
				_abilities.use(who[0], Q)
				await _wait(0.3)
		else:
			who[0].cooldowns[1] = 9.0
			who[1].teleport(who[0].global_position + Vector3(0, 0, 2))
			await _wait(0.2)
		_abilities.use(who[0], C)
		await _wait(0.6)
		_check(not who[1].alive, "killed: %s" % way)
		if way == "plain":
			_check(who[0].cooldowns[1] > 5.0, "an ordinary kill renews nothing", who[0].cooldowns)
		else:
			_check(who[0].cooldowns[0] == 0.0 and who[0].cooldowns[1] == 0.0, "Q and C ready: %s" % way, who[0].cooldowns)


func _test_bots_play() -> void:
	await _start(Vector3.ZERO, Vector3(5, 0, 0))
	for i in 6:
		_match._admit(-50 - i, "Ek %d" % i, 8 if i < 3 else i - 3).brain = BotBrain.new()
	for fighter: Fighter in _match.fighters.values():
		if fighter.id != 1:
			fighter.brain = BotBrain.new()
		_abilities._bot_wait[fighter.id] = randf_range(0.5, 2.0)
	var wanted: Array[StringName] = [&"whirl", &"chain", &"umbral", &"stepped", &"sharp", &"hunt_windup", &"umbra"]
	var seen := {}
	for i in 3600:
		if i >= 1200 and seen.size() == wanted.size():
			break
		await _wait(0.05)
		for fighter: Fighter in _match.fighters.values():
			fighter.ultimate_charge = maxi(fighter.ultimate_charge, 200)
			for status in wanted:
				if fighter.has_status(status):
					seen[status] = true
	_check(seen.size() == wanted.size(), "bots play him", seen.keys())
