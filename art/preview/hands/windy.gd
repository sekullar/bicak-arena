extends "res://art/weapons/windy_viewmodel.gd"
## Trial cuts of Windy: both knives close like scissors, are torn apart, and stab down backwards.

const Tools := preload("res://art/preview/hands/cut_tools.gd")
const HELD := Transform3D(Basis(Vector3.RIGHT, Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0)), Vector3.ZERO)
var _lead := 1.0


func _kind() -> int:
	return _cut % 3


func _pose_led(side: float, hand: ViewHand, root: Node3D, blade: Node3D, rest: Transform3D) -> bool:
	var hand_before := _attack_hand
	_lead = float(_attack_hand)
	if _attack_active and not _attack_heavy and _kind() != 2:
		_attack_hand = int(side)
	var led := super(side, hand, root, blade, rest)
	_attack_hand = hand_before
	return led


func _fist(side: float) -> Transform3D:
	if _attack_active and not _attack_heavy and _kind() == 2 and side == float(_attack_hand) and _attack_time < 0.36:
		return HandAct.in_fist(side, 1.0, GRIP_RADIUS, GRIP, 0.35, true)
	return super(side)


func _cut_hand(side: float, time: float) -> Transform3D:
	var rest: Array = [QUICK_DURATION, Vector3(0.36, -0.33, -0.36), Vector3(0.0, -24.0, 60.0), HOLD]
	var from: Array = [0.0, Vector3(0.40, -0.28, -0.34), Vector3(20.0, -10.0, 66.0), HOLD]
	# One hand passes above the other.
	var high := 0.07 if side == _lead else -0.05
	var keys: Array
	match _kind():
		0:
			keys = [from,
				[0.028, Vector3(0.62, -0.10 + high, -0.34), Vector3(56.0, -10.0, 92.0)],
				[QUICK_IMPACT, Vector3(0.22, -0.16 + high, -0.62), Vector3(0.0, -22.0, 100.0)],
				[0.105, Vector3(-0.08, -0.18 + high, -0.56), Vector3(-44.0, -18.0, 108.0)],
				[0.19, Vector3(-0.12, -0.20 + high, -0.52), Vector3(-52.0, -16.0, 110.0), HOLD],
				[0.29, Vector3(-0.04, -0.26 + high, -0.48), Vector3(-36.0, -14.0, 96.0)], rest]
		1:
			keys = [from,
				[0.028, Vector3(-0.08, -0.22 + high, -0.44), Vector3(-46.0, -10.0, 76.0)],
				[QUICK_IMPACT, Vector3(0.20, -0.14 + high, -0.62), Vector3(10.0, -16.0, 70.0)],
				[0.105, Vector3(0.58, 0.02, -0.52), Vector3(48.0, 0.0, 66.0)],
				[0.18, Vector3(0.64, 0.05, -0.44), Vector3(56.0, 4.0, 66.0), HOLD],
				[0.28, Vector3(0.56, -0.08, -0.40), Vector3(40.0, 0.0, 66.0)], rest]
		_:
			keys = [from,
				[0.030, Vector3(0.44, 0.20, -0.42), Vector3(14.0, -30.0, 118.0)],
				[QUICK_IMPACT, Vector3(0.30, 0.08, -0.60), Vector3(4.0, 0.0, 124.0)],
				[0.115, Vector3(0.18, -0.16, -0.58), Vector3(-8.0, 14.0, 134.0)],
				[0.19, Vector3(0.15, -0.20, -0.55), Vector3(-12.0, 18.0, 138.0), HOLD],
				[0.30, Vector3(0.26, -0.28, -0.46), Vector3(0.0, 0.0, 104.0)], rest]
	if _connected:
		keys = keys.slice(0, 3) + [[0.11, keys[2][1], keys[2][2], HOLD], rest]
	return _act(side, keys, time, 0.012)


func _hand_pose(side: float, time: float) -> Array[Vector3]:
	if not _attack_heavy:
		return super(side, time)
	# Arms spread like wings, close to a cross, and tear it open.
	var high := 0.04 * side
	var rest := [Vector3(0.34, -0.27, -0.45), Vector3(0.14, 0.34, 0.28)]
	return Tools.mirrored(sword_pose([
		Tools.rest_key(0.0, rest, HELD),
		[0.14, Vector3(0.60, 0.10, -0.38), Vector3(0.80, 0.60, -0.15), Vector3(-0.4, 0.2, -0.9), HOLD],
		[0.175, Vector3(0.52, 0.06, -0.46), Vector3(0.70, 0.55, -0.45), Vector3(-0.6, 0.1, -0.8)],
		[HEAVY_IMPACT, Vector3(0.13, -0.12 + high, -0.54), Vector3(-0.50, 0.40, -0.77), Vector3(-0.85, 0.0, 0.5)],
		[0.29, Vector3(0.02, -0.20 + high, -0.48), Vector3(-0.90, 0.30, -0.30), Vector3(-0.3, 0.0, 0.95), HOLD],
		[0.35, Vector3(0.05, -0.20 + high, -0.48), Vector3(-0.86, 0.34, -0.36), Vector3(-0.3, 0.0, 0.95), HOLD],
		[0.45, Vector3(0.52, -0.06, -0.48), Vector3(0.70, 0.45, -0.55), Vector3(0.5, 0.0, 0.85)],
		Tools.rest_key(HEAVY_DURATION, rest, HELD),
	], time, HELD, HEAVY_IMPACT), side)


func _blade_edges(time: float) -> Array[PackedVector3Array]:
	if _attack_heavy or _kind() == 2:
		return super(time)
	var edges: Array[PackedVector3Array] = []
	for side: float in [-1.0, 1.0]:
		var knife := _cut_hand(side, time) * super._fist(side)
		edges.append(PackedVector3Array([knife * Vector3(0.0, 0.44, 0.0), knife * Vector3(0.0, 0.15, 0.0)]))
	return edges


func _camera_pose(time: float) -> Vector3:
	if _attack_heavy:
		return Tools.camera(time, HEAVY_IMPACT, Vector3(-4.0, 0.0, 0.0), 1.2)
	return Tools.camera(time, QUICK_IMPACT, [Vector3(-1.6, 0.0, 0.0), Vector3(1.4, 0.0, 0.0), Vector3(-3.0, 0.0, 0.8)][_kind()], 0.4)
