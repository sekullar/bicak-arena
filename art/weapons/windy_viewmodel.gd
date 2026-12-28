extends ViewmodelBase
## Windy first-person viewmodel: twin gloved hands + floating glowing throwing blades.

const QUICK_IMPACT := 0.06
const QUICK_DURATION := 0.50
const HEAVY_IMPACT := 0.22
const HEAVY_DURATION := 0.90

## Beats for the post-cut throw-and-catch flourish: leave fist, hang on finger, flip, catch, done.
const THROWN := 0.165
const RINGED := 0.315
const FLIPPED := 0.435
const CAUGHT := 0.575
const OVER := 0.74
const FAR := 100.0
## Seconds from click until the knife is thrown. Before that another click still comes in time.
const WAIT := 0.46
## Seconds in which the hand leaves its cut for the flourish, and in which a broken-off flourish comes home.
const LEAVE := Vector2(0.26, 0.42)
const HOME := 0.17
## Angle on the ring as the finger catches it, see HandAct.on_ring.
const RING_START := -0.9
const RING_TURN := TAU + 1.5
const FLOURISH_STRETCH := 2.2
const FLOURISH_HEIGHT := 1.0

## CSS cubic-bezier(x1, y1, x2, y2) easing curves for hand and knife motions.
const EASE_IN_OUT := Vector4(0.45, 0.0, 0.55, 1.0)
const EASE_SNAP := Vector4(0.48, 0.0, 0.32, 1.0)
const EASE_CATCH_IN := Vector4(0.32, 0.0, 0.36, 1.0)
const EASE_SETTLE_BACK := Vector4(0.38, 0.0, 0.32, 1.85)
const THROW_UP := Vector4(0.22, 0.80, 0.42, 1.0)
const THROW_DOWN := Vector4(0.58, 0.0, 0.78, 0.20)
const RING_EASE := Vector4(0.25, 0.58, 0.45, 0.96)

var _left_root: Node3D
var _right_root: Node3D
var _left_arm: Arm
var _right_arm: Arm
var _left_hand: ViewHand
var _right_hand: ViewHand
var _left_blade: Node3D
var _right_blade: Node3D
var _own_time: Array[float] = [FAR, FAR]
var _own_cut: Array[int] = [0, 0]
var _own_hit: Array[bool] = [false, false]
var _home_time: Array[float] = [FAR, FAR]
var _hand_from: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var _knife_from: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var _knife_now: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]


func _get_attack_duration(heavy: bool) -> float:
	return HEAVY_DURATION if heavy else QUICK_DURATION


func _get_equip_duration() -> float:
	return 0.55


func _get_inspect_duration() -> float:
	return 3.7


func _build_viewmodel(rig_root: Node3D) -> void:
	var teal := _register_material(ToonMaterial.create(Color(0.14, 0.84, 0.78), 0.007, 0.0, 0.22, Color.BLACK, 0.0, 0.0))
	ToonMaterial.dress(teal, ToonMaterial.Kind.WOOL)
	var white := _register_material(ToonMaterial.create(Color(0.95, 0.97, 0.99), 0.007, 0.0, 0.22, Color.BLACK, 0.0, 0.0))
	ToonMaterial.dress(white, ToonMaterial.Kind.LINEN)
	var yellow := _register_material(ToonMaterial.create(Color(1.0, 0.82, 0.14), 0.006, 0.06, 0.22, Color.BLACK, 0.0, 0.0))
	var dark := _register_material(ToonMaterial.create(Color(0.16, 0.20, 0.28), 0.006, 0.0, 0.20, Color.BLACK, 0.0, 0.0))
	ToonMaterial.dress(dark, ToonMaterial.Kind.HIDE)

	_trail_color = Color(0.55, 1.0, 0.95)
	_left_root = _build_knife(-1.0)
	_right_root = _build_knife(1.0)
	rig_root.add_child(_left_root)
	rig_root.add_child(_right_root)
	_left_hand = _build_hand(rig_root, -1.0, white, yellow, dark)
	_right_hand = _build_hand(rig_root, 1.0, white, yellow, dark)
	_left_arm = _build_arm(rig_root, teal, white, yellow, dark)
	_right_arm = _build_arm(rig_root, teal, white, yellow, dark)


func _build_arm(rig_root: Node3D, teal: Material, white: Material, yellow: Material, dark: Material) -> Arm:
	var arm := Arm.new()
	arm.forearm_length = 0.38
	arm.upper_length = 0.42
	rig_root.add_child(arm.forearm)
	rig_root.add_child(arm.upper)
	var turn := Vector3(90.0, 0.0, 0.0)
	_add_part(arm.forearm, ToonMesh.lathe(PackedVector2Array([
		Vector2(0.040, -0.02), Vector2(0.046, 0.06), Vector2(0.060, 0.20), Vector2(0.056, 0.38),
	]), 14), teal, "Forearm", Vector3.ZERO, turn)
	_add_part(arm.forearm, ToonMesh.lathe(PackedVector2Array([
		Vector2(0.050, 0.10), Vector2(0.062, 0.12), Vector2(0.069, 0.22), Vector2(0.060, 0.24),
	]), 14), white, "Guard", Vector3.ZERO, turn)
	for band: float in [0.075, 0.265]:
		_add_part(arm.forearm, ToonMesh.lathe(PackedVector2Array([
			Vector2(0.054, band - 0.010), Vector2(0.064, band), Vector2(0.054, band + 0.010),
		]), 14), yellow if band < 0.1 else dark, "Band", Vector3.ZERO, turn)
	_add_part(arm.upper, ToonMesh.lathe(PackedVector2Array([
		Vector2(0.040, -0.03), Vector2(0.056, 0.01), Vector2(0.066, 0.16), Vector2(0.072, 0.34), Vector2(0.070, 0.60),
	]), 14), white, "UpperArm", Vector3.ZERO, turn)
	return arm


func _build_hand(rig_root: Node3D, side: float, white: Material, yellow: Material, dark: Material) -> ViewHand:
	var hand := ViewHand.new()
	rig_root.add_child(hand)
	hand.build(side, _add_part, white, white, dark)
	_add_part(hand.palm, ToonMesh.beveled_box(Vector3(0.076, 0.014, 0.046), 0.010), dark, "KnucklePad", Vector3(0.0, 0.017, -0.014))
	_add_part(hand.palm, ToonMesh.lathe(PackedVector2Array([
		Vector2(0.040, -0.020), Vector2(0.046, 0.000), Vector2(0.042, 0.022),
	]), 14), yellow, "WristCuff", Vector3(0.0, 0.0, 0.064), Vector3(90.0, 0.0, 0.0))
	return hand


func _build_knife(side: float) -> Node3D:
	var root := Node3D.new()
	root.name = "LeftSide" if side < 0.0 else "RightSide"

	# Floating razor throwing-knife hovering dynamically above/beside the gloved hand.
	var blade_pivot := Node3D.new()
	blade_pivot.name = "BladePivot"
	blade_pivot.position = Vector3(-side * 0.018, 0.065, -0.10)
	root.add_child(blade_pivot)

	var blade := WeaponBuilder.build_windy_blade(_materials, _meshes, 0.45, 0.0)
	blade.scale = Vector3.ONE * 0.92
	_disable_shadows_recursive(blade)
	blade_pivot.add_child(blade)

	if side < 0.0:
		_left_blade = blade_pivot
	else:
		_right_blade = blade_pivot
	return root


func _get_impact_time(heavy: bool) -> float:
	return HEAVY_IMPACT if heavy else QUICK_IMPACT


## Hand position and rotation during a slash; `side` is 1 for the right hand.
func _hand_pose(side: float, time: float) -> Array[Vector3]:
	var rest := [Vector3(0.34, -0.27, -0.45), Vector3(0.14, 0.34, 0.28)]
	var keys: Array
	if _attack_heavy:
		var contact := [HEAVY_IMPACT, Vector3(0.14, -0.12, -0.44), Vector3(0.05, 0.55, 0.75)]
		if time <= HEAVY_IMPACT:
			keys = [
				[0.0, rest[0], rest[1], HOLD],
				[0.155, Vector3(0.52, 0.08, -0.30), Vector3(0.50, -0.55, -0.35), HOLD],
				contact,
			]
		elif _connected:
			keys = [
				contact,
				[0.31, Vector3(0.40, 0.00, -0.38), Vector3(0.40, -0.05, 0.10)],
				[0.42, Vector3(0.44, -0.04, -0.40), Vector3(0.42, -0.10, 0.05), HOLD],
				[HEAVY_DURATION, rest[0], rest[1], HOLD],
			]
		else:
			keys = [
				contact,
				[0.29, Vector3(-0.22, -0.30, -0.42), Vector3(-0.35, 1.25, 1.25)],
				[0.40, Vector3(-0.28, -0.36, -0.40), Vector3(-0.45, 1.40, 1.35), HOLD],
				[HEAVY_DURATION, rest[0], rest[1], HOLD],
			]
	else:
		var cut := dagger_cut(_cut / 2 % 2 == 1, _connected, QUICK_IMPACT, QUICK_DURATION,
				[rest[0], rest[1], Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)], time)
		cut[0].x *= side
		cut[1].y *= side
		cut[1].z *= side
		return _vary_cut(cut, side, time, [0.0, 0.16, -0.20])
	var pose := _swing_pose(keys, time)
	pose[0].x *= side
	pose[1].y *= side
	pose[1].z *= side
	if not _connected:
		# While the arms are crossed, one passes over the other instead of through it.
		var apart := smoothstep(HEAVY_IMPACT - 0.05, HEAVY_IMPACT + 0.05, time) * (1.0 - smoothstep(0.45, 0.70, time))
		pose[0] += Vector3(0.0, 0.095, 0.055) * side * apart
	return pose


## The hand that does not cut swings back for balance.
func _balance_pose(side: float, time: float) -> Array[Vector3]:
	var pose := sample_keys([
		[0.0, Vector3(0.34, -0.27, -0.45), Vector3(0.14, 0.34, 0.28), HOLD],
		[0.09, Vector3(0.46, -0.34, -0.34), Vector3(0.05, 0.05, -0.25), HOLD],
		[QUICK_DURATION, Vector3(0.34, -0.27, -0.45), Vector3(0.14, 0.34, 0.28), HOLD],
	], time)
	pose[0].x *= side
	pose[1].y *= side
	pose[1].z *= side
	return pose


## The knives point along -Z; `HandAct` wants the blade along +Y and its edge to -Z.
const FORWARD := Basis(Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(-1.0, 0.0, 0.0))
const GRIP := Vector3(0.0, -0.096, 0.0)
const GRIP_RADIUS := 0.0175
const RING := Vector3(0.0, -0.164, 0.0)
const FIST: Array = [0.93, 0.92, 0.98, 1.0, 1.03]
const OPEN: Array = [0.12, 0.10, 0.16, 0.24, 0.34]
const SPREAD: Array = [0.0, 0.05, 0.04, 0.08, 0.14]
## Flight of the knife that leaves the right hand and of the one that leaves the left hand.
const TOSS := Vector2(1.27, 1.88)
const PASS := Vector2(1.44, 1.68)
## When the rings run around the fingers: first the right one alone, then both.
const SOLO := Vector2(0.24, 0.94)
const DUET := Vector2(2.08, 2.92)


func _shoulder(side: float) -> Vector3:
	return Vector3(0.44 * side, -0.40, 0.24)


func _elbow_hint(side: float) -> Vector3:
	return Vector3(0.7 * side, -1.0, 0.0)


func _act(side: float, keys: Array, time: float, drag := 0.022) -> Transform3D:
	return HandAct.hand(keys, time, side, 1.0, _right_arm if side > 0.0 else _left_arm, _shoulder(side), _elbow_hint(side), drag)


## Whirls one knife on its ring, throws it high, passes the other one across underneath, catches both and whirls
## them like two rotors.
func _inspect_hand(side: float, time: float) -> Transform3D:
	if side < 0.0:
		return _act(side, [
			[0.0, Vector3(0.36, -0.33, -0.36), Vector3(0.0, -24.0, 60.0), HOLD],
			[0.40, Vector3(0.46, -0.48, -0.30), Vector3(-12.0, -20.0, 46.0), HOLD],
			[0.96, Vector3(0.44, -0.46, -0.32), Vector3(-8.0, -20.0, 50.0), HOLD],
			[1.28, Vector3(0.32, -0.35, -0.46), Vector3(-30.0, -20.0, 80.0), HOLD],
			[PASS.x, Vector3(0.22, -0.24, -0.54), Vector3(18.0, 6.0, 90.0)],
			[1.58, Vector3(0.22, -0.17, -0.55), Vector3(36.0, 2.0, 140.0)],
			[1.76, Vector3(0.24, -0.18, -0.54), Vector3(26.0, 0.0, 146.0)],
			[TOSS.y, Vector3(0.24, -0.23, -0.52), Vector3(8.0, -6.0, 112.0)],
			[1.98, Vector3(0.28, -0.34, -0.46), Vector3(-30.0, -14.0, 84.0)],
			[2.20, Vector3(0.27, -0.22, -0.52), Vector3(16.0, -8.0, 90.0)],
			[2.42, Vector3(0.26, -0.20, -0.55), Vector3(-6.0, -32.0, 94.0)],
			[2.66, Vector3(0.29, -0.23, -0.54), Vector3(12.0, -26.0, 100.0)],
			[2.90, Vector3(0.33, -0.23, -0.51), Vector3(-2.0, -22.0, 94.0)],
			[3.06, Vector3(0.36, -0.32, -0.44), Vector3(-20.0, -20.0, 74.0)],
			[3.28, Vector3(0.38, -0.31, -0.38), Vector3(8.0, -20.0, 62.0)],
			[3.7, Vector3(0.36, -0.33, -0.36), Vector3(0.0, -24.0, 60.0), HOLD],
		], time)
	return _act(side, [
		[0.0, Vector3(0.36, -0.33, -0.36), Vector3(0.0, -24.0, 60.0), HOLD],
		[0.14, Vector3(0.36, -0.37, -0.40), Vector3(-26.0, -26.0, 56.0), HOLD],
		[0.30, Vector3(0.28, -0.23, -0.51), Vector3(18.0, 0.0, 86.0)],
		[0.48, Vector3(0.24, -0.19, -0.55), Vector3(4.0, -30.0, 94.0)],
		[0.68, Vector3(0.21, -0.22, -0.56), Vector3(-12.0, -34.0, 106.0)],
		[0.88, Vector3(0.24, -0.20, -0.55), Vector3(14.0, -20.0, 108.0)],
		[SOLO.y, Vector3(0.25, -0.22, -0.53), Vector3(6.0, -12.0, 104.0)],
		[1.12, Vector3(0.25, -0.36, -0.46), Vector3(-34.0, -18.0, 106.0), HOLD],
		[TOSS.x, Vector3(0.23, -0.18, -0.53), Vector3(28.0, 6.0, 126.0)],
		[1.38, Vector3(0.22, -0.13, -0.55), Vector3(40.0, 2.0, 144.0)],
		[1.56, Vector3(0.20, -0.20, -0.53), Vector3(16.0, 0.0, 134.0)],
		[PASS.y, Vector3(0.20, -0.22, -0.53), Vector3(4.0, -4.0, 112.0)],
		[1.78, Vector3(0.29, -0.29, -0.48), Vector3(-26.0, -12.0, 82.0)],
		[2.04, Vector3(0.28, -0.24, -0.51), Vector3(16.0, -4.0, 88.0)],
		[2.28, Vector3(0.26, -0.20, -0.55), Vector3(-6.0, -32.0, 94.0)],
		[2.54, Vector3(0.28, -0.23, -0.54), Vector3(12.0, -26.0, 100.0)],
		[2.80, Vector3(0.32, -0.22, -0.52), Vector3(-2.0, -22.0, 94.0)],
		[2.94, Vector3(0.35, -0.31, -0.45), Vector3(-20.0, -20.0, 74.0)],
		[3.16, Vector3(0.38, -0.31, -0.38), Vector3(8.0, -20.0, 62.0)],
		[3.7, Vector3(0.36, -0.33, -0.36), Vector3(0.0, -24.0, 60.0), HOLD],
	], time)


func _fist(side: float) -> Transform3D:
	return HandAct.in_fist(side, 1.0, GRIP_RADIUS, GRIP)


## 0 to 1: how much the knife of a hand hangs on its ring.
func _ringed(side: float, time: float) -> float:
	var later := 0.10 if side < 0.0 else 0.0
	var both := smoothstep(DUET.x + later, DUET.x + later + 0.10, time) * (1.0 - smoothstep(DUET.y + later - 0.07, DUET.y + later + 0.01, time))
	if side < 0.0:
		return both
	return maxf(both, smoothstep(SOLO.x, SOLO.x + 0.10, time) * (1.0 - smoothstep(SOLO.y - 0.07, SOLO.y + 0.01, time)))


## The knife in the space of the hand that has one.
func _inspect_carry(side: float, time: float) -> Transform3D:
	var ringed := _ringed(side, time)
	if ringed <= 0.0:
		return _fist(side)
	var span := SOLO if time < 1.2 else DUET + Vector2.ONE * (0.10 if side < 0.0 else 0.0)
	var turned := TAU * 3.0 * HandAct.value([[span.x + 0.03, 0.0, HOLD], [span.y, 1.0, HOLD]], time)
	return _fist(side).interpolate_with(HandAct.on_ring(side, 1.0, RING, turned), ringed)


## A knife during the inspection. Each ends in the other hand; they look alike, so both are back home when the
## second one is caught.
func _inspect_knife(side: float, time: float) -> Transform3D:
	if side > 0.0 and time > TOSS.x and time < TOSS.y:
		return HandAct.thrown(_inspect_hand(1.0, TOSS.x) * _fist(1.0), _inspect_hand(-1.0, TOSS.y) * _fist(-1.0), Vector3.ZERO,
				(time - TOSS.x) / (TOSS.y - TOSS.x), Vector3(0.0, 0.34, -0.10), -2.0)
	if side < 0.0 and time > PASS.x and time < TOSS.y:
		if time > PASS.y:
			return _inspect_hand(1.0, time) * _fist(1.0)
		return HandAct.thrown(_inspect_hand(-1.0, PASS.x) * _fist(-1.0), _inspect_hand(1.0, PASS.y) * _fist(1.0), Vector3.ZERO,
				(time - PASS.x) / (PASS.y - PASS.x), Vector3(0.0, 0.05, -0.08), -1.0)
	return _inspect_hand(side, time) * _inspect_carry(side, time)


## Whether the palm waits for a knife at the moment.
func _empty_palm(side: float) -> float:
	var time := _gesture_time
	if side > 0.0:
		return _part(time, TOSS.x - 0.03, TOSS.x + 0.03) * (1.0 - _part(time, PASS.y - 0.05, PASS.y + 0.02))
	return _part(time, PASS.x - 0.03, PASS.x + 0.03) * (1.0 - _part(time, TOSS.y - 0.05, TOSS.y + 0.02))


## Quick, loose cuts out of the elbow and the wrist: across, back over the shoulder, and up from below.
func _cut_hand(side: float, time: float) -> Transform3D:
	var rest: Array = [QUICK_DURATION, Vector3(0.36, -0.33, -0.36), Vector3(0.0, -24.0, 60.0), HOLD]
	var from: Array = [0.0, Vector3(0.40, -0.28, -0.34), Vector3(20.0, -10.0, 66.0), HOLD]
	var keys: Array
	match _cut / 2 % 3:
		0:
			keys = [from,
				[0.028, Vector3(0.54, -0.12, -0.30), Vector3(54.0, 0.0, 100.0)],
				[QUICK_IMPACT, Vector3(0.20, -0.14, -0.60), Vector3(6.0, -10.0, 112.0)],
				[0.105, Vector3(-0.18, -0.20, -0.53), Vector3(-38.0, -14.0, 126.0)],
				[0.16, Vector3(-0.27, -0.24, -0.46), Vector3(-50.0, -14.0, 130.0), HOLD],
				[0.26, Vector3(-0.20, -0.28, -0.44), Vector3(-38.0, -10.0, 112.0)], rest]
		1:
			keys = [from,
				[0.028, Vector3(-0.08, -0.26, -0.42), Vector3(-44.0, 0.0, 30.0)],
				[QUICK_IMPACT, Vector3(0.14, -0.16, -0.62), Vector3(8.0, -2.0, 34.0)],
				[0.105, Vector3(0.46, -0.06, -0.51), Vector3(48.0, 4.0, 52.0)],
				[0.16, Vector3(0.54, -0.03, -0.42), Vector3(58.0, 6.0, 62.0), HOLD],
				[0.26, Vector3(0.50, -0.10, -0.40), Vector3(44.0, 0.0, 64.0)], rest]
		_:
			keys = [from,
				[0.028, Vector3(0.46, -0.42, -0.28), Vector3(-10.0, -36.0, 130.0)],
				[QUICK_IMPACT, Vector3(0.22, -0.20, -0.61), Vector3(0.0, -16.0, 140.0)],
				[0.105, Vector3(-0.04, 0.02, -0.53), Vector3(-24.0, 16.0, 152.0)],
				[0.16, Vector3(-0.10, 0.06, -0.45), Vector3(-32.0, 24.0, 154.0), HOLD],
				[0.26, Vector3(-0.02, -0.08, -0.44), Vector3(-22.0, 6.0, 126.0)], rest]
	if _connected:
		keys = keys.slice(0, 3) + [[0.095, (keys[2][1] as Vector3) + Vector3(0.0, -0.01, -0.03), (keys[2][2] as Vector3) + Vector3(-8.0, 0.0, 6.0), HOLD],
			[0.21, Vector3(0.42, -0.14, -0.32), Vector3(40.0, 0.0, 90.0), HOLD], rest]
	return _act(side, keys, time, 0.012)


const TWIRL := Vector2(0.42, 0.78)


## Evaluates a CSS cubic-bezier(x1, y1, x2, y2) curve at normalized time `t` in [0, 1].
static func _cubic_bezier(curve: Vector4, t: float) -> float:
	if t <= 0.0:
		return 0.0
	if t >= 1.0:
		return 1.0
	var cx := 3.0 * curve.x
	var bx := 3.0 * (curve.z - curve.x) - cx
	var ax := 1.0 - cx - bx
	var cy := 3.0 * curve.y
	var by := 3.0 * (curve.w - curve.y) - cy
	var ay := 1.0 - cy - by
	var lo := 0.0
	var hi := 1.0
	var s := t
	for _i in 8:
		var x := ((ax * s + bx) * s + cx) * s - t
		if absf(x) < 1e-5:
			break
		if x < 0.0:
			lo = s
		else:
			hi = s
		var dx := (3.0 * ax * s + 2.0 * bx) * s + cx
		if absf(dx) > 1e-5:
			var next := s - x / dx
			s = next if next > lo and next < hi else 0.5 * (lo + hi)
		else:
			s = 0.5 * (lo + hi)
	return ((ay * s + by) * s + cy) * s


## Samples [time, wrist, rot_deg, curve] keys using each segment's CSS cubic-bezier easing.
static func _sample_eased(keys: Array, time: float) -> Array[Vector3]:
	var last := keys.size() - 1
	if time <= keys[0][0]:
		return [keys[0][1], keys[0][2]]
	if time >= keys[last][0]:
		return [keys[last][1], keys[last][2]]
	var i := 1
	while time > keys[i][0]:
		i += 1
	var span: float = keys[i][0] - keys[i - 1][0]
	var t := clampf((time - keys[i - 1][0]) / span, 0.0, 1.0)
	var curve: Vector4 = keys[i][3] if keys[i].size() > 3 else EASE_IN_OUT
	var u := _cubic_bezier(curve, t)
	var pos := (keys[i - 1][1] as Vector3).lerp(keys[i][1] as Vector3, u)
	var rot := (keys[i - 1][2] as Vector3).lerp(keys[i][2] as Vector3, u)
	return [pos, rot]


## Hand pose from eased keys with subtle wrist drag behind the forearm.
func _act_eased(side: float, keys: Array, time: float, drag := 0.012) -> Transform3D:
	var start: float = keys[0][0]
	var finish: float = keys[keys.size() - 1][0]
	var pose := _sample_eased(keys, time)
	var phase := clampf((time - start) / maxf(finish - start, 1e-5), 0.0, 1.0)
	pose[1] = _sample_eased(keys, time - drag * sin(PI * phase))[1]
	var wrist: Vector3 = pose[0] * Vector3(side, 1.0, 1.0)
	var arm := _right_arm if side > 0.0 else _left_arm
	var fore := HandAct.forearm(arm, wrist, _shoulder(side), _elbow_hint(side))
	var turn: Vector3 = pose[1] * (PI / 180.0)
	var basis := fore * Basis(Vector3.BACK, -side * turn.z) * Basis(Vector3.RIGHT, turn.x) * Basis(Vector3.UP, side * turn.y)
	return Transform3D(basis, wrist - basis * ViewHand.WRIST)


## Thrown knife with fast launch, slow hang at the apex, and accelerating fall.
static func _thrown_eased(from: Transform3D, to: Transform3D, middle: Vector3, part: float, rise: Vector3, turns: float) -> Transform3D:
	var u := clampf(part, 0.0, 1.0)
	var arc := _cubic_bezier(THROW_UP, u * 2.0) if u < 0.5 else 1.0 - _cubic_bezier(THROW_DOWN, (u - 0.5) * 2.0)
	var out_in := 0.5 * _cubic_bezier(THROW_UP, u * 2.0) if u < 0.5 else 0.5 + 0.5 * _cubic_bezier(THROW_DOWN, (u - 0.5) * 2.0)
	var travel := lerpf(u, out_in, 0.30)
	var spin := lerpf(u, out_in, 0.45)
	var a := from.basis.orthonormalized().get_rotation_quaternion()
	var b := to.basis.orthonormalized().get_rotation_quaternion()
	var basis := Basis(a.slerp(b, travel)) * Basis(Vector3.RIGHT, TAU * turns * spin)
	var at := (from * middle).lerp(to * middle, travel) + rise * arc
	return Transform3D(basis, at - basis * middle)


func _break_off(index: int) -> void:
	if _beat(_own_time[index]) >= OVER:
		return
	var hand := _left_hand if index == 0 else _right_hand
	_own_time[index] = FAR
	_home_time[index] = 0.0
	_hand_from[index] = Transform3D(hand.basis.orthonormalized(), hand.position)
	_knife_from[index] = _knife_now[index]


func play_attack(heavy: bool) -> void:
	_ensure_built()
	_break_off(0)
	_break_off(1)
	super(heavy)
	if heavy:
		return
	var side := 0 if _attack_hand < 0 else 1
	_home_time[side] = FAR
	_own_time[side] = 0.0
	_own_cut[side] = _cut
	_own_hit[side] = false


func play_impact(freeze_seconds: float) -> void:
	super(freeze_seconds)
	if _attack_active and not _attack_heavy:
		var side := 0 if _attack_hand < 0 else 1
		_own_time[side] = QUICK_IMPACT
		_own_hit[side] = true


func play_gesture(gesture: StringName, seconds: float, points: Array[Vector3] = [], hold_at := -1.0) -> void:
	_ensure_built()
	var flourishing := _beat(_own_time[0]) < OVER or _beat(_own_time[1]) < OVER
	_break_off(0)
	_break_off(1)
	super(gesture, seconds, points, hold_at)
	if flourishing:
		_flow_on(0.24)


func _process(delta: float) -> void:
	for side in 2:
		var stuck := _freeze_left > 0.0 and side == (0 if _attack_hand < 0 else 1)
		if not stuck:
			_own_time[side] += delta
		_home_time[side] += delta
	super(delta)


func _beat(seconds: float) -> float:
	return THROWN + (seconds - WAIT) / FLOURISH_STRETCH


func _play_hand(index: int, beat: float) -> Transform3D:
	var seconds := WAIT + (beat - THROWN) * FLOURISH_STRETCH
	var side := -1.0 if index == 0 else 1.0
	var cut := _cut
	var hit := _connected
	_cut = _own_cut[index]
	_connected = _own_hit[index]
	var cutting := _cut_hand(side, seconds)
	_cut = cut
	_connected = hit
	if seconds <= LEAVE.x:
		return cutting
	var playing := _act_eased(side, [
		[0.10, Vector3(0.30, -0.26, -0.48), Vector3(-24.0, -10.0, 100.0)],
		[THROWN, Vector3(0.29, -0.22, -0.50), Vector3(20.0, 4.0, 112.0), EASE_SNAP],
		[0.235, Vector3(0.28, -0.25, -0.51), Vector3(6.0, 0.0, 104.0), EASE_IN_OUT],
		[RINGED, Vector3(0.27, -0.17, -0.53), Vector3(2.0, -20.0, 96.0), EASE_IN_OUT],
		[0.385, Vector3(0.25, -0.20, -0.55), Vector3(-14.0, -30.0, 100.0), EASE_IN_OUT],
		[FLIPPED, Vector3(0.28, -0.15, -0.54), Vector3(18.0, -8.0, 104.0), EASE_SNAP],
		[0.500, Vector3(0.30, -0.25, -0.50), Vector3(-8.0, 0.0, 98.0), EASE_IN_OUT],
		[CAUGHT, Vector3(0.30, -0.10, -0.53), Vector3(16.0, 6.0, 88.0), EASE_SNAP],
		[0.64, Vector3(0.34, -0.31, -0.43), Vector3(-18.0, -14.0, 74.0), EASE_CATCH_IN],
		[OVER, Vector3(0.36, -0.33, -0.36), Vector3(0.0, -24.0, 60.0), EASE_IN_OUT]], beat, 0.012)
	return cutting.interpolate_with(playing, smoothstep(LEAVE.x, LEAVE.y, seconds))


func _on_finger(index: int, beat: float) -> Transform3D:
	var side := -1.0 if index == 0 else 1.0
	var part := clampf((beat - RINGED) / (FLIPPED - RINGED), 0.0, 1.0)
	var turned := _cubic_bezier(RING_EASE, part)
	return _play_hand(index, beat) * HandAct.on_ring(side, 1.0, RING, RING_START + RING_TURN * turned)


func _play_knife(index: int, beat: float) -> Transform3D:
	var side := -1.0 if index == 0 else 1.0
	if beat < RINGED:
		return _thrown_eased(_play_hand(index, THROWN) * _fist(side), _on_finger(index, RINGED), Vector3(0.0, 0.10, 0.0),
				(beat - THROWN) / (RINGED - THROWN), Vector3(0.0, 0.15, -0.04) * FLOURISH_HEIGHT, -1.0)
	if beat < FLIPPED:
		return _on_finger(index, beat)
	return _thrown_eased(_on_finger(index, FLIPPED), _play_hand(index, CAUGHT) * _fist(side), Vector3(0.0, 0.10, 0.0),
			(beat - FLIPPED) / (CAUGHT - FLIPPED), Vector3(0.0, 0.17, -0.05) * FLOURISH_HEIGHT, -1.0)


## Puts one hand and its knife; returns false while the hand follows the ordinary motion.
func _pose_led(side: float, hand: ViewHand, root: Node3D, blade: Node3D, rest: Transform3D) -> bool:
	var index := 0 if side < 0.0 else 1
	var back := Transform3D(FORWARD.inverse(), Vector3.ZERO)
	var beat := _beat(_own_time[index])
	var home := smoothstep(0.0, HOME, _home_time[index])
	var led := false
	if _gesture != &"" or (_attack_active and _attack_heavy) or (beat >= OVER and home >= 1.0):
		led = _pose_led_base(side, hand, root, blade, rest)
	else:
		var playing := beat < OVER
		var settle_t := clampf((beat - (CAUGHT + 0.03)) / (OVER - (CAUGHT + 0.03)), 0.0, 1.0)
		var weight := 1.0 - (_cubic_bezier(EASE_SETTLE_BACK, settle_t) if playing else home)
		var open := smoothstep(THROWN - 0.02, THROWN + 0.02, beat) * (1.0 - smoothstep(CAUGHT - 0.03, CAUGHT + 0.02, beat)) if playing else 0.0
		var ringed := smoothstep(RINGED - 0.06, RINGED - 0.01, beat) * (1.0 - smoothstep(FLIPPED, FLIPPED + 0.04, beat))
		var fingers := PackedFloat32Array(FIST)
		for i in 5:
			fingers[i] = lerpf(FIST[i], lerpf(OPEN[i], [0.25, 0.05, 0.75, 0.85, 0.9][i], ringed), open)
		var usual_knife := _goals[index] * rest * Transform3D(FORWARD, Vector3.ZERO)
		var at := usual_knife * GRIP
		var elbow := (at + _shoulder(side)) * 0.5 + _elbow_hint(side).normalized() * 0.22
		var usual := hand.grip_pose(at, usual_knife.basis.y.normalized(), elbow - at, GRIP_RADIUS)
		var settled := _settle_time
		if not _attack_active or side != float(_attack_hand):
			_settle_time = _settle_length
		var held := _lead_hand(hand, _left_arm if index == 0 else _right_arm, usual, usual_knife,
				_play_hand(index, beat) if playing else _hand_from[index], _fist(side), weight,
				1.0 - open, GRIP, GRIP_RADIUS, _shoulder(side), _elbow_hint(side))
		_settle_time = settled
		hand.set_goal(fingers, open)
		root.transform = held * back * rest.affine_inverse()
		_shown[index] = root.transform
		blade.transform = root.transform.affine_inverse() * _play_knife(index, beat) * back \
				if playing and beat > THROWN and beat < CAUGHT else rest
		led = true
	if home < 1.0:
		var goal := root.transform * blade.transform
		blade.transform = root.transform.affine_inverse() * (_knife_from[index] * back).interpolate_with(goal, home)
	_knife_now[index] = root.transform * blade.transform * Transform3D(FORWARD, Vector3.ZERO)
	return led


func _pose_led_base(side: float, hand: ViewHand, root: Node3D, blade: Node3D, rest: Transform3D) -> bool:
	var weight := 0.0
	var led: Transform3D
	var carried := _fist(side)
	var knife := Transform3D.IDENTITY
	var free := false
	var ringed := 0.0
	var fingers := PackedFloat32Array(FIST)
	var time := _gesture_time
	if _gesture == &"inspect":
		led = _inspect_hand(side, time)
		weight = smoothstep(0.0, 0.14, time) * (1.0 - smoothstep(3.36, 3.7, time))
		carried = _inspect_carry(side, time)
		ringed = _ringed(side, time)
		knife = _inspect_knife(side, time)
		free = time > (PASS.x if side < 0.0 else TOSS.x) and time < TOSS.y
		ringed = maxf(ringed, _empty_palm(side))
	elif _attack_active and not _attack_heavy and side == float(_attack_hand):
		led = _cut_hand(side, _attack_time)
		weight = 1.0 - smoothstep(QUICK_DURATION - 0.17, QUICK_DURATION, _attack_time)
	elif _attack_active and _attack_heavy and not _connected and _attack_time > TWIRL.x:
		# Both knives run once around their fingers on the way home.
		time = _attack_time
		led = _act(side, [
			[TWIRL.x, Vector3(0.40, -0.30, -0.44), Vector3(0.0, -10.0, 80.0), HOLD],
			[0.56, Vector3(0.36, -0.23, -0.50), Vector3(-8.0, -32.0, 94.0)],
			[0.70, Vector3(0.35, -0.21, -0.48), Vector3(12.0, -18.0, 92.0)],
			[TWIRL.y, Vector3(0.35, -0.30, -0.42), Vector3(-10.0, -20.0, 72.0)],
			[HEAVY_DURATION, Vector3(0.36, -0.33, -0.36), Vector3(0.0, -24.0, 60.0), HOLD]], time)
		weight = smoothstep(TWIRL.x, TWIRL.x + 0.10, time) * (1.0 - smoothstep(HEAVY_DURATION - 0.12, HEAVY_DURATION, time))
		ringed = smoothstep(TWIRL.x + 0.02, TWIRL.x + 0.11, time) * (1.0 - smoothstep(TWIRL.y - 0.08, TWIRL.y, time))
		var turned := HandAct.value([[TWIRL.x + 0.04, 0.0, HOLD], [0.58, 2.0], [TWIRL.y - 0.02, TAU]], time)
		carried = carried.interpolate_with(HandAct.on_ring(side, 1.0, RING, turned), ringed)
	elif not _coming_back(hand) or _gesture != &"":
		return false
	for i in 5:
		fingers[i] = lerpf(FIST[i], SPREAD[i], ringed)
	var usual_knife := _goals[0 if side < 0.0 else 1] * rest * Transform3D(FORWARD, Vector3.ZERO)
	var at := usual_knife * GRIP
	var elbow := (at + _shoulder(side)) * 0.5 + _elbow_hint(side).normalized() * 0.22
	var usual := hand.grip_pose(at, usual_knife.basis.y.normalized(), elbow - at, GRIP_RADIUS)
	var held := _lead_hand(hand, _left_arm if side < 0.0 else _right_arm, usual, usual_knife, led, carried, weight,
			1.0 - smoothstep(0.0, 0.3, ringed), GRIP, GRIP_RADIUS, _shoulder(side), _elbow_hint(side))
	hand.set_goal(fingers, ringed)
	var back := Transform3D(FORWARD.inverse(), Vector3.ZERO)
	root.transform = held * back * rest.affine_inverse()
	_shown[0 if side < 0.0 else 1] = root.transform
	blade.transform = root.transform.affine_inverse() * knife * back if free else rest
	return true


func cancel_gesture() -> void:
	super()
	# The hands may be turned over by then.
	_settle_length = 0.26


func _regrips(_side: float) -> Array:
	return []


## Position and rotation of one hand during an ability.
func _gesture_hand(side: float) -> Array[Vector3]:
	var pose: Array[Vector3] = [Vector3(0.34 * side, -0.27, -0.45), Vector3(0.14, 0.34 * side, 0.28 * side)]
	var time := _gesture_time
	match _gesture:
		&"crouch":
			# Sprinter start: palms on the ground.
			pose = [_held_point(0 if side < 0.0 else 1, Vector3(0.24 * side, -0.52, -0.62)),
					Vector3(-0.35, -0.25 * side, 0.0)]
		&"wall":
			pose = [_held_point(0 if side < 0.0 else 1, Vector3(0.28 * side, 0.02, -0.55)),
					Vector3(1.25, 0.0, -0.15 * side)]
		&"cast":
			# Both blades stir the air in opposite circles, then the right hand drives it out and the left follows.
			var rest := [Vector3(0.34, -0.27, -0.45), Vector3(0.14, 0.34, 0.28)]
			var keys := [
				[0.0, rest[0], rest[1], HOLD],
				[0.07, Vector3(0.44, -0.16, -0.40), Vector3(0.55, -0.20, -0.20)],
				[0.13, Vector3(0.24, -0.04, -0.42), Vector3(0.55, 0.45, 0.70)],
				[0.19, Vector3(0.10, -0.28, -0.32), Vector3(0.05, 0.55, 0.80)],
				[0.26, Vector3(0.12, -0.12, -0.82), Vector3(0.70, 0.25, 0.70)],
				[0.33, Vector3(0.15, -0.10, -0.77), Vector3(0.95, 0.10, 0.35)],
				[_gesture_length, rest[0], rest[1], HOLD],
			]
			if side < 0.0:
				keys[1] = [0.07, Vector3(0.42, -0.38, -0.38), Vector3(-0.10, 0.10, 0.20)]
				keys[2] = [0.13, Vector3(0.20, -0.36, -0.40), Vector3(-0.05, 0.60, 0.80)]
				keys[3] = [0.20, Vector3(0.20, -0.14, -0.31), Vector3(0.50, 0.40, 0.50)]
				keys[4] = [0.29, Vector3(0.13, -0.14, -0.78), Vector3(0.60, 0.25, 0.70)]
				keys[5] = [0.36, Vector3(0.17, -0.12, -0.74), Vector3(0.90, 0.10, 0.35)]
			pose = act_keys(keys, time)
			pose[0].x *= side
			pose[1].y *= side
			pose[1].z *= side
		&"cast_big":
			# The arms wind the storm upwards in narrowing circles and tear it down together.
			var keys := [
				[0.0, Vector3(0.34, -0.27, -0.45), Vector3(0.14, 0.34, 0.28), HOLD],
				[0.09, Vector3(0.40, -0.42, -0.42), Vector3(-0.20, 0.10, 0.05), HOLD],
				[0.32, Vector3(0.36, 0.30, -0.50), Vector3(1.00, 0.05, -0.45)],
				[0.38, Vector3(0.37, 0.32, -0.46), Vector3(1.10, 0.05, -0.55), HOLD],
				[0.48, Vector3(0.28, -0.30, -0.80), Vector3(-0.30, 0.50, 0.40)],
				[0.57, Vector3(0.33, -0.25, -0.72), Vector3(-0.12, 0.45, 0.35)],
				[_gesture_length, Vector3(0.34, -0.27, -0.45), Vector3(0.14, 0.34, 0.28), HOLD],
			]
			pose = act_keys(keys, time - (0.0 if side > 0.0 else 0.022 * sin(PI * minf(time / _gesture_length, 1.0))))
			var whirl := smoothstep(0.05, 0.12, time) * (1.0 - smoothstep(0.24, 0.40, time))
			var angle := time * 27.0 + (0.0 if side > 0.0 else 1.2)
			pose[0] += Vector3(cos(angle) * 0.085, 0.0, sin(angle) * 0.07) * whirl
			pose[1] += Vector3(sin(angle) * 0.16, 0.0, -cos(angle) * 0.24) * whirl
			pose[0].x *= side
			pose[1].y *= side
			pose[1].z *= side
			pose[0].x += sin(time * 60.0) * 0.006 * smoothstep(0.2, 0.32, time) * (1.0 - smoothstep(0.38, 0.46, time))
	return pose


func _gesture_camera(time: float) -> Vector3:
	var keys: Array = []
	match _gesture:
		&"inspect":
			keys = [[0.0, Vector3.ZERO, Vector3.ZERO, HOLD], [0.55, Vector3(-0.5, -1.2, -1.4), Vector3.ZERO],
				[1.14, Vector3(-1.8, -0.5, -0.4), Vector3.ZERO], [1.56, Vector3(3.2, 0.2, 0.4), Vector3.ZERO],
				[1.96, Vector3(-2.2, 0.4, 0.8), Vector3.ZERO], [2.46, Vector3(0.5, 0.0, 0.0), Vector3.ZERO],
				[2.98, Vector3(-1.5, 0.0, 0.0), Vector3.ZERO], [3.7, Vector3.ZERO, Vector3.ZERO, HOLD]]
		&"crouch":
			keys = [[0.0, Vector3.ZERO, Vector3.ZERO, HOLD], [0.12, Vector3(-17.0, 0.0, 0.0), Vector3.ZERO, HOLD],
				[0.26, Vector3(-15.0, 0.0, 0.0), Vector3.ZERO], [_gesture_length, Vector3.ZERO, Vector3.ZERO, HOLD]]
		&"cast":
			keys = [[0.0, Vector3.ZERO, Vector3.ZERO, HOLD], [0.14, Vector3(1.5, 2.0, 2.5), Vector3.ZERO, HOLD],
				[0.26, Vector3(-3.0, -1.0, -1.5), Vector3.ZERO, HOLD], [_gesture_length, Vector3.ZERO, Vector3.ZERO, HOLD]]
		&"cast_big":
			keys = [[0.0, Vector3.ZERO, Vector3.ZERO, HOLD], [0.30, Vector3(5.0, 0.0, 0.0), Vector3.ZERO, HOLD],
				[0.48, Vector3(-6.0, 0.0, 0.0), Vector3.ZERO, HOLD], [_gesture_length, Vector3.ZERO, Vector3.ZERO, HOLD]]
		_:
			return Vector3.ZERO
	return sample_keys(keys, time)[0]


func _blade_edges(time: float) -> Array[PackedVector3Array]:
	var edges: Array[PackedVector3Array] = []
	for side: float in [-1.0, 1.0]:
		if not _attack_heavy and side != float(_attack_hand):
			continue
		if not _attack_heavy:
			var knife := _cut_hand(side, time) * _fist(side)
			edges.append(PackedVector3Array([knife * Vector3(0.0, 0.44, 0.0), knife * Vector3(0.0, 0.15, 0.0)]))
			continue
		var pose := _hand_pose(side, time)
		var hand := Transform3D(Basis.from_euler(pose[1]), pose[0])
		edges.append(PackedVector3Array([hand * Vector3(0.0, 0.07, -0.53), hand * Vector3(0.0, 0.07, -0.24)]))
	return edges


func _camera_pose(time: float) -> Vector3:
	var side := float(_attack_hand)
	var keys: Array
	if _attack_heavy:
		keys = [
			[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
			[0.155, Vector3(1.8, 0.0, 0.0), Vector3.ZERO, HOLD],
			[0.26, Vector3(-3.2, 0.0, 0.0), Vector3.ZERO, HOLD],
			[0.60, Vector3.ZERO, Vector3.ZERO, HOLD],
		]
	else:
		keys = [
			[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
			[0.08, Vector3(-0.5, 1.1 * side, 1.3 * side), Vector3.ZERO, HOLD],
			[0.28, Vector3.ZERO, Vector3.ZERO, HOLD],
		]
	return sample_keys(keys, time)[0] * (PI / 180.0)


func _apply_pose(delta: float) -> void:
	var draw := _equip_left()
	_move_rig(delta, 11.0, Vector2(6.2, 6.8), 0.024, 0.34 * draw, 0.0)
	var equip_spin := 1.45 * draw

	# Rest positions: low-left and low-right, keeping center crosshair completely clear at FOV 95..107.
	var l_pos := Vector3(-0.34, -0.27, -0.45)
	var r_pos := Vector3(0.34, -0.27, -0.45)
	var l_rot := Vector3(0.14, -0.34, -0.28 - equip_spin)
	var r_rot := Vector3(0.14, 0.34, 0.28 + equip_spin)

	_left_blade.position = Vector3(0.018, 0.068, -0.09)
	_right_blade.position = Vector3(-0.018, 0.068, -0.09)
	_left_blade.rotation = Vector3(-0.05, 0.0, -0.22)
	_right_blade.rotation = Vector3(-0.05, 0.0, 0.22)
	var held: Array[Transform3D] = [_left_blade.transform, _right_blade.transform]

	var l_carry := _carry_hand(-1.0)
	var r_carry := _carry_hand(1.0)
	l_pos += l_carry[0]
	l_rot += l_carry[1]
	r_pos += r_carry[0]
	r_rot += r_carry[1]
	_left_blade.rotation.x += TAU * draw
	_right_blade.rotation.x += TAU * draw

	if _attack_active:
		if not _attack_heavy:
			var free := float(-_attack_hand)
			var pose := _balance_pose(free, _attack_time)
			if free < 0.0:
				l_pos = pose[0]
				l_rot = pose[1]
			else:
				r_pos = pose[0]
				r_rot = pose[1]
		if _attack_heavy or _attack_hand < 0:
			var pose := _hand_pose(-1.0, _attack_time)
			l_pos = pose[0]
			l_rot = pose[1]
		if _attack_heavy or _attack_hand > 0:
			var pose := _hand_pose(1.0, _attack_time)
			r_pos = pose[0]
			r_rot = pose[1]

	var blade_size := 1.0
	if _gesture != &"":
		var weight := _gesture_weight()
		var left: Array[Vector3] = _gesture_hand(-1.0)
		var right: Array[Vector3] = _gesture_hand(1.0)
		l_pos = l_pos.lerp(left[0], weight)
		r_pos = r_pos.lerp(right[0], weight)
		l_rot = l_rot.lerp(left[1], weight)
		r_rot = r_rot.lerp(right[1], weight)
		if _gesture == &"crouch" or _gesture == &"wall":
			# Bare hands: the knives vanish and pop back afterwards.
			blade_size = maxf(1.0 - weight * 1.4, 0.001)
	_left_blade.scale = Vector3.ONE * blade_size
	_right_blade.scale = Vector3.ONE * blade_size

	_left_root.transform = _settle(0, l_pos, l_rot)
	_right_root.transform = _settle(1, r_pos, r_rot)
	var bare := _gesture_weight() if _gesture == &"crouch" or _gesture == &"wall" else 0.0
	for side: float in [-1.0, 1.0]:
		var hand := _left_hand if side < 0.0 else _right_hand
		var root := _left_root if side < 0.0 else _right_root
		var blade := _left_blade if side < 0.0 else _right_blade
		var rest := held[0 if side < 0.0 else 1]
		if _pose_led(side, hand, root, blade, rest):
			hand.advance(delta, 0.0)
			continue
		var grip := root.transform * rest
		# A knife that turns or flies has left the fingers.
		var away := blade.position.distance_to(rest.origin) * 14.0 \
				+ blade.basis.orthonormalized().get_rotation_quaternion().angle_to(rest.basis.get_rotation_quaternion()) * 1.4
		var open := clampf(away - 0.15, 0.0, 1.0)
		_hold(hand, maxf(open, bare))
		_place_hand(hand, _left_arm if side < 0.0 else _right_arm, grip * Vector3(0.0, 0.0, 0.096), -grip.basis.z, 0.017,
				root.transform * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.018, -0.05)), bare,
				Vector3(0.44 * side, -0.40, 0.24), Vector3(0.7 * side, -1.0, 0.0))
		hand.advance(delta, _idle_time)
