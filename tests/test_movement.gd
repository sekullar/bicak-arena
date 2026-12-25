extends Node3D
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_movement.tscn
## Drives the real motor in the real arena. Exit code is the failure count.

const WINDY := preload("res://characters/windy.tres")
const BULLI := preload("res://characters/bulli.tres")
const PLAYER := preload("res://scenes/player.tscn")
const DELTA := 1.0 / 60.0

var _failures := 0
var _wall_jumps := 0

@onready var _arena: Arena = $Arena


func _ready() -> void:
	await get_tree().physics_frame
	await _test_run_speed()
	await _test_sprint()
	await _test_jump_height()
	await _test_wall_jump()
	await _test_corridor_climb()
	await _test_no_jump_in_open_air()
	await _test_ramp()
	await _test_spawns()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


func _check(ok: bool, label: String, detail: Variant = "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		_failures += 1


func _spawn(stats: CharacterStats, at: Vector3) -> PlayerMotor:
	var motor: PlayerMotor = PLAYER.instantiate()
	motor.stats = stats
	add_child(motor)
	motor.teleport(at)
	_wall_jumps = 0
	motor.wall_jumped.connect(func(_n: Vector3) -> void: _wall_jumps += 1)
	return motor


func _tick(motor: PlayerMotor, move := Vector2.ZERO, jump := false, yaw := 0.0, sprint := false) -> void:
	await get_tree().physics_frame
	var cmd := PlayerCommand.new()
	cmd.move = move
	cmd.yaw = yaw
	cmd.jump_pressed = jump
	cmd.sprint = sprint
	motor.simulate(cmd, DELTA)


func _run(motor: PlayerMotor, ticks: int, move := Vector2.ZERO, yaw := 0.0, sprint := false) -> void:
	for i in ticks:
		await _tick(motor, move, false, yaw, sprint)


func _test_run_speed() -> void:
	for stats: CharacterStats in [WINDY, BULLI]:
		var motor := _spawn(stats, Vector3(0, 0.1, 8))
		await _run(motor, 60, Vector2(0, 1))
		var speed := Vector2(motor.velocity.x, motor.velocity.z).length()
		_check(motor.is_on_floor() and absf(speed - stats.run_speed) < 0.1,
				stats.display_name + " reaches run speed", speed)
		_check(motor.velocity.z < 0.0, stats.display_name + " runs forward at yaw 0")
		motor.free()


func _test_sprint() -> void:
	for stats: CharacterStats in [WINDY, BULLI]:
		var motor := _spawn(stats, Vector3(0, 0.1, 14))
		await _run(motor, 60, Vector2(0, 1), 0.0, true)
		var speed := Vector2(motor.velocity.x, motor.velocity.z).length()
		_check(absf(speed - stats.sprint_speed) < 0.1, stats.display_name + " sprints", speed)
		await _run(motor, 40, Vector2(0, -1), 0.0, true)
		speed = Vector2(motor.velocity.x, motor.velocity.z).length()
		_check(absf(speed - stats.run_speed) < 0.1,
				stats.display_name + " cannot sprint backwards", speed)
		motor.free()


func _test_jump_height() -> void:
	var peaks: Array[float] = []
	for stats: CharacterStats in [WINDY, BULLI]:
		var motor := _spawn(stats, Vector3(0, 0.1, 0))
		await _run(motor, 20)
		var ground := motor.global_position.y
		await _tick(motor, Vector2.ZERO, true)
		var peak := 0.0
		var air_ticks := 0
		for i in 120:
			await _tick(motor)
			peak = maxf(peak, motor.global_position.y - ground)
			air_ticks += 0 if motor.is_on_floor() else 1
		_check(motor.is_on_floor(), stats.display_name + " lands again", "air time %.2f s" % (air_ticks * DELTA))
		peaks.append(peak)
		motor.free()
	_check(peaks[0] > 1.8 and peaks[1] > 1.2 and peaks[0] > peaks[1], "jump heights", peaks)


func _test_wall_jump() -> void:
	# In front of the inner corridor wall, whose near face is at z = 29.5.
	var motor := _spawn(WINDY, Vector3(0, 0.1, 29.0))
	await _run(motor, 20)
	await _tick(motor, Vector2.ZERO, true)
	await _run(motor, 25)
	await _tick(motor, Vector2.ZERO, true)
	var expected := WINDY.wall_push * WINDY.wall_boost
	_check(_wall_jumps == 1, "wall jump triggers")
	_check(absf(-motor.velocity.z - expected) < 0.2, "wall jump pushes away at 0.5x", motor.velocity)
	# Steer straight back into the same wall and try again.
	for i in 40:
		await _tick(motor, Vector2(0, -1), i % 5 == 0)
	_check(_wall_jumps == 1, "same wall cannot be reused before landing", _wall_jumps)
	motor.free()


func _test_corridor_climb() -> void:
	# Bounce between the two parallel walls (gap z 30.5 to 34.0).
	var peaks: Array[float] = []
	var bounces: Array[int] = []
	for stats: CharacterStats in [WINDY, BULLI]:
		var motor := _spawn(stats, Vector3(0, 0.1, 31.0))
		await _run(motor, 20)
		await _tick(motor, Vector2.ZERO, true)
		var peak := 0.0
		for i in 240:
			# Tap jump only when close to a wall, as a player would.
			var z := motor.global_position.z
			var near := z < 31.1 or z > 33.4
			await _tick(motor, Vector2.ZERO, near and i > 12 and i % 3 == 0 and not motor.is_on_floor())
			peak = maxf(peak, motor.global_position.y)
			if i > 20 and motor.is_on_floor():
				break
		peaks.append(peak)
		bounces.append(_wall_jumps)
		motor.free()
	var detail := "bounces %s, peaks %s" % [bounces, peaks]
	_check(bounces[0] >= 3 and peaks[0] > 5.0, "Windy climbs the corridor", detail)
	_check(bounces[1] <= 2 and peaks[1] < Arena.UPPER_FLOOR, "Bulli cannot climb to the upper floor", detail)


func _test_no_jump_in_open_air() -> void:
	var motor := _spawn(WINDY, Vector3(0, 0.1, 0))
	await _run(motor, 20)
	await _tick(motor, Vector2.ZERO, true)
	await _run(motor, 20)
	var before := motor.velocity.y
	await _tick(motor, Vector2.ZERO, true)
	_check(motor.velocity.y < before, "no double jump in open air")
	motor.free()


func _test_ramp() -> void:
	for stats: CharacterStats in [WINDY, BULLI]:
		var motor := _spawn(stats, Vector3(28, 0.1, 8))
		await _run(motor, 90, Vector2(0, 1), PI, true)
		_check(motor.global_position.y > Arena.UPPER_FLOOR - 0.1,
				stats.display_name + " sprints up the ramp", motor.global_position)
		motor.free()


func _test_spawns() -> void:
	_check(_arena.spawn_points.size() == 12, "12 spawn points")
	for point in _arena.spawn_points:
		var motor := _spawn(BULLI, point)
		var blocked := motor.test_move(motor.global_transform, Vector3.ZERO)
		await _run(motor, 30)
		var drift := motor.global_position.distance_to(point)
		if blocked or drift > 0.3 or not motor.is_on_floor():
			_check(false, "spawn is clear", point)
		motor.free()
	_check(true, "spawn scan finished")
