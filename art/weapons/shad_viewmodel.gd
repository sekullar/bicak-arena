extends "res://art/weapons/morvi_viewmodel.gd"
## Shad in first person: wrapped hands with two hooked blades. Arms and swings come from Morvi.

var _glow: ShaderMaterial
var _burning := false


func _grip() -> Vector3:
	return Vector3(0.0, -0.046, 0.0)


func _twirls() -> bool:
	return false


#region Inspection

const TOSSED := Vector2(0.36, 0.74)
const TURNED_BACK := Vector2(1.96, 2.34)
const CROSSED := 2.72
const PARTED := 3.10


func _get_inspect_duration() -> float:
	return 4.0


## Flicks the right blade over, catches it backwards and hides behind it, tears it aside, flicks it back and
## drags both edges along each other.
func _inspect_hand(side: float, time: float) -> Transform3D:
	var pose: Transform3D
	if side < 0.0:
		pose = _act(side, [
			[0.0, Vector3(0.38, -0.36, -0.36), Vector3(10.0, 0.0, 70.0), HOLD],
			[0.40, Vector3(0.56, -0.80, -0.24), Vector3(-20.0, -20.0, 60.0), HOLD],
			[2.20, Vector3(0.56, -0.80, -0.24), Vector3(-20.0, -20.0, 60.0), HOLD],
			[2.52, Vector3(0.24, -0.32, -0.50), Vector3(8.0, -26.0, 82.0)],
			[CROSSED, Vector3(0.15, -0.25, -0.54), Vector3(0.0, -16.0, 58.0), HOLD],
			[PARTED - 0.06, Vector3(0.21, -0.31, -0.48), Vector3(-6.0, -14.0, 50.0)],
			[PARTED + 0.10, Vector3(0.52, -0.18, -0.46), Vector3(34.0, -14.0, 78.0)],
			[3.34, Vector3(0.50, -0.22, -0.44), Vector3(28.0, -10.0, 78.0), HOLD],
			[4.0, Vector3(0.38, -0.36, -0.36), Vector3(10.0, 0.0, 70.0), HOLD],
		], time)
	else:
		pose = _act(side, [
			[0.0, Vector3(0.38, -0.36, -0.36), Vector3(10.0, 0.0, 70.0), HOLD],
			[0.20, Vector3(0.34, -0.39, -0.42), Vector3(-32.0, -22.0, 62.0), HOLD],
			[TOSSED.x, Vector3(0.28, -0.24, -0.52), Vector3(28.0, 14.0, 88.0)],
			[0.50, Vector3(0.27, -0.18, -0.55), Vector3(40.0, 4.0, 104.0)],
			[TOSSED.y, Vector3(0.25, -0.20, -0.53), Vector3(10.0, -6.0, 104.0)],
			[0.86, Vector3(0.21, -0.31, -0.48), Vector3(-30.0, -10.0, 78.0)],
			# The edge in front of the eyes, the back of the hand ahead.
			[1.12, Vector3(0.11, -0.03, -0.50), Vector3(-8.0, 6.0, 104.0)],
			[1.28, Vector3(0.09, -0.02, -0.50), Vector3(-14.0, 14.0, 88.0)],
			[1.46, Vector3(0.02, -0.03, -0.46), Vector3(-34.0, 18.0, 80.0), HOLD],
			[1.57, Vector3(0.40, -0.08, -0.54), Vector3(30.0, 6.0, 66.0)],
			[1.70, Vector3(0.52, -0.08, -0.42), Vector3(50.0, 10.0, 62.0), HOLD],
			[1.86, Vector3(0.36, -0.34, -0.44), Vector3(-30.0, -10.0, 88.0)],
			[TURNED_BACK.x, Vector3(0.29, -0.24, -0.51), Vector3(20.0, 6.0, 100.0)],
			[2.12, Vector3(0.28, -0.17, -0.54), Vector3(38.0, 2.0, 110.0)],
			[TURNED_BACK.y, Vector3(0.28, -0.22, -0.51), Vector3(6.0, -4.0, 98.0)],
			[2.44, Vector3(0.27, -0.30, -0.48), Vector3(-22.0, -8.0, 80.0)],
			[CROSSED, Vector3(0.14, -0.21, -0.58), Vector3(4.0, -16.0, 60.0), HOLD],
			[PARTED - 0.06, Vector3(0.20, -0.28, -0.52), Vector3(-4.0, -14.0, 52.0)],
			[PARTED + 0.08, Vector3(0.54, -0.14, -0.48), Vector3(40.0, -12.0, 74.0)],
			[3.32, Vector3(0.51, -0.19, -0.45), Vector3(32.0, -10.0, 76.0), HOLD],
			[4.0, Vector3(0.38, -0.36, -0.36), Vector3(10.0, 0.0, 70.0), HOLD],
		], time)
	# Steel on steel.
	var grind := smoothstep(CROSSED, CROSSED + 0.08, time) * (1.0 - smoothstep(PARTED - 0.05, PARTED, time))
	pose.origin += Vector3(sin(time * 83.0 + side), cos(time * 71.0), 0.0) * 0.004 * grind
	return pose


func _inspect_dagger(side: float, time: float, hand: Transform3D) -> Transform3D:
	var fist := HandAct.in_fist(side, 1.0, GRIP_RADIUS, _grip())
	if side < 0.0:
		return hand * fist
	var reverse := HandAct.in_fist(side, 1.0, GRIP_RADIUS, _grip(), 0.25, true)
	var middle := Vector3(0.0, 0.16, 0.0)
	if time > TOSSED.x and time < TOSSED.y:
		return HandAct.thrown(_inspect_hand(side, TOSSED.x) * fist, _inspect_hand(side, TOSSED.y) * reverse, middle,
				(time - TOSSED.x) / (TOSSED.y - TOSSED.x), Vector3(0.0, 0.17, -0.07), -1.0)
	if time > TURNED_BACK.x and time < TURNED_BACK.y:
		return HandAct.thrown(_inspect_hand(side, TURNED_BACK.x) * reverse, _inspect_hand(side, TURNED_BACK.y) * fist, middle,
				(time - TURNED_BACK.x) / (TURNED_BACK.y - TURNED_BACK.x), Vector3(0.0, 0.19, -0.07), -1.0)
	return hand * (reverse if time >= TOSSED.y and time <= TURNED_BACK.x else fist)


func _inspect_fingers(side: float, time: float) -> PackedFloat32Array:
	if side < 0.0:
		return PackedFloat32Array(FIST)
	return HandAct.fingers([
		[0.0, FIST], [TOSSED.x - 0.04, FIST], [TOSSED.x + 0.03, SPREAD], [TOSSED.y - 0.07, OPEN], [TOSSED.y + 0.01, FIST],
		[TURNED_BACK.x - 0.04, FIST], [TURNED_BACK.x + 0.03, SPREAD], [TURNED_BACK.y - 0.07, OPEN], [TURNED_BACK.y + 0.01, FIST], [4.0, FIST]], time)


func _inspect_shut(side: float, time: float) -> float:
	if side < 0.0:
		return 1.0
	var out := 0.0
	for flight: Vector2 in [TOSSED, TURNED_BACK]:
		out = maxf(out, smoothstep(flight.x - 0.02, flight.x + 0.01, time) * (1.0 - smoothstep(flight.y - 0.02, flight.y + 0.02, time)))
	return 1.0 - out

#endregion


## Hooks: up out of the hip, from outside around the guard, and down over it with the wrist snapping last.
func _cut_hand(side: float, time: float) -> Transform3D:
	var rest: Array = [QUICK_DURATION, Vector3(0.38, -0.36, -0.36), Vector3(10.0, 0.0, 70.0), HOLD]
	var from: Array = [0.0, Vector3(0.40, -0.34, -0.34), Vector3(14.0, 0.0, 70.0), HOLD]
	var keys: Array
	match _cut / 2 % 3:
		0:
			keys = [from,
				[0.032, Vector3(0.48, -0.42, -0.26), Vector3(-20.0, -24.0, 120.0)],
				[QUICK_IMPACT, Vector3(0.22, -0.20, -0.60), Vector3(4.0, -6.0, 136.0)],
				[0.115, Vector3(-0.10, 0.02, -0.52), Vector3(-26.0, 22.0, 150.0)],
				[0.17, Vector3(-0.17, 0.05, -0.44), Vector3(-36.0, 28.0, 152.0), HOLD],
				[0.27, Vector3(-0.08, -0.10, -0.44), Vector3(-24.0, 14.0, 130.0)], rest]
		1:
			keys = [from,
				[0.032, Vector3(0.58, -0.14, -0.28), Vector3(46.0, 0.0, 96.0)],
				[QUICK_IMPACT, Vector3(0.24, -0.15, -0.60), Vector3(0.0, -6.0, 106.0)],
				[0.115, Vector3(-0.14, -0.24, -0.50), Vector3(-46.0, 4.0, 112.0)],
				[0.17, Vector3(-0.20, -0.28, -0.42), Vector3(-54.0, 8.0, 112.0), HOLD],
				[0.27, Vector3(-0.12, -0.31, -0.42), Vector3(-40.0, 0.0, 100.0)], rest]
		_:
			keys = [from,
				[0.032, Vector3(0.10, 0.02, -0.34), Vector3(-6.0, 28.0, 48.0)],
				[QUICK_IMPACT, Vector3(0.22, -0.12, -0.62), Vector3(8.0, -4.0, 52.0)],
				[0.115, Vector3(0.46, -0.32, -0.50), Vector3(30.0, -30.0, 66.0)],
				[0.17, Vector3(0.52, -0.38, -0.42), Vector3(34.0, -36.0, 72.0), HOLD],
				[0.27, Vector3(0.48, -0.38, -0.40), Vector3(26.0, -20.0, 72.0)], rest]
	if _connected:
		# The hook catches and is ripped back.
		keys = keys.slice(0, 3) + [[0.105, (keys[2][1] as Vector3) + Vector3(-0.02, -0.01, -0.03), (keys[2][2] as Vector3) + Vector3(-10.0, 0.0, 6.0), HOLD],
			[0.20, Vector3(0.40, -0.24, -0.26), Vector3(20.0, 16.0, 96.0), HOLD], rest]
	return _act(side, keys, time, 0.012)


func set_crow(_on: bool) -> void:
	pass


## The sharpened edges blaze.
func set_burning(on: bool) -> void:
	if on != _burning:
		_burning = on
		_glow.set_shader_parameter("emission_energy", 4.5 if on else 1.6)
		_trail_color = Color(0.55, 1.0, 0.65) if on else Color(0.32, 0.85, 0.55)


func _build_viewmodel(rig_root: Node3D) -> void:
	var suit := _register_material(ShadWeapon.suit(0.007, 0.0))
	var plate := _register_material(ShadWeapon.plate(0.006, 0.0))
	var wrap := _register_material(ShadWeapon.wrap(0.006, 0.0))
	var blade := _register_material(ShadWeapon.blade(0.005, 0.0))
	_glow = _register_material(ShadWeapon.glow(0.004, 0.0))
	_fade_material = MorviWeapon.create_fade_material()
	_fade_material.set_shader_parameter("core_color", Color(0.01, 0.10, 0.07))
	_fade_material.set_shader_parameter("rim_color", Color(0.30, 1.0, 0.58))
	_trail_color = Color(0.32, 0.85, 0.55)
	var kinds := {"blade": blade, "glow": _glow, "plate": plate, "wrap": wrap}
	_left_root = _build_side(rig_root, kinds)
	_right_root = _build_side(rig_root, kinds)
	_left_dagger = _left_root.get_child(0)
	_right_dagger = _right_root.get_child(0)
	_left_hand = _build_glove(rig_root, -1.0, suit, wrap, plate)
	_right_hand = _build_glove(rig_root, 1.0, suit, wrap, plate)
	_left_arm = _build_sleeve(rig_root, suit, wrap, plate)
	_right_arm = _build_sleeve(rig_root, suit, wrap, plate)
	# Parts that only Morvi shows.
	_human_rig = Node3D.new()
	_phase_cloak_l = Node3D.new()
	_phase_cloak_r = Node3D.new()
	_fp_wing_l = Node3D.new()
	_fp_wing_r = Node3D.new()
	for node: Node3D in [_human_rig, _phase_cloak_l, _phase_cloak_r, _fp_wing_l, _fp_wing_r]:
		rig_root.add_child(node)
	for mesh in _meshes:
		_original_materials.append(mesh.material_override)


func _build_side(rig_root: Node3D, kinds: Dictionary) -> Node3D:
	var root := Node3D.new()
	rig_root.add_child(root)
	var pivot := Node3D.new()
	pivot.position = DAGGER_LOCAL_POS
	pivot.rotation_degrees = DAGGER_LOCAL_ROT_DEG
	root.add_child(pivot)
	for part: Array in ShadWeapon.blade_parts():
		_add_part(pivot, part[0], kinds[part[1]], "Blade")
	return root


func _build_glove(rig_root: Node3D, side: float, suit: Material, wrap: Material, plate: Material) -> ViewHand:
	var hand := ViewHand.new()
	rig_root.add_child(hand)
	hand.build(side, _add_part, wrap, suit, suit)
	_add_part(hand.palm, ToonSculpt.chamfered_block(Vector3(0.066, 0.012, 0.050), 0.005, 0.7, 1.0), plate, "HandPlate", Vector3(0.0, 0.023, 0.004))
	return hand


func _build_sleeve(rig_root: Node3D, suit: Material, wrap: Material, plate: Material) -> Arm:
	var arm := Arm.new()
	arm.forearm_length = 0.42
	arm.upper_length = 0.56
	rig_root.add_child(arm.forearm)
	rig_root.add_child(arm.upper)
	var turn := Vector3(90.0, 0.0, 0.0)
	_add_part(arm.forearm, ToonSculpt.cached("shad_vm_wrap", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.035, 0.035, -0.012, 0.0, 0.84], [0.043, 0.043, 0.010, 0.0, 1.05], [0.041, 0.041, 0.036, 0.0, 0.94], [0.046, 0.046, 0.058, 0.0, 1.05],
			[0.044, 0.044, 0.084, 0.0, 0.94], [0.049, 0.049, 0.108, 0.0, 1.05], [0.044, 0.044, 0.126, 0.0, 0.84]], 14)), wrap, "Wrap", Vector3.ZERO, turn)
	_add_part(arm.forearm, ToonSculpt.cached("shad_vm_sleeve", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([[0.044, 0.044, 0.100, 0.0, 0.88], [0.052, 0.052, 0.22, 0.0, 1.02], [0.056, 0.056, 0.43, 0.0, 0.92]], 14)), suit, "Sleeve", Vector3.ZERO, turn)
	_add_part(arm.forearm, MorviWeapon.merge_cached("shad_vm_fang", func() -> Array:
		# A blade-like plate lies on the forearm.
		return [[ToonSculpt.curved_tube_shaded(
			PackedVector3Array([Vector3(0.0, 0.048, 0.070), Vector3(0.0, 0.060, 0.150), Vector3(0.0, 0.074, 0.280), Vector3(0.0, 0.110, 0.420)]),
			PackedFloat32Array([0.016, 0.040, 0.034, 0.003]), PackedFloat32Array([0.94, 1.0, 1.04, 1.12]), 8, Vector2(1.0, 0.36)), Transform3D.IDENTITY]]), plate, "Fang")
	_add_part(arm.upper, ToonSculpt.cached("shad_vm_upper", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([[0.050, 0.050, -0.05, 0.0, 0.84], [0.064, 0.064, 0.08, 0.0, 1.0], [0.074, 0.074, 0.34, 0.0, 1.04], [0.078, 0.078, 0.82, 0.0, 0.88]], 12)), suit, "UpperArm", Vector3.ZERO, turn)
	return arm


func _blade_edges_for_hand(hand_xf: Transform3D) -> PackedVector3Array:
	var blade := hand_xf * MorviWeapon.xf(DAGGER_LOCAL_POS, DAGGER_LOCAL_ROT_DEG)
	return PackedVector3Array([blade * Vector3(0.0, ShadWeapon.TIP, -0.06), blade * Vector3(0.0, 0.18, 0.0)])


func _regrips(side: float) -> Array:
	if _gesture == &"inspect":
		return []
	return super(side)


func _extra_gesture(time: float, hands: Array[Vector3]) -> Array[Vector3]:
	var right: Array = []
	var left: Array = []
	match _gesture:
		&"claws":
			# Both blades reach out while the body whirls.
			var wide := smoothstep(0.0, 0.07, time) * (1.0 - smoothstep(0.34, 0.45, time))
			var wave := sin(time * 30.0) * 0.05
			return [hands[0].lerp(Vector3(-0.50, -0.14 + wave, -0.50), wide), hands[1].lerp(Vector3(0.0, 0.75, 1.15), wide),
					hands[2].lerp(Vector3(0.44, -0.12 - wave, -0.52), wide), hands[3].lerp(Vector3(0.0, -0.45, -1.15), wide)]
		&"shade", &"command":
			# The left hand sends the shadow off.
			left = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.08, Vector3(0.12, -0.24, -0.36), Vector3(0.30, 0.90, 0.60), HOLD],
				[0.17, Vector3(0.14, -0.10, -0.64), Vector3(-0.30, 0.10, 0.10)],
				[0.24, Vector3(0.15, -0.12, -0.62), Vector3(-0.35, 0.10, 0.12), HOLD],
				[0.40, REST_POS, REST_ROT, HOLD],
			]
			right = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.16, Vector3(0.44, -0.30, -0.36), Vector3(0.20, -0.10, -0.20), HOLD],
				[0.40, REST_POS, REST_ROT, HOLD],
			]
		&"sharpen":
			# The edges scrape along each other and part in a shower of sparks.
			right = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.12, Vector3(0.14, -0.20, -0.44), Vector3(0.40, 0.10, 0.90), HOLD],
				[0.32, Vector3(0.20, -0.14, -0.50), Vector3(0.30, 0.10, 0.80), HOLD],
				[0.40, Vector3(0.52, -0.16, -0.44), Vector3(0.20, -0.35, -0.70), HOLD],
				[0.55, REST_POS, REST_ROT, HOLD],
			]
			left = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.12, Vector3(0.12, -0.20, -0.47), Vector3(0.40, 0.10, 0.90), HOLD],
				[0.32, Vector3(0.06, -0.24, -0.44), Vector3(0.45, 0.10, 0.80), HOLD],
				[0.40, Vector3(0.52, -0.16, -0.44), Vector3(0.20, -0.35, -0.70), HOLD],
				[0.55, REST_POS, REST_ROT, HOLD],
			]
		&"umbra":
			# Gathers the dark between the crossed blades, drives it into the floor and drags the dome up out of it.
			right = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.12, Vector3(0.09, -0.15, -0.48), Vector3(0.52, 0.06, 0.78)],
				[0.32, Vector3(0.13, -0.09, -0.38), Vector3(0.80, 0.06, 0.96), HOLD],
				[0.42, Vector3(0.38, -0.40, -0.52), Vector3(-0.62, 0.20, -0.10)],
				[0.49, Vector3(0.42, -0.36, -0.46), Vector3(-0.48, 0.20, -0.22)],
				[0.72, Vector3(0.52, -0.14, -0.44), Vector3(0.40, -0.10, -0.50)],
				[0.90, REST_POS, REST_ROT, HOLD],
			]
			left = right
		_:
			return hands
	var shown := act_pair(right, left, time, 0.018)
	if _gesture == &"umbra":
		var strain := smoothstep(0.08, 0.30, time) * (1.0 - smoothstep(0.32, 0.38, time)) + 0.7 * _toss(time, 0.48, 0.80)
		shown[0] += Vector3(sin(time * 78.0), cos(time * 69.0), 0.0) * 0.008 * strain
		shown[2] += Vector3(cos(time * 74.0), sin(time * 81.0), 0.0) * 0.008 * strain
	return shown


func _gesture_camera(time: float) -> Vector3:
	match _gesture:
		&"claws":
			return Vector3(-1.0, 0.0, 5.0) * sin(PI * clampf(time / 0.45, 0.0, 1.0))
		&"shade", &"command":
			return Vector3(-2.2, 1.0, 0.0) * sin(PI * clampf((time - 0.08) / 0.30, 0.0, 1.0))
		&"sharpen":
			return Vector3(1.6, 0.0, 0.0) * sin(PI * clampf((time - 0.30) / 0.22, 0.0, 1.0))
		&"umbra":
			return Vector3(2.0, 0.0, 0.0) * sin(PI * clampf(time / 0.35, 0.0, 1.0)) + Vector3(-4.0, 0.0, 0.0) * sin(PI * clampf((time - 0.32) / 0.45, 0.0, 1.0))
		&"inspect":
			return sample_keys([[0.0, Vector3.ZERO, Vector3.ZERO, HOLD], [0.55, Vector3(1.3, -0.8, -0.8), Vector3.ZERO],
				[0.86, Vector3(-1.8, -0.4, 0.4), Vector3.ZERO], [1.44, Vector3(0.4, 0.5, 1.2), Vector3.ZERO, HOLD],
				[1.64, Vector3(-0.6, -2.4, -2.6), Vector3.ZERO], [2.14, Vector3(1.0, -0.5, -0.5), Vector3.ZERO],
				[2.42, Vector3(-1.4, 0.0, 0.3), Vector3.ZERO], [PARTED - 0.06, Vector3(-0.9, 0.0, 0.0), Vector3.ZERO, HOLD],
				[PARTED + 0.10, Vector3(1.7, 0.0, 0.0), Vector3.ZERO, HOLD], [4.0, Vector3.ZERO, Vector3.ZERO, HOLD]], time)[0]
	return super(time)


func _draw_gesture_trail() -> void:
	_gesture_trail.clear_surfaces()
