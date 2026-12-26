extends "res://art/weapons/morvi_viewmodel.gd"
## Zappi in first person: a power plug with blades for prongs in the right hand, sparks on the fingers of the
## left one. Arms and grip come from Morvi.

var _glow: ShaderMaterial
var _arcs := ImmediateMesh.new()
var _arc_frame := -1


func _leads() -> bool:
	return false


func set_crow(_on: bool) -> void:
	pass


func _build_viewmodel(rig_root: Node3D) -> void:
	var fur := _register_material(ZappiWeapon.fur(0.006, 0.0))
	var pale := _register_material(ZappiWeapon.pale(0.005, 0.0))
	var jacket := _register_material(ZappiWeapon.jacket(0.007, 0.0))
	var rubber := _register_material(ZappiWeapon.rubber(0.006, 0.0))
	var copper := _register_material(ZappiWeapon.copper(0.005, 0.0))
	var steel := _register_material(ZappiWeapon.steel(0.005, 0.0))
	_glow = _register_material(ZappiWeapon.glow(0.006, 0.0))
	_fade_material = MorviWeapon.create_fade_material()
	_trail_color = Color(1.0, 0.86, 0.25)

	var kinds := {"steel": steel, "glow": _glow, "rubber": rubber, "jacket": jacket, "copper": copper}
	_left_root = _build_side(rig_root, [], kinds)
	_right_root = _build_side(rig_root, ZappiWeapon.plug_parts(), kinds)
	_left_dagger = _left_root.get_child(0)
	_right_dagger = _right_root.get_child(0)
	_left_hand = _build_glove(rig_root, -1.0, fur, rubber, jacket, pale)
	_right_hand = _build_glove(rig_root, 1.0, fur, rubber, jacket, pale)
	_left_arm = _build_sleeve(rig_root, jacket, pale, rubber)
	_right_arm = _build_sleeve(rig_root, jacket, pale, rubber)
	# Parts that only Morvi shows.
	_human_rig = Node3D.new()
	_phase_cloak_l = Node3D.new()
	_phase_cloak_r = Node3D.new()
	_fp_wing_l = Node3D.new()
	_fp_wing_r = Node3D.new()
	for node: Node3D in [_human_rig, _phase_cloak_l, _phase_cloak_r, _fp_wing_l, _fp_wing_r]:
		rig_root.add_child(node)
	var arcs := MeshInstance3D.new()
	arcs.name = "Arcs"
	arcs.mesh = _arcs
	arcs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig_root.add_child(arcs)
	for mesh in _meshes:
		_original_materials.append(mesh.material_override)


func _build_side(rig_root: Node3D, parts: Array, kinds: Dictionary) -> Node3D:
	var root := Node3D.new()
	rig_root.add_child(root)
	var pivot := Node3D.new()
	pivot.position = DAGGER_LOCAL_POS
	pivot.rotation_degrees = DAGGER_LOCAL_ROT_DEG
	root.add_child(pivot)
	for part: Array in parts:
		_add_part(pivot, part[0], kinds[part[1]], "Plug")
	return root


func _build_glove(rig_root: Node3D, side: float, fur: Material, rubber: Material, jacket: Material, pale: Material) -> ViewHand:
	var hand := ViewHand.new()
	rig_root.add_child(hand)
	# Fingerless work gloves, white paw tips.
	hand.build(side, _add_part, rubber, fur, pale)
	_add_part(hand.palm, SparkFx.sign_mesh(), jacket, "Sign", Vector3(0.0, 0.021, -0.002), Vector3(-90.0, 0.0, 0.0)).scale = Vector3(0.075, 0.062, 0.06)
	return hand


func _build_sleeve(rig_root: Node3D, jacket: Material, pale: Material, rubber: Material) -> Arm:
	var arm := Arm.new()
	arm.forearm_length = 0.42
	arm.upper_length = 0.56
	rig_root.add_child(arm.forearm)
	rig_root.add_child(arm.upper)
	var turn := Vector3(90.0, 0.0, 0.0)
	_add_part(arm.forearm, ToonSculpt.cached("zappi_vm_strap", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.036, 0.036, -0.010, 0.0, 0.86], [0.046, 0.046, 0.006, 0.0, 1.08], [0.044, 0.044, 0.050, 0.0, 0.9],
		], 14)), rubber, "Strap", Vector3.ZERO, turn)
	_add_part(arm.forearm, ToonSculpt.cached("zappi_vm_cuff", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.046, 0.046, 0.044, 0.0, 0.9], [0.060, 0.060, 0.054, 0.0, 1.08], [0.060, 0.060, 0.078, 0.0, 1.0], [0.052, 0.052, 0.090, 0.0, 0.86],
		], 14, true, true, 0.03, 9.0)), pale, "Cuff", Vector3.ZERO, turn)
	_add_part(arm.forearm, ToonSculpt.cached("zappi_vm_sleeve", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.052, 0.052, 0.084, 0.0, 0.84], [0.066, 0.066, 0.115, 0.0, 1.04], [0.062, 0.062, 0.17, 0.0, 0.94], [0.068, 0.068, 0.22, 0.0, 1.05],
			[0.063, 0.063, 0.28, 0.0, 0.95], [0.066, 0.066, 0.43, 0.0, 0.95],
		], 14)), jacket, "Sleeve", Vector3.ZERO, turn)
	_add_part(arm.forearm, ToonSculpt.cached("zappi_vm_band", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.064, 0.064, 0.190, 0.0, 0.9], [0.071, 0.071, 0.200, 0.0, 1.1], [0.071, 0.071, 0.228, 0.0, 1.1], [0.064, 0.064, 0.238, 0.0, 0.9],
		], 14)), rubber, "Band", Vector3.ZERO, turn)
	_add_part(arm.upper, ToonSculpt.cached("zappi_vm_upper", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.058, 0.058, -0.05, 0.0, 0.84], [0.074, 0.074, 0.08, 0.0, 1.0], [0.084, 0.084, 0.34, 0.0, 1.04], [0.088, 0.088, 0.82, 0.0, 0.88],
		], 12)), jacket, "UpperArm", Vector3.ZERO, turn)
	return arm


func play_attack(heavy: bool) -> void:
	super(heavy)
	# There is only one weapon; quick cuts go there and back instead.
	_attack_hand = 1


func _pose_hands(delta: float, spin: Vector2, _freedom: float) -> void:
	var grip := _right_root.transform * MorviWeapon.xf(DAGGER_LOCAL_POS, DAGGER_LOCAL_ROT_DEG)
	_hold(_right_hand, smoothstep(0.1, 0.9, absf(wrapf(spin.y, -PI, PI))))
	_place_hand(_right_hand, _right_arm, grip * Vector3(0.0, -0.010, 0.0), grip.basis.y, 0.019, Transform3D.IDENTITY, 0.0,
			Vector3(0.48, -0.44, 0.26), Vector3(0.78, -1.0, 0.0))
	_right_hand.advance(delta, _idle_time)
	_left_fingers()
	_place_hand(_left_hand, _left_arm, Vector3.ZERO, Vector3.UP, 0.01, _left_root.transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.030)),
			1.0, Vector3(-0.48, -0.44, 0.26), Vector3(-0.78, -1.0, 0.0))
	_left_hand.advance(delta, _idle_time)


## Bend of thumb and fingers of the empty hand.
func _left_fingers() -> void:
	var goal := PackedFloat32Array()
	for i in 5:
		goal.append(0.24 + 0.09 * sin(_idle_time * 1.9 - i * 0.7) + 0.05 * i)
	var spread := 0.4
	var time := _gesture_time
	if _attack_active:
		goal = PackedFloat32Array([0.6, 0.7, 0.75, 0.8, 0.85])
	match _gesture:
		&"orb":
			var thrown := smoothstep(0.13, 0.19, time)
			for i in 5:
				goal[i] = lerpf(0.42, 0.0, thrown)
			spread = 1.1
		&"thunder", &"spark":
			goal = PackedFloat32Array([0.7, 0.85, 0.9, 0.9, 0.9])
		&"bounce":
			for i in 5:
				goal[i] = 0.06 + 0.05 * sin(_idle_time * 40.0 + i * 2.0)
			spread = 1.2
		&"inspect":
			# Points at the prongs, gets a shock and shakes it off.
			var blown := _part(time, 2.45, 2.65) * (1.0 - _part(time, 3.0, 3.3))
			for i in 5:
				goal[i] = lerpf(goal[i], 0.12 + 0.05 * sin(time * 9.0 - i), blown)
			var pointing := _part(time, 0.7, 1.1) * (1.0 - _part(time, 1.62, 1.68))
			goal[1] = lerpf(goal[1], 0.02, pointing)
			for i: int in [0, 2, 3, 4]:
				goal[i] = lerpf(goal[i], 0.85, pointing)
			var shocked := _part(time, 1.62, 1.68) * (1.0 - _part(time, 2.3, 2.7))
			for i in 5:
				goal[i] = lerpf(goal[i], 0.02 + 0.10 * sin(time * 60.0 + i), shocked)
			spread = lerpf(spread, 1.3, shocked)
	_left_hand.set_goal(goal, spread)


func _blade_edges_for_hand(hand: Transform3D) -> PackedVector3Array:
	var plug := hand * MorviWeapon.xf(DAGGER_LOCAL_POS, DAGGER_LOCAL_ROT_DEG)
	return PackedVector3Array([plug * Vector3(0.0, ZappiWeapon.TIP, 0.0), plug * Vector3(0.0, 0.18, 0.0)])


func _blade_edges(time: float) -> Array[PackedVector3Array]:
	var edges: Array[PackedVector3Array] = []
	var pose := _hand_attack_pose(1.0, time)
	var hand := Transform3D(Basis.from_euler(pose[1]), pose[0])
	if _attack_heavy:
		# A thrust shows no side to the eye; its lightning is enough.
		return edges
	edges.append(_blade_edges_for_hand(hand))
	return edges


#region Swings

## Quick: a cut to the left, the next one back to the right. Heavy: the plug is rammed into the enemy.
func _hand_attack_pose(side: float, time: float) -> Array[Vector3]:
	if side < 0.0:
		return _guard_pose(time)
	var keys: Array
	if _attack_heavy:
		var contact := [HEAVY_IMPACT, Vector3(0.12, -0.24, -0.66), Vector3(-0.30, 0.16, 0.06)]
		if time <= HEAVY_IMPACT:
			keys = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.155, Vector3(0.38, -0.27, -0.29), Vector3(-0.22, 0.24, -0.25), HOLD],
				contact,
			]
		else:
			keys = [
				contact,
				[0.31, Vector3(0.11, -0.24, -0.69 if not _connected else -0.63), Vector3(-0.32, 0.17, 0.08), HOLD],
				[0.44, Vector3(0.12, -0.25, -0.65 if not _connected else -0.61), Vector3(-0.28, 0.18, 0.12), HOLD],
				[HEAVY_DURATION, REST_POS, REST_ROT, HOLD],
			]
		return _swing_pose(keys, time)
	var to_left := _cut % 2 == 1
	var contact := [QUICK_IMPACT, Vector3(0.18, -0.12, -0.55), Vector3(-0.10, 0.05, 0.05)]
	var cocked := [0.032, Vector3(0.50, -0.11, -0.42), Vector3(0.34, -0.72, -0.80), HOLD]
	var through := [0.125, Vector3(-0.10, -0.17, -0.47), Vector3(-0.22, 0.88, 1.00)]
	var spent := [0.185, Vector3(-0.13, -0.22, -0.44), Vector3(-0.20, 0.95, 1.08), HOLD]
	if not to_left:
		cocked = [0.032, Vector3(-0.02, -0.17, -0.42), Vector3(0.32, 0.80, 1.10), HOLD]
		through = [0.125, Vector3(0.52, -0.13, -0.46), Vector3(-0.22, -0.85, -0.95)]
		spent = [0.185, Vector3(0.56, -0.18, -0.43), Vector3(-0.20, -0.92, -1.02), HOLD]
	if time <= QUICK_IMPACT:
		keys = [[0.0, REST_POS, REST_ROT, HOLD], cocked, contact]
	elif _connected:
		# Sticks for a moment, then slides off.
		keys = [
			contact,
			[0.15, (contact[1] as Vector3).lerp(through[1], 0.35), (contact[2] as Vector3).lerp(through[2], 0.35), HOLD],
			[QUICK_DURATION, REST_POS, REST_ROT, HOLD],
		]
	else:
		keys = [contact, through, spent, [QUICK_DURATION, REST_POS, REST_ROT, HOLD]]
	return _vary_cut(_swing_pose(keys, time), 1.0, time, [0.10, -0.38, 0.34, 0.0, -0.20])


## The empty hand balances the blow.
func _guard_pose(time: float) -> Array[Vector3]:
	var pose: Array[Vector3]
	if _attack_heavy:
		pose = sample_keys([
			[0.0, REST_POS, REST_ROT, HOLD],
			[0.15, Vector3(0.20, -0.20, -0.56), Vector3(0.30, 0.20, 0.30), HOLD],
			[0.27, Vector3(0.46, -0.34, -0.32), Vector3(0.20, 0.30, 0.55), HOLD],
			[HEAVY_DURATION, REST_POS, REST_ROT, HOLD],
		], time)
	else:
		pose = sample_keys([
			[0.0, REST_POS, REST_ROT, HOLD],
			[0.08, Vector3(0.42, -0.33, -0.39), Vector3(0.14, 0.24, 0.40), HOLD],
			[QUICK_DURATION, REST_POS, REST_ROT, HOLD],
		], time)
	return [pose[0] * Vector3(-1.0, 1.0, 1.0), pose[1] * Vector3(1.0, -1.0, -1.0)]


func _camera_pose(time: float) -> Vector3:
	var keys: Array
	if _attack_heavy:
		keys = [
			[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
			[0.155, Vector3(1.0, -2.2, -1.6), Vector3.ZERO, HOLD],
			[0.26, Vector3(-3.0, 2.0, 1.2), Vector3.ZERO, HOLD],
			[0.48, Vector3(0.5, 0.0, 0.0), Vector3.ZERO],
			[HEAVY_DURATION, Vector3.ZERO, Vector3.ZERO, HOLD],
		]
	else:
		var way := 1.0 if _cut % 2 == 1 else -1.0
		keys = [
			[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
			[0.032, Vector3(0.6, -1.2 * way, -1.4 * way), Vector3.ZERO, HOLD],
			[0.09, Vector3(-1.0, 2.2 * way, 2.4 * way), Vector3.ZERO, HOLD],
			[QUICK_DURATION, Vector3.ZERO, Vector3.ZERO, HOLD],
		]
	return sample_keys(keys, time)[0] * (PI / 180.0)

#endregion

#region Gestures

func _get_inspect_duration() -> float:
	return 3.7


## Flips the plug, looks at both sides, touches it with a finger, gets a shock, shakes it off and blows on the paw.
func _inspect_hands(time: float) -> Array[Vector3]:
	var shown := act_pair([
		[0.0, REST_POS, REST_ROT, HOLD],
		[0.14, Vector3(0.32, -0.34, -0.43), Vector3(0.05, 0.22, 0.20), HOLD],
		[0.36, Vector3(0.20, -0.18, -0.46), Vector3(0.48, 0.25, 0.20)],
		[0.62, Vector3(0.18, -0.20, -0.47), Vector3(0.42, 0.20, 0.15)],
		[0.80, Vector3(0.17, -0.27, -0.48), Vector3(0.30, 0.12, 0.10)],
		[1.05, Vector3(0.16, -0.22, -0.48), Vector3(0.44, -0.08, 0.12)],
		[1.62, Vector3(0.16, -0.21, -0.47), Vector3(0.46, 0.06, 0.16), HOLD],
		[1.74, Vector3(0.30, -0.27, -0.40), Vector3(0.14, 0.05, -0.22)],
		[1.96, Vector3(0.27, -0.24, -0.45), Vector3(0.32, 0.25, 0.02)],
		[2.50, Vector3(0.32, -0.29, -0.45), Vector3(0.20, 0.35, 0.24)],
		[3.7, REST_POS, REST_ROT, HOLD],
	], [
		[0.0, REST_POS, REST_ROT, HOLD],
		[0.55, Vector3(0.36, -0.29, -0.44), Vector3(0.22, 0.20, 0.14)],
		[1.12, Vector3(0.20, -0.17, -0.46), Vector3(0.45, 0.72, 0.22)],
		[1.26, Vector3(0.17, -0.14, -0.47), Vector3(0.45, 0.82, 0.25)],
		[1.40, Vector3(0.19, -0.15, -0.46), Vector3(0.45, 0.78, 0.22)],
		[1.60, Vector3(0.105, -0.10, -0.47), Vector3(0.45, 0.92, 0.25), HOLD],
		[1.72, Vector3(0.44, -0.04, -0.38), Vector3(1.02, 0.15, 0.35)],
		[1.90, Vector3(0.41, -0.14, -0.41), Vector3(0.80, 0.20, 0.30)],
		[2.30, Vector3(0.38, -0.18, -0.42), Vector3(0.78, 0.25, 0.30)],
		[2.62, Vector3(0.11, -0.19, -0.33), Vector3(0.80, 0.95, 0.75)],
		[3.02, Vector3(0.10, -0.18, -0.34), Vector3(0.86, 0.90, 0.70), HOLD],
		[3.7, REST_POS, REST_ROT, HOLD],
	], time)
	# Shakes the burnt fingers out of the wrist.
	var pain := _part(time, 1.70, 1.80) * (1.0 - _part(time, 2.1, 2.45))
	shown[1] += Vector3(0.10 * sin(time * 31.0), 0.0, 0.36 * sin(time * 34.0)) * pain
	shown[0] += Vector3(0.022 * sin(time * 34.0 + 0.8), 0.0, 0.0) * pain
	return shown


func _inspect_spin(time: float) -> Vector2:
	return Vector2(0.0, _part(time, 0.22, 0.75)) * TAU


func _extra_gesture(time: float, hands: Array[Vector3]) -> Array[Vector3]:
	var right: Array = []
	var left: Array = []
	match _gesture:
		&"orb":
			# The empty hand throws.
			left = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.09, Vector3(0.42, 0.00, -0.34), Vector3(1.05, -0.10, 0.10), HOLD],
				[0.19, Vector3(0.10, -0.08, -0.60), Vector3(0.05, 0.15, 0.20)],
				[0.27, Vector3(0.06, -0.18, -0.56), Vector3(-0.35, 0.20, 0.30), HOLD],
				[0.45, REST_POS, REST_ROT, HOLD],
			]
			right = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.16, Vector3(0.42, -0.32, -0.38), Vector3(0.20, 0.20, 0.10), HOLD],
				[0.45, REST_POS, REST_ROT, HOLD],
			]
		&"spark":
			# Pulled forward by the plug, the free arm streams behind.
			right = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.04, Vector3(0.30, -0.30, -0.36), Vector3(0.10, 0.20, 0.20), HOLD],
				[0.11, Vector3(0.14, -0.20, -0.68), Vector3(-0.34, 0.12, 0.00)],
				[0.20, Vector3(0.17, -0.23, -0.60), Vector3(-0.22, 0.16, 0.08)],
				[0.34, REST_POS, REST_ROT, HOLD],
			]
			left = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.05, Vector3(0.24, -0.20, -0.52), Vector3(0.30, 0.30, 0.20)],
				[0.15, Vector3(0.52, -0.30, -0.36), Vector3(-0.10, -0.45, 0.10)],
				[0.22, Vector3(0.50, -0.26, -0.38), Vector3(0.05, -0.40, 0.20)],
				[0.34, REST_POS, REST_ROT, HOLD],
			]
		&"thunder":
			# Dips, stabs the plug into the sky, and both hands haul the lightning down.
			right = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.05, Vector3(0.32, -0.38, -0.42), Vector3(-0.05, 0.20, 0.22), HOLD],
				[0.13, Vector3(0.23, 0.02, -0.46), Vector3(0.74, 0.05, 0.05)],
				[0.19, Vector3(0.23, 0.00, -0.44), Vector3(0.80, 0.05, 0.02), HOLD],
				[0.28, Vector3(0.12, -0.28, -0.58), Vector3(-0.62, 0.20, 0.18)],
				[0.35, Vector3(0.15, -0.23, -0.54), Vector3(-0.42, 0.20, 0.16)],
				[0.50, REST_POS, REST_ROT, HOLD],
			]
			left = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.07, Vector3(0.38, -0.34, -0.40), Vector3(0.10, 0.20, 0.25)],
				[0.18, Vector3(0.30, -0.08, -0.44), Vector3(0.95, 0.10, 0.10), HOLD],
				[0.29, Vector3(0.32, -0.34, -0.52), Vector3(-0.35, 0.10, 0.25)],
				[0.37, Vector3(0.36, -0.29, -0.47), Vector3(-0.05, 0.20, 0.28)],
				[0.50, REST_POS, REST_ROT, HOLD],
			]
		&"bounce":
			# Rubs the charge out of the prongs in small circles, winds up and lets the plug drag him along.
			right = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.12, Vector3(0.21, -0.19, -0.46), Vector3(0.44, 0.10, 0.25)],
				[0.27, Vector3(0.23, -0.17, -0.42), Vector3(0.52, 0.10, 0.20)],
				[0.35, Vector3(0.27, -0.21, -0.31), Vector3(0.42, 0.14, 0.12), HOLD],
				[0.42, Vector3(0.14, -0.20, -0.68), Vector3(-0.32, 0.14, 0.03)],
				[0.50, Vector3(0.16, -0.22, -0.63), Vector3(-0.25, 0.16, 0.05)],
				[0.75, REST_POS, REST_ROT, HOLD],
			]
			left = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.12, Vector3(0.17, -0.13, -0.46), Vector3(0.55, 0.65, 0.45)],
				[0.27, Vector3(0.17, -0.12, -0.42), Vector3(0.62, 0.65, 0.50)],
				[0.35, Vector3(0.22, -0.20, -0.33), Vector3(0.70, 0.55, 0.55), HOLD],
				[0.43, Vector3(0.50, -0.20, -0.44), Vector3(0.10, -0.35, 0.30)],
				[0.50, Vector3(0.52, -0.26, -0.38), Vector3(0.10, -0.25, 0.55)],
				[0.75, REST_POS, REST_ROT, HOLD],
			]
		_:
			return hands
	var shown := act_pair(right, left, time)
	if _gesture == &"bounce":
		var rub := smoothstep(0.08, 0.16, time) * (1.0 - smoothstep(0.28, 0.34, time))
		var shake := smoothstep(0.08, 0.30, time) * (1.0 - smoothstep(0.50, 0.62, time))
		var shiver := Vector3(sin(_idle_time * 85.0), cos(_idle_time * 73.0), 0.0) * 0.006 * shake
		shown[0] += Vector3(cos(time * 42.0), sin(time * 42.0), 0.0) * 0.026 * rub - shiver
		shown[2] += Vector3(-cos(time * 42.0), -sin(time * 42.0), 0.0) * 0.010 * rub + shiver
	return shown


func _regrips(_side: float) -> Array:
	match _gesture:
		&"inspect":
			return [0.95, 2.05]
		&"orb":
			return [0.24]
	return []


func _gesture_camera(time: float) -> Vector3:
	match _gesture:
		&"inspect":
			return Vector3(3.2, 0.6, -1.8) * sin(PI * clampf((time - 1.62) / 0.35, 0.0, 1.0)) \
					+ Vector3(-1.4, 0.8, 0.6) * sin(PI * clampf((time - 2.4) / 1.1, 0.0, 1.0)) \
					+ Vector3(-0.8, -0.8, -0.8) * sin(PI * clampf((time - 0.9) / 0.75, 0.0, 1.0))
		&"orb":
			return Vector3(-3.0 * sin(PI * clampf((time - 0.10) / 0.30, 0.0, 1.0)), 0.0, 0.0)
		&"spark":
			return Vector3(-2.5 * sin(PI * clampf(time / 0.34, 0.0, 1.0)), 0.0, 0.0)
		&"thunder":
			return Vector3(2.4 * sin(PI * clampf(time / 0.20, 0.0, 1.0)) - 3.6 * sin(PI * clampf((time - 0.20) / 0.28, 0.0, 1.0)), 0.0, 0.0)
		&"bounce":
			return Vector3(2.0 * smoothstep(0.0, 0.3, time) * (1.0 - smoothstep(0.34, 0.42, time))
					- 3.0 * sin(PI * clampf((time - 0.36) / 0.38, 0.0, 1.0)), 0.0, 0.0)
	return Vector3.ZERO


## Arc that climbs between the prongs, sparks on the free fingers and what an ability adds. New shape about
## 20 times a second.
func _draw_gesture_trail() -> void:
	var frame := int(_idle_time / 0.05)
	if frame == _arc_frame:
		return
	_arc_frame = frame
	var plug := _right_root.transform * _right_dagger.transform
	var time := _gesture_time
	var busy: bool = _attack_active or _gesture in [&"spark", &"thunder", &"bounce"]
	var lines := ZappiWeapon.climbing_arc(plug, _idle_time, 0.020 if busy else 0.012)
	var tips: Array[Vector3] = []
	if is_inside_tree():
		var inside := _rig.global_transform.affine_inverse()
		for tip in _left_hand.tips:
			tips.append(inside * tip.global_transform * Vector3(0.0, 0.0, -0.022))
	if busy:
		for side: float in [-1.0, 1.0]:
			lines.append([plug * Vector3(side * 0.07, 0.24, 0.01), plug * Vector3(side * 0.05, 0.68, 0.01), 0.011, 0.024])
	if tips.size() == 4:
		var palm := _left_hand.transform * Vector3(0.0, -0.05, -0.05)
		if _gesture == &"orb" and time < 0.16:
			for tip in tips:
				lines.append([palm, tip, 0.013, 0.018])
		elif _gesture == &"bounce" and time < 0.36:
			for tip in tips:
				lines.append([tip, plug * Vector3(randf_range(-0.05, 0.05), randf_range(0.3, 0.6), 0.0), 0.011, 0.028])
		elif _gesture == &"inspect" and time > 1.58 and time < 1.74:
			for i in 3:
				lines.append([tips[0], plug * Vector3(-0.05, 0.30 + 0.12 * i, 0.0), 0.016, 0.026])
		elif fmod(_idle_time, 2.4) < 0.30:
			# Now and then a spark walks over the fingers.
			var i := int(fmod(_idle_time, 2.4) / 0.10)
			lines.append([tips[i], tips[i + 1], 0.009, 0.012])
	SparkLines.draw(_arcs, lines, Vector3.ZERO, 1.0)

#endregion
