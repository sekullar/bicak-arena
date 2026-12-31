class_name HorrorWolfRig
extends RefCounted
## Moves the werewolf's skeleton. Every frame the four paws are given a place to be and the limbs are
## bent to reach it: hunched on two legs when it stands, on all fours when it runs, climbs or attacks.
## All places are in the creature's frame: metres, -z ahead, y up from the surface under the feet.

## Where the paws fall in one cycle: trot moves diagonal pairs, gallop hind pair then front pair.
const TROT := {"hand_L": 0.0, "hand_R": 0.5, "foot_L": 0.5, "foot_R": 0.0}
const GALLOP := {"hand_L": 0.5, "hand_R": 0.62, "foot_L": 0.0, "foot_R": 0.12}
## Part of a cycle a paw stays on the ground.
const DUTY := 0.55

## The claw strike, by seconds: the hand (x out to its own side), the fingers, and the body behind it.
const STRIKE_HAND := [[0.0, Vector3(0.6, 0.9, -0.2)], [0.16, Vector3(1.05, 1.75, 0.15)], [0.26, Vector3(0.12, 1.3, -1.35)],
		[0.36, Vector3(-0.65, 0.65, -0.95)], [0.52, Vector3(-0.45, 0.5, -0.6)], [0.75, Vector3(0.5, 0.75, -0.2)]]
const STRIKE_CURL := [[0.0, 0.2], [0.16, -0.55], [0.26, -0.15], [0.36, 1.0], [0.52, 0.8], [0.75, 0.3]]
const STRIKE_LEAN := [[0.0, 0.3], [0.16, 0.05], [0.28, 0.75], [0.4, 0.7], [0.75, 0.25]]
const STRIKE_WRING := [[0.0, 0.0], [0.16, -0.65], [0.29, 0.6], [0.45, 0.5], [0.75, 0.0]]
const STRIKE_STEP := [[0.0, 0.0], [0.16, 0.14], [0.28, -0.34], [0.45, -0.25], [0.75, 0.0]]
const STRIKE_DIP := [[0.0, 0.0], [0.16, 0.06], [0.3, -0.16], [0.75, 0.0]]
## One round over the prey, three seconds: pin, dive and tear with the jaws, rear up, left claw, right claw.
const MAUL_HIGH := [[0.0, 0.9], [0.4, 0.84], [0.65, 0.78], [1.1, 0.83], [1.45, 1.14], [1.85, 0.92], [2.1, 1.08], [2.38, 0.9], [2.7, 0.87]]
const MAUL_BACK := [[0.0, 0.28], [0.4, 0.34], [0.65, 0.08], [1.1, 0.14], [1.45, 0.44], [1.85, 0.2], [2.1, 0.32], [2.38, 0.18], [2.7, 0.26]]
const MAUL_LEAN := [[0.0, 1.1], [0.4, 0.95], [0.65, 1.4], [1.1, 1.3], [1.45, 0.3], [1.68, 0.45], [1.88, 1.18], [2.12, 0.6], [2.38, 1.18], [2.7, 1.05]]
const MAUL_WRING := [[0.0, 0.0], [1.45, 0.0], [1.68, 0.45], [1.88, -0.5], [2.12, -0.45], [2.38, 0.55], [2.7, 0.15]]
const MAUL_NECK := [[0.0, 0.0], [0.45, 0.25], [0.65, -0.7], [1.05, -0.55], [1.26, 0.42], [1.6, 0.05], [2.5, 0.0]]
const MAUL_JAW := [[0.0, 0.2], [0.48, 0.68], [0.66, 0.04], [1.05, 0.08], [1.3, 0.3], [1.5, 0.66], [2.0, 0.22], [2.6, 0.35]]
const MAUL_LEFT := [[0.0, Vector3(0.26, 0.32, -0.8)], [0.4, Vector3(0.24, 0.24, -0.82)], [0.65, Vector3(0.36, 0.3, -0.74)],
		[1.15, Vector3(0.3, 0.3, -0.8)], [1.45, Vector3(0.75, 1.45, -0.4)], [1.66, Vector3(1.0, 1.7, -0.15)],
		[1.86, Vector3(0.05, 0.36, -1.08)], [2.0, Vector3(-0.36, 0.2, -0.78)], [2.3, Vector3(0.3, 0.42, -0.72)], [2.7, Vector3(0.28, 0.3, -0.8)]]
const MAUL_RIGHT := [[0.0, Vector3(0.26, 0.32, -0.8)], [0.4, Vector3(0.24, 0.24, -0.82)], [0.65, Vector3(0.36, 0.3, -0.74)],
		[1.15, Vector3(0.3, 0.3, -0.8)], [1.45, Vector3(0.75, 1.45, -0.4)], [1.86, Vector3(0.68, 1.35, -0.45)],
		[2.14, Vector3(1.0, 1.7, -0.15)], [2.35, Vector3(0.05, 0.36, -1.08)], [2.5, Vector3(-0.36, 0.2, -0.78)], [2.8, Vector3(0.28, 0.32, -0.8)]]
## The claws in the scene of the takedown: dug in, or spread to strike.
const SCENE_CURL_LEFT := [[0.0, -0.4], [0.25, 0.1], [0.5, 0.55], [1.5, 0.8], [2.9, 0.85], [3.1, 0.2], [3.5, 0.6], [5.4, 0.7]]
const SCENE_CURL_RIGHT := [[0.0, -0.4], [0.25, 0.1], [0.5, 0.55], [1.0, 0.5], [1.2, -0.45], [1.5, 0.7], [2.9, 0.85], [3.1, -0.2], [3.4, 0.25], [3.8, 0.1], [4.0, -0.5],
	[4.14, -0.45], [4.24, 0.75], [4.4, 0.4], [4.65, 0.7], [5.4, 0.7]]
const MAUL_CURL_LEFT := [[0.0, 0.6], [0.4, 0.85], [1.15, 0.75], [1.45, -0.45], [1.7, -0.55], [1.86, -0.1], [2.0, 1.0], [2.4, 0.6]]
const MAUL_CURL_RIGHT := [[0.0, 0.6], [0.4, 0.85], [1.15, 0.75], [1.45, -0.45], [2.14, -0.55], [2.35, -0.1], [2.5, 1.0], [2.85, 0.6]]

## The leap, by seconds since it began: it sinks onto its haunches, holds its breath, is torn off the floor
## with the hind paws still pushing, lies stretched out in the air, throws the claws down, and lands on
## its hands first with the weight running into them. Hips are (0, up, back); paws x is out to their side.
const LEAP_HIPS := [[0.0, Vector3(0, 0.95, 0.45)], [0.14, Vector3(0, 0.76, 0.62)], [0.32, Vector3(0, 0.6, 0.8)], [0.4, Vector3(0, 0.64, 0.74)],
		[0.47, Vector3(0, 0.98, 0.3)], [0.58, Vector3(0, 1.36, 0.25)], [0.7, Vector3(0, 1.45, 0.3)], [0.82, Vector3(0, 1.18, 0.34)],
		[0.9, Vector3(0, 0.92, 0.36)], [1.0, Vector3(0, 0.62, 0.26)], [1.2, Vector3(0, 0.84, 0.48)], [1.42, Vector3(0, 0.92, 0.52)]]
const LEAP_LEAN := [[0.0, 1.2], [0.14, 1.38], [0.32, 1.62], [0.4, 1.5], [0.47, 0.95], [0.58, 1.2], [0.7, 1.48], [0.82, 1.74], [0.9, 1.72],
		[1.0, 1.46], [1.2, 1.3], [1.42, 1.32]]
const LEAP_WRING := [[0.0, 0.0], [0.4, 0.0], [0.56, 0.24], [0.68, 0.3], [0.82, -0.3], [0.95, -0.12], [1.2, 0.0]]
const LEAP_LEAD := [[0.0, Vector3(0.42, 0.17, -0.8)], [0.14, Vector3(0.4, 0.1, -0.72)], [0.4, Vector3(0.42, 0.1, -0.6)],
		[0.47, Vector3(0.46, 0.55, -0.72)], [0.56, Vector3(0.55, 1.3, -0.95)], [0.68, Vector3(0.5, 1.85, -1.25)], [0.8, Vector3(0.36, 1.2, -1.7)],
		[0.88, Vector3(0.32, 0.5, -1.5)], [0.95, Vector3(0.3, 0.1, -1.25)], [1.12, Vector3(0.36, 0.1, -1.08)], [1.26, Vector3(0.4, 0.24, -0.96)],
		[1.42, Vector3(0.42, 0.17, -0.86)]]
const LEAP_FOLLOW := [[0.0, Vector3(0.42, 0.17, -0.8)], [0.14, Vector3(0.44, 0.1, -0.62)], [0.42, Vector3(0.46, 0.1, -0.48)],
		[0.5, Vector3(0.42, 0.4, -0.7)], [0.6, Vector3(0.5, 0.95, -1.1)], [0.74, Vector3(0.62, 1.35, -1.2)], [0.85, Vector3(0.48, 0.7, -1.42)],
		[0.91, Vector3(0.36, 0.1, -1.05)], [1.2, Vector3(0.42, 0.1, -0.86)], [1.42, Vector3(0.42, 0.17, -0.86)]]
const LEAP_FOOT := [[0.0, Vector3(0.34, 0.09, 0.66)], [0.42, Vector3(0.34, 0.09, 0.72)], [0.47, Vector3(0.3, 0.14, 1.05)], [0.55, Vector3(0.24, 0.72, 1.5)],
		[0.66, Vector3(0.24, 1.3, 1.45)], [0.76, Vector3(0.32, 1.02, 1.0)], [0.86, Vector3(0.42, 0.5, 0.5)], [0.95, Vector3(0.44, 0.09, 0.02)],
		[1.12, Vector3(0.42, 0.09, 0.1)], [1.24, Vector3(0.38, 0.2, 0.4)], [1.36, Vector3(0.34, 0.09, 0.66)], [1.42, Vector3(0.34, 0.09, 0.66)]]
## Over what keeps the head level: up between the arms, on the prey.
const LEAP_NECK := [[0.0, 0.0], [0.3, 0.25], [0.5, 0.1], [0.66, 0.42], [0.84, 0.62], [0.95, 0.35], [1.42, 0.0]]
const LEAP_CURL := [[0.0, 0.1], [0.3, 0.45], [0.42, 0.2], [0.56, -0.5], [0.78, -0.6], [0.92, -0.2], [1.42, 0.0]]
const LEAP_JAW := [[0.0, 0.05], [0.3, 0.02], [0.44, 0.1], [0.6, 0.5], [0.84, 0.62], [0.93, 0.1], [1.42, 0.08]]

var _skeleton: Skeleton3D
var _frame: Node3D
var _to_skeleton := Transform3D.IDENTITY
var _turning := Basis.IDENTITY
var _bones: Dictionary = {}
var _snout := Vector3.ZERO
var _phase := 0.0
var _time := 0.0
var _fours := 0.0
var _gallop := 0.0
var _maul := 0.0
var _roar := 0.0
var _move := 0.0
var _gaze := Quaternion.IDENTITY


func _init(skeleton: Skeleton3D, frame: Node3D) -> void:
	_skeleton = skeleton
	_frame = frame
	for i in skeleton.get_bone_count():
		_bones[skeleton.get_bone_name(i)] = i
	_measure()
	# The head is aimed at by the middle of the muzzle, not by the back of the skull.
	var head: Transform3D = skeleton.get_bone_global_rest(_bones["head"])
	_snout = head.affine_inverse() * (head.origin + _to_skeleton.basis * Vector3(0.0, -0.07, -0.2))


func head_point() -> Vector3:
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(_bones["head"]) * _snout)


func pose(creature: HorrorCreature, delta: float) -> void:
	_time += delta
	_measure()
	var speed := creature.speed
	var climbing := creature.surface.y < 0.5
	var pounce := creature.pounce
	var low: bool = speed > 0.7 or climbing or pounce >= 0.0 or creature.mauling
	var loud := creature.roaring or creature.cry >= 0.0
	_fours = move_toward(_fours, 1.0 if low and not loud else 0.0, delta * 5.0)
	_gallop = lerpf(_gallop, clampf((speed - 4.5) / 2.0, 0.0, 1.0), 1.0 - exp(-8.0 * delta))
	_maul = lerpf(_maul, 1.0 if creature.mauling else 0.0, 1.0 - exp(-14.0 * delta))
	_roar = lerpf(_roar, 1.0 if loud else 0.0, 1.0 - exp(-(16.0 if creature.roaring else 7.0) * delta))
	_move = lerpf(_move, clampf(speed / 1.2, 0.0, 1.0), 1.0 - exp(-10.0 * delta))
	var length := lerpf(0.85, 1.6, _gallop)
	_phase = fposmod(_phase + delta * speed * DUTY / length, 1.0)

	var gather := 0.0
	var fly := 0.0
	var arc := 0.0
	var air := 0.0
	var land := 0.0
	if pounce >= 0.0:
		if pounce < HorrorCreature.WINDUP:
			# Down fast, then dead still: the held breath before it comes.
			gather = smoothstep(0.0, HorrorCreature.WINDUP * 0.65, pounce)
		elif pounce < HorrorCreature.WINDUP + HorrorCreature.FLIGHT:
			air = (pounce - HorrorCreature.WINDUP) / HorrorCreature.FLIGHT
			fly = smoothstep(0.0, 0.18, air)
			arc = sin(air * PI)
		else:
			var t := (pounce - HorrorCreature.WINDUP - HorrorCreature.FLIGHT) / HorrorCreature.LAND
			# Down at once, up slowly.
			land = smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.35, 1.0, t))
			fly = 1.0 - smoothstep(0.0, 0.3, t)
			air = 1.0

	# How much of the pose is the leap's: in quickly, out as it gets up.
	var leap := smoothstep(0.0, 0.1, pounce) * (1.0 - smoothstep(HorrorCreature.LEAP - 0.16, HorrorCreature.LEAP, pounce)) if pounce >= 0.0 else 0.0

	var breath := sin(_time * 3.1)
	var bite := pow(absf(sin(_time * 5.2)), 3.0) * _maul
	var shake := sin(_time * 23.0) * (0.4 + 0.6 * absf(sin(_time * 2.6))) * _maul
	if creature.steady:
		shake *= 0.2
	var wave := sin(_phase * TAU)
	var shiver := sin(_time * 47.0) * 0.012 * gather if pounce < HorrorCreature.WINDUP * 0.65 else 0.0
	var slam := creature.slam
	var turn_at := creature.beat if creature.beat >= 0.0 else fmod(_time, HorrorMoves.BEAT)
	var chew := smoothstep(0.45, 0.65, turn_at) * (1.0 - smoothstep(1.1, 1.25, turn_at)) * _maul
	var swipe := creature.swipe
	var striking := 0.0
	if swipe >= 0.0:
		striking = smoothstep(0.0, 0.09, swipe) * (1.0 - smoothstep(0.52, HorrorMoves.STRIKE, swipe))
	var arm := creature.swipe_hand

	# The trunk.
	var hips := Vector3(0.0, 1.13, 0.1).lerp(Vector3(0.0, 0.92, 0.52), _fours)
	var lean := lerpf(0.06, 1.34, _fours)
	hips.y += absf(wave) * lerpf(0.04, 0.12, _gallop) * _move * _fours + breath * 0.008
	lean += sin(_phase * TAU + 1.0) * 0.2 * _gallop * _move
	hips.y = lerpf(hips.y, 0.66, gather) + shiver
	hips.z += gather * 0.14
	lean = lerpf(lean, 1.3, gather)
	hips = hips.lerp(Vector3(0.0, 1.0 + arc * 0.35, 0.3), fly)
	lean = lerpf(lean, 1.36 - arc * 0.25, fly)
	hips.y -= land * 0.42
	lean += land * 0.22
	if leap > 0.0:
		hips = hips.lerp(HorrorMoves.along(LEAP_HIPS, pounce) + Vector3(0.0, shiver, 0.0), leap)
		lean = lerpf(lean, HorrorMoves.along(LEAP_LEAN, pounce), leap)
	hips = hips.lerp(Vector3(0.0, HorrorMoves.along(MAUL_HIGH, turn_at, HorrorMoves.BEAT),
			HorrorMoves.along(MAUL_BACK, turn_at, HorrorMoves.BEAT)), _maul)
	lean = lerpf(lean, HorrorMoves.along(MAUL_LEAN, turn_at, HorrorMoves.BEAT), _maul)
	# The strike comes from the whole body: coiled back, then thrown forward into it.
	if striking > 0.0:
		lean = lerpf(lean, HorrorMoves.along(STRIKE_LEAN, swipe), striking * (1.0 - _fours * 0.5))
		hips.z += HorrorMoves.along(STRIKE_STEP, swipe) * striking
		hips.y += HorrorMoves.along(STRIKE_DIP, swipe) * striking
	hips = hips.lerp(Vector3(0.0, 1.08, 0.2), _roar)
	lean = lerpf(lean, 0.45, _roar)
	hips = hips.lerp(Vector3(0.0, 0.98, 0.1), slam)
	lean = lerpf(lean, 0.85, slam)
	if creature.stunned:
		lean = 0.15 + sin(_time * 9.0) * 0.12

	_skeleton.reset_bone_poses()
	_place("hips", hips)
	_tip("hips", -lean * 0.6)
	_tip("spine", -lean * 0.22 + breath * 0.015 + wave * 0.1 * _gallop)
	var wring: float = HorrorMoves.along(MAUL_WRING, turn_at, HorrorMoves.BEAT) * _maul
	if striking > 0.0:
		wring += HorrorMoves.along(STRIKE_WRING, swipe) * arm * striking
	if leap > 0.0:
		wring += HorrorMoves.along(LEAP_WRING, pounce) * leap
	_tip("chest", -lean * 0.18 + breath * 0.02, wring)
	# The head stays level and on the prey however the trunk bends.
	var scan := (1.0 - _move) * (1.0 - _maul) * (1.0 - _roar)
	# On the move it cranes up to watch what it is after.
	var crane := _fours * (1.0 - _maul) * maxf((1.0 - fly) * (1.0 - gather), leap)
	var tremble := sin(_time * 47.0) * 0.04 * _roar
	_tip("neck", lean * 0.66 - gather * 0.2 + HorrorMoves.along(MAUL_NECK, turn_at, HorrorMoves.BEAT) * _maul + _roar * 0.2 + tremble + crane * 0.26
			+ (HorrorMoves.along(LEAP_NECK, pounce) * leap if leap > 0.0 else 0.0),
			shake * 0.3 + sin(_time * 0.55) * 0.3 * scan + sin(_time * 21.0) * 0.45 * chew)
	_tip("head", lean * 0.46 + fly * 0.1 - tremble + crane * 0.18, shake * 0.25 + sin(_time * 0.9) * 0.12 * scan,
			shake * 0.2 + maxf(sin(_time * 0.37), 0.0) * 0.35 * scan)
	_tip("jaw", -(0.03 + maxf(breath, 0.0) * 0.06 + gather * 0.12 + fly * 0.2 + _roar * 0.34
			+ HorrorMoves.along(MAUL_JAW, turn_at, HorrorMoves.BEAT) * _maul + slam * 0.4 + striking * 0.25
			+ (HorrorMoves.along(LEAP_JAW, pounce) * leap if leap > 0.0 else 0.0)))

	if creature.clips_rule() < 0.01:
		_watch(creature, delta)

	for paw: String in TROT:
		var hand: bool = paw.begins_with("hand")
		var side := -1.0 if paw.ends_with("L") else 1.0
		var offset := lerp_angle(TROT[paw] * TAU, GALLOP[paw] * TAU, _gallop) / TAU
		var u := fposmod(_phase + offset, 1.0)
		var travel := 0.0
		var lift := 0.0
		if u < DUTY:
			travel = -0.5 + u / DUTY
		else:
			var w := (u - DUTY) / (1.0 - DUTY)
			travel = 0.5 - smoothstep(0.0, 1.0, w)
			lift = sin(w * PI) * lerpf(0.22, 0.5, _gallop)
		travel *= length * _move * _fours
		lift *= _move * _fours
		if hand:
			var at := Vector3(side * 0.62, 0.82 + breath * 0.02, -0.12).lerp(Vector3(side * 0.42, 0.17, -0.86), _fours)
			at += Vector3(0.0, lift, travel)
			at = at.lerp(Vector3(side * 0.36, 0.55, -0.7), gather * 0.3)
			# One claw leads and strikes, the other follows; both come down to take the weight.
			var lead := 1.0 if side > 0.0 else 0.0
			# Ahead at the height of a face, close together: it is coming for one thing.
			var reach := Vector3(side * 0.24, 1.0 + lead * 0.14, -1.3 - lead * 0.35)
			reach = reach.lerp(Vector3(side * 0.32, 0.55 + lead * 0.2, -1.4), smoothstep(0.7, 1.0, air))
			at = at.lerp(reach, fly)
			if leap > 0.0:
				var thrown: Vector3 = HorrorMoves.along(LEAP_LEAD if side > 0.0 else LEAP_FOLLOW, pounce)
				at = at.lerp(Vector3(thrown.x * side, thrown.y, thrown.z), leap)
			# Over the prey: pin, bite, rear up, one claw and then the other.
			var torn: Vector3 = HorrorMoves.along(MAUL_LEFT if side < 0.0 else MAUL_RIGHT, turn_at, HorrorMoves.BEAT)
			at = at.lerp(Vector3(torn.x * side, torn.y, torn.z), _maul)
			if side == arm and striking > 0.0:
				var through: Vector3 = HorrorMoves.along(STRIKE_HAND, swipe)
				at = at.lerp(Vector3(through.x * side, through.y, through.z), striking)
			at = at.lerp(Vector3(side * 1.0, 1.15 + sin(_time * 29.0 + side) * 0.04, -0.6), _roar)
			at = at.lerp(Vector3(side * 0.6, 1.2, -0.95), slam)
			var suffix := "_L" if side < 0.0 else "_R"
			_reach("upper_arm" + suffix, "forearm" + suffix, "hand" + suffix, at, Vector3(side * 0.9, 0.35, 0.8))
			# The claws point down when it walks on them, ahead when it strikes.
			var way := Vector3(side * 0.1, -1.0, -0.25).lerp(Vector3(0.0, -0.45, -1.0), _fours)
			way = way.lerp(Vector3(-side * 0.1, 0.25, -1.0), maxf(maxf(fly * (1.0 - smoothstep(0.86, 0.93, pounce)), _roar), slam))
			_point("hand" + suffix, way)
			# Fingers: never still. Splayed to strike, shut to grip.
			var curl := 0.32 + sin(_time * 1.3 + side * 2.0) * 0.14
			var spread := 0.15
			curl = lerpf(curl, lerpf(-0.15, 0.55, clampf(lift * 4.0, 0.0, 1.0)), _fours)
			curl = lerpf(curl, 0.95, gather)
			curl = lerpf(curl, -0.45, maxf(fly, _roar))
			spread = lerpf(spread, 1.0, maxf(fly, _roar))
			if leap > 0.0:
				curl = lerpf(curl, HorrorMoves.along(LEAP_CURL, pounce), leap)
				spread = lerpf(spread, 0.9, leap)
			var grip: float = HorrorMoves.along(MAUL_CURL_LEFT if side < 0.0 else MAUL_CURL_RIGHT, turn_at, HorrorMoves.BEAT)
			if creature.scene >= 0.0:
				grip = HorrorMoves.along(SCENE_CURL_LEFT if side < 0.0 else SCENE_CURL_RIGHT, creature.scene)
				spread = 0.7
			curl = lerpf(curl, grip, _maul)
			if side == arm and striking > 0.0:
				curl = lerpf(curl, HorrorMoves.along(STRIKE_CURL, swipe), striking)
				spread = lerpf(spread, 1.0, striking)
			HorrorMoves.fingers(_skeleton, suffix, curl, spread, _time + side)
		else:
			var at := Vector3(side * 0.3, 0.09, 0.14).lerp(Vector3(side * 0.34, 0.09, 0.66), _fours)
			at += Vector3(0.0, lift, travel)
			# Stretched out from the push, folded at the top, swung under for the landing.
			var push := Vector3(side * 0.3, 0.25, 1.3)
			var folded := Vector3(side * 0.42, 0.75, 0.55)
			var trail := push.lerp(folded, smoothstep(0.15, 0.55, air)).lerp(
					Vector3(side * 0.38, 0.12, 0.35), smoothstep(0.65, 1.0, air))
			at = at.lerp(trail, fly)
			if leap > 0.0:
				# One hind paw a little after the other.
				var pushed: Vector3 = HorrorMoves.along(LEAP_FOOT, pounce - (0.03 if side > 0.0 else 0.0))
				at = at.lerp(Vector3(pushed.x * side, pushed.y, pushed.z), leap)
			var suffix := "_L" if side < 0.0 else "_R"
			var stretched := fly * (1.0 - smoothstep(0.5, 0.8, air))
			var hock := at + Vector3(0.0, 0.36, 0.27).lerp(Vector3(0.0, 0.1, -0.42), stretched)
			_reach("thigh" + suffix, "shin" + suffix, "foot" + suffix, hock, Vector3(side * 0.25, 0.0, -1.0))
			_point("foot" + suffix, at - hock)
			_point("toe" + suffix, Vector3(0.0, -0.25, -1.0).lerp(Vector3(0.0, -0.4, 1.0), stretched))


## 0 before `from`, 1 between `full` and `drop`, 0 again after `to`.
static func _window(at: float, from: float, full: float, drop: float, to: float) -> float:
	return smoothstep(from, full, at) * (1.0 - smoothstep(drop, to, at))


## Turns the head to the one it watches, and keeps it upright in the world however the body hangs:
## on a wall it cranes sideways, under the ceiling it twists all the way round.
func _watch(creature: HorrorCreature, delta: float) -> void:
	var index: int = _bones["head"]
	var rest := _skeleton.get_bone_global_rest(index).basis.orthonormalized()
	var bent := _global(index) * rest.inverse()
	var ahead := (bent * (_turning * Vector3.FORWARD)).normalized()
	var top := (bent * (_turning * Vector3.UP)).normalized()
	var on_wall := creature.surface.y < 0.5
	var busy := creature.mauling or creature.slam > 0.0 or creature.pounce >= 0.0
	var wanted := Quaternion.IDENTITY
	if not busy and (on_wall or creature.look.is_finite()):
		var to := ahead
		if creature.look.is_finite():
			var head := _skeleton.global_transform * _skeleton.get_bone_global_pose(index).origin
			to = (_skeleton.global_transform.basis.inverse() * (creature.look - head)).normalized()
			# The neck only goes so far.
			var far := ahead.angle_to(to)
			if far > 1.9:
				to = ahead.slerp(to, 1.9 / far)
		var up := top
		if on_wall:
			up = (_skeleton.global_transform.basis.inverse() * Vector3.UP).normalized()
		up = up - to * up.dot(to)
		if up.length() > 0.05:
			var now := Basis(ahead.cross(top).normalized(), top, -ahead).orthonormalized()
			var then := Basis(to.cross(up.normalized()).normalized(), up.normalized(), -to).orthonormalized()
			wanted = (then * now.inverse()).get_rotation_quaternion()
	_gaze = _gaze.slerp(wanted, 1.0 - exp(-7.0 * delta))
	var neck: int = _bones["neck"]
	_set_global(neck, Basis(Quaternion.IDENTITY.slerp(_gaze, 0.45)) * _global(neck))
	_set_global(index, Basis(_gaze) * bent * rest)


func _measure() -> void:
	_to_skeleton = _skeleton.global_transform.affine_inverse() * _frame.global_transform
	_turning = _to_skeleton.basis.orthonormalized()


## Puts the root bone at a place of the frame.
func _place(bone: String, at: Vector3) -> void:
	_skeleton.set_bone_pose_position(_bones[bone], _to_skeleton * at)


func _global(index: int) -> Basis:
	return _skeleton.get_bone_global_pose(index).basis.orthonormalized()


func _set_global(index: int, basis: Basis) -> void:
	var parent := _skeleton.get_bone_parent(index)
	var above := _global(parent) if parent >= 0 else Basis.IDENTITY
	_skeleton.set_bone_pose_rotation(index, (above.inverse() * basis).orthonormalized().get_rotation_quaternion())


## Turns a bone from where it is, around the axes of the frame: `up` raises the nose end.
func _tip(bone: String, up: float, yaw := 0.0, roll := 0.0) -> void:
	var index: int = _bones[bone]
	var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, up) * Basis(Vector3.BACK, roll)
	_set_global(index, _turning * turn * _turning.inverse() * _global(index))


## Two bones bent so that `end` reaches `target`, the joint between them leaning towards `pole`.
func _reach(upper: String, lower: String, end: String, target: Vector3, pole: Vector3) -> void:
	var first: int = _bones[upper]
	var second: int = _bones[lower]
	var tip: int = _bones[end]
	var root := _skeleton.get_bone_global_pose(first).origin
	var one := root.distance_to(_skeleton.get_bone_global_pose(second).origin)
	var two := _skeleton.get_bone_global_pose(second).origin.distance_to(_skeleton.get_bone_global_pose(tip).origin)
	var to := _to_skeleton * target - root
	var far := clampf(to.length(), absf(one - two) + 0.001, one + two - 0.001)
	var way := to.normalized()
	var lean := _turning * pole
	var side := (lean - way * lean.dot(way)).normalized()
	var cosine := clampf((one * one + far * far - two * two) / (2.0 * one * far), -1.0, 1.0)
	var joint := root + (way * cosine + side * sqrt(1.0 - cosine * cosine)) * one
	_aim(first, second, joint)
	_aim(second, tip, root + way * far)


## Swings a bone so that its child lands towards `target` (a skeleton space point).
func _aim(index: int, child: int, target: Vector3) -> void:
	var origin := _skeleton.get_bone_global_pose(index).origin
	var from := (_skeleton.get_bone_global_pose(child).origin - origin).normalized()
	var to := (target - origin).normalized()
	_set_global(index, Basis(Quaternion(from, to)) * _global(index))


## Aims a bone without a measured child: its rest points from its own joint to the next one.
func _point(bone: String, way: Vector3) -> void:
	var index: int = _bones[bone]
	var children := _skeleton.get_bone_children(index)
	var rest := _skeleton.get_bone_global_rest(index)
	# The last bones of a limb have no child: they carry on from their parent.
	var along: Vector3 = _skeleton.get_bone_global_rest(children[0]).origin - rest.origin if not children.is_empty() \
			else rest.origin - _skeleton.get_bone_global_rest(_skeleton.get_bone_parent(index)).origin
	var now := (_global(index) * rest.basis.orthonormalized().inverse()) * along.normalized()
	var to := (_turning * way).normalized()
	_set_global(index, Basis(Quaternion(now.normalized(), to)) * _global(index))
