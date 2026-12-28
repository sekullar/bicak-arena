extends "res://art/weapons/fismo_viewmodel.gd"
## Trial cuts of Fismo: a wide reap, the point driven in from above and hauled back, and a wheel of the shaft that
## ends in a reap low over the ground.

const Tools := preload("res://art/preview/hands/cut_tools.gd")


func _scythe_turn(_time: float) -> float:
	return deg_to_rad(SCYTHE_TURN)


## Keys: time, hands, where the head points, where the point of the blade looks.
func _attack_pose(time: float) -> Array[Vector3]:
	var rest := Basis.from_euler(REST_ROT)
	var up := rest.y
	var point := rest * (Basis(Vector3.UP, deg_to_rad(SCYTHE_TURN)) * Vector3.FORWARD)
	var impact := _get_impact_time(_attack_heavy)
	var start: Array = [0.0, REST_POS, up, point, HOLD]
	var home: Array = [_get_attack_duration(_attack_heavy), REST_POS, up, point, HOLD]
	var keys: Array
	if _attack_heavy:
		keys = [start,
			[0.07, Vector3(0.22, -0.30, -0.52), Vector3(-0.70, 0.70, -0.15), Vector3(-0.7, -0.7, 0.0)],
			[0.13, Vector3(0.16, -0.22, -0.54), Vector3(-0.70, -0.70, -0.15), Vector3(0.7, -0.7, 0.0)],
			[0.19, Vector3(0.18, -0.20, -0.54), Vector3(0.70, -0.70, -0.15), Vector3(0.7, 0.7, 0.0)],
			[0.27, Vector3(0.42, -0.22, -0.40), Vector3(0.92, 0.38, 0.10), Vector3(0.0, 0.2, -1.0), HOLD],
			[0.315, Vector3(0.36, -0.26, -0.46), Vector3(0.85, 0.20, -0.50), Vector3(-0.5, 0.0, -0.85)],
			[impact, Vector3(0.10, -0.32, -0.54), Vector3(0.05, 0.10, -1.0), Vector3(-1.0, 0.0, 0.0)],
			[0.43, Vector3(-0.24, -0.34, -0.46), Vector3(-0.92, 0.10, -0.38), Vector3(-0.38, 0.0, 0.92)],
			[0.56, Vector3(-0.32, -0.36, -0.40), Vector3(-0.97, 0.22, 0.10), Vector3(0.1, 0.0, 1.0), HOLD],
			[0.84, Vector3(0.06, -0.46, -0.48), Vector3(-0.40, 0.88, -0.25), Vector3(-0.8, -0.3, 0.3)], home]
	elif _attack_hand > 0:
		keys = [start,
			[0.09, Vector3(0.46, -0.24, -0.34), Vector3(0.95, 0.35, 0.05), Vector3(0.0, 0.1, -1.0), HOLD],
			[0.13, Vector3(0.30, -0.24, -0.46), Vector3(0.70, 0.30, -0.65), Vector3(-0.65, 0.0, -0.75)],
			[impact, Vector3(0.08, -0.26, -0.54), Vector3(0.0, 0.28, -0.96), Vector3(-1.0, 0.0, 0.0)],
			[0.22, Vector3(-0.22, -0.28, -0.46), Vector3(-0.90, 0.24, -0.38), Vector3(-0.38, 0.0, 0.92)],
			[0.31, Vector3(-0.30, -0.31, -0.40), Vector3(-0.96, 0.26, 0.08), Vector3(0.1, 0.0, 1.0), HOLD],
			[0.45, Vector3(0.06, -0.42, -0.46), Vector3(-0.35, 0.92, -0.20), Vector3(-0.8, -0.3, 0.2)], home]
	else:
		# Over the head, driven in, hauled back.
		keys = [start,
			[0.09, Vector3(0.20, 0.00, -0.38), Vector3(0.12, 0.88, 0.45), Vector3(0.0, 0.45, -0.88), HOLD],
			[0.13, Vector3(0.17, -0.02, -0.48), Vector3(0.08, 0.98, -0.18), Vector3(0.0, -0.18, -0.98)],
			[impact, Vector3(0.18, -0.16, -0.60), Vector3(-0.18, 0.66, -0.73), Vector3(-0.55, -0.6, -0.55)],
			[0.21, Vector3(0.17, -0.22, -0.62), Vector3(-0.24, 0.50, -0.83), Vector3(-0.55, -0.75, -0.3), HOLD],
			[0.34, Vector3(0.28, -0.42, -0.36), Vector3(-0.10, 0.72, -0.68), Vector3(-0.6, -0.6, -0.5)],
			[0.42, Vector3(0.30, -0.44, -0.34), Vector3(0.02, 0.82, -0.57), Vector3(-0.65, -0.45, -0.6), HOLD], home]
	var held := Transform3D(Basis(Vector3.UP, deg_to_rad(SCYTHE_TURN)), Vector3.ZERO)
	return sword_pose(keys, time, held, impact)


func _camera_pose(time: float) -> Vector3:
	if _attack_heavy:
		return Tools.camera(time, HEAVY_IMPACT, Vector3(-1.0, 6.0, 5.0), 1.6)
	if _attack_hand > 0:
		return Tools.camera(time, QUICK_IMPACT, Vector3(0.0, 3.6, 3.0), 0.6)
	return Tools.camera(time, QUICK_IMPACT, Vector3(-3.4, 0.0, 0.0), 1.0)
