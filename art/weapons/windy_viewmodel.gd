extends ViewmodelBase
## Windy first-person viewmodel: twin gloved hands + floating glowing throwing blades.

const QUICK_IMPACT := 0.06
const QUICK_DURATION := 0.50
const HEAVY_IMPACT := 0.22
const HEAVY_DURATION := 0.90

var _left_root: Node3D
var _right_root: Node3D
var _left_arm: Arm
var _right_arm: Arm
var _left_hand: ViewHand
var _right_hand: ViewHand
var _left_blade: Node3D
var _right_blade: Node3D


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


## Looks at one edge, tosses that knife high, passes the other one across underneath, catches both and lets them
## spin flat above the palms.
func _inspect_hand(side: float) -> Array[Vector3]:
	var rest := [Vector3(0.34, -0.27, -0.45), Vector3(0.14, 0.34, 0.28)]
	var pose: Array[Vector3]
	if side > 0.0:
		pose = act_keys([
			[0.0, rest[0], rest[1], HOLD],
			[0.12, Vector3(0.38, -0.33, -0.41), Vector3(0.02, 0.10, 0.02), HOLD],
			[0.46, Vector3(0.15, -0.17, -0.45), Vector3(0.52, 0.42, 1.00)],
			[0.72, Vector3(0.14, -0.16, -0.44), Vector3(0.58, 0.62, 0.55)],
			[0.98, Vector3(0.17, -0.17, -0.44), Vector3(0.60, 0.55, -0.35), HOLD],
			[1.16, Vector3(0.24, -0.33, -0.46), Vector3(0.02, 0.08, 0.02), HOLD],
			[1.28, Vector3(0.23, -0.13, -0.48), Vector3(0.52, 0.06, 0.05)],
			[1.42, Vector3(0.22, -0.18, -0.47), Vector3(0.30, 0.14, 0.12)],
			[1.62, Vector3(0.19, -0.19, -0.48), Vector3(0.16, 0.26, 0.30)],
			[1.74, Vector3(0.28, -0.24, -0.44), Vector3(0.10, -0.06, -0.10)],
			[2.02, Vector3(0.25, -0.19, -0.47), Vector3(0.30, 0.16, 0.12)],
			[2.75, Vector3(0.23, -0.17, -0.47), Vector3(0.34, 0.20, 0.14)],
			[3.02, Vector3(0.27, -0.26, -0.45), Vector3(0.10, 0.28, 0.30), HOLD],
			[3.7, rest[0], rest[1], HOLD],
		], _gesture_time)
	else:
		pose = act_keys([
			[0.0, rest[0], rest[1], HOLD],
			[0.40, Vector3(0.38, -0.32, -0.42), Vector3(0.10, 0.22, 0.12)],
			[0.95, Vector3(0.37, -0.31, -0.42), Vector3(0.12, 0.26, 0.16), HOLD],
			[1.32, Vector3(0.40, -0.31, -0.42), Vector3(0.10, -0.12, -0.20), HOLD],
			[1.44, Vector3(0.24, -0.21, -0.49), Vector3(0.24, 0.40, 0.40)],
			[1.60, Vector3(0.21, -0.16, -0.49), Vector3(0.42, 0.10, 0.05)],
			[1.82, Vector3(0.21, -0.15, -0.49), Vector3(0.44, 0.06, 0.05)],
			[1.94, Vector3(0.23, -0.31, -0.46), Vector3(0.02, 0.10, 0.10)],
			[2.16, Vector3(0.25, -0.19, -0.47), Vector3(0.32, 0.16, 0.12)],
			[2.85, Vector3(0.24, -0.18, -0.47), Vector3(0.34, 0.20, 0.14)],
			[3.12, Vector3(0.28, -0.27, -0.45), Vector3(0.10, 0.28, 0.30), HOLD],
			[3.7, rest[0], rest[1], HOLD],
		], _gesture_time)
	pose[0].x *= side
	pose[1].y *= side
	pose[1].z *= side
	return pose


## Flight of the knife that leaves the right hand and of the one that leaves the left hand.
const TOSS := Vector2(1.27, 1.86)
const PASS := Vector2(1.42, 1.66)


## Each knife ends in the other palm; they look alike, so both are back home when the second one is caught.
func _juggle_knives() -> void:
	var time := _gesture_time
	var weight := _gesture_weight(0.3, 0.3)
	var right := _right_root.transform * _right_blade.transform
	var left := _left_root.transform * _left_blade.transform
	for side: float in [-1.0, 1.0]:
		var blade := _left_blade if side < 0.0 else _right_blade
		var root := _left_root if side < 0.0 else _right_root
		var from := left if side < 0.0 else right
		var to := right if side < 0.0 else left
		var span := PASS if side < 0.0 else TOSS
		var way := clampf((time - span.x) / (span.y - span.x), 0.0, 1.0)
		if way > 0.0 and time < TOSS.y:
			var flight := from.interpolate_with(to, way)
			var arc := _toss(way, 0.0, 1.0)
			if side > 0.0:
				flight.origin += Vector3(0.0, 0.44, 0.02) * arc
				flight.basis = flight.basis * Basis(Vector3.RIGHT, -TAU * 2.0 * way)
			else:
				# Low and flat, turning like a disc.
				flight.origin += Vector3(0.0, 0.05, -0.06) * arc
				flight.basis = flight.basis * Basis(Vector3.UP, TAU * way)
			blade.transform = root.transform.affine_inverse() * flight
		else:
			# A flat spin above the palm, slowing down.
			var spin := 1.0 - pow(1.0 - clampf((time - (2.02 if side > 0.0 else 2.16)) / 0.85, 0.0, 1.0), 2.2)
			blade.transform = blade.transform * Transform3D(Basis(Vector3.UP, side * TAU * 3.0 * spin),
					Vector3(0.0, 0.05 * weight * _toss(spin, 0.0, 1.0), 0.0))


## Whether the palm waits for a knife at the moment.
func _empty_palm(side: float) -> float:
	var time := _gesture_time
	if side > 0.0:
		return _part(time, TOSS.x - 0.03, TOSS.x + 0.03) * (1.0 - _part(time, PASS.y - 0.05, PASS.y + 0.02))
	return _part(time, PASS.x - 0.03, PASS.x + 0.03) * (1.0 - _part(time, TOSS.y - 0.05, TOSS.y + 0.02))


func _regrips(side: float) -> Array:
	return ([0.62, 3.05] if side > 0.0 else [0.55, 3.15]) if _gesture == &"inspect" else []


## Position and rotation of one hand during an ability.
func _gesture_hand(side: float) -> Array[Vector3]:
	var pose: Array[Vector3] = [Vector3(0.34 * side, -0.27, -0.45), Vector3(0.14, 0.34 * side, 0.28 * side)]
	var time := _gesture_time
	match _gesture:
		&"inspect":
			pose = _inspect_hand(side)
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
			keys = [[0.0, Vector3.ZERO, Vector3.ZERO, HOLD], [0.6, Vector3(-1.2, -1.2, 1.6), Vector3.ZERO],
				[1.14, Vector3(-1.8, 0.4, -0.8), Vector3.ZERO], [1.52, Vector3(3.0, 0.2, 0.4), Vector3.ZERO],
				[1.92, Vector3(-1.9, 0.8, 0.8), Vector3.ZERO], [2.2, Vector3(0.4, 0.0, 0.0), Vector3.ZERO], [3.0, Vector3.ZERO, Vector3.ZERO, HOLD]]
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
		if _attack_heavy:
			# Flip both knives once on the way back.
			var flip := smoothstep(0.40, 0.74, _attack_time) * TAU
			_left_blade.rotation.x += flip
			_right_blade.rotation.x += flip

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
	if _gesture == &"inspect":
		_juggle_knives()
	var bare := _gesture_weight() if _gesture == &"crouch" or _gesture == &"wall" else 0.0
	for side: float in [-1.0, 1.0]:
		var hand := _left_hand if side < 0.0 else _right_hand
		var root := _left_root if side < 0.0 else _right_root
		var blade := _left_blade if side < 0.0 else _right_blade
		var rest := held[0 if side < 0.0 else 1]
		var grip := root.transform * rest
		# A knife that turns or flies has left the fingers.
		var away := blade.position.distance_to(rest.origin) * 14.0 \
				+ blade.basis.orthonormalized().get_rotation_quaternion().angle_to(rest.basis.get_rotation_quaternion()) * 1.4
		var open := clampf(away - 0.15, 0.0, 1.0)
		if _gesture == &"inspect" and _gesture_time < TOSS.y + 0.02:
			open = _empty_palm(side)
		_hold(hand, maxf(open, bare))
		_place_hand(hand, _left_arm if side < 0.0 else _right_arm, grip * Vector3(0.0, 0.0, 0.080), -grip.basis.z, 0.017,
				root.transform * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.018, -0.05)), bare,
				Vector3(0.44 * side, -0.40, 0.24), Vector3(0.7 * side, -1.0, 0.0))
		hand.advance(delta, _idle_time)
