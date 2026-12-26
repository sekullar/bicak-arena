extends "res://art/characters/morvi_model.gd"
## Movement of Hanz and Shad. A pose says where hands, blades and feet are; the limbs follow. That keeps feet on
## the ground during a lunge, both hands on one hilt, and lets every blade point exactly where it should.

## Parts of a pose. Hands and blades belong to the chest, feet to the ground. MISC: both hands on the right
## weapon (0..1), pitch of the left foot, pitch of the right foot.
enum { HIPS, HIPS_TURN, TORSO, HEAD, R, R_BLADE, R_EDGE, L, L_BLADE, L_EDGE, FOOT_L, FOOT_R, R_ELBOW, L_ELBOW, MISC, COUNT }
## How the way to a key is taken.
enum { SMOOTH, FAST, EVEN, SETTLE }

const UPPER := 0.27
const LOWER := 0.285
const THIGH := 0.42
const SHIN := 0.42
const HIP_HEIGHT := 0.918
const SOLE := 0.050
## Time in which a new movement takes over from the previous one.
const TAKE_OVER := 0.05

var _left_foot: Node3D
var _right_foot: Node3D
var _right_weapon: Node3D
var _left_weapon: Node3D
## Distance between the hands on one hilt.
var _grip_gap := 0.15
## How much farther apart the feet of the sculpted body stand.
var _wider := 0.0
## Whether the left hand is on the hilt of the right weapon, 0 to 1.
var _both := 0.0
var _stance: PackedVector3Array
var _run: PackedVector3Array
var _air: PackedVector3Array
## Keys of every movement: [time, pose or null for the stance of the moment, way].
var _moves: Dictionary[StringName, Array] = {}
var _now: PackedVector3Array
var _before: PackedVector3Array
var _taken := 1.0


func set_crow(_on: bool) -> void:
	pass


#region Poses

static func rest() -> PackedVector3Array:
	var p := PackedVector3Array()
	p.resize(COUNT)
	p[R] = Vector3(0.28, 0.05, -0.30)
	p[L] = Vector3(-0.28, 0.05, -0.30)
	p[R_BLADE] = Vector3(0.0, 0.5, -0.85)
	p[L_BLADE] = Vector3(0.0, 0.5, -0.85)
	p[R_EDGE] = Vector3(0.0, -1.0, 0.0)
	p[L_EDGE] = Vector3(0.0, -1.0, 0.0)
	p[FOOT_L] = Vector3(-0.12, 0.0, 0.0)
	p[FOOT_R] = Vector3(0.12, 0.0, 0.0)
	p[R_ELBOW] = Vector3(0.8, -0.7, 0.35)
	p[L_ELBOW] = Vector3(-0.8, -0.7, 0.35)
	return p


static func change(base: PackedVector3Array, changes: Dictionary) -> PackedVector3Array:
	var p := base.duplicate()
	for part: int in changes:
		p[part] = changes[part]
	return p


static func mirror(pose: PackedVector3Array) -> PackedVector3Array:
	var p := pose.duplicate()
	for pair: Array in [[R, L], [R_BLADE, L_BLADE], [R_EDGE, L_EDGE], [FOOT_L, FOOT_R], [R_ELBOW, L_ELBOW], [HIPS, HIPS]]:
		p[pair[0]] = pose[pair[1]] * Vector3(-1.0, 1.0, 1.0)
		p[pair[1]] = pose[pair[0]] * Vector3(-1.0, 1.0, 1.0)
	for part: int in [HIPS_TURN, TORSO, HEAD]:
		p[part] = pose[part] * Vector3(1.0, -1.0, -1.0)
	p[MISC] = Vector3(pose[MISC].x, pose[MISC].z, pose[MISC].y)
	return p


static func mirror_keys(keys: Array) -> Array:
	return keys.map(func(key: Array) -> Array: return [key[0], mirror(key[1]) if key[1] != null else null, key[2]])


static func blend(a: PackedVector3Array, b: PackedVector3Array, weight: float) -> PackedVector3Array:
	var p := PackedVector3Array()
	p.resize(COUNT)
	for i in COUNT:
		p[i] = a[i].lerp(b[i], weight)
	for i: int in [R_BLADE, L_BLADE]:
		# Blades turn at an even pace instead of cutting the corner.
		var from := a[i].normalized()
		var to := b[i].normalized()
		if from.dot(to) > -0.98:
			p[i] = from.slerp(to, weight)
	return p


static func sample(keys: Array, time: float, live: PackedVector3Array) -> PackedVector3Array:
	for i in range(1, keys.size()):
		if time <= keys[i][0]:
			var length: float = keys[i][0] - keys[i - 1][0]
			var t := clampf((time - keys[i - 1][0]) / maxf(length, 0.0001), 0.0, 1.0)
			match keys[i][2]:
				SMOOTH:
					t = smoothstep(0.0, 1.0, t)
				FAST:
					t = t * t
				SETTLE:
					t = 1.0 - pow(1.0 - t, 3.0)
			var from: PackedVector3Array = keys[i - 1][1] if keys[i - 1][1] != null else live
			var to: PackedVector3Array = keys[i][1] if keys[i][1] != null else live
			return blend(from, to, t)
	return live

#endregion


func play_attack(heavy: bool) -> void:
	super(heavy)
	_take_over()


func play_gesture(gesture: StringName, seconds: float, hold_at := -1.0) -> void:
	super(gesture, seconds, hold_at)
	_take_over()


func _take_over() -> void:
	if _now.size() == COUNT:
		_before = _now
		_taken = 0.0


## Name of the stroke in `_moves`.
func _stroke_name() -> StringName:
	return &"heavy" if _attack_heavy else &"quick"


## Last word of the character about the pose.
func _adjust(pose: PackedVector3Array, _live: PackedVector3Array) -> PackedVector3Array:
	return pose


func _apply_human_pose(delta: float) -> void:
	var live := _walk(delta)
	var pose := live
	var busy := true
	if _attack_active:
		pose = sample(_moves[_stroke_name()], _attack_time, live)
	elif _moves.has(_gesture):
		pose = sample(_moves[_gesture], _gesture_time, live)
	else:
		busy = false
	pose = _adjust(pose, live)
	if busy and _gesture not in [&"claws", &"twin_cut", &"dragon"]:
		# The upper body fights while the legs run on.
		var moving := clampf(_speed / 4.0, 0.0, 1.0) if _on_floor else 1.0
		for part: int in [FOOT_L, FOOT_R, MISC]:
			var hold := pose[MISC].x
			pose[part] = pose[part].lerp(live[part], moving)
			if part == MISC:
				pose[MISC].x = hold
		pose[HIPS] = pose[HIPS].lerp(live[HIPS], moving)
	_taken = minf(_taken + delta / TAKE_OVER, 1.0)
	if _taken < 1.0:
		pose = blend(_before, pose, smoothstep(0.0, 1.0, _taken))
	_now = pose
	_show(pose)
	if _struggle > 0.0:
		var held := _gesture
		_gesture = &""
		_apply_gesture(_torso, [_left_arm, _right_arm], [_left_forearm, _right_forearm], [_left_leg, _right_leg])
		_gesture = held
	var swing := absf(pose[TORSO].y) if busy else 0.0
	_swing_cloak(delta, pose[TORSO].y + pose[HIPS_TURN].y * 0.5, minf(swing, 1.0))


## Stance, run and jump.
func _walk(delta: float) -> PackedVector3Array:
	var ratio := clampf(_speed / 12.0, 0.0, 1.35)
	var moving := smoothstep(0.0, 3.0, _speed)
	_walk_phase += delta * (8.2 + ratio * 7.6)
	if not _on_floor:
		var fall := _air.duplicate()
		var kick := sin(_idle_time * 5.0) * 0.03
		fall[FOOT_L].z += kick
		fall[FOOT_R].z -= kick
		return fall
	var breath := sin(_idle_time * 2.3)
	var idle := _stance.duplicate()
	idle[HIPS].y += breath * 0.008
	idle[TORSO].x += breath * 0.018
	idle[HEAD].y += sin(_idle_time * 0.7) * 0.10
	idle[R] += Vector3(sin(_idle_time * 1.1) * 0.010, breath * 0.012, 0.0)
	idle[L] += Vector3(sin(_idle_time * 1.1 + 0.8) * 0.010, sin(_idle_time * 2.3 - 0.7) * 0.012, 0.0)
	idle[R_BLADE] += Vector3(sin(_idle_time * 0.9) * 0.05, sin(_idle_time * 2.3 - 0.5) * 0.03, 0.0)
	idle[L_BLADE] += Vector3(sin(_idle_time * 0.9 + 1.0) * 0.05, sin(_idle_time * 2.3 - 1.1) * 0.03, 0.0)
	if moving <= 0.0:
		return idle
	var run := _run.duplicate()
	var pace := clampf(0.45 + ratio * 0.6, 0.0, 1.15)
	for side in 2:
		# On the ground the foot goes back evenly, then it swings forward high under the body.
		var phase := fposmod(_walk_phase + PI * side, TAU)
		var foot := FOOT_L if side == 0 else FOOT_R
		var lift := maxf(-sin(phase), 0.0)
		run[foot] += Vector3(0.0, lift * (0.30 + 0.10 * cos(phase)) * pace, (-cos(phase) * 0.40 + 0.06) * pace)
		var pitch := -1.0 * lift * smoothstep(-0.6, 0.8, cos(phase)) + 0.35 * smoothstep(0.6, 1.0, -cos(phase - 0.5))
		if side == 0:
			run[MISC].y = pitch
		else:
			run[MISC].z = pitch
	var stride := cos(_walk_phase)
	run[HIPS].y += absf(sin(_walk_phase)) * 0.055 * pace - 0.03
	run[HIPS_TURN].y += stride * 0.16 * pace
	run[HIPS_TURN].z += sin(_walk_phase) * 0.05
	run[TORSO].y -= stride * 0.30 * pace
	run[HEAD].y += stride * 0.12 * pace
	_pump(run, stride * pace)
	return blend(idle, run, moving)


## What the arms do while running.
func _pump(_pose: PackedVector3Array, _stride: float) -> void:
	pass


func _show(pose: PackedVector3Array) -> void:
	var flinch := (_hit_timer / HIT_FLASH_DURATION) if _hit_timer > 0.0 else 0.0
	_hips.position = Vector3(0.0, HIP_HEIGHT, 0.0) + pose[HIPS]
	_hips.rotation = pose[HIPS_TURN]
	_torso.rotation = pose[TORSO] + Vector3(_look_pitch * 0.45 + flinch * 0.24, 0.0, 0.0)
	_head.rotation = pose[HEAD] + Vector3(_look_pitch * 0.40 + flinch * 0.16, 0.0, 0.0)
	var hand := _reach(_right_arm, _right_forearm, pose[R], pose[R_ELBOW], UPPER, LOWER)
	var way := _hold(_right_weapon, _right_arm, _right_forearm, hand, pose[R_BLADE], pose[R_EDGE])
	_reach(_left_arm, _left_forearm, pose[L].lerp(hand - way * _grip_gap, pose[MISC].x), pose[L_ELBOW], UPPER, LOWER)
	if _left_weapon != null:
		var other := _left_arm.transform * _left_forearm.transform * Vector3(0.0, -LOWER, 0.0)
		_hold(_left_weapon, _left_arm, _left_forearm, other, pose[L_BLADE], pose[L_EDGE])
	_both = pose[MISC].x
	_stand(_left_leg, _left_shin, _left_foot, pose[FOOT_L] + _hips.basis.x * -_wider, pose[MISC].y, -0.10)
	_stand(_right_leg, _right_shin, _right_foot, pose[FOOT_R] + _hips.basis.x * _wider, pose[MISC].z, 0.10)


func _skin_keeps() -> Array[Node3D]:
	return weapon_nodes()


func hilt_offset(_side: int) -> Vector3:
	return Vector3.ZERO


func skin_stand() -> float:
	return 0.0


func _on_skin(_on: bool) -> void:
	pass


func held_axis(side: int) -> Vector3:
	var weapon := _right_weapon if side == 1 or _both > 0.5 else _left_weapon
	if weapon == null:
		return Vector3.ZERO
	var arm := _right_arm if weapon == _right_weapon else _left_arm
	var forearm := _right_forearm if weapon == _right_weapon else _left_forearm
	return (_hips.basis * _torso.basis * arm.basis * forearm.basis * weapon.basis).y.normalized()


## Bends a limb so that its end comes to `target`; returns where it really is.
func _reach(limb: Node3D, joint: Node3D, target: Vector3, bend_to: Vector3, first: float, second: float) -> Vector3:
	var way := target - limb.position
	var length := clampf(way.length(), absf(first - second) + 0.02, first + second - 0.002)
	way = way.normalized() if way.length() > 0.001 else Vector3.DOWN
	var side := (bend_to - way * bend_to.dot(way)).normalized()
	var along := (first * first + length * length - second * second) / (2.0 * length)
	var knee := way * along + side * sqrt(maxf(first * first - along * along, 0.0))
	var end := way * length
	limb.basis = _from_below(knee.normalized())
	joint.basis = _from_below((limb.basis.inverse() * (end - knee)).normalized())
	return limb.position + end


static func _from_below(way: Vector3) -> Basis:
	if way.y > 0.9999:
		return Basis(Vector3.RIGHT, PI)
	return Basis(Quaternion(Vector3.DOWN, way))


## Puts a weapon into the hand. Returns the direction of its blade.
func _hold(weapon: Node3D, arm: Node3D, forearm: Node3D, hand: Vector3, blade: Vector3, edge: Vector3) -> Vector3:
	var up := blade.normalized()
	var back := -(edge - up * edge.dot(up))
	back = back.normalized() if back.length() > 0.01 else up.cross(Vector3.RIGHT).normalized()
	weapon.transform = (arm.transform * forearm.transform).affine_inverse() * Transform3D(Basis(up.cross(back), up, back), hand)
	return up


func _stand(leg: Node3D, shin: Node3D, foot: Node3D, at: Vector3, pitch: float, outward: float) -> void:
	var to_hips := _hips.transform.affine_inverse()
	var ankle := to_hips * (at + Vector3.UP * SOLE + Vector3(0.0, maxf(-pitch, 0.0) * 0.06, 0.0))
	_reach(leg, shin, ankle, to_hips.basis * Vector3(outward, 0.15, -1.0), THIGH, SHIN)
	foot.basis = (_hips.basis * leg.basis * shin.basis).inverse() * Basis.from_euler(Vector3(pitch, -outward * 2.4, 0.0))


func _node(parent: Node3D, node_name: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	node.position = at
	parent.add_child(node)
	return node


func _build_skeleton(root: Node3D, hip_width: float, shoulder_width: float) -> void:
	_hips = _node(root, "Hips", Vector3(0.0, HIP_HEIGHT, 0.0))
	_torso = _node(_hips, "Torso", Vector3(0.0, 0.07, 0.0))
	_head = _node(_torso, "Head", Vector3(0.0, 0.465, 0.0))
	_left_leg = _node(_hips, "LeftLeg", Vector3(-hip_width, -0.02, 0.0))
	_right_leg = _node(_hips, "RightLeg", Vector3(hip_width, -0.02, 0.0))
	_left_shin = _node(_left_leg, "Shin", Vector3(0.0, -THIGH, 0.0))
	_right_shin = _node(_right_leg, "Shin", Vector3(0.0, -THIGH, 0.0))
	_left_foot = _node(_left_shin, "Foot", Vector3(0.0, -SHIN, 0.0))
	_right_foot = _node(_right_shin, "Foot", Vector3(0.0, -SHIN, 0.0))
	_left_arm = _node(_torso, "LeftArm", Vector3(-shoulder_width, 0.375, 0.0))
	_right_arm = _node(_torso, "RightArm", Vector3(shoulder_width, 0.375, 0.0))
	_left_forearm = _node(_left_arm, "Forearm", Vector3(0.0, -UPPER, 0.0))
	_right_forearm = _node(_right_arm, "Forearm", Vector3(0.0, -UPPER, 0.0))
