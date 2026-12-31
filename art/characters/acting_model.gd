class_name ActingModel
extends CharacterModel
## Movement of all characters. A pose says where hands, blades and feet are; the limbs follow. That keeps feet on
## the ground during a lunge, both hands on one hilt, and lets every blade point exactly where it should.

## Parts of a pose. Hands and blades belong to the chest, feet to the ground. MISC: both hands on the right
## weapon (0..1), pitch of the left foot, pitch of the right foot.
enum { HIPS, HIPS_TURN, TORSO, HEAD, R, R_BLADE, R_EDGE, L, L_BLADE, L_EDGE, FOOT_L, FOOT_R, R_ELBOW, L_ELBOW, MISC, COUNT }
## How the way to a key is taken.
enum { SMOOTH, FAST, EVEN, SETTLE, FLOW }

## Time in which a new movement takes over from the previous one.
const TAKE_OVER := 0.05
## How soon a weapon stops swinging in the hand; 1 would not swing past at all.
const DAMPING := 0.62

# Lengths of the limbs, see `_measure_limbs`.
var _upper := 0.27
var _lower := 0.285
var _thigh := 0.42
var _calf := 0.42
var _hip_height := 0.918
## Height of the ankle, or 0 where shin and foot are one piece.
var _ankle := 0.05
var _measured := false
var _measured_skin := false
## Legs without a knee; they are pressed together instead.
var _stiff := false

var _left_foot: Node3D
var _right_foot: Node3D
var _right_weapon: Node3D
var _left_weapon: Node3D
## From the frame of a held weapon (blade along Y, edge along -Z) to its node.
var _right_seat := Transform3D.IDENTITY
var _left_seat := Transform3D.IDENTITY
## Where the old body holds things, in the frame of its forearm.
var _palm := Vector3.ZERO
## Directions of the held blades below the body root; nothing for an open hand.
var _held: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _armed: Array[bool] = [true, true]
## Distance between the hands on one hilt.
var _grip_gap := 0.15
## How much farther apart the feet of the sculpted body stand.
var _wider := 0.0
## Whether the left hand is on the hilt of the right weapon, 0 to 1.
var _both := 0.0
var _arm_swing := 1.0
## How fast and how strongly the character breathes.
var _pace := 2.3
var _life := 1.0
## How far the hips are ahead of the hands, in seconds.
var _lead := 0.022
## How fast a held weapon follows its hand, in radians per second: a knife almost at once, an axe late. It swings a
## little past every stop.
var _heft := 55.0
## The weapons as they hang in the hands (left, right), below the body root, and how fast they turn.
var _hang: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _hang_speed: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _hanging := false
## The shoulders at rest, and how far they go along when a hand reaches out.
var _shoulders: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _shrug := 0.07
var _delta := 0.0
var _stance: PackedVector3Array
var _run: PackedVector3Array
var _air: PackedVector3Array
## Keys of every movement: [time, pose or null for the stance of the moment, way].
var _moves: Dictionary[StringName, Array] = {}
## Movements that also lead the legs of someone who runs or flies.
var _whole: Array[StringName] = [&"claws", &"twin_cut", &"dragon"]
var _now: PackedVector3Array
var _before: PackedVector3Array
var _taken := 1.0
## Farthest lean of chest and head from upright while wearing a clip.
const MOST_LEAN := 0.66
const MOST_NOD := 0.60

var _clip_state := -1
var _clip_fade := 1.0
var _clip_pose := {}
var _clip_prev := {}
var _clip_blow := 0
## The blow whose follow through still runs after the attack is over: its number, its time and until when.
var _follow_blow := 0
var _follow_time := 0.0
var _follow_end := 0.0
var _follow_impact := 0.0
## The blow goes on underneath while the next movement fades in over it, so that no arm stops dead.
var _clip_leaving := false
var _clip_fade_time := ClipPlayer.FADE
## How much the legs run on under a blow.
var _clip_legs := 0.0
## Seconds after the hit for which somebody on the move goes on with the swing.
const FOLLOW_MOVING := 0.5
## Time in which a finished blow gives way to stance or run.
const LEAVE := 0.34
const LEAVE_MOVING := 0.42
var _clip_carry := 0.0
var _clip_keep := 0.0
var _clip_both := 0.0
var _clip_level := 0.0
var _clip_square := 0.0
## Where the hands of a long shaft were, and how it lay. The way around the body can flip from one side to the
## other within a frame; after the strike the hands take their time for it.
var _shaft_hands: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _shaft_turn := Quaternion.IDENTITY
## Metres and radians per second.
const SHAFT_PACE := 5.0
const SHAFT_TURN := 13.0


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


## The whole body turned around its own axis.
static func turned(pose: PackedVector3Array, angle: float) -> PackedVector3Array:
	var turn := Basis(Vector3.UP, angle)
	return change(pose, {HIPS: turn * pose[HIPS], HIPS_TURN: pose[HIPS_TURN] + Vector3(0.0, angle, 0.0), FOOT_L: turn * pose[FOOT_L], FOOT_R: turn * pose[FOOT_R]})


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
			if keys[i][2] == FLOW:
				return _flow(keys, i, t, live)
			var from: PackedVector3Array = keys[i - 1][1] if keys[i - 1][1] != null else live
			var to: PackedVector3Array = keys[i][1] if keys[i][1] != null else live
			return blend(from, to, t)
	return live


## Runs through its keys without stopping at them, except where another way begins or ends.
static func _flow(keys: Array, i: int, t: float, live: PackedVector3Array) -> PackedVector3Array:
	var at := func(k: int) -> PackedVector3Array: return keys[k][1] if keys[k][1] != null else live
	var from: PackedVector3Array = at.call(i - 1)
	var to: PackedVector3Array = at.call(i)
	var length: float = keys[i][0] - keys[i - 1][0]
	var before: PackedVector3Array = at.call(i - 2) if i > 1 and keys[i - 1][2] == FLOW else PackedVector3Array()
	var after: PackedVector3Array = at.call(i + 1) if i + 1 < keys.size() and keys[i + 1][2] == FLOW else PackedVector3Array()
	var p := PackedVector3Array()
	p.resize(COUNT)
	for part in COUNT:
		var leave := Vector3.ZERO
		var arrive := Vector3.ZERO
		if not before.is_empty():
			leave = (to[part] - before[part]) * (length / (keys[i][0] - keys[i - 2][0]))
		if not after.is_empty():
			arrive = (after[part] - from[part]) * (length / (keys[i + 1][0] - keys[i - 1][0]))
		p[part] = from[part].cubic_interpolate(to[part], to[part] - leave * 2.0, from[part] + arrive * 2.0, t)
	return p


## The hips go ahead, chest, hands and blades follow each other: nothing moves as one block.
## `heavy` is how late the weapons are afterwards, see `_weigh`; they set off as much earlier.
static func sample_body(keys: Array, time: float, live: PackedVector3Array, lead: float, heavy := 0.0) -> PackedVector3Array:
	var end: float = keys[-1][0]
	if time <= 0.0 or time >= end:
		return sample(keys, time, live)
	var pose := sample(keys, time, live)
	var hips := sample(keys, minf(time + lead, end), live)
	var chest := sample(keys, minf(time + lead * 0.5, end), live)
	var late := sample(keys, clampf(time + heavy - lead * 0.35, 0.0, end), live)
	for part: int in [HIPS, HIPS_TURN, FOOT_L, FOOT_R]:
		pose[part] = hips[part]
	pose[MISC] = Vector3(pose[MISC].x, hips[MISC].y, hips[MISC].z)
	pose[TORSO] = chest[TORSO]
	pose[HEAD] = chest[HEAD]
	for part: int in [R_BLADE, R_EDGE, L_BLADE, L_EDGE]:
		pose[part] = late[part]
	return pose

#endregion


func play_attack(heavy: bool) -> void:
	super(heavy)
	if not heavy:
		_clip_blow = 1 - _clip_blow
	_take_over()


## The follow through belongs to the blow.
func swing_clock() -> float:
	if _follows() and _gesture == &"" and _on_floor:
		return _follow_time - _follow_impact
	return super()


func play_gesture(gesture: StringName, seconds: float, hold_at := -1.0) -> void:
	super(gesture, seconds, hold_at)
	_take_over()


func reset_pose() -> void:
	_hanging = false
	super()


func _take_over() -> void:
	if _now.size() == COUNT:
		_before = _now
		_taken = 0.0


## Fills in stance, run, jump and `_moves`.
func _make_moves() -> void:
	pass


## Name of the stroke in `_moves`.
func _stroke_name() -> StringName:
	return &"heavy" if _attack_heavy else (&"right" if _attack_hand > 0 else &"left")


## Last word of the character about the pose.
func _adjust(pose: PackedVector3Array, _live: PackedVector3Array) -> PackedVector3Array:
	return pose


## Moves the whole body. Returns how strongly it swings at the moment, for whatever hangs from it.
func _act(delta: float) -> float:
	_delta = delta
	if not _measured or _measured_skin != (_sculpture != null):
		_measure_limbs()
	if _moves.is_empty():
		_make_moves()
	var live := _walk(delta)
	var pose := live
	var busy := true
	if _attack_active:
		pose = sample_body(_moves[_stroke_name()], _attack_time, live, _lead, 2.0 * DAMPING / _heft)
	elif _moves.has(_gesture):
		pose = sample_body(_moves[_gesture], _gesture_time, live, _lead, 2.0 * DAMPING / _heft)
		if _gesture_hold < 0.0:
			# Some last longer or shorter than their keys.
			var out := smoothstep(_gesture_length - 0.12, _gesture_length, _gesture_time)
			if out > 0.0:
				pose = blend(pose, live, out)
	else:
		busy = false
	pose = _adjust(pose, live)
	if busy and (_attack_active or _gesture not in _whole):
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
	if (_on_floor or _ward_state != 0) and _gesture == &"" and _struggle <= 0.0:
		_apply_clip(delta)
	else:
		_follow_end = 0.0
		_shaft_hands = [Vector3.INF, Vector3.INF]
	if _struggle > 0.0:
		_flail([_left_arm, _right_arm], [_left_leg, _right_leg])
	return minf(absf(pose[TORSO].y), 1.0) if busy else 0.0


## From the start of a blow until shortly after the hit: nothing slows the weapon then.
func _is_striking() -> bool:
	return _attack_active and _attack_time < _get_attack_impact(_attack_heavy) + 0.15


## Whether the blow is still being finished after the attack is over.
func _follows() -> bool:
	return not _attack_active and _follow_time < (_follow_end if _speed <= 0.35 else minf(_follow_end, _follow_impact + FOLLOW_MOVING))


## The upper body strikes while the legs run on; the chest stays where the blow wants it.
func _on_running_legs(blow: Dictionary, delta: float) -> Dictionary:
	_clip_legs = move_toward(_clip_legs, clampf((_speed - 0.35) / 2.5, 0.0, 1.0), delta / 0.12)
	if _clip_legs <= 0.0 or blow.is_empty():
		return blow
	var run := ClipPlayer.sample_slide(_slide_time) if _sliding else ClipPlayer.sample_run(_speed, _idle_time)
	if run.is_empty():
		return blow
	var result := blow.duplicate()
	for part: String in ["hips", "leg_l", "leg_r", "shin_l", "shin_r", "foot_l", "foot_r"]:
		result[part] = (blow[part] as Quaternion).slerp(run[part], _clip_legs)
	result.torso = (result.hips as Quaternion).inverse() * (blow.hips as Quaternion) * (blow.torso as Quaternion)
	for part: String in ["at", "floor"]:
		result[part] = lerp(blow[part], run[part], _clip_legs)
	return result


## Applies the CC0 recorded clip pose for idle, run, and basic attacks, preserving weapon hold and look pitch.
func _apply_clip(delta: float) -> void:
	var key := _skin_key()
	if not ClipPlayer.has_cast(key):
		return
	var cast: Dictionary = ClipPlayer.CAST[key]
	var state := 0
	var fresh := {}
	var striking := false
	var running := false
	if _attack_active:
		striking = true
		var blow := 2 if _attack_heavy else _clip_blow
		state = 10 + blow
		if _attack_time < _follow_time:
			# A new blow, even if it is the same one again: it is faded into, not jumped to.
			_clip_state = -1
		_follow_blow = blow
		_follow_impact = _get_attack_impact(_attack_heavy)
		_follow_time = _attack_time
		_follow_end = ClipPlayer.follow_end(key, blow, _follow_impact)
		fresh = _on_running_legs(ClipPlayer.sample_attack(key, blow, _attack_time, _follow_impact), delta)
	elif _ward_state != 0:
		striking = true
		state = 20 + _ward_state
		_follow_end = 0.0
		fresh = _on_running_legs(ClipPlayer.sample_parry(_ward_state == 2, _ward_time), delta)
	elif _follows():
		striking = true
		state = 10 + _follow_blow
		_follow_time += delta
		fresh = _on_running_legs(ClipPlayer.sample_attack(key, _follow_blow, _follow_time, _follow_impact), delta)
	elif _sliding:
		state = 3
		fresh = ClipPlayer.sample_slide(_slide_time)
	elif _speed > 0.35:
		running = true
		state = 2 if _speed > 10.5 else 1
		fresh = ClipPlayer.sample_run(_speed, _idle_time)
	else:
		state = 0
		fresh = ClipPlayer.sample_stance(key, _idle_time)
	if fresh.is_empty():
		return
	if state != _clip_state:
		if not _clip_pose.is_empty():
			_clip_prev = _clip_pose
			_clip_fade = 0.0
		# Into a blow fast, or the fade hides the drawing back; out of it slowly.
		_clip_leaving = _clip_state >= 10 and _clip_state < 20 and not striking
		_clip_fade_time = (0.05 if state == 21 else 0.10) if state > 20 else minf(0.07, _follow_impact * 0.8) if striking else ((LEAVE_MOVING if running else LEAVE) if _clip_leaving else ClipPlayer.FADE)
		_clip_state = state
	if _clip_leaving and _clip_fade < 1.0:
		_follow_time += delta
		_clip_prev = _on_running_legs(ClipPlayer.sample_attack(key, _follow_blow, _follow_time, _follow_impact), delta)
	_clip_fade = minf(_clip_fade + delta / _clip_fade_time, 1.0)
	var shown: Dictionary = ClipPlayer.mix(_clip_prev, fresh, smoothstep(0.0, 1.0, _clip_fade)) if _clip_fade < 1.0 and not _clip_prev.is_empty() else fresh
	_clip_pose = shown
	# The grip changes along with the pose, or the hands run ahead of the arms.
	var pace := delta / (_clip_fade_time if _clip_leaving else ClipPlayer.FADE)
	var rests: bool = cast.get("keep", false)
	_clip_keep = move_toward(_clip_keep, 1.0 if rests and not striking else 0.0, pace)
	_clip_carry = move_toward(_clip_carry, 1.0 if running and not rests else 0.0, pace)
	_clip_both = move_toward(_clip_both, 1.0 if cast.get("both", false) and not running and (striking or not rests) else 0.0, pace)
	var own_arm := _right_arm.quaternion
	var own_forearm := _right_forearm.quaternion
	var parts := {
		"hips": _hips, "torso": _torso, "head": _head,
		"arm_l": _left_arm, "arm_r": _right_arm,
		"forearm_l": _left_forearm, "forearm_r": _right_forearm,
		"leg_l": _left_leg, "leg_r": _right_leg,
		"shin_l": _left_shin, "shin_r": _right_shin,
		"foot_l": _left_foot, "foot_r": _right_foot,
	}
	_left_arm.position = _shoulders[0]
	_right_arm.position = _shoulders[1]
	for part: String in parts:
		parts[part].basis = Basis(shown[part])
	# Clips made for a slimmer body fold these fighters double and hide their faces.
	_hold_up(_torso, _hips.basis, MOST_LEAN)
	_hold_up(_head, _hips.basis * _torso.basis, MOST_NOD)
	var flinch := _flinch()
	_torso.basis = _torso.basis * Basis.from_euler(Vector3(_look_pitch * 0.45 + flinch * 0.24, 0.0, 0.0))
	# A high collar or a hood makes a leaning head look like a crooked face: it is kept level there. Less so in a
	# blow, where the chest turns too far for the neck.
	var level: float = cast.get("level", 0.0)
	_clip_level = move_toward(_clip_level, level * (0.4 if striking else 1.0), pace)
	if _clip_level > 0.0:
		var chest_now := (_hips.basis * _torso.basis).get_rotation_quaternion()
		_head.basis = Basis(_head.basis.get_rotation_quaternion().slerp(chest_now.inverse(), _clip_level))
	_head.basis = _head.basis * Basis.from_euler(Vector3(_look_pitch * 0.40 + flinch * 0.16, 0.0, 0.0))
	_give_way()
	if cast.get("front", false):
		# A chest turned aside hides the far arm behind itself. Both arms of a two-handed stance are to be seen.
		_clip_square = move_toward(_clip_square, 0.0 if striking else 0.9, pace)
		var turned := (_hips.basis * _torso.basis).get_euler().y
		_torso.basis = _hips.basis.inverse() * Basis(Vector3.UP, -turned * _clip_square) * _hips.basis * _torso.basis
	_hips.position = Vector3(shown.at.x, shown.at.y, 0.0) * _hip_height
	var lowest := INF
	for chain: Array in [[_left_leg, _left_shin, _left_foot], [_right_leg, _right_shin, _right_foot]]:
		lowest = minf(lowest, (_hips.transform * chain[0].transform * chain[1].transform * chain[2].transform).origin.y)
	_hips.position.y += _ankle + maxf(shown.floor, 0.0) * _hip_height - lowest
	var chest := _hips.basis * _torso.basis
	for side in 2:
		var arm := _right_arm if side == 1 else _left_arm
		var forearm := _right_forearm if side == 1 else _left_forearm
		var out := 1.0 if side == 1 else -1.0
		var weapon: Quaternion = shown.weapon_r if side == 1 else shown.weapon_l
		var held := _right_weapon if side == 1 else _left_weapon
		if side == 0 and _clip_both > 0.0:
			continue
		if held == null:
			_held[side] = Vector3.ZERO
			continue
		var body := arm.basis * forearm.basis * Basis(weapon)
		if _clip_carry > 0.0:
			arm.basis = Basis(arm.quaternion.slerp(Quaternion.from_euler(Vector3(-0.25, 0.0, 0.32 * out)), 0.6 * _clip_carry))
			forearm.basis = Basis(forearm.quaternion.slerp(Quaternion.from_euler(Vector3(0.55, 0.0, 0.0)), 0.6 * _clip_carry))
			var up := Vector3(0.42 * out, -0.30, 0.85).normalized()
			var edge := (Vector3.DOWN - up * Vector3.DOWN.dot(up)).normalized()
			body = Basis((arm.basis * forearm.basis * Basis(weapon)).get_rotation_quaternion().slerp(Basis(up.cross(-edge), up, -edge).get_rotation_quaternion(), _clip_carry))
		if side == 1 and _clip_keep > 0.0:
			arm.basis = Basis(arm.quaternion.slerp(own_arm, _clip_keep))
			forearm.basis = Basis(forearm.quaternion.slerp(own_forearm, _clip_keep))
			var up := _now[R_BLADE].normalized()
			var back := -(_now[R_EDGE] - up * _now[R_EDGE].dot(up)).normalized()
			body = Basis(body.get_rotation_quaternion().slerp(Basis(up.cross(back), up, back).get_rotation_quaternion(), _clip_keep))
		var hand := arm.transform * forearm.transform * Vector3(0.0, -_lower, 0.0)
		if side == 1 and cast.get("front", false) and _clip_both > 0.0:
			# Before the chest, or the other hand cannot get to the hilt without going through the body. At rest the
			# shaft lies slantwise across it, so that neither arm covers the other.
			var near := Vector3(minf(hand.x, 0.10), clampf(hand.y, 0.08, 0.30), minf(hand.z, -0.38))
			near = near.lerp(Vector3(0.17, 0.24, -0.38), _clip_square)
			_reach(arm, forearm, hand.lerp(near, _clip_both), Vector3(0.9, -0.6, 0.1), _upper, _lower)
			hand = arm.transform * forearm.transform * Vector3(0.0, -_lower, 0.0)
			var up := Vector3(0.72, 0.62, -0.30).normalized()
			var across := Basis(up.cross(Vector3.BACK).normalized(), up, up.cross(Vector3.BACK).normalized().cross(up))
			body = Basis(body.get_rotation_quaternion().slerp(across.get_rotation_quaternion(), _clip_square * _clip_both))
		if side == 1 and cast.get("front", false):
			# The long shaft goes around the body and the coat, not through them.
			for turn in 6:
				var frame := _hips.transform * _torso.transform
				var push := _inside(frame * hand, (chest * body.y).normalized())
				if push.is_empty():
					break
				var at: Vector3 = frame.affine_inverse() * (push.point + push.out) - hand
				var to := at.normalized() * signf(push.along)
				body = Basis(Quaternion(body.y.normalized(), to)) * body.orthonormalized()
				# The hand gives way too, and drifts outwards, or head and butt of the shaft take turns inside.
				_reach(arm, forearm, hand + chest.inverse() * push.out * 0.5 + Vector3(0.025, 0.0, 0.0), Vector3(0.9, -0.6, 0.1), _upper, _lower)
				hand = arm.transform * forearm.transform * Vector3(0.0, -_lower, 0.0)
			var turn := body.get_rotation_quaternion()
			if _shaft_hands[1].is_finite() and not _is_striking():
				hand = _shaft_hands[1].move_toward(hand, SHAFT_PACE * delta)
				turn = _shaft_turn.slerp(turn, minf(SHAFT_TURN * delta / maxf(_shaft_turn.angle_to(turn), 0.001), 1.0))
				_reach(arm, forearm, hand, Vector3(0.9, -0.6, 0.1), _upper, _lower)
				hand = arm.transform * forearm.transform * Vector3(0.0, -_lower, 0.0)
				# `body` is meant for the chest, like the arms.
				body = Basis(turn)
			_shaft_hands[1] = hand
			_shaft_turn = turn
		if not cast.get("front", false):
			# A short blade is turned in the wrist until it is out of chest and face.
			var frame := _hips.transform * _torso.transform
			var was := (chest * body.y).normalized()
			var clear := _clear_of_body(frame * hand, was)
			if not clear.is_equal_approx(was):
				body = Basis(Quaternion(body.y.normalized(), chest.inverse() * clear)) * body.orthonormalized()
			if cast.get("hook", false):
				body = _turn_hook(frame * hand, chest, body)
		_hold(held, _right_seat if side == 1 else _left_seat, arm, forearm, hand, body.y, -body.z)
		_held[side] = (chest * body.y).normalized()
	if _clip_both > 0.0:
		var way := chest.inverse() * _held[1]
		var hand := _right_arm.transform * _right_forearm.transform * Vector3(0.0, -_lower, 0.0)
		var free := _left_arm.transform * _left_forearm.transform * Vector3(0.0, -_lower, 0.0)
		var target := hand - way * _gap(way)
		# Keep the off-hand in front of the torso/hips so wide two-handed clips never fold it behind the body.
		target.z = minf(target.z, -0.08)
		target.y = maxf(target.y, -0.06)
		var blend_target := free.lerp(target, _clip_both)
		if cast.get("front", false):
			if _shaft_hands[0].is_finite() and not _is_striking():
				blend_target = _shaft_hands[0].move_toward(blend_target, SHAFT_PACE * delta)
			_shaft_hands[0] = blend_target
		_shift_shoulder(0, blend_target)
		var elbow := Vector3(-1.0, -0.45, -0.05) if cast.get("front", false) else Vector3(-0.85, -0.45, -0.45)
		_reach(_left_arm, _left_forearm, blend_target, elbow, _upper, _lower)
		_held[0] = _held[1] if _clip_both > 0.5 else Vector3.ZERO
	else:
		_shaft_hands[0] = Vector3.INF


## Turns a joint back up until it leans no further than `most` from upright. What goes beyond that is only a fifth
## as strong, so that the movement does not stop dead.
func _hold_up(joint: Node3D, parent: Basis, most: float) -> void:
	var whole := parent * joint.basis
	var up := whole.y.normalized()
	var lean := up.angle_to(Vector3.UP)
	var axis := up.cross(Vector3.UP)
	if lean > most and axis.length() > 0.01:
		joint.basis = parent.inverse() * Basis(axis.normalized(), (lean - most) * 0.8) * whole


## Where a shaft through `grip` along `up` is deepest inside trunk or coat: the point, how far along the shaft it
## lies and the way out. Nothing when it is clear. All in the space of the model.
func _inside(grip: Vector3, up: Vector3) -> Dictionary:
	var hips := _hips.position
	var neck := _hips.transform * (_torso.transform * _head.position)
	var found := {}
	var deepest := 0.0
	for step in 24:
		var along := -0.66 + step * 0.062
		if absf(along) < 0.14:
			continue
		var point := grip + up * along
		if point.y > neck.y or point.y < 0.20:
			continue
		var high := point.y > hips.y
		var middle := hips.lerp(neck, clampf((point.y - hips.y) / maxf(neck.y - hips.y, 0.1), 0.0, 1.0))
		var half := Vector2(0.27, 0.23) if high else Vector2(0.33, 0.29)
		var away := Vector2(point.x - middle.x, point.z - middle.z)
		var share := Vector2(away.x / half.x, away.y / half.y).length()
		if 1.0 - share > deepest:
			deepest = 1.0 - share
			# What is near the middle leaves forwards.
			var out := away / maxf(share, 0.05) - away if share > 0.25 else Vector2(0.0, -half.y - away.y)
			found = {"point": point, "along": along, "out": Vector3(out.x, 0.0, out.y)}
	return found


## Direction closest to `up` in which a blade held at `grip` runs through neither trunk nor head. In the space of
## the model.
func _clear_of_body(grip: Vector3, up: Vector3) -> Vector3:
	var hips := _hips.position
	var neck := _hips.transform * (_torso.transform * _head.position)
	var face := neck + Vector3.UP * 0.14
	for turn in 4:
		var deepest := 0.0
		var away_to := Vector3.ZERO
		for step in 8:
			var point := grip + up * (0.08 + step * 0.05)
			if point.distance_to(face) < 0.21:
				var out := point - face
				if 0.21 - out.length() > deepest:
					deepest = 0.21 - out.length()
					away_to = face + (out.normalized() if out.length() > 0.01 else Vector3.FORWARD) * 0.23
			elif point.y < neck.y and point.y > hips.y - 0.15:
				var middle := hips.lerp(neck, clampf((point.y - hips.y) / maxf(neck.y - hips.y, 0.1), 0.0, 1.0))
				var away := Vector2(point.x - middle.x, point.z - middle.z)
				var share := Vector2(away.x / 0.24, away.y / 0.19).length()
				if (1.0 - share) * 0.19 > deepest:
					deepest = (1.0 - share) * 0.19
					var out := away / share * 1.12 if share > 0.25 else Vector2(0.0, -0.22)
					away_to = Vector3(middle.x + out.x, point.y, middle.z + out.y)
		if away_to == Vector3.ZERO:
			break
		up = (away_to - grip).normalized()
	return up


## Rolls a hooked blade about its shaft until the hook, which stands out to one side, is out of the body too.
func _turn_hook(grip: Vector3, chest: Basis, body: Basis) -> Basis:
	var up := (chest * body.y).normalized()
	for roll: float in [0.0, 0.7, -0.7, 1.4, -1.4, 2.2, -2.2, PI]:
		var turned := Basis(body.y.normalized(), roll) * body.orthonormalized()
		var aside := chest * -turned.z
		var clear := true
		for reach: float in [0.08, 0.16, 0.24]:
			var point := grip + up * 0.34 + aside * reach
			clear = clear and _clear_of_body(point - aside * 0.08, aside).is_equal_approx(aside)
		if clear:
			return turned
	return body


## How far the chest is turned, for whatever hangs from it.
func _chest_turn() -> float:
	return _now[TORSO].y + _now[HIPS_TURN].y * 0.5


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
	var breath := sin(_idle_time * _pace) * _life
	var idle := _standing()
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


## How the character stands at the moment.
func _standing() -> PackedVector3Array:
	return _stance.duplicate()


## What the arms do while running.
func _pump(pose: PackedVector3Array, stride: float) -> void:
	pose[L] += Vector3(0.0, 0.03 * absf(stride), 0.16 * stride) * _arm_swing
	pose[R] += Vector3(0.0, 0.03 * absf(stride), -0.16 * stride) * _arm_swing


## Without a direction chest and head just start back.
func _flinch() -> float:
	return _hit_timer / HIT_FLASH_DURATION if _hit_timer > 0.0 and _recoil_way == Vector3.ZERO else 0.0


## Chest and head are thrown along the push, the head a little later, and the chest turns away on one side.
func _give_way() -> void:
	if _recoil <= 0.0 or _recoil_way == Vector3.ZERO:
		return
	var side := Vector3.UP.cross(_recoil_way)
	var hips := _hips.basis.orthonormalized()
	var chest := _give()
	_torso.basis = hips.inverse() * Basis(side, chest * 0.46) * Basis(Vector3.UP, chest * 0.42 * _recoil_side) * hips * _torso.basis
	var trunk := (hips * _torso.basis).orthonormalized()
	_head.basis = trunk.inverse() * Basis(side, _give(0.04) * 0.40) * trunk * _head.basis


func _show(pose: PackedVector3Array) -> void:
	var flinch := _flinch()
	_hips.position = Vector3(0.0, _hip_height, 0.0) + pose[HIPS]
	_hips.rotation = pose[HIPS_TURN]
	_torso.rotation = pose[TORSO] + Vector3(_look_pitch * 0.45 + flinch * 0.24, 0.0, 0.0)
	_head.rotation = pose[HEAD] + Vector3(_look_pitch * 0.40 + flinch * 0.16, 0.0, 0.0)
	_give_way()
	_both = pose[MISC].x
	pose = _weigh(pose)
	_shift_shoulder(1, pose[R])
	var hand := _reach(_right_arm, _right_forearm, pose[R], pose[R_ELBOW], _upper, _lower)
	_turn_fist(_right_arm, _right_forearm, pose[R_BLADE], pose[R_EDGE], _armed[1])
	var way := pose[R_BLADE].normalized()
	if _right_weapon != null:
		way = _hold(_right_weapon, _right_seat, _right_arm, _right_forearm, hand, pose[R_BLADE], pose[R_EDGE])
	var left := pose[L].lerp(hand - way * _gap(way), _both)
	_shift_shoulder(0, left)
	_reach(_left_arm, _left_forearm, left, pose[L_ELBOW], _upper, _lower)
	var other_way := way if _both > 0.5 else pose[L_BLADE].normalized()
	_turn_fist(_left_arm, _left_forearm, other_way, pose[L_EDGE], _armed[0] or _both > 0.5)
	if _left_weapon != null:
		var other := _left_arm.transform * _left_forearm.transform * Vector3(0.0, -_lower, 0.0)
		_hold(_left_weapon, _left_seat, _left_arm, _left_forearm, other, pose[L_BLADE], pose[L_EDGE])
	var chest := _hips.basis * _torso.basis
	_held[0] = (chest * other_way).normalized() if _armed[0] or _both > 0.5 else Vector3.ZERO
	_held[1] = (chest * way).normalized() if _armed[1] else Vector3.ZERO
	_stand(_left_leg, _left_shin, _left_foot, pose[FOOT_L] + _hips.basis.x * -_wider, pose[MISC].y, -0.10)
	_stand(_right_leg, _right_shin, _right_foot, pose[FOOT_R] + _hips.basis.x * _wider, pose[MISC].z, 0.10)


## Lets the held weapons swing by their weight instead of sticking to the hands.
func _weigh(pose: PackedVector3Array) -> PackedVector3Array:
	var chest := (_hips.basis * _torso.basis).orthonormalized().get_rotation_quaternion()
	var steps := clampi(ceili(_delta * 120.0), 1, 8)
	var step := _delta / steps
	# After a long pause there is nothing to swing out of.
	var fresh := not _hanging or _delta > 0.1
	_hanging = true
	for side in 2:
		if not _armed[side]:
			continue
		var blade := L_BLADE if side == 0 else R_BLADE
		var edge := L_EDGE if side == 0 else R_EDGE
		var up := pose[blade].normalized()
		var back := pose[edge] * -1.0
		back -= up * back.dot(up)
		if back.length() < 0.01:
			back = up.cross(Vector3.RIGHT)
		back = back.normalized()
		var goal := chest * Basis(up.cross(back), up, back).orthonormalized().get_rotation_quaternion()
		if fresh:
			_hang[side] = goal
			_hang_speed[side] = Vector3.ZERO
		for i in steps:
			var off := goal * _hang[side].inverse()
			if off.w < 0.0:
				off = -off
			var pull := off.get_axis() * off.get_angle() if off.w < 0.99999 else Vector3.ZERO
			_hang_speed[side] += (pull * _heft * _heft - _hang_speed[side] * 2.0 * DAMPING * _heft) * step
			var turn := _hang_speed[side] * step
			if turn.length() > 0.00001:
				_hang[side] = (Quaternion(turn.normalized(), turn.length()) * _hang[side]).normalized()
		var held := Basis(chest.inverse() * _hang[side])
		pose[blade] = held.y
		pose[edge] = -held.z
	return pose


## Distance between the hands on one hilt whose blade points along `way`.
func _gap(_way: Vector3) -> float:
	return _grip_gap


## A shoulder goes along with a hand that reaches far.
func _shift_shoulder(side: int, target: Vector3) -> void:
	var arm := _left_arm if side == 0 else _right_arm
	var way := target - _shoulders[side]
	var over := maxf(way.length() - (_upper + _lower) * 0.80, 0.0)
	arm.position = _shoulders[side] + way.normalized() * _shrug * (1.0 - exp(-over / _shrug))


func _wear_skin(key: String) -> void:
	# The sculpted body remembers where the joints were.
	if _measured:
		_left_arm.position = _shoulders[0]
		_right_arm.position = _shoulders[1]
	super(key)


## Finds out how long the limbs are. The sculpted body has its own legs.
func _measure_limbs() -> void:
	if not _measured:
		_hip_height = _hips.position.y
		for side in 2:
			var leg := _left_leg if side == 0 else _right_leg
			var shin := _left_shin if side == 0 else _right_shin
			var foot := _left_foot if side == 0 else _right_foot
			if shin == null:
				_stiff = true
				shin = _joint(leg, "Shin", Vector3(0.0, -(_hip_height + leg.position.y) * 0.5, 0.0))
			if foot == null:
				_ankle = 0.0
				foot = _joint(shin, "Foot", Vector3.ZERO)
			if side == 0:
				_left_shin = shin
				_left_foot = foot
			else:
				_right_shin = shin
				_right_foot = foot
	_measured = true
	_shoulders = [_left_arm.position, _right_arm.position]
	_measured_skin = _sculpture != null
	_upper = _left_forearm.position.length()
	_lower = lower_arm()
	if _ankle > 0.0 and skin_stand() <= 0.0:
		return
	if _measured_skin:
		_thigh = _sculpture.thigh_length
		_calf = _sculpture.shin_length
		_ankle = _sculpture.ankle
	else:
		_thigh = _left_shin.position.length()
		_calf = _hip_height + _left_leg.position.y - _thigh
		_ankle = 0.0
	for foot: Node3D in [_left_foot, _right_foot]:
		foot.position = Vector3(0.0, -_calf, 0.0)


static func _joint(parent: Node3D, joint_name: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = joint_name
	node.position = at
	parent.add_child(node)
	return node


func has_stiff_legs() -> bool:
	return _stiff


func held_axis(side: int) -> Vector3:
	return _held[side]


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


## The old bodies close their hands towards -Z of the forearm. An open hand turns its palm along `edge`.
func _turn_fist(arm: Node3D, forearm: Node3D, blade: Vector3, edge: Vector3, armed: bool) -> void:
	if armed and _palm == Vector3.ZERO or _sculpture != null and armed:
		return
	var way := (arm.basis * forearm.basis).inverse() * (blade if armed else -edge)
	if Vector2(way.x, way.z).length() > 0.05:
		forearm.basis = forearm.basis * Basis(Vector3.UP, atan2(-way.x, -way.z))


## Puts a weapon into the hand. Returns the direction of its blade.
func _hold(weapon: Node3D, seat: Transform3D, arm: Node3D, forearm: Node3D, hand: Vector3, blade: Vector3, edge: Vector3) -> Vector3:
	var up := blade.normalized()
	var back := -(edge - up * edge.dot(up))
	back = back.normalized() if back.length() > 0.01 else up.cross(Vector3.RIGHT).normalized()
	var fist := arm.transform * forearm.transform
	if _sculpture == null:
		hand += fist.basis * _palm
	var place := Transform3D(Basis(up.cross(back), up, back), hand) * seat
	if weapon.get_parent() == forearm:
		weapon.transform = fist.affine_inverse() * place
	else:
		weapon.transform = _hips.transform * _torso.transform * place
	return up


func _stand(leg: Node3D, shin: Node3D, foot: Node3D, at: Vector3, pitch: float, outward: float) -> void:
	var to_hips := _hips.transform.affine_inverse()
	var ankle := to_hips * (at + Vector3.UP * _ankle + Vector3(0.0, maxf(-pitch, 0.0) * 0.06, 0.0))
	if _stiff and _sculpture == null:
		var way := ankle - leg.position
		leg.basis = _from_below(way.normalized()) * Basis.from_scale(Vector3(1.0, clampf(way.length() / (_thigh + _calf), 0.5, 1.05), 1.0))
		shin.basis = Basis.IDENTITY
		return
	_reach(leg, shin, ankle, to_hips.basis * Vector3(outward, 0.15, -1.0), _thigh, _calf)
	foot.basis = (_hips.basis * leg.basis * shin.basis).inverse() * Basis.from_euler(Vector3(pitch, -outward * 2.4, 0.0))
