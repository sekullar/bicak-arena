extends "res://art/weapons/morvi_viewmodel.gd"
## Shad in first person: wrapped hands with two hooked blades. Arms and swings come from Morvi.

var _glow: ShaderMaterial
var _burning := false


func _leads() -> bool:
	return false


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


func _get_inspect_duration() -> float:
	return 3.6


## Holds one blade before the hood, drags the other along its whole edge, and lets both whirl away.
func _inspect_hands(time: float) -> Array[Vector3]:
	return act_pair([
		[0.0, REST_POS, REST_ROT, HOLD],
		[0.12, Vector3(0.37, -0.34, -0.42), Vector3(0.08, 0.20, 0.15), HOLD],
		[0.48, Vector3(0.12, -0.24, -0.46), Vector3(0.62, 0.20, 0.60)],
		[0.85, Vector3(0.10, -0.23, -0.45), Vector3(0.66, 0.10, 0.86)],
		[1.20, Vector3(0.10, -0.22, -0.46), Vector3(0.62, 0.06, 0.80)],
		[1.70, Vector3(0.13, -0.24, -0.45), Vector3(0.60, 0.08, 0.92), HOLD],
		[1.86, Vector3(0.50, -0.20, -0.42), Vector3(0.36, -0.55, -0.72)],
		[2.15, Vector3(0.44, -0.27, -0.43), Vector3(0.20, -0.25, -0.35)],
		[2.75, Vector3(0.39, -0.24, -0.45), Vector3(0.28, 0.05, 0.05)],
		[3.02, Vector3(0.34, -0.31, -0.44), Vector3(0.14, 0.26, 0.26)],
		[3.6, REST_POS, REST_ROT, HOLD],
	], [
		[0.0, REST_POS, REST_ROT, HOLD],
		[0.42, Vector3(0.40, -0.33, -0.42), Vector3(0.12, 0.10, 0.10)],
		[0.72, Vector3(0.36, -0.30, -0.42), Vector3(0.15, 0.20, 0.20), HOLD],
		[1.00, Vector3(0.06, -0.12, -0.50), Vector3(0.52, 0.10, 0.92)],
		[1.35, Vector3(0.13, -0.20, -0.48), Vector3(0.55, 0.08, 0.92)],
		[1.72, Vector3(0.22, -0.30, -0.45), Vector3(0.60, 0.05, 0.96), HOLD],
		[1.94, Vector3(0.50, -0.24, -0.42), Vector3(0.30, -0.50, -0.68)],
		[2.26, Vector3(0.43, -0.26, -0.43), Vector3(0.22, -0.25, -0.32)],
		[2.88, Vector3(0.38, -0.25, -0.45), Vector3(0.28, 0.05, 0.05)],
		[3.14, Vector3(0.34, -0.31, -0.44), Vector3(0.14, 0.26, 0.26)],
		[3.6, REST_POS, REST_ROT, HOLD],
	], time)


func _inspect_spin(time: float) -> Vector2:
	var right := 1.0 - pow(1.0 - clampf((time - 1.88) / 0.95, 0.0, 1.0), 2.0)
	var left := 1.0 - pow(1.0 - clampf((time - 1.98) / 0.95, 0.0, 1.0), 2.0)
	return Vector2(left, right) * TAU * 3.0


func _regrips(side: float) -> Array:
	if _gesture == &"inspect":
		return [1.05, 2.98] if side > 0.0 else [0.55, 3.10]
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
			return sample_keys([[0.0, Vector3.ZERO, Vector3.ZERO, HOLD], [0.60, Vector3(-0.8, -1.4, -1.2), Vector3.ZERO],
				[1.10, Vector3(1.0, 0.6, 0.8), Vector3.ZERO], [1.70, Vector3(-1.6, 1.4, 1.6), Vector3.ZERO, HOLD],
				[1.90, Vector3(-2.4, 0.0, -0.8), Vector3.ZERO], [2.9, Vector3.ZERO, Vector3.ZERO, HOLD]], time)[0]
	return super(time)


func _draw_gesture_trail() -> void:
	_gesture_trail.clear_surfaces()
