class_name HudMotion
extends RefCounted
## Lets the interface hang on springs in front of the eye: it trails behind when the view turns, dips on landing and
## is thrown about by the same trembling as the camera. The crosshair is not part of it.

const STIFFNESS := 130.0
const DAMPING := 15.0
## Pixels per second² for each radian per second of turning.
const TURN_PULL := Vector2(420.0, 340.0)
const FASTEST_TURN := 9.0
const FALL_PULL := 46.0
## Pixels of a full trembling, and radians of its roll.
const TREMBLE := 26.0
const TREMBLE_ROLL := 0.016
const FARTHEST := 34.0

var offset := Vector2.ZERO
var roll := 0.0
var _speed := Vector2.ZERO
var _place := Vector2.ZERO
var _look := Vector2.ZERO
var _known := false


## `look` is yaw and pitch, `falling` the speed upwards, `tremble` between -1 and 1 per axis.
func advance(delta: float, look: Vector2, falling: float, tremble: Vector3) -> void:
	if delta <= 0.0:
		return
	var turned := Vector2(wrapf(look.x - _look.x, -PI, PI), look.y - _look.y) / delta if _known else Vector2.ZERO
	_look = look
	_known = true
	var strength := clampf(Graphics.shake, 0.0, 1.5)
	var ease := minf(strength, 1.0)
	turned = turned.limit_length(FASTEST_TURN)
	var pull := Vector2(turned.x * TURN_PULL.x, turned.y * TURN_PULL.y + clampf(falling, -25.0, 12.0) * FALL_PULL) * ease
	# Small fixed steps keep the spring stable at low frame rates.
	var left := minf(delta, 0.1)
	while left > 0.0:
		var step := minf(left, 0.008)
		_speed += (pull - _place * STIFFNESS - _speed * DAMPING) * step
		_place += _speed * step
		left -= step
	_place = _place.limit_length(FARTHEST)
	offset = _place + Vector2(tremble.y, tremble.x) * TREMBLE * strength
	roll = tremble.z * TREMBLE_ROLL * strength - _place.x * 0.00025


## A sudden push, in pixels per second.
func push(speed: Vector2) -> void:
	_speed += speed * minf(Graphics.shake, 1.0)


func rest() -> void:
	_known = false
	_place = Vector2.ZERO
	_speed = Vector2.ZERO
	offset = Vector2.ZERO
	roll = 0.0


## Moves a control as if it were painted on one pane with everything else; `depth` above 1 is nearer to the eye.
func carry(control: Control, screen: Vector2, depth := 1.0) -> void:
	var from_middle := control.position + control.size * 0.5 - screen * 0.5
	control.offset_transform_enabled = true
	control.offset_transform_position = offset * depth + from_middle.rotated(roll) - from_middle
	control.offset_transform_rotation = roll
