extends "res://art/weapons/drak_viewmodel.gd"
## Trial cuts of Drak: both claws at once, raked down, torn apart, and shut like a trap.

const Tools := preload("res://art/preview/hands/cut_tools.gd")
const PALM := Vector3(0.0, 0.0, -0.030)
## Set while the hands are posed, so that the fingers of both rake.
var _pair := false


func _kind() -> int:
	return _cut % 3


func _get_impact_time(heavy: bool) -> float:
	return QUICK_IMPACT if _pair else super(heavy)


func _pose_hands(delta: float, spin: Vector2, freedom: float) -> void:
	if _attack_active and not _attack_heavy:
		_pair = true
		_attack_heavy = true
		super(delta, spin, freedom)
		_attack_heavy = false
		_pair = false
	else:
		super(delta, spin, freedom)


func _cut_hand(side: float, time: float) -> Transform3D:
	var rest: Array = [QUICK_DURATION, Vector3(0.35, -0.29, -0.38), Vector3(8.0, 0.0, 34.0), HOLD]
	var from: Array = [0.0, Vector3(0.38, -0.26, -0.36), Vector3(20.0, 0.0, 34.0), HOLD]
	var first := side == float(_attack_hand)
	var keys: Array
	match _kind():
		0:
			# Both rake down and cross, one just behind the other.
			if not first:
				time = maxf(time - 0.03, 0.0)
			keys = [from,
				[0.032, Vector3(0.44, 0.18, -0.34), Vector3(64.0, -10.0, 24.0)],
				[QUICK_IMPACT, Vector3(0.24, -0.02, -0.62), Vector3(8.0, 6.0, 30.0)],
				[0.12, Vector3(-0.02, -0.34, -0.54), Vector3(-44.0, 16.0, 44.0)],
				[0.18, Vector3(-0.08, -0.40, -0.46), Vector3(-58.0, 18.0, 48.0), HOLD],
				[0.28, Vector3(0.06, -0.40, -0.42), Vector3(-40.0, 10.0, 44.0)], rest]
		1:
			# Dug in together, torn apart to both sides.
			keys = [from,
				[0.032, Vector3(0.06, -0.24, -0.40), Vector3(-20.0, 10.0, 70.0)],
				[QUICK_IMPACT, Vector3(0.12, -0.14, -0.64), Vector3(0.0, 4.0, 80.0)],
				[0.12, Vector3(0.52, 0.00, -0.54), Vector3(-30.0, -20.0, 130.0)],
				[0.18, Vector3(0.62, 0.04, -0.44), Vector3(-42.0, -28.0, 146.0), HOLD],
				[0.28, Vector3(0.54, -0.08, -0.40), Vector3(-20.0, -14.0, 100.0)], rest]
		_:
			# A trap: from both sides, shut in the middle, and wrung.
			keys = [from,
				[0.032, Vector3(0.62, -0.06, -0.38), Vector3(50.0, 0.0, 84.0)],
				[QUICK_IMPACT, Vector3(0.22, -0.10, -0.62), Vector3(10.0, 0.0, 88.0)],
				[0.11, Vector3(0.10, -0.12, -0.62), Vector3(-34.0, 0.0, 92.0)],
				[0.19, Vector3(0.09, -0.18, -0.52), Vector3(-48.0, 0.0, 70.0 if first else 112.0), HOLD],
				[0.29, Vector3(0.20, -0.28, -0.42), Vector3(-24.0, 0.0, 60.0)], rest]
	if _connected:
		keys = keys.slice(0, 3) + [[0.11, keys[2][1], keys[2][2], HOLD], rest]
	return _act(side, keys, time, 0.014)


func _hand_attack_pose(side: float, time: float) -> Array[Vector3]:
	if _attack_heavy and not _pair:
		# High over the prey, slammed into it, and dragged down through it.
		return Tools.mirrored(_swing_pose([
			[0.0, REST_POS, REST_ROT, HOLD],
			[0.12, Vector3(0.36, 0.20, -0.34), Vector3(1.15, -0.10, 0.05), HOLD],
			[0.175, Vector3(0.34, 0.20, -0.38), Vector3(1.10, -0.05, 0.08), HOLD],
			[HEAVY_IMPACT, Vector3(0.18, 0.00, -0.68), Vector3(0.05, 0.12, 0.15)],
			[0.33, Vector3(0.12, -0.24, -0.60), Vector3(-0.62, 0.25, 0.30)],
			[0.44, Vector3(0.14, -0.27, -0.50), Vector3(-0.72, 0.28, 0.45), HOLD],
			[0.56, Vector3(0.16, -0.26, -0.46), Vector3(-0.66, 0.30, 0.55), HOLD],
			[HEAVY_DURATION, REST_POS, REST_ROT, HOLD],
		], time), side)
	var rest := Tools.mirrored([REST_POS, REST_ROT] as Array[Vector3], side)
	var led := _cut_hand(side, time) * Transform3D(Basis.IDENTITY, -PALM)
	var pose := Transform3D(Basis.from_euler(rest[1]), rest[0]).interpolate_with(led, _cut_weight(time))
	return [pose.origin, pose.basis.get_euler()]


func _blade_edges(time: float) -> Array[PackedVector3Array]:
	if _attack_heavy:
		return super(time)
	var edges: Array[PackedVector3Array] = []
	for side: float in [-1.0, 1.0]:
		edges.append(_blade_edges_for_hand(_cut_hand(side, time) * Transform3D(Basis.IDENTITY, -PALM)))
	return edges


func _camera_pose(time: float) -> Vector3:
	if _attack_heavy:
		return Tools.camera(time, HEAVY_IMPACT, Vector3(-7.0, 0.0, 0.0), 1.8)
	return Tools.camera(time, QUICK_IMPACT, [Vector3(-3.0, 0.0, 0.0), Vector3(1.8, 0.0, 0.0), Vector3(-1.0, 0.0, 1.4)][_kind()], 0.5)
