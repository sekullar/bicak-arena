extends "res://art/weapons/windy_viewmodel.gd"
## Windy's arms moved by muscles instead of poses. Trunk, upper arm, elbow, forearm and wrist are weights on springs;
## a blow only tells each of them when to pull and where to, the trunk first and the wrist last. The knife drags at
## the wrist, both shoulders turn with the trunk, and a new blow starts with the speed the last one left.
## For comparison only.

const STEP := 1.0 / 480.0
const PIVOT := Vector3(0.0, -0.40, 0.34)
const SHOULDER := Vector3(0.44, -0.40, 0.24)
## Parts of an arm: bearing and height of the wrist as seen from the shoulder, its distance, then bend, lean, roll.
const PARTS := 6
## Drawn back, end of the cut, turn of the trunk at both.
const CUTS := [
	[Vector3(0.50, -0.10, -0.34), Vector3(48.0, 4.0, 96.0), Vector3(-0.30, -0.27, -0.46), Vector3(-46.0, -14.0, 130.0), -9.0, 15.0],
	[Vector3(-0.08, -0.27, -0.42), Vector3(-42.0, 0.0, 34.0), Vector3(0.52, -0.05, -0.44), Vector3(50.0, 6.0, 62.0), 11.0, -10.0],
	[Vector3(0.44, -0.40, -0.32), Vector3(-6.0, -34.0, 126.0), Vector3(-0.12, 0.05, -0.47), Vector3(-30.0, 22.0, 152.0), -8.0, 13.0],
]
const HEAVY := [Vector3(0.44, 0.10, -0.36), Vector3(14.0, 38.0, 72.0), Vector3(-0.16, -0.36, -0.48), Vector3(-22.0, -40.0, 112.0), 0.0, 0.0]
## When every part begins to pull: drawing back, cutting, going home. Trunk first, then the parts in their order.
const QUICK_PULL := [[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], [0.050, 0.064, 0.066, 0.058, 0.088, 0.086, 0.076], [0.20, 0.235, 0.25, 0.225, 0.275, 0.28, 0.265]]
const HEAVY_PULL := [[0.0, 0.03, 0.02, 0.03, 0.05, 0.05, 0.04], [0.155, 0.182, 0.176, 0.17, 0.208, 0.204, 0.19], [0.40, 0.45, 0.47, 0.44, 0.50, 0.50, 0.49]]
const QUICK_HIT := 0.125
const HEAVY_HIT := 0.255

var pace := "f"
## Where an arm swings home to, close to the stance of the game.
var _rest: Array = [Vector3(0.36, -0.33, -0.36), Vector3(0.0, -24.0, 60.0)]
var _trunk := Vector3.ZERO
var _trunk_speed := Vector3.ZERO
var _head := Vector3.ZERO
var _head_speed := Vector3.ZERO
var _at: Array[PackedFloat32Array] = []
var _speeds: Array[PackedFloat32Array] = []
var _pulls: Array[PackedFloat32Array] = []
var _wrist_was: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _wrist_speed: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _hands_now: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var _shoulders: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _track: Array = []
var _mine: Array = CUTS[0]
var _luck := Vector3.ZERO
var _tempo := 1.0
## 0 while an arm rests in the stance of the game, 1 while its muscles lead it.
var _awake: Array[float] = [0.0, 0.0]
var _awake_speed: Array[float] = [0.0, 0.0]


func hit_after(heavy: bool) -> float:
	return HEAVY_HIT if heavy else QUICK_HIT


func _get_impact_time(heavy: bool) -> float:
	return hit_after(heavy)


func _get_attack_duration(heavy: bool) -> float:
	return 1.0 if heavy else 0.60


func play_attack(heavy: bool) -> void:
	super(heavy)
	_settle_length = 0.0
	_track.clear()
	_mine = HEAVY if heavy else CUTS[_cut / 2 % 3]
	# No two blows of a person are the same.
	_luck = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
	_tempo = randf_range(0.97, 1.03)


func play_impact(freeze_seconds: float) -> void:
	super(freeze_seconds)
	# The body in the way takes most of the speed; the arm pulls the knife on through it.
	for side in 2:
		if _attack_heavy or side == (1 if _attack_hand > 0 else 0):
			for i in PARTS:
				_speeds[side][i] *= 0.22
	_trunk_speed *= 0.45


## A wrist as seen from the shoulder of a trunk turned by `trunk`, for a right hand.
func _polar(wrist: Vector3, trunk: Vector3) -> Vector3:
	var v := _trunk_basis(trunk).inverse() * (wrist - _shoulder_at(trunk))
	return Vector3(atan2(v.x, -v.z), atan2(v.y, Vector2(v.x, v.z).length()), v.length())


func _trunk_basis(trunk: Vector3) -> Basis:
	return Basis(Vector3.UP, trunk.x) * Basis(Vector3.RIGHT, trunk.y)


func _shoulder_at(trunk: Vector3) -> Vector3:
	return PIVOT + _trunk_basis(trunk) * (SHOULDER - PIVOT) + Vector3(0.0, 0.0, -trunk.z)


func _start() -> void:
	for side in 2:
		var p := _polar(_rest[0], Vector3.ZERO)
		var a: Vector3 = _rest[1] * (PI / 180.0)
		_at.append(PackedFloat32Array([p.x, p.y, p.z, a.x, a.y, a.z]))
		_speeds.append(PackedFloat32Array([0, 0, 0, 0, 0, 0]))
		_pulls.append(_at[side].duplicate())
		_place(side)
		_wrist_was[side] = _hands_now[side] * ViewHand.WRIST


## Which part of a blow a muscle is in: -1 at home, 0 drawing back, 1 cutting.
func _phase(part: int, time: float) -> int:
	if not _attack_active:
		return -1
	var pulls: Array = HEAVY_PULL if _attack_heavy else QUICK_PULL
	if time >= pulls[2][part]:
		return -1
	if time >= pulls[1][part] * _tempo:
		return 1
	return 0


func _advance(time: float) -> void:
	var lead := float(_attack_hand)
	var phase := _phase(0, time)
	var aim := Vector3.ZERO
	if phase >= 0:
		# Yaw to the side of the cutting hand, nod, step into it.
		var turn := deg_to_rad(_mine[4] if phase == 0 else _mine[5]) * lead
		aim = Vector3(turn, deg_to_rad(5.0 if phase == 0 else -9.0) if _attack_heavy else 0.0, (-0.03 if phase == 0 else 0.09))
	var stiff: float = [13.0, 30.0, 30.0][phase + 1] * (0.72 if _attack_heavy else 1.0)
	_trunk_speed += ((aim - _trunk) * stiff * stiff - _trunk_speed * 2.0 * 0.78 * stiff) * STEP
	_trunk += _trunk_speed * STEP
	# The head hangs behind the trunk and looks where it is going.
	var look := Vector3(_trunk.y * 0.30 - _trunk.z * 0.16, _trunk.x * 0.17, _trunk.x * 0.20)
	_head_speed += ((look - _head) * 484.0 - _head_speed * 30.0) * STEP
	_head += _head_speed * STEP
	for side in 2:
		_advance_arm(side, time, lead)


func _advance_arm(side: int, time: float, lead: float) -> void:
	var s := -1.0 if side == 0 else 1.0
	var cuts := _attack_active and (_attack_heavy or s == lead)
	var body := Vector3(_trunk.x * s, _trunk.y, _trunk.z)
	var goals: Array[PackedFloat32Array] = []
	# The hands keep breathing a little.
	var idle := Vector3(sin(_idle_time * 1.3 + s), sin(_idle_time * 1.9 + s * 0.7), sin(_idle_time * 1.1 + s * 2.0)) * 0.004
	var poses := [[_rest[0] + idle, _rest[1], 0.0], [_mine[0] + _luck * 0.025, _mine[1], _mine[4]], [_mine[2] + _luck * 0.035, _mine[3] + _luck * 7.0, _mine[5]]]
	for i in 3:
		# The arm at rest stays with the trunk, so it is carried along by a turn; a cut aims at places in sight.
		var with := Vector3(deg_to_rad(poses[i][2]), 0.0, 0.09 if i == 2 else 0.0)
		var p := _polar(poses[i][0], with)
		var a: Vector3 = poses[i][1] * (PI / 180.0)
		goals.append(PackedFloat32Array([p.x, p.y, p.z, a.x, a.y, a.z]))
	if _attack_active and not cuts:
		# The other arm draws in and guards.
		goals[0][2] -= 0.05
		goals[0][3] += 0.18
	# What the knife does to the wrist while the hand is torn along.
	var wrist := _hands_now[side] * ViewHand.WRIST
	var speed := (wrist - _wrist_was[side]) / STEP
	var pull := (speed - _wrist_speed[side]) / STEP
	_wrist_was[side] = wrist
	_wrist_speed[side] = speed
	var hand := _hands_now[side].basis
	var knife := _fist(s).basis.y * 0.2
	var drag := knife.cross(hand.inverse() * -pull.limit_length(260.0)) * 1.6
	for i in PARTS:
		var phase := _phase(i + 1, time) if cuts else -1
		# A muscle needs a moment to tighten.
		var goal := goals[phase + 1][i]
		_pulls[side][i] += (goal - _pulls[side][i]) * (1.0 - exp(-STEP / (0.011 if phase >= 0 else 0.045)))
		var stiff: float = [15.0, 46.0, 36.0][phase + 1]
		if i >= 3:
			stiff *= 1.15
		if _attack_heavy and phase >= 0:
			stiff *= 0.62 if phase == 0 else 0.88
		if _connected and phase == 1:
			stiff *= 0.55
		var damping: float = [0.74, 0.85, 0.72][phase + 1]
		var force := (_pulls[side][i] - _at[side][i]) * stiff * stiff - _speeds[side][i] * 2.0 * damping * stiff
		if i == 3:
			force += drag.x
		elif i == 4:
			force += drag.y * s
		_speeds[side][i] += force * STEP
		_at[side][i] += _speeds[side][i] * STEP
	var called := 1.0 if cuts and _phase(2, time) >= 0 else 0.0
	var quick := 48.0 if called > 0.0 else 13.0
	_awake_speed[side] += ((called - _awake[side]) * quick * quick - _awake_speed[side] * 2.0 * quick) * STEP
	_awake[side] = clampf(_awake[side] + _awake_speed[side] * STEP, 0.0, 1.0)
	# Joints end somewhere.
	_at[side][2] = clampf(_at[side][2], 0.30, 0.95)
	_at[side][3] = clampf(_at[side][3], -1.25, 1.2)
	_at[side][4] = clampf(_at[side][4], -0.9, 0.8)
	_place(side, body)


func _place(side: int, body := Vector3.ZERO) -> void:
	var s := -1.0 if side == 0 else 1.0
	var q := _at[side]
	var shoulder := _shoulder_at(body)
	var way := Vector3(sin(q[0]) * cos(q[1]), sin(q[1]), -cos(q[0]) * cos(q[1]))
	var wrist := (shoulder + _trunk_basis(body) * way * q[2]) * Vector3(s, 1.0, 1.0)
	shoulder.x *= s
	_shoulders[side] = shoulder
	var fore := HandAct.forearm(_left_arm if side == 0 else _right_arm, wrist, shoulder, _elbow_way(side))
	var basis := fore * Basis(Vector3.BACK, -s * q[5]) * Basis(Vector3.RIGHT, q[3]) * Basis(Vector3.UP, s * q[4])
	_hands_now[side] = Transform3D(basis, wrist - basis * ViewHand.WRIST)


## The elbow lifts when the arm swings out or up.
func _elbow_way(side: int) -> Vector3:
	var s := -1.0 if side == 0 else 1.0
	var lift := clampf(_at[side][1] + 0.1, 0.0, 0.8) + absf(_speeds[side][0]) * 0.03
	return Vector3((0.7 + lift * 0.9) * s, -1.0 + minf(lift, 0.9) * 0.5, 0.0)


func _apply_pose(delta: float) -> void:
	_move_rig(delta, 11.0, Vector2(6.2, 6.8), 0.024, 0.0, 0.0)
	if _at.is_empty():
		_start()
	if _freeze_left <= 0.0:
		var steps := maxi(roundi(delta / STEP), 1)
		for i in steps:
			var time := _attack_time - delta * (1.0 - (i + 1.0) / steps)
			_advance(time)
			if _attack_active:
				_track.append([time, _hands_now[0], _hands_now[1]])
	_left_blade.transform = Transform3D(Basis.from_euler(Vector3(-0.05, 0.0, -0.22)), Vector3(0.018, 0.068, -0.09))
	_right_blade.transform = Transform3D(Basis.from_euler(Vector3(-0.05, 0.0, 0.22)), Vector3(-0.018, 0.068, -0.09))
	var back := Transform3D(FORWARD.inverse(), Vector3.ZERO)
	for side in 2:
		var s := -1.0 if side == 0 else 1.0
		var hand := _left_hand if side == 0 else _right_hand
		var led := _hands_now[side]
		var root := _left_root if side == 0 else _right_root
		var blade := _left_blade if side == 0 else _right_blade
		# The stance of the game, carried along by the trunk.
		var turned := _trunk_basis(_trunk)
		var trunk := Transform3D(turned, PIVOT - turned * PIVOT + Vector3(0.0, 0.0, -_trunk.z))
		var sway := Vector3(sin(_idle_time * 1.1 + s), sin(_idle_time * 1.7 + s * 0.6), 0.0) * 0.003
		var usual_knife := trunk * Transform3D(Basis.from_euler(Vector3(0.14, 0.34 * s, 0.28 * s)), Vector3(0.34 * s, -0.27, -0.45) + sway) \
				* blade.transform * Transform3D(FORWARD, Vector3.ZERO)
		var at := usual_knife * GRIP
		var elbow := (at + _shoulders[side]) * 0.5 + _elbow_way(side).normalized() * 0.22
		var usual := hand.grip_pose(at, usual_knife.basis.y.normalized(), elbow - at, GRIP_RADIUS)
		var knife := _lead_hand(hand, _left_arm if side == 0 else _right_arm, usual, usual_knife, led, _fist(s), _awake[side], 1.0,
				GRIP, GRIP_RADIUS, _shoulders[side], _elbow_way(side))
		# Loose fingers while the arm is drawn back, a clenched fist in the cut.
		var grip := PackedFloat32Array(FIST)
		var busy := _attack_active and (_attack_heavy or s == float(_attack_hand))
		var near := (_attack_time - hit_after(_attack_heavy)) / 0.07
		for i in 5:
			grip[i] += (0.09 * exp(-near * near) - 0.05 * i * sin(PI * clampf(_attack_time / hit_after(_attack_heavy), 0.0, 1.0))) if busy else 0.0
		hand.set_goal(grip, 0.0)
		root.transform = knife * back * blade.transform.affine_inverse()
		hand.advance(delta, _idle_time)


func _blade_edges(time: float) -> Array[PackedVector3Array]:
	var edges: Array[PackedVector3Array] = []
	if _track.is_empty():
		return edges
	var i := 0
	while i < _track.size() - 2 and _track[i + 1][0] < time:
		i += 1
	var next := mini(i + 1, _track.size() - 1)
	var part := clampf(inverse_lerp(_track[i][0], _track[next][0], time), 0.0, 1.0) if next > i and _track[next][0] > _track[i][0] else 0.0
	for side in 2:
		var s := -1.0 if side == 0 else 1.0
		if not _attack_heavy and s != float(_attack_hand):
			continue
		var knife := (_track[i][side + 1] as Transform3D).interpolate_with(_track[next][side + 1], part) * _fist(s)
		edges.append(PackedVector3Array([knife * Vector3(0.0, 0.44, 0.0), knife * Vector3(0.0, 0.15, 0.0)]))
	return edges


func get_camera_motion() -> Vector3:
	return _head
