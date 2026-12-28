extends "res://art/weapons/hanz_viewmodel.gd"
## Hanz with one hand on the katana: quick whipping cuts, and a whirl around the fingers once he is done. For
## comparison only.

const END := 1.06
## From when to when the katana whirls after a cut.
const WHIRL := Vector2(0.44, 0.86)


func _get_attack_duration(heavy: bool) -> float:
	return BLOW_END + 0.1 if heavy else END


func _cuts() -> Array:
	return [
		# Whipped from the right to the left.
		[[Vector3(0.44, -0.08, -0.38), Vector3(0.80, 0.55, 0.25), Vector3(-0.5, 0.1, -0.85)],
			[Vector3(0.24, -0.16, -0.60), Vector3(0.05, 0.12, -1.0), Vector3(-0.92, -0.38, 0.0)],
			[Vector3(0.02, -0.24, -0.50), Vector3(-0.92, -0.14, -0.36), Vector3(-0.3, -0.3, 0.9)],
			[Vector3(-0.04, -0.25, -0.44), Vector3(-0.96, -0.12, 0.20), Vector3(0.25, -0.2, 0.95)]],
		# Back with the back of the hand.
		[[Vector3(-0.05, -0.22, -0.43), Vector3(-0.95, 0.05, 0.25), Vector3(0.25, 0.1, -0.95)],
			[Vector3(0.22, -0.16, -0.60), Vector3(0.10, 0.08, -1.0), Vector3(0.95, 0.25, 0.0)],
			[Vector3(0.45, -0.12, -0.46), Vector3(0.90, 0.28, -0.30), Vector3(0.3, 0.0, 0.95)],
			[Vector3(0.48, -0.12, -0.40), Vector3(0.86, 0.42, 0.22), Vector3(-0.2, 0.1, 0.95)]],
		# Down over the shoulder.
		[[Vector3(0.38, 0.10, -0.36), Vector3(0.30, 0.85, 0.45), Vector3(-0.2, 0.45, -0.88)],
			[Vector3(0.26, -0.08, -0.62), Vector3(0.08, 0.25, -1.0), Vector3(-0.35, -0.93, -0.2)],
			[Vector3(0.14, -0.34, -0.52), Vector3(-0.35, -0.60, -0.72), Vector3(-0.2, -0.7, 0.68)],
			[Vector3(0.10, -0.36, -0.46), Vector3(-0.55, -0.62, -0.50), Vector3(-0.2, -0.5, 0.8)]],
		[[Vector3(-0.02, -0.32, -0.42), Vector3(-0.88, -0.42, 0.10), Vector3(0.0, 0.3, -0.95)],
			[Vector3(0.24, -0.14, -0.60), Vector3(0.05, 0.05, -1.0), Vector3(0.70, 0.71, 0.0)],
			[Vector3(0.44, 0.02, -0.46), Vector3(0.65, 0.72, -0.20), Vector3(0.4, 0.1, 0.9)],
			[Vector3(0.47, 0.03, -0.39), Vector3(0.68, 0.64, 0.30), Vector3(-0.2, 0.2, 0.95)]],
	]


func _hand_attack_pose(side: float, time: float) -> Array[Vector3]:
	if side < 0.0 or not _attack_heavy:
		return super(side, minf(time, HIT_END))
	# One long cut out of the whole shoulder.
	return sword_pose([
		_rest_key(0.0),
		[0.14, Vector3(0.52, 0.10, -0.32), Vector3(0.62, 0.62, 0.55), Vector3(-0.4, 0.4, -0.8), HOLD],
		[0.235, Vector3(0.54, 0.12, -0.30), Vector3(0.66, 0.50, 0.62), Vector3(-0.4, 0.5, -0.75), HOLD],
		[BLOW, Vector3(0.24, -0.10, -0.66), Vector3(0.05, 0.15, -1.0), Vector3(-0.8, -0.6, 0.0)],
		[0.35, Vector3(-0.08, -0.30, -0.52), Vector3(-0.88, -0.40, -0.30), Vector3(-0.3, -0.4, 0.88)],
		[0.44, Vector3(-0.14, -0.32, -0.42), Vector3(-0.90, -0.30, 0.35), Vector3(0.35, -0.3, 0.9), HOLD],
		[0.60, Vector3(-0.13, -0.31, -0.42), Vector3(-0.92, -0.26, 0.30), Vector3(0.3, -0.3, 0.9), HOLD],
		_rest_key(BLOW_END + 0.1),
	], time, _held, BLOW)


func _scabbard_hold() -> float:
	return 0.0 if _attack_active else super()


## 0 to 1: the left hand is off the grip and swings back for balance.
func _sending() -> float:
	if not _attack_active:
		return super()
	return smoothstep(0.0, 0.07, _attack_time) * (1.0 - smoothstep(_attack_duration - 0.22, _attack_duration - 0.02, _attack_time))


func _sending_hand() -> Transform3D:
	if not _attack_active:
		return super()
	return _act(-1.0, [
		[0.0, Vector3(0.24, -0.46, -0.40), Vector3(0.0, 0.0, 60.0), HOLD],
		[0.12, Vector3(0.46, -0.36, -0.30), Vector3(-8.0, 0.0, 40.0)],
		[0.40, Vector3(0.50, -0.42, -0.28), Vector3(0.0, 0.0, 50.0), HOLD],
		[1.1, Vector3(0.24, -0.50, -0.40), Vector3(0.0, 0.0, 60.0), HOLD],
	], _attack_time)


func _pose_hands(delta: float, spin: Vector2, freedom: float) -> void:
	super(delta, spin, freedom)
	if not _attack_active or _attack_heavy:
		return
	var time := _attack_time
	var weight := smoothstep(WHIRL.x - 0.10, WHIRL.x, time) * (1.0 - smoothstep(WHIRL.y, END - 0.02, time))
	if weight <= 0.0:
		return
	var hold := Vector3(0.0, RIGHT_HOLD, 0.0)
	var part := smoothstep(WHIRL.x, WHIRL.y, time)
	var led := _act(1.0, [
		[0.30, Vector3(0.36, -0.34, -0.42), Vector3(0.0, 0.0, 84.0), HOLD],
		[0.52, Vector3(0.35, -0.22, -0.50), Vector3(8.0, -8.0, 96.0)],
		[0.72, Vector3(0.34, -0.20, -0.51), Vector3(-8.0, 6.0, 88.0)],
		[1.06, Vector3(0.36, -0.34, -0.42), Vector3(0.0, 0.0, 76.0), HOLD],
	], time)
	var loose := smoothstep(0.0, 0.12, part) * (1.0 - smoothstep(0.88, 1.0, part))
	var fist := HandAct.in_fist(1.0, 1.0, 0.021, hold)
	var fork := HandAct.in_fork(1.0, 1.0, hold, TAU * 2.0 * part)
	_hold(_right_hand, loose * 0.8)
	var grip := _right_root.transform * _right_dagger.transform
	var elbow := (grip * hold + _shoulder(1.0)) * 0.5 + _elbow_hint(1.0).normalized() * 0.22
	grip = _lead_hand(_right_hand, _right_arm, _right_hand.grip_pose(grip * hold, grip.basis.y.normalized(), elbow - grip * hold, 0.021), grip,
			led, fist.interpolate_with(fork, loose), weight, 1.0 - loose, hold, 0.021, _shoulder(1.0), _elbow_hint(1.0))
	_right_root.transform = grip * _right_dagger.transform.affine_inverse()
	_shown[1] = _right_root.transform


func _camera_pose(time: float) -> Vector3:
	if _attack_heavy:
		return super(minf(time, BLOW_END)) * Vector3(1.0, -1.0, -1.0)
	return super(minf(time, HIT_END))
