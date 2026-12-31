class_name Lunge
extends RefCounted
## The small step towards an enemy that goes with a swing. Whoever aims well enough does not swing at the air
## because of half a metre.

## How far a target may be beyond the reach of the weapon, in metres.
const EXTRA_REACH := 1.3
const HALF_ANGLE := deg_to_rad(25.0)
const MOST_HEIGHT := 1.2
const QUICK_LENGTH := 0.8
const HEAVY_LENGTH := 1.4
const QUICK_SECONDS := 0.12
## Bodies do not come closer than this, middle to middle.
const STOP := 1.3
## Share of the reach at which a blow is certain; nobody needs to step closer.
const COMFORT := 0.7

## A fighter, or the decoy of one: an aid that ignores decoys would give them away. Untyped, both may be gone.
var _target: Variant = null
var _left := 0.0
var _speed := 0.0
var _stop := STOP


## Looks for a target at the start of a swing.
func start(me: Fighter, match_: Match, move: Vector2, heavy: bool) -> void:
	cancel()
	if move.y < -0.1 or me.is_forced() or me.control_scale <= 0.3 or me.speed_scale < 0.9 or me.donkey:
		return
	var weapon := me.stats.weapon
	var reach := weapon.reach_of(heavy) + Melee.BODY_RADIUS
	var aim := Melee.aim_direction(me.look_yaw, 0.0)
	var best := reach + EXTRA_REACH
	# Starts out untyped: the filtered fighters keep their type and would refuse the decoys.
	var found: Array = []
	found.append_array(match_.fighters.values().filter(func(fighter: Fighter) -> bool:
		return fighter != me and fighter.alive and not fighter.is_safe(match_.clock()) and not _is_hidden(fighter)))
	found.append_array(match_.decoys.filter(func(decoy: Decoy) -> bool: return is_instance_valid(decoy) and decoy.owner_id != me.id))
	for one: Node3D in found:
		var way := _place(one, match_) - me.global_position
		var flat := Vector3(way.x, 0.0, way.z)
		if flat.length() >= best or absf(way.y) > MOST_HEIGHT or aim.angle_to(flat) > HALF_ANGLE:
			continue
		if Melee.is_blocked(me.get_world_3d().direct_space_state, me.global_position + Vector3.UP * Match.EYE_HEIGHT, _place(one, match_)):
			continue
		best = flat.length()
		_target = one
	if _target == null:
		return
	_stop = maxf(STOP, reach * COMFORT)
	_left = minf(HEAVY_LENGTH if heavy else QUICK_LENGTH, best - _stop)
	if _left <= 0.05:
		cancel()
		return
	_speed = _left / maxf(weapon.windup(true) if heavy else QUICK_SECONDS, 0.05)


func cancel() -> void:
	_target = null
	_left = 0.0


func is_active() -> bool:
	return _left > 0.0


## Moves the body, after its own movement. Its velocity stays as it is.
func advance(me: Fighter, match_: Match, delta: float) -> void:
	if _left <= 0.0:
		return
	if not is_instance_valid(_target) or _target is Fighter and not _target.alive or me.is_forced() or me.control_scale <= 0.3:
		cancel()
		return
	var way := _place(_target, match_) - me.global_position
	way.y = 0.0
	var length := minf(minf(_speed * delta, _left), way.length() - _stop)
	if length <= 0.0:
		cancel()
		return
	var step := way.normalized() * length
	if not me.has_floor_at(me.global_position + step + way.normalized() * 0.3):
		cancel()
		return
	_left -= length
	me.move_and_collide(step)


static func _place(one: Node3D, match_: Match) -> Vector3:
	return match_.seen_position(one) if one is Fighter else one.global_position


## An aid must not find somebody the eyes cannot see.
static func _is_hidden(fighter: Fighter) -> bool:
	return fighter.has_status(&"vanished") or fighter.has_status(&"blood_cloud") or fighter.model != null and fighter.model._cloaked
