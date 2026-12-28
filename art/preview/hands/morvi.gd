extends "res://art/weapons/morvi_viewmodel.gd"
## Trial cuts of Morvi: two scratches for every one, the second hand close behind the first.

const Tools := preload("res://art/preview/hands/cut_tools.gd")
const LATER := 0.085
var _lead := 1.0


func _kind() -> int:
	return _cut % 3


func _pose_led(side: float, hand: ViewHand, root: Node3D, usual_dagger: Transform3D) -> bool:
	var hand_before := _attack_hand
	if _attack_active and not _attack_heavy:
		_attack_hand = int(side)
	var led := super(side, hand, root, usual_dagger)
	_attack_hand = hand_before
	return led


func play_attack(heavy: bool) -> void:
	super(heavy)
	_lead = float(_attack_hand)


func _cut_hand(side: float, time: float) -> Transform3D:
	var rest: Array = [0.42, Vector3(0.38, -0.36, -0.36), Vector3(10.0, 0.0, 70.0), HOLD]
	var from: Array = [0.0, Vector3(0.42, -0.30, -0.34), Vector3(20.0, 0.0, 70.0), HOLD]
	var kind := _kind()
	if side != _lead:
		time = maxf(time - LATER, 0.0)
		kind = (kind + 1) % 3
	var keys: Array
	match kind:
		0:
			# A steep scratch down.
			keys = [from,
				[0.030, Vector3(0.40, 0.14, -0.34), Vector3(24.0, 24.0, 76.0)],
				[QUICK_IMPACT, Vector3(0.22, -0.06, -0.62), Vector3(0.0, -24.0, 84.0)],
				[0.11, Vector3(0.04, -0.34, -0.54), Vector3(-24.0, -44.0, 96.0)],
				[0.15, Vector3(0.00, -0.38, -0.48), Vector3(-28.0, -46.0, 98.0), HOLD],
				[0.24, Vector3(0.14, -0.38, -0.44), Vector3(-10.0, -20.0, 84.0)], rest]
		1:
			# Across at the height of the throat.
			keys = [from,
				[0.030, Vector3(0.58, -0.06, -0.32), Vector3(54.0, -14.0, 108.0)],
				[QUICK_IMPACT, Vector3(0.22, -0.10, -0.62), Vector3(4.0, -22.0, 112.0)],
				[0.11, Vector3(-0.16, -0.14, -0.54), Vector3(-40.0, -22.0, 118.0)],
				[0.15, Vector3(-0.22, -0.16, -0.48), Vector3(-46.0, -20.0, 118.0), HOLD],
				[0.24, Vector3(-0.08, -0.26, -0.46), Vector3(-26.0, -10.0, 100.0)], rest]
		_:
			# Torn up out of the belly.
			keys = [from,
				[0.030, Vector3(0.30, -0.46, -0.32), Vector3(-10.0, -44.0, 130.0)],
				[QUICK_IMPACT, Vector3(0.20, -0.22, -0.62), Vector3(0.0, -24.0, 136.0)],
				[0.11, Vector3(0.18, 0.08, -0.54), Vector3(0.0, 22.0, 140.0)],
				[0.15, Vector3(0.19, 0.11, -0.47), Vector3(0.0, 30.0, 140.0), HOLD],
				[0.24, Vector3(0.28, -0.10, -0.42), Vector3(6.0, 10.0, 110.0)], rest]
	if _connected and side == _lead:
		keys = keys.slice(0, 3) + [[0.105, keys[2][1], keys[2][2], HOLD], rest]
	return _act(side, keys, time, 0.010)


func _hand_attack_pose(side: float, time: float) -> Array[Vector3]:
	if not _attack_heavy:
		return super(side, time)
	# Both daggers come down like the wings of the crow and cross.
	var held := _weapon_in_hand()
	var high := 0.05 * side
	return Tools.mirrored(sword_pose([
		Tools.rest_key(0.0, [REST_POS, REST_ROT], held),
		[0.14, Vector3(0.40, 0.22, -0.38), Vector3(0.45, 0.88, 0.15), Vector3(-0.2, 0.3, -0.93), HOLD],
		[0.185, Vector3(0.38, 0.20, -0.42), Vector3(0.40, 0.90, -0.10), Vector3(-0.3, 0.1, -0.95)],
		[HEAVY_IMPACT, Vector3(0.12, -0.10 + high, -0.60), Vector3(-0.12, 0.35, -0.93), Vector3(-0.6, -0.8, -0.2)],
		[0.30, Vector3(-0.12, -0.34 + high, -0.50), Vector3(-0.62, -0.45, -0.64), Vector3(-0.4, -0.5, 0.75)],
		[0.38, Vector3(-0.15, -0.37 + high, -0.46), Vector3(-0.72, -0.48, -0.50), Vector3(-0.4, -0.4, 0.8), HOLD],
		[0.46, Vector3(-0.13, -0.36 + high, -0.46), Vector3(-0.70, -0.44, -0.54), Vector3(-0.4, -0.4, 0.8), HOLD],
		Tools.rest_key(HEAVY_DURATION, [REST_POS, REST_ROT], held),
	], time, held, HEAVY_IMPACT), side)


func _blade_edges(time: float) -> Array[PackedVector3Array]:
	if _attack_heavy:
		return super(time)
	var edges: Array[PackedVector3Array] = []
	for side: float in [-1.0, 1.0]:
		var dagger := _cut_hand(side, time) * HandAct.in_fist(side, 1.0, GRIP_RADIUS, _grip())
		edges.append(_blade_edges_for_hand(dagger * _weapon_in_hand().affine_inverse()))
	return edges


func _camera_pose(time: float) -> Vector3:
	if _attack_heavy:
		return Tools.camera(time, HEAVY_IMPACT, Vector3(-6.0, 0.0, 0.0), 1.4)
	return Tools.camera(time, QUICK_IMPACT, Vector3(-1.0, 1.4 * _lead, 1.6 * _lead), 0.3) \
			+ Tools.camera(maxf(time - LATER, 0.0), QUICK_IMPACT, Vector3(-0.6, -1.8 * _lead, -1.8 * _lead), 0.3)
