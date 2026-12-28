extends "res://art/weapons/shad_viewmodel.gd"
## Trial cuts of Shad: the hook reaches far out, bites, and is hauled in with the whole arm.

const Tools := preload("res://art/preview/hands/cut_tools.gd")


func _kind() -> int:
	return _cut % 3


func _pose_led(side: float, hand: ViewHand, root: Node3D, usual_dagger: Transform3D) -> bool:
	var hand_before := _attack_hand
	if _attack_active and not _attack_heavy and _kind() == 2:
		_attack_hand = int(side)
	var led := super(side, hand, root, usual_dagger)
	_attack_hand = hand_before
	return led


func _cut_hand(side: float, time: float) -> Transform3D:
	var rest: Array = [QUICK_DURATION, Vector3(0.38, -0.36, -0.36), Vector3(10.0, 0.0, 70.0), HOLD]
	var from: Array = [0.0, Vector3(0.40, -0.34, -0.34), Vector3(14.0, 0.0, 70.0), HOLD]
	var keys: Array
	match _kind():
		0:
			# Around the neck from outside, then hauled to the chest.
			keys = [from,
				[0.032, Vector3(0.56, 0.02, -0.36), Vector3(50.0, 10.0, 96.0)],
				[QUICK_IMPACT, Vector3(0.26, -0.02, -0.76), Vector3(-6.0, -16.0, 104.0)],
				[0.12, Vector3(0.10, -0.06, -0.74), Vector3(-44.0, -20.0, 112.0), HOLD],
				[0.23, Vector3(0.14, -0.26, -0.34), Vector3(-56.0, -4.0, 104.0)],
				[0.30, Vector3(0.18, -0.32, -0.29), Vector3(-50.0, 0.0, 96.0), HOLD], rest]
		1:
			# Over the shoulder, sunk in from above and pulled down.
			keys = [from,
				[0.032, Vector3(0.36, 0.22, -0.34), Vector3(14.0, 34.0, 84.0)],
				[QUICK_IMPACT, Vector3(0.22, 0.06, -0.74), Vector3(0.0, -20.0, 88.0)],
				[0.12, Vector3(0.18, -0.04, -0.75), Vector3(-6.0, -48.0, 92.0), HOLD],
				[0.23, Vector3(0.22, -0.40, -0.40), Vector3(-10.0, -40.0, 90.0)],
				[0.30, Vector3(0.24, -0.44, -0.35), Vector3(-8.0, -34.0, 88.0), HOLD], rest]
		_:
			# Both hooks bite in the middle and rip apart.
			keys = [from,
				[0.032, Vector3(0.22, -0.20, -0.36), Vector3(-10.0, 10.0, 60.0)],
				[QUICK_IMPACT, Vector3(0.10, -0.10 + 0.05 * side, -0.74), Vector3(-10.0, -30.0, 70.0)],
				[0.12, Vector3(0.13, -0.10 + 0.05 * side, -0.73), Vector3(0.0, -34.0, 66.0), HOLD],
				[0.20, Vector3(0.62, -0.02, -0.46), Vector3(48.0, -10.0, 60.0)],
				[0.28, Vector3(0.66, -0.04, -0.40), Vector3(54.0, -6.0, 60.0), HOLD], rest]
	return _act(side, keys, time, 0.012)


func _hand_attack_pose(side: float, time: float) -> Array[Vector3]:
	if not _attack_heavy:
		return super(side, time)
	# Both hooks fly out from behind the shoulders, sink in, and haul the prey to the chest against its weight.
	var held := _weapon_in_hand()
	var strain := smoothstep(0.30, 0.36, time) * (1.0 - smoothstep(0.52, 0.58, time))
	var shake := Vector3(sin(time * 96.0), cos(time * 83.0), 0.0) * 0.006 * strain
	var pose := sword_pose([
		Tools.rest_key(0.0, [REST_POS, REST_ROT], held),
		[0.15, Vector3(0.48, 0.18, -0.30), Vector3(0.45, 0.70, 0.55), Vector3(-0.2, 0.6, -0.78), HOLD],
		[HEAVY_IMPACT, Vector3(0.24, 0.00, -0.76), Vector3(0.10, 0.55, -0.83), Vector3(-0.5, -0.6, -0.5)],
		[0.29, Vector3(0.18, -0.05, -0.78), Vector3(-0.20, 0.25, -0.95), Vector3(-0.6, -0.8, 0.0), HOLD],
		[0.44, Vector3(0.17, -0.10, -0.68), Vector3(-0.22, 0.32, -0.92), Vector3(-0.6, -0.8, 0.0)],
		[0.56, Vector3(0.22, -0.30, -0.34), Vector3(-0.30, 0.62, -0.72), Vector3(-0.6, -0.6, -0.3)],
		[0.66, Vector3(0.30, -0.36, -0.28), Vector3(-0.15, 0.75, -0.64), Vector3(-0.5, -0.5, -0.5), HOLD],
		Tools.rest_key(HEAVY_DURATION, [REST_POS, REST_ROT], held),
	], time, held, HEAVY_IMPACT)
	pose[0] += shake
	return Tools.mirrored(pose, side)


func _blade_edges(time: float) -> Array[PackedVector3Array]:
	if _attack_heavy or _kind() != 2:
		return super(time)
	var edges: Array[PackedVector3Array] = []
	for side: float in [-1.0, 1.0]:
		var dagger := _cut_hand(side, time) * HandAct.in_fist(side, 1.0, GRIP_RADIUS, _grip())
		edges.append(_blade_edges_for_hand(dagger * _weapon_in_hand().affine_inverse()))
	return edges


func _camera_pose(time: float) -> Vector3:
	if _attack_heavy:
		return Tools.camera(time, HEAVY_IMPACT, Vector3(-3.0, 0.0, 0.0), 1.0) + Tools.camera(time, 0.54, Vector3(3.0, 0.0, 0.0), 0.8)
	var side := float(_attack_hand)
	return Tools.camera(time, QUICK_IMPACT, [Vector3(0.0, 2.2 * side, 2.0 * side), Vector3(-2.4, 0.0, 0.6 * side), Vector3(1.6, 0.0, 0.0)][_kind()], 0.4)
