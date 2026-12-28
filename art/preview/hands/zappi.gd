extends "res://art/weapons/zappi_viewmodel.gd"
## Trial cuts of Zappi: the plug is a harpoon. Every blow is a thrust from another side, and the current runs back
## into the arm.

const Tools := preload("res://art/preview/hands/cut_tools.gd")


func _kind() -> int:
	return _cut % 3


## Trembling of the arm while the current flows.
func _current(time: float, impact: float, strength: float) -> Vector3:
	var past := time - impact
	if past < 0.0:
		return Vector3.ZERO
	return Vector3(sin(time * 171.0), cos(time * 143.0), 0.0) * strength * exp(-past * 7.0)


func _cut_hand(side: float, time: float) -> Transform3D:
	var rest: Array = [QUICK_DURATION, Vector3(0.38, -0.36, -0.36), Vector3(10.0, 0.0, 70.0), HOLD]
	var from: Array = [0.0, Vector3(0.40, -0.32, -0.34), Vector3(16.0, 0.0, 70.0), HOLD]
	var keys: Array
	match _kind():
		0:
			# Straight out of the shoulder.
			keys = [from,
				[0.034, Vector3(0.46, -0.16, -0.12), Vector3(0.0, -20.0, 92.0)],
				[QUICK_IMPACT, Vector3(0.18, -0.12, -0.72), Vector3(-4.0, -52.0, 96.0)],
				[0.11, Vector3(0.12, -0.10, -0.82), Vector3(-6.0, -56.0, 100.0)],
				[0.21, Vector3(0.12, -0.11, -0.80), Vector3(-6.0, -54.0, 100.0), HOLD],
				[0.32, Vector3(0.30, -0.24, -0.44), Vector3(4.0, -20.0, 84.0)], rest]
		1:
			# Up from the hip.
			keys = [from,
				[0.034, Vector3(0.36, -0.54, -0.18), Vector3(0.0, -50.0, 110.0)],
				[QUICK_IMPACT, Vector3(0.18, -0.24, -0.66), Vector3(0.0, -32.0, 104.0)],
				[0.12, Vector3(0.14, 0.02, -0.70), Vector3(0.0, -14.0, 98.0)],
				[0.21, Vector3(0.14, 0.05, -0.66), Vector3(0.0, -8.0, 96.0), HOLD],
				[0.32, Vector3(0.30, -0.18, -0.44), Vector3(4.0, 0.0, 80.0)], rest]
		_:
			# Hooked in from the side, with a twist of the socket.
			keys = [from,
				[0.034, Vector3(0.66, -0.14, -0.30), Vector3(50.0, -40.0, 90.0)],
				[QUICK_IMPACT, Vector3(0.30, -0.12, -0.66), Vector3(-6.0, -46.0, 92.0)],
				[0.11, Vector3(0.14, -0.13, -0.70), Vector3(-34.0, -46.0, 104.0)],
				[0.21, Vector3(0.12, -0.14, -0.68), Vector3(-34.0, -46.0, 176.0), HOLD],
				[0.32, Vector3(0.28, -0.24, -0.46), Vector3(-6.0, -16.0, 100.0)], rest]
	var pose := _act(side, keys, time, 0.012)
	pose.origin += _current(time, QUICK_IMPACT, 0.007)
	return pose


func _hand_attack_pose(side: float, time: float) -> Array[Vector3]:
	if side < 0.0 or not _attack_heavy:
		return super(side, time)
	# Aimed over the shoulder like a harpoon and driven down with the whole body.
	var held := _weapon_in_hand()
	var pose := sword_pose([
		Tools.rest_key(0.0, [REST_POS, REST_ROT], held),
		[0.13, Vector3(0.40, 0.17, -0.22), Vector3(-0.20, -0.02, -1.0), Vector3(0.0, -1.0, 0.0), HOLD],
		[0.18, Vector3(0.41, 0.19, -0.18), Vector3(-0.20, 0.00, -1.0), Vector3(0.0, -1.0, 0.0), HOLD],
		[HEAVY_IMPACT, Vector3(0.24, -0.08, -0.66), Vector3(-0.30, 0.26, -0.92), Vector3(-0.3, -0.9, -0.2)],
		[0.29, Vector3(0.20, -0.13, -0.74), Vector3(-0.32, 0.30, -0.90), Vector3(-0.3, -0.9, -0.2), HOLD],
		[0.54, Vector3(0.21, -0.14, -0.70), Vector3(-0.30, 0.34, -0.89), Vector3(-0.3, -0.9, -0.2), HOLD],
		[0.68, Vector3(0.40, -0.12, -0.34), Vector3(0.05, 0.60, -0.80), Vector3(-0.2, -0.8, -0.5)],
		Tools.rest_key(HEAVY_DURATION, [REST_POS, REST_ROT], held),
	], time, held, HEAVY_IMPACT)
	pose[0] += _current(time, HEAVY_IMPACT, 0.016)
	return pose


## The empty hand takes aim, then is thrown back.
func _guard_pose(time: float) -> Array[Vector3]:
	if not _attack_heavy:
		return super(time)
	return Tools.mirrored(sample_keys([
		[0.0, REST_POS, REST_ROT, HOLD],
		[0.12, Vector3(0.14, -0.14, -0.66), Vector3(0.30, 0.10, 0.10), HOLD],
		[0.18, Vector3(0.14, -0.14, -0.66), Vector3(0.30, 0.10, 0.10), HOLD],
		[0.28, Vector3(0.54, -0.30, -0.34), Vector3(0.20, 0.30, 0.75), HOLD],
		[0.52, Vector3(0.52, -0.30, -0.34), Vector3(0.20, 0.30, 0.70), HOLD],
		[HEAVY_DURATION, REST_POS, REST_ROT, HOLD],
	], time), -1.0)


func _camera_pose(time: float) -> Vector3:
	if _attack_heavy:
		var shock := _current(time, HEAVY_IMPACT, 0.012)
		return Tools.camera(time, HEAVY_IMPACT, Vector3(-3.5, 2.0, 1.0), 1.0) + Vector3(shock.y, 0.0, shock.x)
	return Tools.camera(time, QUICK_IMPACT, [Vector3(-1.0, 1.4, 1.0), Vector3(2.4, 0.6, 0.0), Vector3(0.0, 2.4, 2.2)][_kind()], 0.6)
