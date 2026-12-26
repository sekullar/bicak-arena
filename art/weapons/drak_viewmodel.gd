extends "res://art/weapons/morvi_viewmodel.gd"
## Drak in first person: pale bony hands with four long red claws each. Arms and swings come from Morvi.

const DrakModel := preload("res://art/characters/drak_model.gd")

var _skin: Material
var _cloth: Material
var _lining: Material
var _shirt: Material
var _claw: Material


## The claws reach forward out of the hand and rake with the side of the palm.
func _weapon_in_hand() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)


func _leads() -> bool:
	return false


func cancel_gesture() -> void:
	super()
	# The hands may be turned over by then.
	_settle_length = 0.26


func set_crow(_on: bool) -> void:
	pass


func _build_viewmodel(rig_root: Node3D) -> void:
	_skin = _register_material(DrakWeapon.skin(0.006, 0.0))
	_cloth = _register_material(DrakWeapon.cloth(0.007, 0.0))
	_lining = _register_material(DrakWeapon.lining(0.006, 0.0))
	_shirt = _register_material(DrakWeapon.shirt(0.006, 0.0))
	_claw = _register_material(DrakWeapon.claw(0.005, 0.0))
	_fade_material = MorviWeapon.create_fade_material()
	_trail_color = Color(1.0, 0.22, 0.26)

	_left_root = Node3D.new()
	_right_root = Node3D.new()
	rig_root.add_child(_left_root)
	rig_root.add_child(_right_root)
	_left_hand = _build_claw_hand(rig_root, -1.0)
	_right_hand = _build_claw_hand(rig_root, 1.0)
	_left_arm = _build_sleeve(rig_root)
	_right_arm = _build_sleeve(rig_root)
	# Parts that only Morvi shows.
	_human_rig = Node3D.new()
	_left_dagger = Node3D.new()
	_right_dagger = Node3D.new()
	_phase_cloak_l = Node3D.new()
	_phase_cloak_r = Node3D.new()
	_fp_wing_l = Node3D.new()
	_fp_wing_r = Node3D.new()
	for node: Node3D in [_human_rig, _left_dagger, _right_dagger, _phase_cloak_l, _phase_cloak_r, _fp_wing_l, _fp_wing_r]:
		rig_root.add_child(node)
	for mesh in _meshes:
		_original_materials.append(mesh.material_override)


func _build_claw_hand(rig_root: Node3D, side: float) -> ViewHand:
	var hand := ViewHand.new()
	rig_root.add_child(hand)
	hand.build(side, _add_part, _skin, _skin, _skin, true)
	for i in 4:
		_add_part(hand.tips[i], DrakWeapon.claw_mesh(), _claw, "Claw", Vector3(0.0, 0.0, 0.004)).scale = \
				Vector3(0.92, 0.92, [0.74, 0.84, 0.80, 0.66][i])
	return hand


## Every finger carries its own claw: spread while drawing back, raking through the blow.
func _pose_hands(delta: float, _spin: Vector2, _freedom: float) -> void:
	for side: float in [-1.0, 1.0]:
		var hand := _left_hand if side < 0.0 else _right_hand
		var root := _left_root if side < 0.0 else _right_root
		var goal := PackedFloat32Array()
		var spread := 0.35
		for i in 5:
			# Restless fingers: a slow wave from the index to the little one.
			goal.append(0.07 + 0.07 * sin(_idle_time * 2.1 - i * 0.75 + side) + 0.02 * i)
		if _attack_active and (_attack_heavy or side == float(_attack_hand)):
			var impact := _get_impact_time(_attack_heavy)
			var rake := smoothstep(impact * 0.5, impact + 0.10, _attack_time) * (1.0 - smoothstep(impact + 0.12, _attack_duration, _attack_time))
			var draw_back := sin(PI * clampf(_attack_time / impact, 0.0, 1.0))
			spread = 0.35 + 1.1 * draw_back
			for i in 5:
				goal[i] = lerpf(goal[i] - 0.22 * draw_back, 0.42, rake)
		elif _gesture == &"inspect":
			# Closes one finger after the other, twice, then snaps wide open.
			var t := _gesture_time - (0.0 if side > 0.0 else 0.45)
			for i in 5:
				goal[i] = 0.02 + 0.46 * maxf(sin((t - 0.55 - i * 0.09) * 5.2), 0.0) * _part(t, 0.5, 0.6) * (1.0 - _part(t, 1.7, 1.9))
			spread = 0.9
		elif _gesture == &"claws" or _gesture == &"pounce" or _gesture == &"feast" or _gesture == &"cloud":
			spread = 1.3
			for i in 5:
				# Little finger first, like something that really takes hold.
				var beat := _gesture_time - (4 - i) * 0.014
				var grab := 0.0
				var bent := 0.02
				match _gesture:
					&"pounce":
						grab = smoothstep(0.42, 0.50, beat) * (1.0 - 0.5 * smoothstep(0.60, 0.74, beat))
					&"feast":
						# Claws the air while it lifts.
						bent = 0.02 + 0.20 * absf(sin((beat - 0.10) * 11.0 - i * 0.5)) * (1.0 - smoothstep(0.38, 0.45, beat))
						grab = smoothstep(0.46, 0.53, beat) * (1.0 - smoothstep(0.70, 0.84, beat))
					&"cloud":
						grab = 0.75 * smoothstep(0.02, 0.10, beat) * (1.0 - smoothstep(0.16, 0.22, beat))
				goal[i] = lerpf(bent + 0.03 * sin(_idle_time * 31.0 + i * 2.0), 0.45, grab)
		hand.set_goal(goal, spread)
		if _gesture == &"inspect":
			_lead_empty(side, _inspect_hand(side, _gesture_time), smoothstep(0.0, 0.2, _gesture_time) * (1.0 - smoothstep(3.4, 3.8, _gesture_time)))
		elif _attack_active and not _attack_heavy and side == float(_attack_hand):
			_lead_empty(side, _cut_hand(side, _attack_time), _cut_weight(_attack_time))
		_place_hand(hand, _left_arm if side < 0.0 else _right_arm, Vector3.ZERO, Vector3.UP, 0.01,
				root.transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.030)), 1.0,
				Vector3(0.48 * side, -0.44, 0.26), Vector3(0.78 * side, -1.0, 0.0))
		hand.advance(delta, _idle_time)


func _build_sleeve(rig_root: Node3D) -> Arm:
	var arm := Arm.new()
	arm.forearm_length = 0.42
	arm.upper_length = 0.56
	rig_root.add_child(arm.forearm)
	rig_root.add_child(arm.upper)
	var turn := Vector3(90.0, 0.0, 0.0)
	_add_part(arm.forearm, ToonSculpt.cached("drak_vm_cuff_v1", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.040, 0.040, -0.004, 0.0, 0.86], [0.056, 0.056, 0.016, 0.0, 1.08], [0.052, 0.052, 0.070, 0.0, 0.9],
		], 14, true, true, 0.05, 7.0)), _shirt, "Cuff", Vector3.ZERO, turn)
	_add_part(arm.forearm, ToonSculpt.cached("drak_vm_trim_v1", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.058, 0.058, 0.046, 0.0, 0.9], [0.066, 0.066, 0.056, 0.0, 1.1], [0.060, 0.060, 0.078, 0.0, 0.9],
		], 14)), _lining, "Trim", Vector3.ZERO, turn)
	_add_part(arm.forearm, ToonSculpt.cached("drak_vm_sleeve_v1", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.062, 0.062, 0.062, 0.0, 0.94], [0.054, 0.054, 0.16, 0.0, 1.02], [0.058, 0.058, 0.30, 0.0, 1.0], [0.056, 0.056, 0.43, 0.0, 0.9],
		], 14, true, true, 0.02, 3.0)), _cloth, "Sleeve", Vector3.ZERO, turn)
	_add_part(arm.upper, ToonSculpt.cached("drak_vm_upper_v1", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.050, 0.050, -0.05, 0.0, 0.82], [0.066, 0.066, 0.08, 0.0, 0.98], [0.078, 0.078, 0.34, 0.0, 1.04], [0.084, 0.084, 0.82, 0.0, 0.88],
		], 12)), _cloth, "UpperArm", Vector3.ZERO, turn)
	return arm


func _blade_edges_for_hand(hand: Transform3D) -> PackedVector3Array:
	return PackedVector3Array([hand * Vector3(0.0, -0.05, -0.42), hand * Vector3(0.0, 0.0, -0.18)])


func _draw_gesture_trail() -> void:
	_gesture_trail.clear_surfaces()


## Lifts one hand after the other before the eyes, turns it over from the back to the palm while the claws ripple,
## whets the claws on each other and rakes them down.
func _inspect_hand(side: float, time: float) -> Transform3D:
	var keys: Array
	if side > 0.0:
		keys = [
			[0.0, Vector3(0.35, -0.29, -0.38), Vector3(8.0, 0.0, 34.0), HOLD],
			[0.20, Vector3(0.36, -0.38, -0.36), Vector3(-26.0, 0.0, 20.0), HOLD],
			[0.56, Vector3(0.20, -0.26, -0.44), Vector3(58.0, 0.0, 6.0)],
			[0.92, Vector3(0.18, -0.24, -0.44), Vector3(50.0, -10.0, 24.0)],
			[1.34, Vector3(0.16, -0.24, -0.45), Vector3(-40.0, 6.0, 172.0)],
			[1.78, Vector3(0.18, -0.26, -0.44), Vector3(-52.0, 0.0, 166.0)],
			[2.20, Vector3(0.30, -0.28, -0.40), Vector3(-10.0, 0.0, 90.0)],
			# Whets them.
			[2.42, Vector3(0.13, -0.17, -0.44), Vector3(16.0, 22.0, 64.0)],
			[2.56, Vector3(0.09, -0.24, -0.42), Vector3(-8.0, 26.0, 56.0)],
			[2.70, Vector3(0.13, -0.17, -0.44), Vector3(18.0, 22.0, 66.0)],
			[2.84, Vector3(0.09, -0.24, -0.42), Vector3(-8.0, 26.0, 56.0)],
			[3.04, Vector3(0.44, -0.02, -0.40), Vector3(56.0, 0.0, 40.0), HOLD],
			[3.17, Vector3(0.28, -0.30, -0.54), Vector3(-34.0, 0.0, 44.0)],
			[3.26, Vector3(0.24, -0.38, -0.50), Vector3(-46.0, 0.0, 46.0), HOLD],
			[3.8, Vector3(0.35, -0.29, -0.38), Vector3(8.0, 0.0, 34.0), HOLD]]
	else:
		keys = [
			[0.0, Vector3(0.35, -0.29, -0.38), Vector3(8.0, 0.0, 34.0), HOLD],
			[0.60, Vector3(0.40, -0.40, -0.34), Vector3(-20.0, 0.0, 24.0), HOLD],
			[1.02, Vector3(0.24, -0.27, -0.42), Vector3(56.0, 0.0, 10.0)],
			[1.36, Vector3(0.22, -0.25, -0.43), Vector3(48.0, -8.0, 30.0)],
			[1.80, Vector3(0.20, -0.25, -0.44), Vector3(-44.0, 4.0, 168.0)],
			[2.12, Vector3(0.23, -0.27, -0.42), Vector3(-36.0, 0.0, 150.0)],
			[2.42, Vector3(0.10, -0.24, -0.47), Vector3(-6.0, 24.0, 58.0)],
			[2.56, Vector3(0.13, -0.17, -0.48), Vector3(16.0, 20.0, 66.0)],
			[2.70, Vector3(0.10, -0.24, -0.47), Vector3(-6.0, 24.0, 58.0)],
			[2.84, Vector3(0.13, -0.17, -0.48), Vector3(16.0, 20.0, 66.0)],
			[3.10, Vector3(0.44, -0.04, -0.40), Vector3(54.0, 0.0, 44.0), HOLD],
			[3.23, Vector3(0.28, -0.31, -0.53), Vector3(-32.0, 0.0, 46.0)],
			[3.32, Vector3(0.24, -0.38, -0.49), Vector3(-44.0, 0.0, 48.0), HOLD],
			[3.8, Vector3(0.35, -0.29, -0.38), Vector3(8.0, 0.0, 34.0), HOLD]]
	return _act(side, keys, time, 0.03)


## Rakes with the wrist snapping last: down across the picture, back up with the back of the hand, straight down.
func _cut_hand(side: float, time: float) -> Transform3D:
	var rest: Array = [QUICK_DURATION, Vector3(0.35, -0.29, -0.38), Vector3(8.0, 0.0, 34.0), HOLD]
	var from: Array = [0.0, Vector3(0.38, -0.26, -0.36), Vector3(20.0, 0.0, 34.0), HOLD]
	var keys: Array
	match _cut / 2 % 3:
		0:
			keys = [from,
				[0.032, Vector3(0.52, -0.02, -0.32), Vector3(58.0, -16.0, 44.0)],
				[QUICK_IMPACT, Vector3(0.24, -0.12, -0.60), Vector3(4.0, 10.0, 52.0)],
				[0.115, Vector3(-0.10, -0.30, -0.54), Vector3(-40.0, 24.0, 64.0)],
				[0.17, Vector3(-0.18, -0.36, -0.46), Vector3(-54.0, 26.0, 70.0), HOLD],
				[0.27, Vector3(-0.10, -0.38, -0.42), Vector3(-44.0, 14.0, 60.0)], rest]
		1:
			keys = [from,
				[0.032, Vector3(-0.06, -0.34, -0.42), Vector3(-44.0, 24.0, 96.0)],
				[QUICK_IMPACT, Vector3(0.16, -0.20, -0.62), Vector3(2.0, 6.0, 118.0)],
				[0.115, Vector3(0.46, -0.02, -0.52), Vector3(-26.0, -26.0, 160.0)],
				[0.17, Vector3(0.54, 0.02, -0.42), Vector3(-38.0, -32.0, 172.0), HOLD],
				[0.27, Vector3(0.52, -0.06, -0.40), Vector3(-20.0, -20.0, 130.0)], rest]
		_:
			keys = [from,
				[0.032, Vector3(0.26, 0.10, -0.32), Vector3(66.0, 0.0, 6.0)],
				[QUICK_IMPACT, Vector3(0.20, -0.08, -0.62), Vector3(10.0, 0.0, 4.0)],
				[0.115, Vector3(0.16, -0.34, -0.56), Vector3(-44.0, 0.0, 8.0)],
				[0.17, Vector3(0.16, -0.42, -0.46), Vector3(-60.0, 0.0, 12.0), HOLD],
				[0.27, Vector3(0.20, -0.42, -0.42), Vector3(-46.0, 0.0, 20.0)], rest]
	if _connected:
		# The claws hook in and are torn out.
		keys = keys.slice(0, 3) + [[0.105, (keys[2][1] as Vector3) + Vector3(0.0, -0.02, -0.03), (keys[2][2] as Vector3) + Vector3(-18.0, 0.0, 0.0), HOLD],
			[0.21, Vector3(0.40, -0.26, -0.26), Vector3(-40.0, 0.0, 60.0), HOLD], rest]
	return _act(side, keys, time, 0.014)


func _blade_edges(time: float) -> Array[PackedVector3Array]:
	if _attack_heavy:
		return super(time)
	return [_blade_edges_for_hand(_cut_hand(float(_attack_hand), time) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.030)))]


func _get_inspect_duration() -> float:
	return 3.8


func _extra_gesture(time: float, hands: Array[Vector3]) -> Array[Vector3]:
	var right: Array = []
	var left: Array = []
	var later := 0.02
	match _gesture:
		&"claws":
			# One claw high, the other low, both dragged around by the turning body.
			right = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.07, Vector3(0.10, -0.12, -0.40), Vector3(0.20, 0.95, 0.70), HOLD],
				[0.17, Vector3(0.50, -0.04, -0.52), Vector3(0.20, -0.70, -1.15)],
				[0.33, Vector3(0.57, -0.10, -0.45), Vector3(0.05, -1.00, -1.40)],
				[0.45, REST_POS, REST_ROT, HOLD],
			]
			left = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.07, Vector3(0.16, -0.26, -0.44), Vector3(-0.05, 0.85, 0.40), HOLD],
				[0.19, Vector3(0.50, -0.26, -0.52), Vector3(-0.10, -0.75, -1.30)],
				[0.34, Vector3(0.55, -0.22, -0.46), Vector3(-0.05, -0.95, -1.40)],
				[0.45, REST_POS, REST_ROT, HOLD],
			]
		&"pounce":
			# Draws back, hangs over the prey with spread claws, closes on it and wrings it.
			right = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.06, Vector3(0.42, -0.30, -0.32), Vector3(0.05, 0.05, 0.10), HOLD],
				[0.17, Vector3(0.31, 0.07, -0.52), Vector3(0.80, 0.15, 0.25)],
				[0.43, Vector3(0.27, 0.10, -0.48), Vector3(0.90, 0.10, 0.12), HOLD],
				[0.52, Vector3(0.09, -0.20, -0.60), Vector3(-0.45, 0.35, 0.50)],
				[0.61, Vector3(0.12, -0.25, -0.46), Vector3(-0.55, 0.55, 0.95)],
				[0.80, REST_POS, REST_ROT, HOLD],
			]
			left = right
		&"cloud":
			# Crosses the wrists in front of the face and flings the darkness open.
			right = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.11, Vector3(0.05, -0.19, -0.44), Vector3(0.70, 0.75, 1.00)],
				[0.16, Vector3(0.04, -0.20, -0.40), Vector3(0.70, 0.85, 1.10), HOLD],
				[0.27, Vector3(0.50, 0.00, -0.48), Vector3(0.95, -0.45, -0.70)],
				[0.34, Vector3(0.52, -0.08, -0.44), Vector3(0.70, -0.40, -0.60)],
				[0.45, REST_POS, REST_ROT, HOLD],
			]
			left = right
		&"feast":
			# Scoops the blood out of the ground, lifts it with trembling hands, crushes it and drinks.
			right = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.11, Vector3(0.16, -0.40, -0.46), Vector3(0.25, 0.60, 1.10)],
				[0.28, Vector3(0.32, -0.12, -0.54), Vector3(0.50, 0.40, 0.70)],
				[0.45, Vector3(0.43, 0.03, -0.44), Vector3(0.95, 0.10, 0.25), HOLD],
				[0.54, Vector3(0.07, -0.13, -0.60), Vector3(-0.15, 0.90, 1.10)],
				[0.61, Vector3(0.08, -0.20, -0.50), Vector3(-0.05, 0.90, 1.15)],
				[0.72, Vector3(0.07, -0.15, -0.38), Vector3(0.55, 0.95, 1.05)],
				[0.90, REST_POS, REST_ROT, HOLD],
			]
			left = right
			later = 0.03
		_:
			return hands
	var shown := act_pair(right, left, time, later)
	if _gesture == &"feast":
		var strain := smoothstep(0.15, 0.44, time) * (1.0 - smoothstep(0.46, 0.52, time))
		shown[0] += Vector3(sin(time * 80.0), cos(time * 71.0), 0.0) * 0.009 * strain
		shown[2] += Vector3(cos(time * 76.0), sin(time * 67.0), 0.0) * 0.009 * strain
	return shown


func _gesture_camera(time: float) -> Vector3:
	match _gesture:
		&"inspect":
			return sample_keys([[0.0, Vector3.ZERO, Vector3.ZERO, HOLD], [0.70, Vector3(-0.8, -0.8, -0.8), Vector3.ZERO],
				[1.60, Vector3(-1.2, 0.8, 1.0), Vector3.ZERO], [2.42, Vector3(0.3, 0.0, -0.5), Vector3.ZERO],
				[2.56, Vector3(-0.4, 0.0, 0.4), Vector3.ZERO], [2.70, Vector3(0.3, 0.0, -0.4), Vector3.ZERO],
				[3.06, Vector3(1.8, 0.0, 0.0), Vector3.ZERO, HOLD], [3.24, Vector3(-3.4, 0.0, 0.0), Vector3.ZERO, HOLD],
				[3.8, Vector3.ZERO, Vector3.ZERO, HOLD]], time)[0]
		&"claws":
			return Vector3(-1.5, 0.0, 5.0) * sin(clampf(time / 0.45, 0.0, 1.0) * PI)
		&"pounce":
			return Vector3(4.0 * sin(clampf(time / 0.44, 0.0, 1.0) * PI) - 6.0 * sin(clampf((time - 0.44) / 0.36, 0.0, 1.0) * PI), 0.0, 0.0)
		&"feast":
			return Vector3(2.5 * smoothstep(0.0, 0.3, time) * (1.0 - smoothstep(0.46, 0.54, time))
					- 5.0 * sin(clampf((time - 0.48) / 0.42, 0.0, 1.0) * PI), 0.0, 0.0)
	return Vector3.ZERO
