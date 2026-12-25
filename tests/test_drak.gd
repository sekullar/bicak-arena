extends "res://tests/test_morvi.gd"
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_drak.tscn
## Abilities and combos of Drak. Exit code is the failure count.


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_match = _main.get_node("Match")
	_abilities = _main.get_node("Abilities")
	_local = _main.get_node("LocalPlayer")
	await _begin(5)
	await _test_hits()
	await _test_claws()
	await _test_pounce()
	await _test_cloud()
	await _test_feast()
	await _test_scent()
	await _test_voices()
	await _test_bots_play()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


## Targets are chosen by what is on screen, which follows a teleport a little later.
func _start(at: Vector3, victim_at: Vector3, yaw := 0.0, pitch := 0.0) -> Array[Fighter]:
	var who := await super(at, victim_at, yaw, pitch)
	await _wait(0.2)
	return who


## The victim looks along `yaw` and has 100 health.
func _face(victim: Fighter, yaw: float) -> void:
	var brain := GoBrain.new()
	brain.yaw = yaw
	brain.speed = 0.0
	victim.brain = brain
	victim.look_yaw = yaw
	victim.stats = victim.stats.duplicate()
	victim.stats.max_health = 100
	victim.health = 100


func _shield(victim: Fighter, amount: int) -> void:
	victim.shield = amount
	victim.statuses[&"shield"] = 5.0


func _test_hits() -> void:
	for heavy: bool in [false, true]:
		var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 12.4))
		_face(who[1], PI)
		who[0].health = 50
		_match.start_attack(heavy)
		await _wait(who[0].stats.weapon.windup(heavy))
		_match.strike(who[0])
		await _wait(0.1)
		_check(_lost(who[1]) == (35 if heavy else 16), "claw hit", _lost(who[1]))
		_check(who[0].health == 56, "every hit gives 6", who[0].health)


func _test_claws() -> void:
	var who := await _start(Vector3.ZERO, Vector3(0, 0, 2.6))
	_face(who[1], 0.0)
	who[0].health = 50
	_check(_abilities.use(who[0], C), "Drak C starts")
	_check(who[0].health == 40, "costs 10 health", who[0].health)
	await _wait(0.6)
	_check(_lost(who[1]) == 15, "claws take 15, also behind and only once", _lost(who[1]))
	_check(who[0].health == 50, "a victim gives 10 back", who[0].health)
	who = await _start(Vector3.ZERO, Vector3(0, 0, 4.2))
	_face(who[1], 0.0)
	_abilities.use(who[0], C)
	await _wait(0.6)
	_check(_lost(who[1]) == 0 and who[0].health == 90, "nobody outside the circle, the price is lost", who[0].health)
	who = await _start(Vector3(0, 0, 28.5), Vector3(0, 0, 31.0))
	_face(who[1], 0.0)
	_abilities.use(who[0], C)
	await _wait(0.6)
	_check(_lost(who[1]) == 0, "walls protect", _lost(who[1]))
	who = await _start(Vector3.ZERO, Vector3(0, 0, -2))
	_face(who[1], 0.0)
	_shield(who[1], 40)
	_abilities.use(who[0], C)
	await _wait(0.6)
	_check(_lost(who[1]) == 0 and who[1].shield == 25, "the shield helps", [_lost(who[1]), who[1].shield])
	who = await _start(Vector3.ZERO, Vector3(0, 0, -2))
	who[0].health = 10
	_check(not _abilities.use(who[0], C) and who[0].health == 10, "never kills himself")


func _test_pounce() -> void:
	var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 4))
	_face(who[1], PI)
	who[0].health = 40
	_check(_abilities.use(who[0], Q), "Drak Q starts")
	_check(who[0].hands_busy() and not who[0].is_unstoppable(), "can be stopped in flight")
	await _wait(0.7)
	_check(_lost(who[1]) == 20, "bite takes 20", _lost(who[1]))
	_check(who[0].health == 40, "without healing", who[0].health)
	_check(who[0].global_position.distance_to(who[1].global_position) < 3.0, "lands next to the victim", who[0].global_position)
	_check(not who[0].hands_busy() and not who[0].is_forced() and not who[0].is_disabled(), "and is free again")
	# No target needed, no homing: 25 degrees beside the victim is a miss.
	who = await _start(Vector3(0, 0, 14), Vector3(4, 0, 5))
	_face(who[1], PI)
	_check(_abilities.use(who[0], Q), "starts without a target")
	await _wait(0.7)
	var flown := 14.0 - who[0].global_position.z
	_check(flown > 11.0 and flown < 13.5, "flies 12 m straight on", who[0].global_position)
	_check(_lost(who[1]) == 0 and who[0].has_status(&"stun"), "a miss stuns", who[0].statuses.keys())
	_check(not who[0].has_status(&"bite"), "and opens no combo")
	await _wait(0.7)
	_check(not who[0].is_disabled() and not who[0].hands_busy(), "for 0.7 s")
	who = await _start(Vector3(0, 0, 14), Vector3(0, 0, -1))
	_face(who[1], PI)
	_abilities.use(who[0], Q)
	await _wait(0.7)
	_check(_lost(who[1]) == 0 and who[0].has_status(&"stun"), "too far is a miss")
	who = await _start(Vector3(0, 0, 14), Vector3(0, 0, 4))
	_face(who[1], PI)
	_abilities.use(who[0], Q)
	await _wait(0.1)
	_abilities._set_status(1, &"airborne", 0.8)
	await _wait(0.5)
	_check(_lost(who[1]) == 0 and not who[0].has_status(&"pounce") and _abilities.drak._pounces.is_empty(), "thrown off course")
	who = await _start(Vector3(0, 0, 14), Vector3(0, 0, 4))
	_face(who[1], PI)
	_shield(who[1], 30)
	_abilities.use(who[0], Q)
	await _wait(0.7)
	_check(_lost(who[1]) == 0 and who[1].shield == 10, "the shield helps", who[1].shield)


func _test_cloud() -> void:
	var speeds: Array[float] = []
	for clouded: bool in [false, true]:
		var runner := (await _start(Vector3(0, 0, 14), Vector3(20, 0, 0)))[0]
		var brain := SprintBrain.new()
		_local.autopilot = brain
		_abilities._bot_wait[1] = 1000.0
		if clouded:
			_check(_abilities.use(runner, E), "Drak E starts")
		await _wait(0.8)
		speeds.append(Vector2(runner.velocity.x, runner.velocity.z).length())
	_check(absf(speeds[1] / speeds[0] - 1.5) < 0.03, "sprint is 50% faster", speeds)
	# Lasts 3 s, but a swing or another ability ends it.
	for ending: String in ["time", "swing", "ability"]:
		var me := (await _start(Vector3(0, 0, 14), Vector3(20, 0, 0)))[0]
		_abilities.use(me, E)
		await _wait(0.4)
		_check(me.has_status(&"blood_cloud") and _abilities.drak._clouds.has(1), "cloud is there")
		if ending == "time":
			await _wait(2.4)
			_check(me.has_status(&"blood_cloud"), "still after 2.8 s")
			await _wait(0.4)
		elif ending == "swing":
			_match.start_attack(false)
			await _wait(0.1)
		else:
			_check(_abilities.use(me, C), "C out of the cloud")
			await _wait(0.1)
		_check(not me.has_status(&"blood_cloud") and _abilities.drak._clouds.is_empty() and me.sprint_scale == 1.0, "cloud ends by " + ending)
	# [combos on, seconds between Q and E, health gained]
	for row: Array in [[true, 0.8, 15], [true, 4.2, 0], [false, 0.8, 0]]:
		_abilities.combos.enabled = row[0]
		var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 5))
		_face(who[1], PI)
		who[0].health = 10
		_abilities.use(who[0], Q)
		await _wait(row[1])
		_abilities._use_gap = 0.0
		_check(_abilities.use(who[0], E), "E follows Q")
		await _wait(0.2)
		_check(who[0].health == 10 + row[2], "Q + E heals %s" % [row], who[0].health)
		_check(_lost(who[1]) == 20, "without more damage", _lost(who[1]))
		_check(who[0].has_status(&"blood_cloud"), "and the cloud stays")
	_abilities.combos.enabled = true


func _test_feast() -> void:
	# [distance, yaw of the victim, shield, health lost]
	for row: Array in [[16.0, 0.0, 0, 40], [4.0, PI, 0, 60], [4.0, PI, 40, 20], [4.0, 0.0, 40, 100]]:
		var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 14.0 - row[0]))
		_face(who[1], row[1])
		if row[2] > 0:
			_shield(who[1], row[2])
		who[0].health = 5
		_check(_abilities.use(who[0], X), "Drak X starts")
		await _wait(0.3)
		_check(_lost(who[1]) == 0 and who[1].has_status(&"prey"), "the victim is warned")
		await _wait(0.4)
		_check(_lost(who[1]) == row[3], "feast %s" % [row], _lost(who[1]))
		_check(who[0].health == mini(5 + row[3], 100), "and heals", who[0].health)
		_check(who[1].alive == (row[3] < 100), "only from behind it kills")
	var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 0))
	_face(who[1], 0.0)
	_abilities.dev_mode = false
	who[0].ultimate_charge = 350
	_abilities.use(who[0], X)
	await _wait(0.2)
	_check(who[0].ultimate_charge == 0, "costs the ultimate", who[0].ultimate_charge)
	who[1].teleport(Vector3(0, 0, 32.2))
	await _wait(0.6)
	_check(_lost(who[1]) == 0 and who[0].ultimate_charge == 350, "cover saves the victim and the ultimate", who[0].ultimate_charge)


func _test_scent() -> void:
	var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 10))
	_face(who[1], 0.0)
	_abilities.use(who[0], X)
	await _wait(0.7)
	_check(not who[1].alive and who[0].has_status(&"reveal"), "a feast from behind reveals everyone")
	await _wait(0.1)
	var shown := 0
	for fighter: Fighter in _match.fighters.values():
		shown += int(fighter.model != null and fighter.model._highlighted)
	_check(shown == _match.fighters.size() - 1, "all enemies are highlighted", shown)
	await _wait(9.5)
	_check(not who[0].has_status(&"reveal") or who[0].statuses[&"reveal"] < 0.3, "for 10 s")
	who = await _start(Vector3(0, 0, 14), Vector3(0, 0, 10))
	_face(who[1], PI)
	who[1].health = 50
	_abilities.use(who[0], X)
	await _wait(0.7)
	_check(not who[1].alive and not who[0].has_status(&"reveal"), "not from the front")


func _test_voices() -> void:
	var voices: VoiceLines = _main.get_node("VoiceLines")
	var missing := []
	for character in Match.CHARACTERS.size():
		if character in VoiceLines.SILENT:
			continue
		for occasion: StringName in VoiceLines.TAKES:
			for take: int in VoiceLines.TAKES[occasion]:
				var stream := load(VoiceLines.path_of(character, occasion, take + 1)) as AudioStream
				if stream == null or stream.get_length() < 0.4 or stream.get_length() > 3.0:
					missing.append(VoiceLines.path_of(character, occasion, take + 1))
	_check(missing.is_empty(), "every character has all lines", missing)
	voices._forget()
	voices.volume = 1.0
	var who := await _start(Vector3(0, 0, 14), Vector3(0, 0, 10))
	_abilities.use(who[0], X)
	_check(voices._spoke_at.has(1), "the ultimate comes with a remark")
	_check(not voices._remark(who[0], &"kill", who[1]), "but one fighter does not babble")
	var last := 0
	var repeated := false
	for i in 40:
		var take := voices._next_take(5, &"death")
		repeated = repeated or take == last
		last = take
	_check(not repeated and last >= 1 and last <= VoiceLines.TAKES[&"death"], "no line twice in a row")
	for i in 6:
		voices._play(who[1], &"ult", 1, false)
	_check(voices._playing.size() <= VoiceLines.MAX_VOICES, "at most three voices", voices._playing.size())
	voices.volume = 0.0
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index(VoiceLines.BUS)), "can be switched off")
	voices.volume = 1.0


func _test_bots_play() -> void:
	await _start(Vector3.ZERO, Vector3(5, 0, 0))
	for i in 6:
		_match._admit(-50 - i, "Ek %d" % i, 5 if i < 3 else i - 3).brain = BotBrain.new()
	for fighter: Fighter in _match.fighters.values():
		if fighter.id != 1:
			fighter.brain = BotBrain.new()
		_abilities._bot_wait[fighter.id] = randf_range(0.5, 2.0)
	var seen := {}
	var starts := {}
	var before := {}
	# Often enough to notice a short pounce.
	# Whom they meet is chance, so it goes on until everything was used, 3 minutes at most.
	for i in 3600:
		if i >= 1200 and starts.size() == 5:
			break
		await _wait(0.05)
		for fighter: Fighter in _match.fighters.values():
			fighter.ultimate_charge = maxi(fighter.ultimate_charge, 200)
			for status: StringName in fighter.statuses:
				seen[status] = true
			if fighter.character == 5:
				for status: StringName in [&"claws", &"pounce", &"bite", &"blood_cloud", &"feast"]:
					var on := fighter.has_status(status)
					if on and not before.get([fighter.id, status], false):
						starts[status] = starts.get(status, 0) + 1
					before[[fighter.id, status]] = on
	print("Drak abilities used by bots: ", starts)
	_check(seen.has(&"claws") and seen.has(&"pounce") and seen.has(&"blood_cloud") and seen.has(&"feast"), "bots play Drak")


class SprintBrain extends BotBrain:
	func think(_me: Fighter, _fighters: Array, _delta: float) -> PlayerCommand:
		var cmd := PlayerCommand.new()
		cmd.move = Vector2(0.0, 1.0)
		cmd.sprint = true
		return cmd
