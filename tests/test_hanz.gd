extends "res://tests/test_zappi.gd"
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_hanz.tscn
## Abilities and combos of Hanz. Exit code is the failure count.


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_match = _main.get_node("Match")
	_abilities = _main.get_node("Abilities")
	_local = _main.get_node("LocalPlayer")
	await _begin(7)
	await _test_iai()
	await _test_guard()
	await _test_twin_cut()
	await _test_dragon()
	await _test_taste_of_blood()
	await _test_unfinished()
	await _test_bots_play()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


func _test_iai() -> void:
	var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 6))
	_tough(who[1])
	_check(_abilities.use(who[0], C), "Hanz C starts")
	await _wait(0.4)
	var flown := 14.0 - who[0].global_position.z
	_check(flown > 14.0 and flown < 18.0, "about 15 m", flown)
	_check(_lost(who[1]) == 25, "cuts once on the way", _lost(who[1]))
	who = await _start(Vector3(0, 0, 14), Vector3(3.2, 0, 6))
	_tough(who[1])
	_abilities.use(who[0], C)
	await _wait(0.5)
	_check(_lost(who[1]) == 0 and not who[0].has_status(&"edge"), "a miss gives nothing", _lost(who[1]))
	who = await _start(Vector3(0, 0, 28.0), Vector3(0, 0, 31.5), PI)
	_tough(who[1])
	_abilities.use(who[0], C)
	await _wait(0.5)
	_check(who[0].global_position.z < 30.0 and _lost(who[1]) == 0, "a wall stops it", who[0].global_position)


## The enemy strikes him, from the front or from behind.
func _struck(who: Array[Fighter], heavy: bool) -> void:
	_match._begin_attack(who[1], heavy)
	await _wait(who[1].stats.weapon.windup(heavy))
	_match._resolve_strike(who[1], who[1].global_position, who[1].look_yaw, 0.0, _match.clock())
	await _wait(who[1].stats.weapon.cooldown(heavy) + 0.1)


func _test_guard() -> void:
	for behind: bool in [false, true]:
		var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 12.3), PI if behind else 0.0)
		_tough(who[1])
		who[0].health = 115
		_check(_abilities.use(who[0], Q), "Hanz Q starts")
		await _wait(0.2)
		for heavy: bool in [false, true]:
			await _struck(who, heavy)
			_check(who[0].health == 115 and who[0].has_status(&"guard"), "blade turned away, heavy %s, behind %s" % [heavy, behind], who[0].health)
	# The attacker staggers, and the next hit is harder, once.
	var parry := await _start(Vector3(0, 0, 14), Vector3(0, 0, 12.3))
	_tough(parry[1], 200)
	_abilities.use(parry[0], Q)
	await _wait(0.2)
	_match._begin_attack(parry[1], false)
	await _wait(parry[1].stats.weapon.windup(false))
	_match._resolve_strike(parry[1], parry[1].global_position, parry[1].look_yaw, 0.0, _match.clock())
	_check(parry[1].is_disabled() and parry[0].has_status(&"riposte"), "a parry staggers the attacker")
	await _wait(0.45)
	_check(not parry[1].is_disabled(), "for 0.4 s")
	_match.hurt(parry[1], parry[0], 20, Vector3.ZERO, true, "Deneme")
	_match.hurt(parry[1], parry[0], 20, Vector3.ZERO, true, "Deneme")
	_check(_lost(parry[1]) == 50, "one hit is 50 % harder", _lost(parry[1]))
	# Without the guard the same blow hurts.
	var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 12.3))
	_tough(who[1])
	who[0].health = 115
	await _struck(who, false)
	_check(who[0].health < 115, "hurts without it", who[0].health)
	who = await _start(Vector3(0, 0, 14), Vector3(0, 0, 9))
	_abilities.use(who[0], Q)
	await _wait(4.8)
	_check(who[0].has_status(&"guard"), "still there after 4.8 s")
	await _wait(0.4)
	_check(not who[0].has_status(&"guard"), "for 5 s")
	_check(_abilities.hanz._shields.is_empty(), "the shell of light is gone too")
	_check(who[0].cooldowns[1] > 5.0, "then it has to rest", who[0].cooldowns[1])
	await _wait(0.5)
	_check(_local._viewmodel._gesture == &"", "the sword is lowered", _local._viewmodel._gesture)
	who = await _start(Vector3(0, 0, 14), Vector3(0, 0, 9))
	_abilities.use(who[0], Q)
	await _wait(1.0)
	_check(_abilities.use(who[0], Q) and not who[0].has_status(&"guard"), "Q again ends it")
	who = await _start(Vector3(0, 0, 14), Vector3(0, 0, 9))
	_abilities.use(who[0], Q)
	await _wait(0.6)
	_match.start_attack(false)
	_check(not who[0].has_status(&"guard"), "his own blow ends it")
	who = await _start(Vector3(0, 0, 14), Vector3(0, 0, 9))
	_abilities.use(who[0], Q)
	await _wait(0.6)
	_check(_abilities.use(who[0], E) and not who[0].has_status(&"guard"), "another ability ends it")
	who = await _start(Vector3(0, 0, 14), Vector3(0, 0, 9))
	who[0].health = 100
	_abilities.use(who[0], Q)
	await _wait(0.2)
	_match.hurt(who[0], who[1], 20, Vector3.ZERO, true, "Deneme")
	_check(who[0].health == 86, "abilities go through weakened", who[0].health)


func _test_twin_cut() -> void:
	var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 3))
	_tough(who[1])
	_check(_abilities.use(who[0], E), "Hanz E starts")
	await _wait(0.12)
	_check(_lost(who[1]) == 0, "the cuts have to fly")
	await _wait(0.42)
	_check(_lost(who[1]) == 24, "first the upright one", _lost(who[1]))
	await _wait(0.5)
	_check(_lost(who[1]) == 48, "then the level one", _lost(who[1]))
	# Two metres beside the course only the level cut arrives.
	who = await _start(Vector3(0, 0, 14), Vector3(1.9, 0, 4))
	_tough(who[1])
	_abilities.use(who[0], E)
	await _wait(1.3)
	_check(_lost(who[1]) == 24, "the level cut is wider", _lost(who[1]))
	who = await _start(Vector3(0, 0, 14), Vector3(0, 0, -8.5))
	_tough(who[1])
	_abilities.use(who[0], E)
	await _wait(1.4)
	_check(_lost(who[1]) == 0 and _abilities.hanz._waves.is_empty(), "no farther than 20 m", _lost(who[1]))
	who = await _start(Vector3(0, 0, 28.5), Vector3(0, 0, 31.5), PI)
	_tough(who[1])
	_abilities.use(who[0], E)
	await _wait(1.0)
	_check(_lost(who[1]) == 0, "walls protect", _lost(who[1]))


func _test_dragon() -> void:
	var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 4))
	_tough(who[1], 200)
	who[0].ultimate_charge = 1000
	_check(_abilities.use(who[0], 3), "Hanz X starts")
	await _wait(0.5)
	_check(_lost(who[1]) == 0 and not who[1].is_disabled(), "first the dragon has to leap", _lost(who[1]))
	await _wait(0.5)
	_check(_lost(who[1]) == 30 and who[1].is_disabled(), "throws the enemy up", _lost(who[1]))
	var top := 0.0
	var mine := 0.0
	for i in 36:
		await get_tree().physics_frame
		top = maxf(top, who[1].global_position.y)
		mine = maxf(mine, who[0].global_position.y)
	_check(top > 2.0 and mine > 1.5, "both are in the air", [top, mine])
	_check(who[0].global_position.distance_to(who[1].global_position) < 5.0, "he is with his victim", who[0].global_position)
	await _wait(0.15)
	_check(_lost(who[1]) == 80, "the level cut follows", _lost(who[1]))
	_check(who[1].is_disabled() and not _abilities.use(who[1], C) , "the victim can do nothing meanwhile")
	await _wait(1.2)
	_check(not who[1].is_disabled() and not who[0].hands_busy(), "both are free again")
	for row: Array in [[Vector3(0, 0, -6), "too far"], [Vector3(9, 0, 8), "not under the crosshair"]]:
		who = await _start(Vector3(0, 0, 14), row[0])
		who[0].ultimate_charge = 1000
		_check(not _abilities.use(who[0], 3) and who[0].ultimate_charge >= 600, "refused: %s" % row[1], who[0].ultimate_charge)
	who = await _start(Vector3(0, 0, 14), Vector3(0, 0, 4))
	_tough(who[1])
	who[0].ultimate_charge = 600
	_abilities.use(who[0], 3)
	await _wait(0.1)
	who[1].teleport(Vector3(0, 0, -20))
	await _wait(0.5)
	_check(_lost(who[1]) == 0 and who[0].ultimate_charge >= 300 and not who[0].hands_busy(), "who escapes leaves him the ultimate", who[0].ultimate_charge)
	# The leap follows somebody who runs, but not into safety.
	who = await _start(Vector3(0, 0, 14), Vector3(0, 0, 4))
	_tough(who[1])
	who[0].ultimate_charge = 600
	_abilities.use(who[0], 3)
	await _wait(0.6)
	who[1].protected_until = _match.clock() + 3.0
	await _wait(0.7)
	_check(_lost(who[1]) == 0 and who[0].ultimate_charge >= 300 and not who[0].hands_busy(), "safe during the leap", who[0].ultimate_charge)
	who[1].protected_until = 0.0


func _test_taste_of_blood() -> void:
	var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 6))
	_tough(who[1], 200)
	_abilities.use(who[0], C)
	await _wait(0.5)
	_check(who[0].has_status(&"edge"), "C hit sharpens E")
	who[0].teleport(Vector3(0, 0, 14))
	who[1].teleport(Vector3(0, 0, 6))
	await _wait(0.3)
	who[1].health = 200
	_abilities.use(who[0], E)
	_check(not who[0].has_status(&"edge"), "used up")
	await _wait(1.1)
	_check(_lost(who[1]) == 56, "28 instead of 24 each", _lost(who[1]))


func _test_unfinished() -> void:
	for health: int in [200, 60]:
		var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 4))
		_tough(who[1], health)
		who[0].cooldowns[0] = 9.0
		who[0].ultimate_charge = 1000
		_abilities.use(who[0], 3)
		await _wait(1.8)
		_check((who[0].cooldowns[0] == 0.0) == (health == 200), "C ready only if the victim lives (%d)" % health, who[0].cooldowns[0])


func _test_bots_play() -> void:
	await _start(Vector3.ZERO, Vector3(5, 0, 0))
	for i in 6:
		_match._admit(-50 - i, "Ek %d" % i, 7 if i < 3 else i - 3).brain = BotBrain.new()
	for fighter: Fighter in _match.fighters.values():
		if fighter.id != 1:
			fighter.brain = BotBrain.new()
		_abilities._bot_wait[fighter.id] = randf_range(0.5, 2.0)
	var wanted: Array[StringName] = [&"iai", &"guard", &"twin_cut", &"dragon", &"airborne", &"edge"]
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
