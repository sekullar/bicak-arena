extends "res://art/weapons/hanz_viewmodel.gd"
## Another set of cuts for Hanz, drawn for the camera: from overhead, torn up, level across everything, a thrust.
## The heavy blow waits above the head and buries itself in the floor. For comparison only.


func _cuts() -> Array:
	return [
		[[Vector3(0.14, 0.24, -0.36), Vector3(0.20, 0.72, 0.66), Vector3(0.0, 0.65, -0.75)],
			[Vector3(0.10, -0.02, -0.64), Vector3(0.04, 0.35, -1.0), Vector3(-0.1, -1.0, -0.3)],
			[Vector3(-0.02, -0.34, -0.54), Vector3(-0.14, -0.55, -0.82), Vector3(-0.1, -0.8, 0.5)],
			[Vector3(-0.12, -0.38, -0.44), Vector3(-0.60, -0.50, -0.55), Vector3(-0.3, -0.7, 0.6)]],
		[[Vector3(-0.28, -0.32, -0.38), Vector3(-0.86, -0.45, 0.20), Vector3(0.05, 0.35, -0.93)],
			[Vector3(0.06, -0.10, -0.64), Vector3(0.0, 0.10, -1.0), Vector3(0.55, 0.85, 0.0)],
			[Vector3(0.34, 0.16, -0.48), Vector3(0.52, 0.84, -0.10), Vector3(0.4, 0.1, 0.9)],
			[Vector3(0.40, 0.18, -0.38), Vector3(0.58, 0.70, 0.42), Vector3(-0.2, 0.3, 0.9)]],
		[[Vector3(0.50, -0.02, -0.32), Vector3(0.88, 0.16, 0.45), Vector3(-0.45, 0.0, -0.9)],
			[Vector3(0.10, -0.09, -0.65), Vector3(-0.05, 0.03, -1.0), Vector3(-1.0, 0.0, 0.0)],
			[Vector3(-0.30, -0.12, -0.48), Vector3(-0.96, 0.02, -0.25), Vector3(-0.25, 0.0, 0.97)],
			[Vector3(-0.36, -0.14, -0.38), Vector3(-0.90, 0.10, 0.42), Vector3(0.42, 0.0, 0.9)]],
		[[Vector3(0.30, -0.12, -0.24), Vector3(-0.12, 0.10, -1.0), Vector3(-1.0, -0.3, 0.1)],
			[Vector3(0.07, -0.13, -0.70), Vector3(-0.03, 0.08, -1.0), Vector3(-0.9, -0.5, 0.0)],
			[Vector3(0.06, -0.13, -0.71), Vector3(-0.03, 0.08, -1.0), Vector3(-0.7, -0.7, 0.0)],
			[Vector3(0.16, -0.20, -0.52), Vector3(-0.05, 0.12, -1.0), Vector3(-0.3, -0.9, 0.0)]],
	]


func _hand_attack_pose(side: float, time: float) -> Array[Vector3]:
	if side < 0.0 or not _attack_heavy:
		return super(side, time)
	return sword_pose([
		_rest_key(0.0),
		[0.15, Vector3(0.12, 0.24, -0.36), Vector3(0.05, 0.66, 0.75), Vector3(0.0, 0.75, -0.65), HOLD],
		[0.235, Vector3(0.12, 0.27, -0.33), Vector3(0.05, 0.55, 0.83), Vector3(0.0, 0.83, -0.55), HOLD],
		[BLOW, Vector3(0.10, 0.00, -0.66), Vector3(0.0, 0.30, -1.0), Vector3(0.0, -1.0, -0.3)],
		[0.35, Vector3(0.07, -0.36, -0.58), Vector3(-0.02, -0.55, -0.83), Vector3(0.0, -0.83, 0.55)],
		[0.40, Vector3(0.07, -0.40, -0.54), Vector3(-0.02, -0.66, -0.75), Vector3(0.0, -0.75, 0.66), HOLD],
		[0.62, Vector3(0.07, -0.39, -0.53), Vector3(-0.04, -0.62, -0.78), Vector3(0.0, -0.78, 0.62), HOLD],
		_rest_key(BLOW_END),
	], time, _held, BLOW)


func _scabbard_hold() -> float:
	return 0.0 if _attack_active else super()


func _camera_pose(time: float) -> Vector3:
	var hit := _get_impact_time(_attack_heavy)
	var past := time - hit
	var way: Vector3 = Vector3(-0.17, 0.0, 0.0) if _attack_heavy else [Vector3(-0.09, 0.02, 0.03), Vector3(0.05, -0.06, -0.08), Vector3(0.0, 0.08, 0.07), Vector3(-0.02, 0.0, 0.02)][_step]
	var lean := -0.4 * smoothstep(0.0, hit * 0.7, time) if past < -hit * 0.25 else lerpf(-0.4, 1.0, smoothstep(-hit * 0.25, 0.04, past)) * exp(-maxf(past, 0.0) * 5.0)
	var jolt := exp(-past * 9.0) * sin(past * 42.0) * (0.035 if _attack_heavy else 0.014) if past > 0.0 else 0.0
	return way * lean + Vector3(-jolt, 0.0, jolt * 0.7)
