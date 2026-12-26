extends "res://tests/test_abilities.gd"
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_morvi.tscn
## Abilities of Morvi. With `-- N` only the borders of map N. Exit code is the failure count.

## Walks or flies straight ahead.
class GoBrain extends BotBrain:
	var yaw := 0.0
	var pitch := 0.0
	var speed := 1.0

	func think(_me: Fighter, _fighters: Array, _delta: float) -> PlayerCommand:
		var cmd := PlayerCommand.new()
		cmd.yaw = yaw
		cmd.pitch = pitch
		cmd.move = Vector2(0.0, speed)
		return cmd

var _go := GoBrain.new()
var _local: LocalPlayer


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_match = _main.get_node("Match")
	_abilities = _main.get_node("Abilities")
	_local = _main.get_node("LocalPlayer")
	var arguments := OS.get_cmdline_user_args()
	if not arguments.is_empty():
		await _test_borders(int(arguments[0]))
		print("RESULT: %d failure(s)" % _failures)
		get_tree().quit(_failures)
		return
	await _begin(4)
	await _test_phase()
	await _test_crow()
	await _test_flurry()
	await _test_soul()
	await _test_bots_play()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


func _steer_me(yaw: float, pitch := 0.0, speed := 1.0) -> void:
	_go.yaw = yaw
	_go.pitch = pitch
	_go.speed = speed
	_local.autopilot = _go
	_abilities._bot_wait[1] = 1000.0


func _start(at: Vector3, victim_at: Vector3, yaw := 0.0, pitch := 0.0) -> Array[Fighter]:
	_local.autopilot = null
	return await _setup(at, victim_at, yaw, pitch)


func _test_phase() -> void:
	var who := await _start(Vector3(0, 0, 26), Vector3(20, 0, 0), PI)
	_steer_me(PI)
	_check(_abilities.use(who[0], C), "Morvi C starts")
	await _wait(0.2)
	_check(who[0].hands_busy(), "no weapon while in the shadows")
	await _wait(2.6)
	_check(who[0].global_position.z > 35.5, "passes both walls", who[0].global_position)
	_check(who[0]._is_free(who[0].global_position) and not who[0].hands_busy(), "stands free afterwards")
	# Ends inside a wall that is only 1 m thick, and in the outer wall.
	who = await _start(Vector3(0, 0, 28.5), Vector3(20, 0, 0), PI)
	_abilities.use(who[0], C)
	await _wait(0.2)
	who[0].global_position.z = 30.0
	await _wait(2.6)
	_check(who[0]._is_free(who[0].global_position), "pushed out of the wall", who[0].global_position)
	who = await _start(Vector3(20, 0, 37), Vector3(20, 0, 0), PI)
	_steer_me(PI)
	_abilities.use(who[0], C)
	await _wait(3.0)
	_check(who[0].global_position.z < 40.0 and who[0].global_position.y > -0.5, "cannot leave the map", who[0].global_position)
	who = await _start(Vector3.ZERO, Vector3(0, 0, -2))
	_abilities.use(who[0], C)
	await _wait(0.2)
	_match.hurt(who[0], who[1], 20, Vector3(0, 5, 20))
	_abilities.fismo.ignite(who[0], who[1].id, 2.0)
	_abilities._set_status(1, &"stun", 1.0)
	await _wait(1.8)
	_check(_lost(who[0]) == 0 and who[0].global_position.length() < 1.0, "neither hurt nor pushed", _lost(who[0]))
	_check(who[0].has_status(&"phase") and not who[0].has_status(&"stun"), "nothing ends the shadow walk")
	await _wait(0.8)
	_match.hurt(who[0], who[1], 20, Vector3.ZERO)
	_check(_lost(who[0]) == 20, "can be hurt again afterwards", _lost(who[0]))


func _test_crow() -> void:
	var who := await _start(Vector3(0, 0, 14), Vector3(20, 0, 0), 0.0, 0.5)
	_steer_me(0.0, 0.5)
	_check(_abilities.use(who[0], Q), "Morvi Q starts")
	await _wait(1.0)
	_check(who[0].global_position.y > 5.0 and who[0].global_position.z < 8.0, "flies where it looks", who[0].global_position)
	_check(not _abilities.use(who[0], E) and who[0].hands_busy(), "no attacks in the air")
	await _wait(2.0)
	_check(who[0].global_position.y < 12.1, "height is limited", who[0].global_position.y)
	_steer_me(0.0, 0.0, 0.0)
	var height := who[0].global_position.y
	await _wait(1.0)
	_check(absf(who[0].global_position.y - height) < 1.5, "hovers", who[0].global_position.y - height)
	_abilities._use_gap = 0.0
	_check(_abilities.use(who[0], Q), "Q again lands")
	await _wait(1.6)
	_check(not who[0].has_status(&"crow") and who[0].is_on_floor(), "back on the ground", who[0].global_position)
	who = await _start(Vector3(0, 0, 14), Vector3(20, 0, 0), 0.0, 0.5)
	_steer_me(0.0, 0.3)
	_abilities.use(who[0], Q)
	await _wait(1.0)
	_match.hurt(who[0], who[1], 2, Vector3.ZERO)
	_check(who[0].has_status(&"crow"), "burning does not end the flight")
	_match.hurt(who[0], who[1], 10, Vector3(1, 1, 0))
	_check(not who[0].has_status(&"crow"), "a hit brings the crow down")
	who = await _start(Vector3(0, 0, 14), Vector3(20, 0, 0))
	_abilities.use(who[0], Q)
	await _wait(6.7)
	_check(who[0].has_status(&"crow"), "flight lasts 7 s")
	await _wait(0.6)
	_check(not who[0].has_status(&"crow"), "and ends by itself")


func _test_flurry() -> void:
	var who := await _start(Vector3(0, 0, 8), Vector3(0.5, 0, 0))
	_check(_abilities.use(who[0], E), "Morvi E starts")
	await _wait(0.1)
	_match.hurt(who[0], who[1], 5, Vector3(30, 5, 0))
	_abilities._set_status(1, &"stun", 1.0)
	await _wait(1.0)
	var end := who[0].global_position
	_check(absf(end.z + 4.0) < 0.6 and absf(end.x) < 0.3, "12 m straight on, whatever happens", end)
	_check(_lost(who[1]) == 40, "five cuts, 40 damage", _lost(who[1]))
	who = await _start(Vector3(0, 0, 8), Vector3(4.0, 0, 0))
	_abilities.use(who[0], E)
	await _wait(1.0)
	_check(_lost(who[1]) == 0, "nobody beside the cylinder is hit")
	who = await _start(Vector3(0, 0, 26), Vector3(0, 0, 32), PI)
	_abilities.use(who[0], E)
	await _wait(1.0)
	_check(who[0].global_position.z < 29.3 and _lost(who[1]) == 0, "a wall ends it", who[0].global_position)


func _test_soul() -> void:
	var who := await _start(Vector3(0, 0, 14), Vector3(1.8, 0, -12))
	_check(_abilities.use(who[0], X), "Morvi X starts")
	await _wait(0.4)
	_check(_lost(who[1]) == 0, "windup first")
	await _wait(1.2)
	_check(_lost(who[1]) == 75, "wing hits for 75", _lost(who[1]))
	_check(not who[0].has_status(&"soul"), "no soul without a kill")
	who = await _start(Vector3(0, 0, 14), Vector3(4.6, 0, -12))
	_abilities.use(who[0], X)
	await _wait(1.6)
	_check(_lost(who[1]) == 75, "the crow leans towards a near miss", _lost(who[1]))
	who = await _start(Vector3(0, 0, 14), Vector3(12, 0, -8))
	_abilities.use(who[0], X)
	await _wait(1.6)
	_check(_lost(who[1]) == 0, "but does not find far misses", _lost(who[1]))
	who = await _start(Vector3(0, 0, 26), Vector3(0, 0, 32.2), PI)
	_abilities.use(who[0], X)
	await _wait(1.8)
	_check(_lost(who[1]) == 0, "wall stops the crow")
	who = await _start(Vector3(0, 0, 14), Vector3(0, 0, -12))
	who[1].health = 50
	_abilities.use(who[0], X)
	await _wait(1.4)
	_check(not who[1].alive and who[0].has_status(&"soul"), "a kill leaves a soul")
	_local._yaw = PI
	await _wait(0.1)
	_check(not _abilities.morvi.can_step(who[0]), "not while looking away")
	_local._yaw = 0.0
	await _wait(0.1)
	_check(_abilities.use(who[0], C), "C jumps to the soul")
	await _wait(0.2)
	_check(who[0].global_position.distance_to(Vector3(0, 0, -12)) < 1.0, "at the place of the kill", who[0].global_position)
	_check(not who[0].has_status(&"phase") and who[0].cooldowns[0] == 0.0, "costs nothing")
	who = await _start(Vector3(0, 0, 14), Vector3(0, 0, -12))
	who[1].health = 50
	_abilities.use(who[0], X)
	await _wait(5.0)
	_check(not _abilities.morvi.can_step(who[0]), "the soul is gone after 3 s")


func _test_bots_play() -> void:
	await _start(Vector3.ZERO, Vector3(5, 0, 0))
	for i in 5:
		_match._admit(-50 - i, "Ek %d" % i, 4 if i < 3 else i - 2).brain = BotBrain.new()
	for fighter: Fighter in _match.fighters.values():
		if fighter.id != 1:
			fighter.brain = BotBrain.new()
		_abilities._bot_wait[fighter.id] = randf_range(0.5, 2.0)
	var seen := {}
	var wanted: Array[StringName] = [&"phase", &"crow", &"flurry", &"soul_crow"]
	# Bots choose by chance, so they get time, but only as much as they need.
	for i in 360:
		if seen.has_all(wanted):
			break
		await _wait(0.5)
		for fighter: Fighter in _match.fighters.values():
			fighter.ultimate_charge = maxi(fighter.ultimate_charge, 200)
			for status: StringName in fighter.statuses:
				seen[status] = true
	print("statuses seen in the bot fight: ", seen.keys())
	_check(seen.has_all(wanted), "bots play Morvi")


## Shadow walks and flights in every direction from every spawn point.
func _test_borders(map: int) -> void:
	_local.autopilot = null
	_main._on_practice_requested("Ben", 4, map)
	await _wait(0.5)
	var area: ArenaMap = _match.arena.map
	var runners: Array[Fighter] = []
	for fighter: Fighter in _match.fighters.values():
		if fighter.id != 1:
			_match._remove_fighter.rpc(fighter.id)
	for i in 11:
		var bot := _match._admit(-70 - i, "K%d" % i, 4)
		bot.brain = GoBrain.new()
		runners.append(bot)
	var bad: Array[String] = []
	var crossed := 0
	for turn in 16:
		for flying: bool in [false, true]:
			_abilities._clear()
			for i in runners.size():
				var bot := runners[i]
				if not bot.alive:
					_match._respawn(bot)
				bot.protected_until = INF
				bot.teleport(area.spawn_points[(i + turn) % area.spawn_points.size()])
				bot.brain.yaw = TAU * turn / 16.0
				bot.brain.pitch = 0.35 if flying else 0.0
				bot.brain.speed = 1.0
				bot.look_yaw = bot.brain.yaw
				_abilities._bot_wait[bot.id] = 1000.0
			await _wait(0.1)
			for bot in runners:
				_abilities.use(bot, Q if flying else C)
			await _wait(1.4 if flying else MorviKit.PHASE_SECONDS - 0.1)
			for bot in runners:
				crossed += int(bot._ghost_in_wall)
			await _wait(4.0 if flying else 0.25)
			for bot in runners:
				var at := bot.global_position
				var inside := at.distance_to(area.keep_inside(at, 0.3)) < 0.1
				if not inside or not bot._is_free(at):
					bad.append("%s %.1v" % ["fly" if flying else "walk", at])
	_check(bad.is_empty(), "map %d: always inside and free, %d walks through walls" % [map, crossed], bad)
