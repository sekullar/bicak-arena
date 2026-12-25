class_name Boulder
extends Node3D
## Bulli's rock: torn out of the ground, carried overhead, then thrown in an arc.

const GRIP_SECONDS := 0.24
const LIFT_SECONDS := 0.72
const SPEED := 78.0
const GRAVITY := 14.0
const VISUAL_RADIUS := 0.85
const RADIUS := 0.95
## Longest time it can be carried and then fly.
const MAX_CARRY := 6.0
const MAX_AGE := 4.0

var id := 0
var owner_id := 0
var holder: Fighter
var effect: Node3D
var age := 0.0
var flying := false
var velocity := Vector3.ZERO

var _source := Vector3.ZERO


func start(source: Vector3) -> void:
	_source = source
	global_position = source + Vector3.DOWN * VISUAL_RADIUS * 0.8


static func launch_velocity(from: Vector3, target: Vector3) -> Vector3:
	var flight := maxf(from.distance_to(target) / SPEED, 0.05)
	return (target - from) / flight + Vector3.UP * GRAVITY * flight * 0.5


func throw_at(origin: Vector3, target: Vector3) -> void:
	flying = true
	age = 0.0
	global_position = origin
	effect.tumble = 1.0
	effect.set_trail(true)
	velocity = launch_velocity(origin, target)


## Moves on and returns the previous position.
func advance(delta: float) -> Vector3:
	var before := global_position
	age += delta
	if flying:
		velocity.y -= GRAVITY * delta
		global_position += velocity * delta
	elif age < GRIP_SECONDS:
		# Stuck in the ground, shaking loose.
		var loose := age / GRIP_SECONDS
		global_position = _source + Vector3(sin(age * 90.0) * 0.05, -VISUAL_RADIUS * lerpf(0.8, 0.45, loose), 0.0)
	elif is_instance_valid(holder):
		var weight := ease(clampf((age - GRIP_SECONDS) / (LIFT_SECONDS - GRIP_SECONDS), 0.0, 1.0), -1.8)
		global_position = (_source + Vector3.DOWN * VISUAL_RADIUS * 0.45).lerp(hold_position(), weight)
	return before


func hold_position() -> Vector3:
	if holder.visual != null:
		return holder.visual.global_position + Vector3.UP * 3.0 - holder.visual.global_basis.z * 0.3
	# First person: at the upper edge of the view, wherever it points.
	var view := Basis.from_euler(Vector3(holder.look_pitch, holder.look_yaw, 0.0))
	return holder.global_position + Vector3.UP * Match.EYE_HEIGHT + view * Vector3(0.0, 1.95, -1.6)
