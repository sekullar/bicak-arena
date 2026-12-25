extends AbilityEffect
## Blood bursts out and a string of drops flies to whoever drinks it.

const DROPS := 11
const FLIGHT := 0.32

var _goal: Node3D
var _offset := Vector3.ZERO
var _end := Vector3.ZERO
var _drops: Array[MeshInstance3D] = []
var _burst: CPUParticles3D


func _get_natural_duration() -> float:
	return 0.7


func _get_fade_duration() -> float:
	return 0.1


func follow(goal: Node3D, offset: Vector3) -> void:
	_goal = goal
	_offset = offset
	_end = goal.global_position + offset


func _build_effect(_radius_val: float) -> void:
	for i in DROPS:
		_drops.append(BloodFx.part(self, BloodFx.drop_mesh(), BloodFx.blood_material(), "Drop%d" % i))
	_burst = BloodFx.droplets(self, 24, 0.55, 6.0)


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_emit_burst(_burst)
	_update_effect(0.0, 0.0, 1.0)


func _update_effect(_delta: float, time: float, _alpha: float) -> void:
	if is_instance_valid(_goal) and _goal.is_inside_tree():
		_end = _goal.global_position + _offset
	var way := _end - global_position
	var side := way.cross(Vector3.UP).normalized() if Vector2(way.x, way.z).length() > 0.05 else Vector3.RIGHT
	for i in DROPS:
		var t := (time - i * 0.03) / FLIGHT
		var drop := _drops[i]
		drop.visible = t > 0.0 and t < 1.0
		if not drop.visible:
			continue
		var bow := side * sin(i * 2.4) * 0.5 + Vector3.UP * (0.35 + 0.35 * cos(i * 1.7))
		var speed := way * (0.4 + 1.2 * t) + bow * cos(t * PI) * PI
		drop.position = way * (0.4 * t + 0.6 * t * t) + bow * sin(t * PI)
		# Round end first.
		var back := -speed.normalized()
		drop.basis = Basis(Quaternion(Vector3.UP, back) if back.y > -0.999 else Quaternion(Vector3.RIGHT, PI)) \
				* Basis.from_scale(Vector3(1.0, 1.35, 1.0) * _radius * (0.75 + 0.25 * sin(i * 3.1)) * sin(clampf(t * 1.15, 0.0, 1.0) * PI * 0.85 + 0.15))
