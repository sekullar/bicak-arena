extends "res://tests/test_abilities.gd"
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_kits.tscn
## Abilities of Foxi and Fismo. Exit code is the failure count.


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_match = _main.get_node("Match")
	_abilities = _main.get_node("Abilities")
	await _begin(2)
	await _test_decoy()
	await _test_vanish()
	await _test_hook()
	await _test_hook_returns()
	await _test_shadow()
	await _test_ultimate_cost()
	await _test_long_attack()
	await _begin(3)
	await _test_erupt()
	await _test_shield()
	await _test_slam()
	await _test_beam()
	await _test_all_gone()
	await _test_bot_fight()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


func _strike(who: Fighter, heavy := false) -> void:
	_match._begin_attack(who, heavy)
	await _wait(who.stats.weapon.windup(heavy))
	_match._resolve_strike(who, who.global_position, who.look_yaw, who.look_pitch, _match._clock)


func _test_decoy() -> void:
	var who := await _setup(Vector3.ZERO, Vector3(0, 0, -9))
	_check(_abilities.use(who[0], C), "Foxi C starts")
	await _wait(0.45)
	_check(_abilities.foxi.decoys.size() == 1, "decoy runs")
	var decoy := _abilities.foxi.decoys[0]
	_check(decoy.global_position.z < -4.0, "decoy covers ground", decoy.global_position)
	who[1].look_yaw = PI
	who[1].teleport(decoy.global_position + Vector3(0, 0, -2.4))
	_match._begin_attack(who[1], false)
	await _wait(who[1].stats.weapon.windup(false))
	_match._resolve_strike(who[1], who[1].global_position, PI, 0.0, _match._clock)
	_check(_abilities.foxi.decoys.is_empty(), "decoy bursts when hit")
	_check(who[1].has_status(&"smoked") and who[1].marked_by == 1, "attacker is blinded and marked")
	await _setup(Vector3.ZERO, Vector3(20, 0, 0))
	_abilities.use(who[0], C)
	await _wait(5.2)
	_check(_abilities.foxi.decoys.is_empty(), "decoy ends by itself")


func _test_vanish() -> void:
	var who := await _setup(Vector3.ZERO, Vector3(0, 0, -2))
	who[1].look_yaw = 0.0
	_check(_abilities.use(who[0], Q), "Foxi Q starts")
	await _wait(0.2)
	_check(who[0].has_status(&"vanished"), "invisible")
	await _strike(who[0])
	_check(_lost(who[1]) == 29, "ambush from behind: 21 becomes 29", _lost(who[1]))
	_check(not who[0].has_status(&"vanished"), "attack ends invisibility")
	who[1].brain = IdleBrain.new()
	who[1].look_yaw = PI
	await _wait(1.0)
	who = await _setup(Vector3.ZERO, Vector3(0, 0, -2))
	_abilities.use(who[0], Q)
	await _wait(3.2)
	_check(not who[0].has_status(&"vanished"), "invisibility runs out")
	await _strike(who[0])
	_check(_lost(who[1]) == 21, "no bonus afterwards", _lost(who[1]))


func _test_hook() -> void:
	var who := await _setup(Vector3.ZERO, Vector3(0, 0, -14), 0.0, -0.05)
	_check(_abilities.use(who[0], E, true), "Foxi E aims")
	await _wait(1.0)
	_check(_abilities._preview.visible and who[0].hands_busy(), "hologram while aiming")
	var hands: Node3D = _main.get_node("LocalPlayer")._viewmodel
	_check(hands._sickle_root.visible, "sickle in the hand while aiming")
	_abilities.release(who[0])
	await _wait(0.12)
	_check(not hands._sickle_root.visible and _abilities.foxi._chains.size() == 1, "only the thrown sickle is seen")
	await _wait(0.33)
	_check(not hands._sickle_root.visible or _abilities.foxi._chains.is_empty(), "still one sickle")
	await _wait(0.45)
	_check(hands._sickle_root.visible and hands._hook_state == 0, "sickle is back")
	_check(_lost(who[1]) == 20, "hook hits for 20", _lost(who[1]))
	var gap := who[0].global_position.distance_to(who[1].global_position)
	_check(gap < 3.5, "victim is pulled in", gap)
	_check(not who[1].is_disabled() and not who[0].hands_busy(), "both free again")
	who = await _setup(Vector3(6.3, 0, 14), Vector3(20, 0, 0), PI, 0.15)
	_abilities.use(who[0], E)
	await _wait(1.0)
	_check(who[0].global_position.z > 25.0, "hook on a wall pulls Foxi", who[0].global_position)


## However near the wall or the victim is, the arm must not stay stretched out.
func _test_hook_returns() -> void:
	var stuck: Array = []
	for distance: float in [1.5, 2.5, 4.0, 6.0, 9.0, 14.0, 20.0]:
		var who := await _setup(Vector3(0, 0, 14), Vector3(0, 0, 14.0 - distance))
		_abilities.use(who[0], E)
		await _wait(1.6)
		var hands: Node3D = _main.get_node("LocalPlayer")._viewmodel
		if hands._gesture == &"hook" or hands._hook_state != 0 or not hands._sickle_root.visible:
			stuck.append([distance, hands._gesture_time, hands._gesture_hold])
	_check(stuck.is_empty(), "the sickle always comes back to the hand", stuck)


func _test_shadow() -> void:
	var who := await _setup(Vector3(0, 0, 10), Vector3(0, 0, 25))
	_check(not _abilities.use(who[0], X), "Foxi X refused without a target in view")
	who = await _setup(Vector3(0, 0, 10), Vector3(2, 0, 0))
	var second: Fighter = null
	for fighter: Fighter in _match.fighters.values():
		if fighter != who[0] and fighter != who[1]:
			second = fighter
	second.teleport(Vector3(-4, 0, -3))
	await _wait(0.3)
	_check(_abilities.use(who[0], X), "Foxi X starts")
	await _wait(0.4)
	_check(_lost(who[1]) == 0, "warning first")
	await _wait(1.0)
	_check(_lost(who[1]) == 45 and _lost(second) == 45, "both are cut for 45", [_lost(who[1]), _lost(second)])
	_check(who[0].global_position.distance_to(second.global_position) < 5.0, "Foxi ends at the last one", who[0].global_position)
	await _wait(0.4)
	_check(not who[0].hands_busy(), "hands free")
	who = await _setup(Vector3(0, 0, 10), Vector3(2, 0, 0))
	_abilities.use(who[0], X)
	await _wait(0.3)
	who[1].teleport(Vector3(0, 0, 32.2))
	await _wait(1.0)
	_check(_lost(who[1]) == 0, "cover saves the victim", _lost(who[1]))


func _test_ultimate_cost() -> void:
	var who := await _setup(Vector3(0, 0, 10), Vector3(2, 0, 0))
	await _wait(0.3)
	_abilities.dev_mode = false
	who[0].ultimate_charge = 249
	_check(not _abilities.use(who[0], X), "Foxi X needs five points")
	who[0].ultimate_charge = 250
	_check(_abilities.use(who[0], X), "Foxi X ready at five points")
	await _wait(1.5)
	_abilities.dev_mode = true


func _test_long_attack() -> void:
	var who := await _setup(Vector3.ZERO, Vector3(0, 0, -5))
	await _wait(1.2)
	await _strike(who[0])
	_check(_lost(who[1]) == 0, "quick cut is short")
	await _wait(1.2)
	await _strike(who[0], true)
	_check(_lost(who[1]) == 40, "flung sickle reaches 5 m", _lost(who[1]))


func _test_erupt() -> void:
	for distance: float in [1.5, 4.5]:
		var start := Vector3(0, 0, 8 - distance)
		var who := await _setup(Vector3(0, 0, 8), start)
		_check(_abilities.use(who[0], C), "Fismo C starts")
		await _wait(1.6)
		var flown := who[1].global_position.distance_to(start)
		_check(flown > 7.5 and flown < 11.0, "victim at %.1f m flies 8 to 10 m" % distance, flown)
		_check(_lost(who[1]) >= 17 and _lost(who[1]) <= 27, "eruption damage with light burn", _lost(who[1]))
	var who := await _setup(Vector3(0, 0, 8), Vector3(20, 0, 0))
	_abilities.use(who[0], C)
	await _wait(0.6)
	who[1].teleport(Vector3(2, 0, 8))
	await _wait(1.5)
	_check(_lost(who[1]) >= 4 and _lost(who[1]) <= 10, "lava burns lightly", _lost(who[1]))
	_check(_lost(who[0]) == 0, "own lava is harmless")


func _test_shield() -> void:
	var who := await _setup(Vector3.ZERO, Vector3(0, 0, -5))
	_check(_abilities.use(who[0], Q), "Fismo Q starts")
	await _wait(0.1)
	_match.hurt(who[0], who[1], 20, Vector3.ZERO)
	_check(who[0].shield == 10 and _lost(who[0]) == 0, "shield takes the damage first", who[0].shield)
	_match.hurt(who[0], who[1], 25, Vector3.ZERO)
	_check(who[0].shield == 0 and _lost(who[0]) == 15, "the rest hits health", _lost(who[0]))
	_abilities._use_gap = 0.0
	_abilities.use(who[0], Q)
	await _wait(8.2)
	_check(who[0].shield == 0, "shield runs out")


func _test_slam() -> void:
	var who := await _setup(Vector3.ZERO, Vector3(1.5, 0, -5))
	_check(_abilities.use(who[0], E), "Fismo E ignites")
	await _wait(0.5)
	_check(who[0].has_status(&"ignited") and not who[0].hands_busy(), "scythe burns, still free to move")
	_check(_main.get_node("LocalPlayer").heavy_override.call(who[0]), "heavy attack becomes the slam")
	await _wait(0.5)
	_check(_lost(who[1]) >= 20, "quake hits", _lost(who[1]))
	_check(who[1].has_status(&"slow") and who[1].has_status(&"burning"), "slowed and burning")
	_check(who[1].speed_scale < 0.6, "really slower", who[1].speed_scale)
	_check(not who[0].has_status(&"ignited"), "one slam per ignition")
	await _wait(3.2)
	_check(_lost(who[1]) >= 28 and _lost(who[1]) <= 36, "burn adds a little", _lost(who[1]))
	_check(not who[1].has_status(&"slow"), "slow ends")
	who = await _setup(Vector3.ZERO, Vector3(0, 0, 4))
	_abilities.use(who[0], E)
	await _wait(0.4)
	_abilities.use(who[0], E)
	await _wait(0.6)
	_check(_lost(who[1]) == 0, "nobody behind is hit", _lost(who[1]))


func _test_beam() -> void:
	var who := await _setup(Vector3(0, 0, 8), Vector3(0, 0, -4))
	who[1].stats = who[1].stats.duplicate()
	who[1].stats.max_health = 1000
	who[1].health = 1000
	_check(_abilities.use(who[0], X), "Fismo X starts")
	await _wait(0.5)
	_check(_lost(who[1]) == 0, "charges first")
	await _wait(2.1)
	_check(_lost(who[1]) >= 140 and _lost(who[1]) <= 190, "beam for 2 s", _lost(who[1]))
	who[1].teleport(Vector3(0, 0, 32.2))
	_main.get_node("LocalPlayer")._yaw = PI
	await _wait(1.6)
	var before := _lost(who[1])
	await _wait(0.9)
	_check(_lost(who[1]) == before, "wall stops the beam", _lost(who[1]) - before)
	await _wait(1.0)
	_check(_abilities.fismo._beams.is_empty() and not who[0].hands_busy(), "beam ends after 5 s")
	who[1].stats = Match.CHARACTERS[who[1].character]


func _test_all_gone() -> void:
	await _wait(8.0)
	var left := _main.find_children("*", "Node3D", true, false).filter(
			func(node: Node) -> bool: return node is AbilityEffect or node is Decoy)
	_check(left.is_empty(), "every effect disappears", left)


func _test_bot_fight() -> void:
	for i in 4:
		_match._admit(-50 - i, "Ek %d" % i, i).brain = BotBrain.new()
	for fighter: Fighter in _match.fighters.values():
		if fighter.id != 1:
			fighter.brain = BotBrain.new()
		_abilities._bot_wait[fighter.id] = randf_range(0.5, 2.0)
	var seen := {}
	# Bots choose at random, so an ability can take a while to come up.
	for i in 360:
		if i >= 90 and seen.has(&"burning") and seen.has(&"vanished"):
			break
		await _wait(0.5)
		for fighter: Fighter in _match.fighters.values():
			fighter.ultimate_charge = maxi(fighter.ultimate_charge, 150)
			for status: StringName in fighter.statuses:
				seen[status] = true
	print("statuses seen in the bot fight: ", seen.keys())
	_check(seen.has(&"burning") and seen.has(&"vanished"), "new characters are played by bots")
