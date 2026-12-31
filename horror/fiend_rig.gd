class_name HorrorFiendRig
extends HorrorWolfRig
## Moves the two monsters that stand upright: the witch, who has no legs but a robe that trails after
## her, and the mimic once its skin has split. On walls, in a leap and over a prey both go down on
## their hands like spiders; on the floor Mixamo's clips take over where there are any.

const CLIMB_LENGTH := 1.1
## The fingers in the scene of a catch, by kind and hand: [left, right].
const SCENE_CURL := {
	HorrorRules.Kind.WITCH: [
		[[0.0, 0.25], [1.5, 0.1], [2.0, 0.22], [2.7, 0.3], [3.0, 0.1], [3.1, -0.5], [3.6, -0.4], [3.92, 0.1], [4.1, 0.3], [4.32, -0.5], [4.42, -0.2], [4.5, 0.8], [4.62, 0.1],
			[4.8, 0.35], [5.4, 0.45]],
		[[0.0, 0.3], [0.1, 0.85], [0.8, 0.85], [1.05, 1.0], [3.0, 0.95], [3.1, 1.1], [3.95, 1.0], [5.4, 1.0]]],
	HorrorRules.Kind.MIMIC: [
		[[0.0, -0.2], [0.35, 0.45], [1.5, 0.45], [1.62, 0.95], [2.05, 0.8], [2.25, 0.75], [4.12, 0.8], [4.2, 0.5], [4.7, 0.7], [5.4, 0.75]],
		[[0.0, -0.2], [0.35, 0.45], [1.5, 0.45], [1.62, 0.95], [2.05, 0.6], [2.25, 0.55], [4.12, 0.6], [4.6, 0.5], [5.4, 0.6]]],
}

var _crawl := 0.0
var _legs := false
var _hip := Vector3.ZERO
var _arm := 1.0
var _ankle := 0.1
var _sway := Vector3.ZERO


func _init(skeleton: Skeleton3D, frame: Node3D) -> void:
	super(skeleton, frame)
	_legs = _bones.has("thigh_L")
	var back := _to_skeleton.affine_inverse()
	var spot := func(bone: String) -> Vector3: return back * skeleton.get_bone_global_rest(_bones[bone]).origin
	_hip = spot.call("hips")
	_arm = spot.call("upper_arm_L").distance_to(spot.call("forearm_L")) + spot.call("forearm_L").distance_to(spot.call("hand_L"))
	if _legs:
		_ankle = spot.call("foot_L").y
	# The face, not the back of the skull.
	var head: Transform3D = skeleton.get_bone_global_rest(_bones["head"])
	_snout = head.affine_inverse() * (head.origin + _to_skeleton.basis * Vector3(0.0, 0.13, -0.13))


func pose(creature: HorrorCreature, delta: float) -> void:
	_time += delta
	_measure()
	var speed := creature.speed
	var climbing := creature.surface.y < 0.5
	var pounce := creature.pounce
	var loud := creature.roaring or creature.cry >= 0.0
	_crawl = move_toward(_crawl, 1.0 if climbing or creature.mauling and not loud else 0.0, delta * 5.0)
	_maul = lerpf(_maul, 1.0 if creature.mauling else 0.0, 1.0 - exp(-14.0 * delta))
	_roar = lerpf(_roar, 1.0 if loud else 0.0, 1.0 - exp(-(16.0 if creature.roaring else 7.0) * delta))
	_move = lerpf(_move, clampf(speed / 1.2, 0.0, 1.0), 1.0 - exp(-10.0 * delta))
	var rush := clampf(speed / 7.0, 0.0, 1.0)
	_phase = fposmod(_phase + delta * speed * DUTY / CLIMB_LENGTH, 1.0)

	var gather := 0.0
	var fly := 0.0
	if pounce >= 0.0:
		var flown := HorrorCreature.WINDUP + HorrorCreature.FLIGHT
		gather = smoothstep(0.0, HorrorCreature.WINDUP * 0.65, pounce) * (1.0 - smoothstep(HorrorCreature.WINDUP, HorrorCreature.WINDUP + 0.08, pounce))
		fly = smoothstep(HorrorCreature.WINDUP, HorrorCreature.WINDUP + 0.08, pounce) * (1.0 - smoothstep(flown, flown + 0.15, pounce))
	var breath := sin(_time * 2.3)
	var slam := creature.slam
	var turn_at := creature.beat if creature.beat >= 0.0 else fmod(_time, HorrorMoves.BEAT)
	var swipe := creature.swipe
	var striking := 0.0
	if swipe >= 0.0:
		striking = smoothstep(0.0, 0.09, swipe) * (1.0 - smoothstep(0.52, HorrorMoves.STRIKE, swipe))
	var arm := creature.swipe_hand
	var reaching := creature.reach_out
	var low := maxf(_crawl, fly)

	# The trunk. The witch hangs in the air and leans into her way; the mimic lurches on its legs.
	var hips := _hip + Vector3(0.0, sin(_time * 1.7) * 0.035 if not _legs else absf(sin(_phase * TAU)) * 0.05 * _move, 0.0)
	var lean := lerpf(0.1, 0.5 if not _legs else 0.4, rush) + breath * 0.012
	hips.y -= gather * _hip.y * 0.35
	lean = lerpf(lean, 1.05, gather)
	hips = hips.lerp(Vector3(sin(_phase * TAU) * 0.05 * _move, 0.42, 0.3), low * (1.0 - _maul))
	lean = lerpf(lean, 1.42, low * (1.0 - _maul))
	hips = hips.lerp(Vector3(0.0, HorrorMoves.along(MAUL_HIGH, turn_at, HorrorMoves.BEAT) * 0.8,
			HorrorMoves.along(MAUL_BACK, turn_at, HorrorMoves.BEAT) + 0.12), _maul)
	lean = lerpf(lean, HorrorMoves.along(MAUL_LEAN, turn_at, HorrorMoves.BEAT), _maul)
	if striking > 0.0:
		lean = lerpf(lean, HorrorMoves.along(STRIKE_LEAN, swipe), striking * (1.0 - _crawl * 0.7))
		hips.z += HorrorMoves.along(STRIKE_STEP, swipe) * striking
	lean = lerpf(lean, 0.3, reaching)
	hips = hips.lerp(_hip, maxf(_roar, slam))
	lean = lerpf(lean, -0.12, _roar)
	lean = lerpf(lean, 0.6, slam)
	if creature.stunned:
		lean = 0.25 + sin(_time * 9.0) * 0.16

	_skeleton.reset_bone_poses()
	_place("hips", hips)
	_tip("hips", -lean * 0.6, 0.0, sin(_phase * TAU) * 0.12 * low * _move)
	_tip("spine", -lean * 0.22 + breath * 0.02)
	var wring: float = HorrorMoves.along(MAUL_WRING, turn_at, HorrorMoves.BEAT) * _maul
	if striking > 0.0:
		wring += HorrorMoves.along(STRIKE_WRING, swipe) * arm * striking
	# The shoulder drops out of its socket before the arm goes.
	_tip("chest", -lean * 0.18, wring + 0.35 * reaching, -0.32 * reaching)
	# The head jerks from one angle to the next instead of turning.
	var step := floorf(_time * 1.3)
	var jerk := smoothstep(0.0, 0.12, fposmod(_time * 1.3, 1.0))
	var from := sin((step - 1.0) * 12.9898) * 0.5
	var crook := lerpf(from, sin(step * 12.9898) * 0.5, jerk) * (1.0 - _maul) * (1.0 - slam)
	crook = lerpf(crook, 1.0 + sin(_time * 47.0) * 0.06, reaching)
	var tremble := sin(_time * 53.0) * 0.05 * maxf(_roar, gather)
	_tip("neck", lean * 0.62 + _roar * 0.3 + tremble + HorrorMoves.along(MAUL_NECK, turn_at, HorrorMoves.BEAT) * 0.6 * _maul, 0.0, crook * 0.5)
	_tip("head", lean * 0.4 + _roar * 0.2 - tremble, sin(_time * 21.0) * 0.2 * _maul * (0.0 if creature.steady else 1.0), crook * 0.6)
	if creature.clips_rule() < 0.01:
		_watch(creature, delta)

	for side: float in [-1.0, 1.0]:
		var suffix := "_L" if side < 0.0 else "_R"
		_move_arm(creature, side, suffix, {"low": low, "fly": fly, "gather": gather, "rush": rush, "breath": breath,
				"turn_at": turn_at, "striking": striking if side == arm else 0.0, "slam": slam})
		if _legs:
			_move_leg(side, suffix, low, fly, gather)
	if not _legs:
		_move_robe(creature, delta, low, rush)


func _stride_of(offset: float) -> Vector2:
	var u := fposmod(_phase + offset, 1.0)
	if u < DUTY:
		return Vector2(0.0, -0.5 + u / DUTY) * _move
	var w := (u - DUTY) / (1.0 - DUTY)
	return Vector2(sin(w * PI) * 0.22, 0.5 - smoothstep(0.0, 1.0, w)) * _move


func _move_arm(creature: HorrorCreature, side: float, suffix: String, now: Dictionary) -> void:
	var trot := _stride_of(TROT["hand" + suffix])
	# Arms held before the body, hands hanging from the wrists.
	var at := Vector3(side * 0.34, _hip.y + 0.12 + now.breath * 0.02, -_arm * 0.55)
	at += Vector3(0.0, trot.x * 0.4, trot.y * 0.25) if _legs else Vector3(0.0, 0.28, -0.12) * now.rush
	at = at.lerp(Vector3(side * 0.62, 0.95, 0.25), now.gather)
	at = at.lerp(Vector3(side * 0.44, 0.1 + trot.x, -_arm * 0.95 + trot.y * CLIMB_LENGTH * 0.6), now.low)
	at = at.lerp(Vector3(side * 0.26, 0.75, -_arm * 1.7), now.fly)
	var torn: Vector3 = HorrorMoves.along(MAUL_LEFT if side < 0.0 else MAUL_RIGHT, now.turn_at, HorrorMoves.BEAT)
	at = at.lerp(Vector3(torn.x * side, torn.y, torn.z), _maul)
	if now.striking > 0.0:
		var through: Vector3 = HorrorMoves.along(STRIKE_HAND, creature.swipe)
		at = at.lerp(Vector3(through.x * side, through.y, through.z), now.striking)
	at = at.lerp(Vector3(side * 1.0, 1.35 + sin(_time * 29.0 + side) * 0.04, -0.35), _roar)
	at = at.lerp(Vector3(side * 0.5, 1.35, -0.7), now.slam)
	_reach("upper_arm" + suffix, "forearm" + suffix, "hand" + suffix, at, Vector3(side * 0.9, 0.5 * now.low - 0.2, 0.6))
	var way := Vector3(side * 0.05, -1.0, -0.35).lerp(Vector3(side * 0.15, -0.35, -1.0), now.low)
	way = way.lerp(Vector3(-side * 0.1, 0.35, -1.0), maxf(maxf(now.fly, _roar), now.slam))
	_point("hand" + suffix, way)
	# Each finger keeps its own slow time.
	var curl := 0.35 + sin(_time * 1.1 + side * 2.0) * 0.22
	var spread := 0.3
	curl = lerpf(curl, 0.1, now.low)
	curl = lerpf(curl, -0.45, maxf(now.fly, _roar))
	spread = lerpf(spread, 1.0, maxf(maxf(now.fly, _roar), now.low))
	curl = lerpf(curl, HorrorMoves.along(MAUL_CURL_LEFT if side < 0.0 else MAUL_CURL_RIGHT, now.turn_at, HorrorMoves.BEAT), _maul)
	if now.striking > 0.0:
		curl = lerpf(curl, HorrorMoves.along(STRIKE_CURL, creature.swipe), now.striking)
		spread = lerpf(spread, 1.0, now.striking)
	if side > 0.0 and creature.reach_out > 0.0:
		curl = lerpf(curl, 0.9 if creature.reach_holds else -0.3, creature.reach_out)
		spread = 1.0
	if creature.scene >= 0.0:
		curl = HorrorMoves.along(SCENE_CURL[creature.kind][0 if side < 0.0 else 1], creature.scene)
		spread = 0.6
	HorrorMoves.fingers(_skeleton, suffix, curl, spread, _time + side, 0.14)


func _move_leg(side: float, suffix: String, low: float, fly: float, gather: float) -> void:
	var trot := _stride_of(TROT["foot" + suffix])
	var at := Vector3(side * 0.17, _ankle + trot.x, 0.03 + trot.y * 0.7)
	at.x += side * 0.1 * gather
	# Knees out to the sides, like a spider.
	at = at.lerp(Vector3(side * 0.46, 0.1 + trot.x, 0.62 + trot.y * CLIMB_LENGTH * 0.6), low)
	at = at.lerp(Vector3(side * 0.2, 0.35, 1.05), fly)
	_reach("thigh" + suffix, "shin" + suffix, "foot" + suffix, at, Vector3(side * (0.15 + low * 1.2), low * 0.8, -1.0 + low * 0.7))
	_point("foot" + suffix, Vector3(side * 0.1, -0.4, -1.0).lerp(Vector3(side * 0.4, -0.3, 0.8), low))


## Cloth: every part follows a little later than the one above it.
func _move_robe(creature: HorrorCreature, delta: float, low: float, rush: float) -> void:
	var under := creature.surface.y < -0.5
	# Flat along a wall behind her; from the ceiling it hangs down.
	var flat := Vector3(0.0, 0.8, 0.75) if under else Vector3(0.0, -0.12, 1.0)
	var goal := Vector3(0.0, -1.0, rush * 0.75).lerp(flat, low).normalized()
	_sway = _sway.lerp(goal, 1.0 - exp(-6.0 * delta))
	for i in 3:
		var wave := Vector3(sin(_time * 1.9 - i * 0.9), 0.0, cos(_time * 1.4 - i * 0.8)) * (0.05 + 0.06 * i) * (1.0 + rush)
		_point("robe%d" % (i + 1), _sway + Vector3(0.0, 0.0, rush * 0.2 * i * (1.0 - low)) + wave)


## The right arm held out towards a place in the world. Once the long arm grows out of its wrist,
## the hand that belongs there is out at the far end.
func stretch(target: Vector3, out: float, broken: bool) -> void:
	if out <= 0.0 or not _bones.has("fore2_R"):
		return
	var goal: Vector3 = _skeleton.global_transform.affine_inverse() * target
	_aim(_bones["upper_arm_R"], _bones["forearm_R"], goal)
	_aim(_bones["forearm_R"], _bones["hand_R"], goal)
	if broken:
		_skeleton.set_bone_pose_scale(_bones["hand_R"], Vector3.ONE * 0.001)
