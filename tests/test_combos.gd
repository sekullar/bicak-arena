extends "res://tests/test_abilities.gd"
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_combos.tscn
## Combo rules of every character, and that they do nothing when switched off.

class FacingBrain extends BotBrain:
	func think(_me: Fighter, _fighters: Array, _delta: float) -> PlayerCommand:
		var command := PlayerCommand.new()
		command.yaw = PI
		return command


var _combos: Combos


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_match = _main.get_node("Match")
	_abilities = _main.get_node("Abilities")
	_combos = _abilities.combos
	await _begin(0)
	await _test_windy()
	await _begin(1)
	await _test_bulli()
	await _begin(2)
	await _test_foxi()
	await _begin(3)
	await _test_fismo()
	await _begin(4)
	await _test_morvi()
	await _test_off()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


## Real cooldowns, enough points for one ultimate.
func _real(at: Vector3, victim_at: Vector3) -> Array[Fighter]:
	var who := await _setup(at, victim_at)
	_abilities.dev_mode = false
	who[0].cooldowns = [0.0, 0.0, 0.0]
	who[0].ability_ready_at = [0.0, 0.0, 0.0]
	who[0].attack_ready_at = 0.0
	return who


func _strike(who: Fighter, heavy := false) -> void:
	_match._begin_attack(who, heavy)
	await _wait(who.stats.weapon.windup(heavy))
	_match._resolve_strike(who, who.global_position, who.look_yaw, who.look_pitch, _match._clock)
	await _wait(1.0)


func _ultimate_full(who: Fighter) -> bool:
	return who.ultimate_charge >= Abilities.ULTIMATE_COST[who.character] * Abilities.CHARGE_PER_POINT


func _dash_length() -> float:
	_abilities.release(_match.fighters[1])
	var from := _match.fighters[1].global_position
	await _wait(0.8)
	return from.distance_to(_match.fighters[1].global_position)


func _test_windy() -> void:
	var who := await _real(Vector3.ZERO, Vector3(0, 0, -1.8))
	who[0].cooldowns[0] = 9.0
	who[0].ability_ready_at[0] = _match.clock() + 9.0
	await _strike(who[0])
	_check(who[0].cooldowns[0] > 7.0 and _lost(who[1]) == 23, "a hit on the ground resets nothing", _lost(who[1]))
	who[0].teleport(Vector3(0, 0.9, 0))
	who[0].velocity.y = 6.0
	await _wait(0.05)
	who[1].teleport(Vector3(0, 0.6, -1.8))
	await _strike(who[0])
	_check(who[0].cooldowns[0] == 0.0 and _lost(who[1]) == 46, "a hit in the air resets C", who[0].cooldowns[0])

	who = await _real(Vector3(0, 0, 14), Vector3(20, 0, 0))
	_abilities.use(who[0], E, true)
	await _wait(1.1)
	var plain := await _dash_length()
	who = await _real(Vector3(0, 0, 14), Vector3(20, 0, 0))
	_combos.wind_hit(who[0], who[1])
	_check(who[0].has_status(&"gale"), "tornado hit prepares the dash")
	_abilities.use(who[0], E, true)
	await _wait(1.1)
	var strong := await _dash_length()
	_check(strong / plain > 1.15 and strong / plain < 1.35, "full dash goes about 30% further", [plain, strong])
	_check(not who[0].has_status(&"gale") and who[0].has_status(&"hunt"), "hunt is on")
	_match.hurt(who[1], who[0], 500, Vector3.ZERO)
	_check(who[0].has_status(&"tempest") and who[0].statuses[&"tempest"] > 44.0, "kill within 7 s brings the storm")
	_check(is_equal_approx(_combos.dash_scale(who[0], 1.0), 1.4), "dash is 40% longer")
	var other: Fighter = _match.fighters.values().filter(func(f: Fighter) -> bool: return f != who[0] and f.alive)[0]
	var before := other.health
	_match.hurt(other, who[0], 20, Vector3.ZERO)
	_check(before - other.health == 27, "35% more damage", before - other.health)
	who = await _real(Vector3(0, 0, 14), Vector3(20, 0, 0))
	_combos.wind_hit(who[0], who[1])
	_combos.dashed(who[0])
	await _wait(7.2)
	who[0].statuses.erase(&"tempest")
	_match.hurt(who[1], who[0], 500, Vector3.ZERO)
	_check(not who[0].has_status(&"tempest"), "too late after 7 s")
	# The real tornado reports its hits.
	who = await _real(Vector3.ZERO, Vector3(0, 0, -5))
	_combos.clear()
	who[0].statuses.clear()
	_abilities.use(who[0], C)
	await _wait(1.5)
	_check(who[0].has_status(&"gale"), "real tornado counts")


func _test_bulli() -> void:
	var who := await _real(Vector3.ZERO, Vector3(0, 0, -6))
	var others := _match.fighters.values().filter(func(f: Fighter) -> bool: return f != who[0])
	_abilities.use(who[0], Q)
	await _wait(3.0)
	_match.hurt(who[0], who[1], 90, Vector3.ZERO)
	_match.hurt(others[0], who[0], 500, Vector3.ZERO)
	_check(absf(who[0].statuses[&"rage"] - 7.5) < 0.1, "first kill: 7.5 s", who[0].statuses[&"rage"])
	await _wait(1.0)
	_check(_lost(who[0]) > 0, "no healing yet")
	_match.hurt(others[1], who[0], 500, Vector3.ZERO)
	_check(absf(who[0].statuses[&"rage"] - 10.0) < 0.1 and _lost(who[0]) == 0, "second kill: 10 s and full health")
	await _wait(1.0)
	_match.hurt(others[2], who[0], 500, Vector3.ZERO)
	_check(who[0].statuses[&"rage"] < 9.2, "the chain ends there")
	who = await _real(Vector3.ZERO, Vector3(0, 0, -8))
	_abilities.use(who[0], E)
	await _wait(2.5)
	_check(_lost(who[1]) == 30 and not _ultimate_full(who[0]) and who[0].combo_count == 1, "first rock hits", _lost(who[1]))
	who[0].cooldowns[2] = 0.0
	who[0].ability_ready_at[2] = 0.0
	who[1].teleport(Vector3(0, 0, -8))
	await _wait(0.2)
	_abilities.use(who[0], E)
	await _wait(2.5)
	_check(_ultimate_full(who[0]) and who[0].combo_count == 0, "second rock fills the ultimate", who[0].ultimate_charge)


func _test_foxi() -> void:
	var who := await _real(Vector3.ZERO, Vector3(0, 0, -2))
	who[1].stats = who[1].stats.duplicate()
	who[1].stats.max_health = 400
	who[1].health = 400
	who[1].brain = FacingBrain.new()
	_abilities.use(who[0], Q)
	await _wait(0.3)
	_check(who[0].cooldowns[1] > 10.0, "Q is on cooldown")
	await _strike(who[0], true)
	_check(_lost(who[1]) == 60, "heavy out of invisibility from the front: 40 becomes 60", _lost(who[1]))
	_check(who[0].cooldowns[1] == 0.0 and who[0].hook_charges == 3, "ambush with the heavy attack: Q back, 3 hooks", who[0].hook_charges)
	var damages: Array[int] = []
	for i in 4:
		who[1].teleport(Vector3(0, 0, -9))
		await _wait(0.3)
		var before := who[1].health
		_check(_abilities.use(who[0], E), "hook %d" % (i + 1))
		await _wait(0.75)
		damages.append(before - who[1].health)
	_check(damages == ([30, 20, 20, 20] as Array[int]), "first hook 50% stronger", damages)
	_check(who[0].hook_charges == 0 and who[0].cooldowns[2] > 0.5 and who[0].cooldowns[2] < 2.0, "charges first, then 2 s cooldown", who[0].cooldowns[2])
	who[0].statuses[&"chained"] = 4.0
	who[1].teleport(who[0].global_position + Vector3(0, 0, -1.8))
	who[0].attack_ready_at = 0.0
	await _wait(0.1)
	var health := who[1].health
	await _strike(who[0], true)
	_check(health - who[1].health == 52, "heavy after a charged hook: 40 becomes 52", health - who[1].health)
	who[0].ultimate_charge = 0
	who[1].health = 10
	who[1].teleport(who[0].global_position + Vector3(0, 0, -1.8))
	who[0].statuses[&"chained"] = 4.0
	who[0].attack_ready_at = 0.0
	await _wait(0.1)
	await _strike(who[0], true)
	_check(not who[1].alive and _ultimate_full(who[0]), "kill with it fills the ultimate")
	who[1].brain = IdleBrain.new()
	who = await _real(Vector3.ZERO, Vector3(0, 0, -2))
	_abilities.use(who[0], Q)
	await _wait(0.3)
	await _strike(who[0], true)
	_check(_lost(who[1]) == 72, "from behind: 72", _lost(who[1]))
	who[1].stats = Match.CHARACTERS[who[1].character]


func _test_fismo() -> void:
	var who := await _real(Vector3.ZERO, Vector3(20, 0, 0))
	who[0].ultimate_charge = 1000
	_abilities.use(who[0], Q)
	await _wait(1.0)
	var left: float = who[0].statuses[&"shield"]
	_abilities.use(who[0], X)
	await _wait(5.0)
	_check(absf(who[0].statuses[&"shield"] - left) < 0.15 and who[0].shield == 30, "shield waits for the ultimate", who[0].statuses[&"shield"] - left)
	await _wait(2.0)
	_check(who[0].statuses[&"shield"] < left - 1.0, "then it runs on")
	who = await _real(Vector3.ZERO, Vector3(0, 0, -5))
	for i in 5:
		# Not _real() again: it clears what was collected.
		who[1].health = who[1].stats.max_health
		# Every slam reaches 15% further than the one before.
		who[1].teleport(Vector3(0, 0, -(7.0 * (1.0 + 0.15 * i) - 0.4)))
		who[0].cooldowns[2] = 0.0
		who[0].ability_ready_at[2] = 0.0
		await _wait(0.3)
		_abilities.use(who[0], E)
		if i == 0:
			_check(absf(who[0].cooldowns[2] - 4.0) < 0.05, "E takes 4 s", who[0].cooldowns[2])
		await _wait(0.4)
		_abilities.use(who[0], E)
		await _wait(0.5)
		_check(_lost(who[1]) >= 20, "slam %d reaches %.1f m" % [i + 1, 7.0 * (1.0 + 0.15 * i) - 0.4])
		if i == 0:
			_check(who[0].cooldowns[2] > 2.9, "a hit takes nothing off", who[0].cooldowns[2])
		if i == 3:
			_check(not _ultimate_full(who[0]) and who[0].combo_count == 4, "four are not enough", who[0].combo_count)
	_check(_ultimate_full(who[0]) and who[0].combo_count == 0, "five hits fill the ultimate")
	who[1].health = who[1].stats.max_health
	_abilities.fismo._burns.clear()
	who[1].teleport(Vector3(0, 0, -7.6))
	who[0].cooldowns[2] = 0.0
	who[0].ability_ready_at[2] = 0.0
	await _wait(0.3)
	_abilities.use(who[0], E)
	await _wait(0.4)
	_abilities.use(who[0], E)
	await _wait(0.5)
	_check(_lost(who[1]) == 0, "then the reach is back to 7 m", _lost(who[1]))


func _test_morvi() -> void:
	var who := await _real(Vector3(0, 0, 14), Vector3(0, 0, -12))
	who[0].ultimate_charge = 600
	who[0].health = 20
	who[1].health = 50
	_abilities.use(who[0], X)
	await _wait(1.4)
	_check(not who[1].alive and who[0].health == 20 + Rewards.HEALTH and not _ultimate_full(who[0]), "the kill alone gives only what everybody gets", [who[0].health, who[0].ultimate_charge])
	_check(_abilities.use(who[0], C), "C jumps to the soul")
	await _wait(0.2)
	_check(_lost(who[0]) == 0 and _ultimate_full(who[0]), "jump fills health and ultimate", who[0].health)
	who = await _real(Vector3.ZERO, Vector3(20, 0, 0))
	_abilities.use(who[0], C)
	await _wait(2.0)
	who[1].teleport(who[0].global_position + Vector3(0, 0, -1.8))
	await _strike(who[0])
	_check(who[0].cooldowns[0] > 5.0, "a quick hit does not count", who[0].cooldowns[0])
	who[1].teleport(who[0].global_position + Vector3(0, 0, -1.8))
	await _strike(who[0], true)
	_check(who[0].cooldowns[0] == 0.0 and not _ultimate_full(who[0]), "heavy hit within 6 s resets C", who[0].cooldowns[0])
	who[1].health = 10
	who[1].teleport(who[0].global_position + Vector3(0, 0, -1.8))
	await _wait(0.1)
	await _strike(who[0], true)
	_check(not who[1].alive and _ultimate_full(who[0]), "a kill with it fills the ultimate")
	who = await _real(Vector3.ZERO, Vector3(20, 0, 0))
	_abilities.use(who[0], C)
	await _wait(6.2)
	who[1].health = 10
	who[1].teleport(who[0].global_position + Vector3(0, 0, -1.8))
	await _wait(0.1)
	await _strike(who[0], true)
	_check(not who[1].alive and who[0].cooldowns[0] > 1.0 and not _ultimate_full(who[0]), "too late after 6 s", who[0].cooldowns[0])


func _test_off() -> void:
	_main.get_node("Menus/MainMenu").combos_on = false
	await _begin(3)
	_check(not _combos.enabled, "menu switches them off")
	var who := await _real(Vector3.ZERO, Vector3(0, 0, -5))
	_abilities.use(who[0], E)
	_check(who[0].cooldowns[2] > 10.9, "old cooldown", who[0].cooldowns[2])
	await _wait(0.4)
	_abilities.use(who[0], E)
	await _wait(0.5)
	_check(who[0].cooldowns[2] > 9.0 and who[0].combo_count == 0, "nothing collected")
	await _begin(1)
	who = await _real(Vector3.ZERO, Vector3(0, 0, -5))
	_abilities.use(who[0], Q)
	await _wait(2.0)
	_match.hurt(who[1], who[0], 500, Vector3.ZERO)
	_check(who[0].statuses[&"rage"] < 3.1, "rage is not prolonged")
	await _begin(4)
	who = await _real(Vector3.ZERO, Vector3(20, 0, 0))
	_abilities.use(who[0], C)
	await _wait(2.0)
	who[1].teleport(who[0].global_position + Vector3(0, 0, -1.8))
	await _wait(0.1)
	await _strike(who[0], true)
	_check(_lost(who[1]) == 36 and who[0].cooldowns[0] > 5.0, "Morvi's C is not reset", who[0].cooldowns[0])
