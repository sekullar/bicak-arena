extends "res://art/characters/hanz_model.gd"
## Hanz in the pose of a recorded clip, for comparison only.

var shown := {}
## 1: the blade is carried low at the side, as somebody runs with it.
var carry := 0.0


func _apply_pose(delta: float) -> void:
	super(delta)
	if shown.is_empty():
		return
	var parts := {"hips": _hips, "torso": _torso, "head": _head, "arm_l": _left_arm, "arm_r": _right_arm, "forearm_l": _left_forearm,
			"forearm_r": _right_forearm, "leg_l": _left_leg, "leg_r": _right_leg, "shin_l": _left_shin, "shin_r": _right_shin,
			"foot_l": _left_foot, "foot_r": _right_foot}
	_left_arm.position = _shoulders[0]
	_right_arm.position = _shoulders[1]
	for part: String in parts:
		parts[part].basis = Basis(shown[part])
	_hips.position = Vector3(shown.at.x, shown.at.y, 0.0) * _hip_height
	# Nobody stands below the ground.
	var lowest := INF
	for chain: Array in [[_left_leg, _left_shin, _left_foot], [_right_leg, _right_shin, _right_foot]]:
		lowest = minf(lowest, (_hips.transform * chain[0].transform * chain[1].transform * chain[2].transform).origin.y)
	_hips.position.y += maxf(_ankle - lowest, 0.0)
	var weapon := Basis(shown.weapon)
	if carry > 0.0:
		_right_arm.basis = Basis(_right_arm.quaternion.slerp(Quaternion.from_euler(Vector3(-0.25, 0.0, 0.32)), 0.6 * carry))
		_right_forearm.basis = Basis(_right_forearm.quaternion.slerp(Quaternion.from_euler(Vector3(0.55, 0.0, 0.0)), 0.6 * carry))
		var up := Vector3(0.42, -0.30, 0.85).normalized()
		var edge := (Vector3.DOWN - up * Vector3.DOWN.dot(up)).normalized()
		var body := _torso.basis * _right_arm.basis * _right_forearm.basis
		weapon = Basis(weapon.get_rotation_quaternion().slerp((body.inverse() * Basis(up.cross(-edge), up, -edge)).get_rotation_quaternion(), carry))
	_right_weapon.transform = Transform3D(weapon, Vector3(0.0, -_lower, 0.0)) * Transform3D(_right_seat.basis, Vector3.ZERO)
	_held[0] = Vector3.ZERO
	_held[1] = (_hips.basis * _torso.basis * _right_arm.basis * _right_forearm.basis * weapon).y.normalized()
