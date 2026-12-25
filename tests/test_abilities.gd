extends Node
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_abilities.tscn
## Every ability in the real main scene, offline. Exit code is the failure count.

class IdleBrain extends BotBrain:
	func think(_me: Fighter, _fighters: Array, _delta: float) -> PlayerCommand:
		return PlayerCommand.new()

const C := 0
const Q := 1
const E := 2
const X := 3

var _failures := 0
var _main: Node
var _match: Match
var _abilities: Abilities


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_match = _main.get_node("Match")
	_abilities = _main.get_node("Abilities")
	await _begin(0)
	await _test_small_tornado()
	await _test_wall_boost()
	await _test_dash()
	await _test_big_tornado()
	await _test_cooldown_and_charge()
	await _begin(1)
	await _test_charge()
	await _test_rage()
	await _test_rock()
	await _test_leap()
	await _test_nothing_stays()
	await _test_fall()
	await _test_bots()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


func _begin(character: int) -> void:
	_main._on_practice_requested("Ben", character)
	for fighter: Fighter in _match.fighters.values():
		if fighter.id != 1:
			fighter.brain = IdleBrain.new()
	await _wait(0.5)


func _check(ok: bool, label: String, detail: Variant = "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await get_tree().physics_frame


## Clean start: me at `at` looking along `yaw`, one victim, everyone else far away.
func _setup(at: Vector3, victim_at: Vector3, yaw := 0.0, pitch := 0.0) -> Array[Fighter]:
	_abilities._clear()
	_abilities.dev_mode = true
	_abilities._use_gap = 0.0
	var spare := 0
	var victim: Fighter = null
	for fighter: Fighter in _match.fighters.values():
		if not fighter.alive:
			_match._respawn(fighter)
		fighter.health = fighter.stats.max_health
		fighter.protected_until = 0.0
		fighter.ultimate_charge = 0
		_abilities._bot_wait[fighter.id] = 1000.0
		if fighter.id == 1:
			fighter.teleport(at)
		elif victim == null:
			victim = fighter
			fighter.teleport(victim_at)
		else:
			fighter.teleport(Vector3(-34 + spare * 3, 0, 34))
			spare += 1
	var local: LocalPlayer = _main.get_node("LocalPlayer")
	local._yaw = yaw
	local._pitch = pitch
	await _wait(0.1)
	return [_match.fighters[1], victim]


func _lost(fighter: Fighter) -> int:
	return fighter.stats.max_health - fighter.health


func _test_small_tornado() -> void:
	var who := await _setup(Vector3.ZERO, Vector3(1.2, 0, -6))
	_check(_abilities.use(who[0], C), "Windy C starts")
	await _wait(0.75)
	_check(who[1].global_position.distance_to(Vector3(1.2, 0, -6)) > 0.5, "Windy C drags", who[1].global_position)
	await _wait(3.5)
	_check(_lost(who[1]) >= 15 and _lost(who[1]) <= 30, "Windy C damage 15..30", _lost(who[1]))
	_check(_lost(who[0]) == 0, "Windy C spares its owner")
	_check(_abilities._whirlwinds.is_empty(), "Windy C ends")


func _test_wall_boost() -> void:
	var who := await _setup(Vector3(0, 0, 29.0), Vector3(20, 0, 0))
	_check(_abilities.use(who[0], Q), "Windy Q at a wall")
	await _wait(0.1)
	_check(who[0].global_position.z > 28.5 and who[0].hands_busy(), "Windy Q clings first", who[0].global_position.z)
	await _wait(0.46)
	_check(who[0].global_position.z < 23.0 and who[0].global_position.y > 1.0, "Windy Q flies away", who[0].global_position)
	who = await _setup(Vector3.ZERO, Vector3(20, 0, 0))
	_check(not _abilities.use(who[0], Q), "Windy Q refused without a wall")


func _test_dash() -> void:
	var lengths: Array[float] = []
	for hold: float in [0.0, 0.5, 1.2]:
		var who := await _setup(Vector3(0, 0, 14), Vector3(20, 0, 0))
		_check(_abilities.use(who[0], E, true), "Windy E starts")
		await _wait(hold)
		if hold > 0.0:
			_check(who[0].hands_busy() and absf(who[0].global_position.z - 14.0) < 0.8, "Windy E waits while held")
		_abilities.release(who[0])
		await _wait(0.6)
		_check(not who[0].hands_busy(), "hands free after the dash")
		lengths.append(14.0 - who[0].global_position.z)
	_check(lengths[0] > 2.0 and lengths[1] > lengths[0] + 2.0 and lengths[2] > lengths[1] + 2.0,
			"longer hold, longer dash", lengths)
	var flyer := (await _setup(Vector3(0, 3, 14), Vector3(20, 0, 0)))[0]
	flyer.teleport(Vector3(0, 6, 14))
	await _wait(0.05)
	_check(not _abilities.use(flyer, E), "Windy E refused in the air")


func _test_big_tornado() -> void:
	var who := await _setup(Vector3.ZERO, Vector3(2, 0, -9))
	who[1].stats = who[1].stats.duplicate()
	who[1].stats.max_health = 300
	who[1].health = 300
	_check(_abilities.use(who[0], X), "Windy X starts")
	await _wait(2.0)
	_check(who[1].global_position.y > 1.0, "Windy X lifts", who[1].global_position)
	await _wait(3.1)
	_check(_lost(who[1]) >= 56 and _lost(who[1]) <= 70, "Windy X damage 56..70", _lost(who[1]))
	_check(who[1].has_status(&"dizzy"), "Windy X leaves dizziness")
	await _wait(3.1)
	_check(not who[1].has_status(&"dizzy"), "dizziness ends")
	_check(who[1].is_on_floor(), "victim is back on the floor", who[1].global_position)
	who[1].stats = Match.CHARACTERS[who[1].character]


func _test_cooldown_and_charge() -> void:
	var who := await _setup(Vector3.ZERO, Vector3(0, 0, 20))
	_abilities.dev_mode = false
	_check(not _abilities.use(who[0], X), "ultimate needs points")
	who[0].cooldowns[E] = 0.0
	who[0].ability_ready_at[E] = 0.0
	_check(_abilities.use(who[0], E), "E ready")
	await _wait(1.0)
	_check(not _abilities.use(who[0], E), "E on cooldown", who[0].cooldowns[E])
	await _wait(7.1)
	_check(_abilities.use(who[0], E), "E ready after 8 s", who[0].cooldowns[E])
	await _wait(1.0)
	_match.hurt(who[1], who[0], 50, Vector3.ZERO)
	_check(who[0].ultimate_charge == 50, "50 damage is one point", who[0].ultimate_charge)
	_match.hurt(who[1], who[0], 1000, Vector3.ZERO)
	var expected := 100 + Match.CHARACTERS[who[1].character].max_health
	_check(who[0].ultimate_charge == expected, "a kill is two points", who[0].ultimate_charge)
	who[0].ultimate_charge = 300
	_check(_abilities.use(who[0], X), "ultimate ready at six points")
	await _wait(0.1)
	_check(who[0].ultimate_charge == 0, "ultimate spends the points", who[0].ultimate_charge)
	_abilities.dev_mode = true


func _test_charge() -> void:
	var who := await _setup(Vector3.ZERO, Vector3(0, 0, -9))
	_check(_abilities.use(who[0], C), "Bulli C reveals")
	await _wait(0.4)
	_check(who[1].get_meta("revealed")[0], "enemy glows")
	_check(_abilities.use(who[0], C), "Bulli C charges")
	await _wait(0.6)
	_check(_lost(who[1]) == 35, "charge hits for 35", _lost(who[1]))
	_check(not who[0].has_status(&"stun"), "no stun after a hit")
	who = await _setup(Vector3.ZERO, Vector3(25, 0, 0))
	_abilities.use(who[0], C)
	await _wait(0.4)
	_abilities.use(who[0], C)
	await _wait(0.9)
	_check(who[0].has_status(&"stun"), "missed charge stuns")
	_check(who[0].global_position.z < -12.0, "charge covers ground", who[0].global_position.z)
	await _wait(0.8)
	_check(not who[0].is_disabled(), "stun ends")


func _test_rage() -> void:
	var who := await _setup(Vector3.ZERO, Vector3(0, 0, -2))
	_check(_abilities.use(who[0], Q), "Bulli Q starts")
	await _wait(0.1)
	_match._begin_attack(who[0], false)
	await _wait(who[0].stats.weapon.windup(false))
	_match._resolve_strike(who[0], who[0].global_position, 0.0, 0.0, _match._clock)
	_check(_lost(who[1]) == 35, "rage: 27 becomes 35", _lost(who[1]))
	_match.hurt(who[0], who[1], 50, Vector3.ZERO)
	_check(_lost(who[0]) == 40, "rage: 50 taken becomes 40", _lost(who[0]))
	_check(is_equal_approx(who[0].speed_scale, 1.25), "rage speed", who[0].speed_scale)
	await _wait(5.0)
	_check(is_equal_approx(who[0].speed_scale, 1.0), "rage ends")


func _test_rock() -> void:
	var who := await _setup(Vector3.ZERO, Vector3(0, 0, -14), 0.0, -0.05)
	_check(_abilities.use(who[0], E), "Bulli E throws")
	await _wait(0.5)
	_check(_abilities._boulders.size() == 1 and not _abilities._boulders[0].flying, "rock is held first")
	await _wait(1.2)
	_check(_lost(who[1]) == 30, "rock hits for 30", _lost(who[1]))
	_check(_abilities._boulders.is_empty(), "rock breaks")
	who = await _setup(Vector3.ZERO, Vector3(14, 0, 0), 0.0, -0.05)
	_check(_abilities.use(who[0], E, true), "Bulli E lifts")
	await _wait(3.0)
	_check(_abilities._boulders.size() == 1 and not _abilities._boulders[0].flying, "rock is carried while held")
	_check(_abilities._preview.visible, "hologram is shown")
	# Turn towards the victim while carrying.
	_main.get_node("LocalPlayer")._yaw = -PI / 2.0
	await _wait(0.1)
	_check(_abilities._preview._path_material.get_shader_parameter("color") == ThrowPreview.HIT, "hologram marks the victim")
	_abilities.release(who[0])
	await _wait(0.45)
	_check(_lost(who[1]) == 30, "carried rock hits where it points, fast", _lost(who[1]))
	_check(not _abilities._preview.visible and not who[0].hands_busy(), "hologram and pose end")
	who = await _setup(Vector3.ZERO, Vector3(20, 0, 0))
	_abilities.use(who[0], E, true)
	await _wait(1.0)
	_abilities._set_status.rpc(1, &"airborne", 1.5)
	await _wait(0.1)
	_check(_abilities._boulders.is_empty() and _abilities._pending.is_empty(), "knock-up makes him drop the rock")


func _test_leap() -> void:
	var who := await _setup(Vector3.ZERO, Vector3(1.5, 0, -10), 0.0, -0.16)
	_check(_abilities.use(who[0], X), "Bulli X starts")
	await _wait(0.8)
	_check(who[0].global_position.z < -6.0, "leap arrives", who[0].global_position)
	_check(_lost(who[1]) == 40, "slam hits for 40", _lost(who[1]))
	_check(who[1].is_disabled(), "slam knocks up")
	await _wait(0.5)
	_check(who[1].global_position.y > 1.0, "victim is in the air", who[1].global_position.y)
	await _wait(1.3)
	_check(not who[1].is_disabled(), "knock-up ends")


func _test_nothing_stays() -> void:
	for slot: int in [Q, E, X]:
		var who := await _setup(Vector3.ZERO, Vector3(0, 0, -10), 0.0, -0.1)
		_abilities.use(who[0], slot)
		await _wait(1.5)
	await _wait(6.5)
	var left := _main.find_children("*", "Node3D", true, false).filter(
			func(node: Node) -> bool: return node is AbilityEffect or node is Boulder or node is Whirlwind)
	_check(left.is_empty(), "every effect disappears", left)


func _test_fall() -> void:
	var who := await _setup(Vector3.ZERO, Vector3(0, 0, -20))
	var kills := who[0].kills
	_match.hurt(who[1], who[0], 10, Vector3.ZERO)
	who[1].teleport(Vector3(0, -60, 0))
	await _wait(0.1)
	_check(not who[1].alive and who[0].kills == kills + 1, "fall counts for the last attacker", who[0].kills - kills)


## Real bots with abilities: no errors, and they do use them.
func _test_bots() -> void:
	await _setup(Vector3.ZERO, Vector3(0, 0, -5))
	for fighter: Fighter in _match.fighters.values():
		if fighter.id != 1:
			fighter.brain = BotBrain.new()
			_abilities._bot_wait[fighter.id] = 1.0
			fighter.teleport(Vector3(fighter.id * 3, 0, -5))
	var used := 0
	for i in 40:
		await _wait(0.5)
		for fighter: Fighter in _match.fighters.values():
			if fighter.id != 1 and fighter.cooldowns.max() > 0.0:
				used += 1
	_check(used > 0, "bots use abilities", used)
