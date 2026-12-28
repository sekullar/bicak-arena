extends "res://art/weapons/bulli_viewmodel.gd"
## Trial cuts of Bulli: a level swing out of the hip, a hammer blow, and one that buries the axe in the ground, so
## that he has to wrench it out.

const Tools := preload("res://art/preview/hands/cut_tools.gd")


func _attack_pose(time: float) -> Array[Vector3]:
	var rest := Basis.from_euler(REST_ROT)
	var up := rest.y
	var edge := rest * _edge_axis()
	var impact := _get_impact_time(_attack_heavy)
	var home := [_get_attack_duration(_attack_heavy), REST_POS, up, edge, HOLD]
	var keys: Array
	if _attack_heavy:
		keys = [
			[0.0, REST_POS, up, edge, HOLD],
			[0.10, Vector3(0.20, -0.60, -0.46), Vector3(0.10, 0.75, -0.65), Vector3(-0.2, -0.5, -0.8)],
			[0.25, Vector3(0.14, -0.06, -0.40), Vector3(0.10, 0.95, 0.30), Vector3(0.0, 0.3, -0.95)],
			[0.345, Vector3(0.12, 0.06, -0.34), Vector3(0.08, 0.55, 0.83), Vector3(0.0, 0.83, -0.55), HOLD],
			[0.385, Vector3(0.10, 0.02, -0.48), Vector3(0.04, 1.00, -0.10), Vector3(0.0, -0.1, -1.0)],
			[impact, Vector3(0.16, -0.26, -0.56), Vector3(-0.30, 0.42, -0.86), Vector3(-0.35, -0.85, -0.3)],
			[0.46, Vector3(0.17, -0.40, -0.55), Vector3(-0.42, 0.10, -0.90), Vector3(-0.4, -0.9, 0.1), HOLD],
			# Stuck. Two pulls, the third one frees it.
			[0.56, Vector3(0.17, -0.39, -0.55), Vector3(-0.42, 0.10, -0.90), Vector3(-0.4, -0.9, 0.1), HOLD],
			[0.63, Vector3(0.22, -0.34, -0.49), Vector3(-0.50, 0.05, -0.86), Vector3(-0.3, -0.93, 0.1), HOLD],
			[0.69, Vector3(0.17, -0.40, -0.55), Vector3(-0.42, 0.10, -0.90), Vector3(-0.4, -0.9, 0.1), HOLD],
			[0.78, Vector3(0.14, -0.32, -0.46), Vector3(-0.34, 0.03, -0.94), Vector3(-0.5, -0.85, 0.1), HOLD],
			[0.84, Vector3(0.17, -0.39, -0.54), Vector3(-0.42, 0.10, -0.90), Vector3(-0.4, -0.9, 0.1), HOLD],
			[0.96, Vector3(0.16, -0.20, -0.40), Vector3(0.20, 0.90, -0.38), Vector3(-0.3, -0.3, -0.9)],
			[1.10, Vector3(0.27, -0.36, -0.42), Vector3(0.50, 0.86, 0.06), Vector3(-0.7, 0.4, -0.5)],
			home,
		]
	elif _cut % 2 == 0:
		# Level, from far right to far left.
		keys = [
			[0.0, REST_POS, up, edge, HOLD],
			[0.10, Vector3(0.46, -0.28, -0.32), Vector3(0.95, 0.28, 0.10), Vector3(0.1, 0.0, -1.0), HOLD],
			[0.145, Vector3(0.32, -0.27, -0.46), Vector3(0.72, 0.26, -0.64), Vector3(-0.65, 0.0, -0.75)],
			[impact, Vector3(0.10, -0.26, -0.56), Vector3(0.0, 0.24, -0.97), Vector3(-1.0, 0.0, 0.0)],
			[0.245, Vector3(-0.18, -0.29, -0.50), Vector3(-0.86, 0.18, -0.48), Vector3(-0.48, 0.0, 0.87)],
			[0.34, Vector3(-0.28, -0.33, -0.42), Vector3(-0.96, 0.16, 0.05), Vector3(0.05, 0.0, 1.0), HOLD],
			[0.50, Vector3(-0.02, -0.46, -0.46), Vector3(-0.45, 0.75, -0.50), Vector3(-0.6, 0.0, 0.5)],
			home,
		]
	else:
		# A hammer blow straight down.
		keys = [
			[0.0, REST_POS, up, edge, HOLD],
			[0.10, Vector3(0.24, -0.02, -0.36), Vector3(0.12, 0.80, 0.55), Vector3(0.0, 0.55, -0.83), HOLD],
			[0.145, Vector3(0.15, -0.04, -0.46), Vector3(0.08, 0.98, -0.15), Vector3(0.0, -0.1, -1.0)],
			[impact, Vector3(0.20, -0.24, -0.54), Vector3(-0.30, 0.50, -0.81), Vector3(-0.45, -0.8, -0.3)],
			[0.235, Vector3(0.18, -0.40, -0.52), Vector3(-0.44, 0.06, -0.89), Vector3(-0.45, -0.88, 0.1)],
			[0.32, Vector3(0.17, -0.43, -0.50), Vector3(-0.48, 0.00, -0.87), Vector3(-0.45, -0.88, 0.2), HOLD],
			[0.48, Vector3(0.18, -0.46, -0.48), Vector3(0.20, 0.70, -0.68), Vector3(-0.3, -0.6, -0.7)],
			home,
		]
	var hands: Array = []
	var head: Array = []
	for key: Array in keys:
		var hold: Array = [HOLD] if key.size() > 4 else []
		hands.append([key[0], key[1], key[1]] + hold)
		head.append([key[0], (key[2] as Vector3).normalized(), (key[3] as Vector3).normalized()] + hold)
	# The head is late while it is pulled and early once it flies.
	var late := time
	if time < impact:
		late -= impact * 0.15 * sin(PI * time / impact)
	else:
		late += impact * 0.16 * sin(PI * minf((time - impact) / (impact * 1.2), 1.0))
	var at := sample_keys(hands, time)[0]
	var aim := sample_keys(head, late)
	return [at, _axe_basis(aim[0], aim[1]).get_euler()]


func _camera_pose(time: float) -> Vector3:
	if _attack_heavy:
		var pull := sin(clampf((time - 0.56) / 0.13, 0.0, 1.0) * PI) + 1.3 * sin(clampf((time - 0.70) / 0.14, 0.0, 1.0) * PI)
		return Tools.camera(time, HEAVY_IMPACT, Vector3(-9.0, 0.0, 0.0), 3.2) + Vector3(0.9, 0.0, 0.7) * pull * (PI / 180.0)
	if _cut % 2 == 0:
		return Tools.camera(time, QUICK_IMPACT, Vector3(0.0, 4.5, 3.5), 1.0)
	return Tools.camera(time, QUICK_IMPACT, Vector3(-5.0, 0.0, 0.0), 1.6)
