extends Node3D
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_combat.tscn
## Host rules without a network. Exit code is the failure count.

var _failures := 0

@onready var _match: Match = $Match


func _ready() -> void:
	_match.start_host("Ben", 0, 2)
	# Bots stand still so that positions are exact.
	for fighter: Fighter in _match.fighters.values():
		fighter.brain = null
	await _wait(1.2)
	await _test_quick_hit()
	await _test_miss_cases()
	await _test_heavy_axe()
	await _test_kill_and_respawn()
	await _test_spawn_protection()
	await _test_match_end()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


func _check(ok: bool, label: String, detail: Variant = "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await get_tree().physics_frame


func _place(id: int, at: Vector3, yaw := 0.0) -> Fighter:
	var fighter := _match.fighters[id]
	fighter.teleport(at)
	fighter.look_yaw = yaw
	fighter.look_pitch = 0.0
	fighter.protected_until = 0.0
	return fighter


func _swing(fighter: Fighter, heavy: bool) -> void:
	await _wait(1.5)
	_match._begin_attack(fighter, heavy)
	await _wait(fighter.stats.weapon.windup(heavy))
	_match._resolve_strike(fighter, fighter.global_position, fighter.look_yaw, fighter.look_pitch,
			_match._clock)
	await _wait(0.05)


func _test_quick_hit() -> void:
	var me := _place(1, Vector3.ZERO)
	var bulli := _place(-2, Vector3(0, 0, -2))
	_place(-1, Vector3(0, 0, 25))
	await _swing(me, false)
	_check(bulli.health == 117, "Windy quick hit takes 23", bulli.health)
	_match._resolve_strike(me, Vector3.ZERO, 0.0, 0.0, _match._clock)
	_check(bulli.health == 117, "strike without a swing does nothing", bulli.health)


func _test_miss_cases() -> void:
	var me := _place(1, Vector3.ZERO)
	var bulli := _place(-2, Vector3(0, 0, 2))
	await _swing(me, false)
	_check(bulli.health == 117, "no hit behind the back")
	_place(-2, Vector3(0, 0, -4))
	await _swing(me, false)
	_check(bulli.health == 117, "no hit out of reach")
	# The corridor wall (z 29.5 to 30.5) stands between them.
	_place(1, Vector3(0, 0, 29.0), PI)
	_place(-2, Vector3(0, 0, 31.0))
	await _swing(me, false)
	_check(bulli.health == 117, "no hit through a wall")


func _test_heavy_axe() -> void:
	var me := _place(1, Vector3(0.8, 0, -2.5))
	var other := _place(-1, Vector3(-0.8, 0, -2.5))
	var bulli := _place(-2, Vector3.ZERO)
	me.health = 100
	await _swing(bulli, true)
	_check(me.health == 52 and other.health == 52, "Bulli heavy cleaves for 48",
			[me.health, other.health])
	_check(me.velocity.length() > 10.0, "Bulli heavy knocks back", me.velocity)


func _test_kill_and_respawn() -> void:
	var me := _place(1, Vector3(0, 0, -2))
	var bulli := _place(-2, Vector3.ZERO)
	_place(-1, Vector3(0, 0, 25))
	me.health = 40
	await _swing(bulli, true)
	_check(not me.alive and me.deaths == 1 and bulli.kills == 1, "kill is counted")
	await _wait(Match.RESPAWN_SECONDS - 0.5)
	_check(not me.alive, "still dead half a second before")
	_match._request_character(1)
	await _wait(0.6)
	_check(me.alive and me.health == 140 and me.character == 1, "respawns as the chosen character",
			[me.health, me.stats.display_name])
	_check(me.global_position.distance_to(bulli.global_position) > 15.0, "respawns away from others",
			me.global_position)


func _test_spawn_protection() -> void:
	var me := _match.fighters[1]
	var bulli := _place(-2, Vector3.ZERO)
	await _wait(1.5)
	_place(1, Vector3(0, 0, -2))
	me.protected_until = _match._clock + 10.0
	await _swing(bulli, false)
	_check(me.health == 140, "spawn protection blocks damage")
	me.protected_until = 0.0


func _test_match_end() -> void:
	var me := _place(1, Vector3(0, 0, -2))
	var bulli := _place(-2, Vector3.ZERO)
	bulli.kills = _match.kills_to_win - 1
	me.health = 10
	await _swing(bulli, false)
	_check(_match.over and _match.winner_name == "Bot 2", "match ends at the kill limit", _match.winner_name)
	await _wait(Match.INTERMISSION_SECONDS + 0.2)
	_check(not _match.over and bulli.kills == 0 and me.alive, "next match starts clean")
	_check(_match.time_left > _match.match_seconds - 2.0, "clock restarts", _match.time_left)
