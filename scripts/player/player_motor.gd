class_name PlayerMotor
extends CharacterBody3D
## Movement rules. Reads a PlayerCommand and never touches Input directly.

signal jumped
signal landed(impact_speed: float)
signal wall_jumped(normal: Vector3)

const GRAVITY := 32.0
const FALL_MULTIPLIER := 1.25
const MAX_FALL_SPEED := 45.0
const COYOTE_TIME := 0.1
const JUMP_BUFFER_TIME := 0.12
const WALL_REACH := 0.4
const WALL_PROBES := 8
## Metres per second lost every second on the ground while faster than the top speed.
const CARRY_BRAKE := 28.0
## A push by an enemy is not kept: knockback goes as far as ever.
const SHOVE_SECONDS := 0.35
const SLIDE_BUFFER := 0.2
const SLIDE_PAUSE := 0.25
const SLIDE_SHORT := 0.5
const SLIDE_LONG := 0.8
## Speed at the start of a slide against running or sprinting, and how often there is anything to gain.
const SLIDE_BOOST := 1.5
const SLIDE_BOOST_PAUSE := 2.0
const SLIDE_BRAKE := 8.0
## Nothing slows a body in the air: a jump out of a slide takes only this much along, else hopping would beat running by far.
const SLIDE_JUMP := 1.3
## Radians per second.
const SLIDE_TURN := 2.0

@export var stats: CharacterStats

# Set every tick by the ability system.
var speed_scale := 1.0
var sprint_scale := 1.0
var control_scale := 1.0
var gravity_scale := 1.0
var jump_locked := false
## Velocity that a whirlwind drags the body towards, and how strongly.
var drag_velocity := Vector3.ZERO
var drag_rate := 0.0
var drag_lifts := false

## Border of the map for ghosts and flyers.
var limits: ArenaMap

## Speed above the top speed runs out slowly on the ground instead of ending at once.
var carries_speed := false
var can_slide := false

var _ghost := false
var _ghost_in_wall := false
## Last free spot of the running shadow walk, and last floor stood on.
var _free_spot := Vector3.ZERO
var _last_floor := Vector3.ZERO
var _fly_speed := 0.0
var _forced_left := 0.0
var _forced_gravity := 0.0
var _forced_exit := 1.0
## Something else sets the position.
var _riding := false
var _coyote_left := 0.0
var _buffer_left := 0.0
var _last_wall_id := 0
var _wall_jumps := 0
var _last_wall_normal := Vector3.ZERO
var _shoved_left := 0.0
var _slide_left := 0.0
var _slide_wait := 0.0
var _slide_rest := 0.0
## Speed that a jump out of the running slide keeps at most.
var _slide_keeps := 0.0
var _boost_rest := 0.0


func simulate(cmd: PlayerCommand, delta: float) -> void:
	rotation.y = cmd.yaw
	_shoved_left = maxf(_shoved_left - delta, 0.0)
	_slide_rest = maxf(_slide_rest - delta, 0.0)
	_boost_rest = maxf(_boost_rest - delta, 0.0)
	if _riding or _ghost or _forced_left > 0.0 or _fly_speed > 0.0:
		stop_slide()
	if _riding:
		return
	if _ghost:
		_simulate_ghost(cmd, delta)
		return
	if _forced_left > 0.0:
		_simulate_forced(delta)
		return
	if _fly_speed > 0.0:
		_simulate_flight(cmd, delta)
		return
	var grounded := is_on_floor()
	if grounded:
		_last_floor = global_position
		_coyote_left = COYOTE_TIME
		_forget_wall()
	else:
		_coyote_left = maxf(_coyote_left - delta, 0.0)
	_buffer_left = JUMP_BUFFER_TIME if cmd.jump_pressed else maxf(_buffer_left - delta, 0.0)
	_run_slide(cmd, grounded, delta)

	_apply_horizontal(cmd, grounded, delta)
	if not grounded:
		var pull := GRAVITY * gravity_scale * (FALL_MULTIPLIER if velocity.y < 0.0 else 1.0)
		velocity.y = maxf(velocity.y - pull * delta, -MAX_FALL_SPEED)
	if _buffer_left > 0.0 and control_scale > 0.3 and not jump_locked:
		_try_jump()
	_apply_drag(delta)

	var fall_speed := -velocity.y
	move_and_slide()
	if is_on_floor() and not grounded:
		landed.emit(maxf(fall_speed, 0.0))


func teleport(target: Vector3) -> void:
	global_position = target
	velocity = Vector3.ZERO
	_coyote_left = 0.0
	_buffer_left = 0.0
	_forced_left = 0.0
	_slide_left = 0.0
	_slide_wait = 0.0
	_slide_rest = 0.0
	_boost_rest = 0.0
	_shoved_left = 0.0
	cancel_travel()
	_last_floor = target
	_forget_wall()
	reset_physics_interpolation()


## Moves on a fixed course for `seconds`, ignoring input. Afterwards `exit_scale`
## of the horizontal speed remains.
func force_move(course: Vector3, seconds: float, exit_scale: float, gravity := 0.0) -> void:
	velocity = course
	_forced_left = seconds
	_forced_gravity = gravity
	_forced_exit = exit_scale


func stop_forced(exit_scale := 0.0) -> void:
	if _forced_left > 0.0:
		_forced_left = 0.0
		velocity *= exit_scale


## Somebody else pushed the body just now.
func shove() -> void:
	_shoved_left = SHOVE_SECONDS
	stop_slide()


func is_sliding() -> bool:
	return _slide_left > 0.0


func stop_slide() -> void:
	if _slide_left > 0.0:
		_slide_left = 0.0
		_slide_rest = SLIDE_PAUSE


## Whether somebody who walks to `at` still has ground below, or a step of at most a metre.
func has_floor_at(at: Vector3) -> bool:
	return not _floor_below(at + Vector3.UP * 0.5, 1.5 if is_on_floor() else 4.0).is_empty()


func _run_slide(cmd: PlayerCommand, grounded: bool, delta: float) -> void:
	_slide_wait = SLIDE_BUFFER if cmd.slide_pressed else maxf(_slide_wait - delta, 0.0)
	var speed := Vector2(velocity.x, velocity.z).length()
	var free := can_slide and control_scale > 0.3 and speed_scale > 0.6 and not jump_locked
	if _slide_left > 0.0:
		_slide_left -= delta
		if _slide_left <= 0.0 or not free or _coyote_left <= 0.0 or speed < stats.run_speed * 0.5:
			_slide_left = 0.0
			_slide_rest = SLIDE_PAUSE
		return
	if _slide_wait <= 0.0 or not grounded or not free or _slide_rest > 0.0 or speed < stats.run_speed * 0.6:
		return
	_slide_wait = 0.0
	var long := speed > lerpf(stats.run_speed, stats.sprint_speed, 0.5) * speed_scale
	_slide_left = SLIDE_LONG if long else SLIDE_SHORT
	var own := (stats.sprint_speed if long else stats.run_speed) * speed_scale
	# Speed out of an ability is not the slide's to take away.
	_slide_keeps = maxf(own * SLIDE_JUMP, speed)
	if _boost_rest <= 0.0:
		_boost_rest = SLIDE_BOOST_PAUSE
		var scale_ := maxf(own * SLIDE_BOOST / speed, 1.0)
		velocity.x *= scale_
		velocity.z *= scale_


func is_forced() -> bool:
	return _forced_left > 0.0 or _riding


## From now on the caller moves the body along a course of its own.
func start_ride() -> void:
	cancel_travel()
	_forced_left = 0.0
	_riding = true


func end_ride() -> void:
	if _riding:
		_riding = false
		_forced_left = 0.0
		velocity = Vector3.ZERO


func is_riding() -> bool:
	return _riding


func _simulate_forced(delta: float) -> void:
	_forced_left -= delta
	velocity.y -= _forced_gravity * delta
	move_and_slide()
	if _forced_left <= 0.0:
		velocity = Vector3(velocity.x * _forced_exit, minf(velocity.y, 4.0), velocity.z * _forced_exit)


#region Shadow walk and flight

## Walks through walls until switched off again.
func set_ghost(on: bool) -> void:
	if on == _ghost:
		return
	_ghost = on
	if on:
		_forced_left = 0.0
		_ghost_in_wall = false
		_free_spot = global_position
	else:
		_leave_walls()


## Free flight at this speed; 0 ends it.
func set_flying(speed: float) -> void:
	if speed <= 0.0 and _fly_speed > 0.0:
		velocity *= 0.6
	_fly_speed = speed


## Ends both without looking for a free spot.
func cancel_travel() -> void:
	_ghost = false
	_riding = false
	_fly_speed = 0.0


func _simulate_ghost(cmd: PlayerCommand, delta: float) -> void:
	var input := cmd.move.limit_length(1.0)
	var wish := Basis(Vector3.UP, cmd.yaw) * Vector3(input.x, 0.0, -input.y)
	velocity = Vector3(velocity.x, 0.0, velocity.z).move_toward(
			wish * stats.sprint_speed * speed_scale, stats.ground_accel * delta)
	var at := global_position + velocity * delta
	if limits != null:
		at = limits.keep_inside(at)
	# Follows steps and slopes, and glides across gaps.
	var ground := _floor_below(at + Vector3.UP * 0.9, 1.4)
	if not ground.is_empty():
		at.y = ground.position.y
	global_position = at
	if _is_free(at):
		_free_spot = at
	else:
		_ghost_in_wall = true


func _leave_walls() -> void:
	var at := global_position
	if _is_free(at) and (not _ghost_in_wall or _has_ground(at)):
		return
	for ring in range(1, 7):
		for i in 12:
			var spot := at + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0) * ring * 0.4
			if limits != null:
				spot = limits.keep_inside(spot)
			if _is_free(spot) and _has_ground(spot):
				_place(spot)
				return
	_place(_free_spot if _has_ground(_free_spot) and _is_free(_free_spot) else _last_floor)


func _place(spot: Vector3) -> void:
	global_position = spot
	velocity = Vector3.ZERO


## Slightly smaller than the body, so that touching a wall is fine.
func _is_free(at: Vector3) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.36
	shape.height = 1.64
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = collision_mask
	query.transform.origin = at + Vector3.UP * 0.9
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _has_ground(at: Vector3) -> bool:
	return not _floor_below(at + Vector3.UP * 0.5, 20.0).is_empty()


func _floor_below(from: Vector3, depth: float) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * depth, collision_mask)
	return get_world_3d().direct_space_state.intersect_ray(query)


func _simulate_flight(cmd: PlayerCommand, delta: float) -> void:
	var input := cmd.move.limit_length(1.0)
	var wish := Basis.from_euler(Vector3(cmd.pitch, cmd.yaw, 0.0)) * Vector3(input.x, 0.0, -input.y)
	velocity = velocity.move_toward(wish * _fly_speed * speed_scale * (1.2 if cmd.sprint else 1.0), 45.0 * delta)
	move_and_slide()
	if limits != null:
		global_position = limits.keep_inside(global_position)

#endregion


func _apply_drag(delta: float) -> void:
	if drag_rate <= 0.0:
		return
	var weight := 1.0 - exp(-drag_rate * delta)
	velocity.x = lerpf(velocity.x, drag_velocity.x, weight)
	velocity.z = lerpf(velocity.z, drag_velocity.z, weight)
	if drag_lifts:
		velocity.y = lerpf(velocity.y, drag_velocity.y, weight)


## Any wall within reach, ignoring the limits of the regular wall jump.
func find_boost_wall() -> Dictionary:
	_last_wall_id = 0
	return _find_wall()


## Strong push away from `wall`, as returned by `find_boost_wall`.
func boost_off_wall(normal: Vector3, push: float, lift: float) -> void:
	_forced_left = 0.0
	velocity = normal * push + Vector3.UP * lift
	wall_jumped.emit(normal)


## Pushes off the nearest usable wall. Returns false when there is none.
func try_wall_jump(boost: float) -> bool:
	if stats.max_wall_jumps > 0 and _wall_jumps >= stats.max_wall_jumps:
		return false
	var wall := _find_wall()
	if wall.is_empty():
		return false
	var normal: Vector3 = wall.normal
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	# Keep the speed along the wall, replace the speed into it.
	flat -= normal * flat.dot(normal)
	flat += normal * stats.wall_push * boost
	velocity = Vector3(flat.x, maxf(velocity.y, stats.wall_lift), flat.z)
	_wall_jumps += 1
	_last_wall_id = wall.id
	_last_wall_normal = normal
	wall_jumped.emit(normal)
	return true


func _try_jump() -> void:
	if _coyote_left > 0.0:
		velocity.y = stats.jump_velocity
		if is_sliding():
			var flat := Vector2(velocity.x, velocity.z).limit_length(_slide_keeps)
			velocity.x = flat.x
			velocity.z = flat.y
		stop_slide()
		_coyote_left = 0.0
		_buffer_left = 0.0
		jumped.emit()
	elif try_wall_jump(stats.wall_boost):
		_buffer_left = 0.0


func _apply_horizontal(cmd: PlayerCommand, grounded: bool, delta: float) -> void:
	var input := cmd.move.limit_length(1.0)
	var wish := Basis(Vector3.UP, cmd.yaw) * Vector3(input.x, 0.0, -input.y)
	var top_speed := stats.sprint_speed * sprint_scale if cmd.sprint and input.y > 0.0 else stats.run_speed
	top_speed *= speed_scale
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if grounded and _slide_left > 0.0:
		var way := flat.normalized()
		if wish.dot(way) > -0.2 and not wish.is_zero_approx():
			var angle := way.signed_angle_to(wish, Vector3.UP)
			way = way.rotated(Vector3.UP, clampf(angle, -SLIDE_TURN * delta, SLIDE_TURN * delta))
		flat = way * maxf(flat.length() - SLIDE_BRAKE * delta, 0.0)
	elif grounded and _carries(wish, flat, top_speed):
		var pace := maxf(flat.length() - CARRY_BRAKE * delta, top_speed)
		flat = flat.move_toward(wish.normalized() * pace, stats.ground_accel * control_scale * delta).normalized() * pace
	elif grounded:
		var rate := stats.ground_friction if wish.is_zero_approx() else stats.ground_accel
		rate *= control_scale
		flat = flat.move_toward(wish * top_speed, rate * delta)
	else:
		# Steering in the air never adds speed beyond the top speed, but speed
		# gained from boosts is kept.
		var limit := maxf(flat.length(), top_speed)
		flat = (flat + wish * stats.air_accel * control_scale * delta).limit_length(limit)
	velocity.x = flat.x
	velocity.z = flat.z


## Whether the body goes on faster than it could run by itself.
func _carries(wish: Vector3, flat: Vector3, top_speed: float) -> bool:
	return carries_speed and _shoved_left <= 0.0 and speed_scale >= 1.0 and control_scale > 0.3 \
			and flat.length() > top_speed + 0.1 and wish.length() > 0.5 and wish.normalized().dot(flat.normalized()) > 0.3


func _find_wall() -> Dictionary:
	var best := {}
	var best_distance := INF
	for i in WALL_PROBES:
		var direction := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / WALL_PROBES)
		var hit := KinematicCollision3D.new()
		if not test_move(global_transform, direction * WALL_REACH, hit):
			continue
		var normal := hit.get_normal()
		if absf(normal.y) > 0.3 or hit.get_collider() is CharacterBody3D:
			continue
		normal = Vector3(normal.x, 0.0, normal.z).normalized()
		var id := hit.get_collider_id()
		if id == _last_wall_id and normal.dot(_last_wall_normal) > 0.9:
			continue
		var distance := hit.get_travel().length()
		if distance < best_distance:
			best_distance = distance
			best = {"normal": normal, "id": id}
	return best


func _forget_wall() -> void:
	_wall_jumps = 0
	_last_wall_id = 0
	_last_wall_normal = Vector3.ZERO
