extends ViewmodelBase
## Morvi first-person viewmodel: clawed gold-ringed hands gripping twin curved feather daggers,
## ability gestures (phase, crow, flurry, soul_crow), crow wing-tips mode, and dark violet shimmer.

const QUICK_IMPACT := 0.07
## Longer than the pause between two cuts, so that they flow into each other.
const QUICK_DURATION := 0.60
const HEAVY_IMPACT := 0.24
const HEAVY_DURATION := 1.00

const REST_POS := Vector3(0.34, -0.28, -0.45)
const REST_ROT := Vector3(0.24, 0.28, 0.30)
const DAGGER_LOCAL_POS := Vector3(0.0, -0.006, -0.082)
const DAGGER_LOCAL_ROT_DEG := Vector3(-48.0, 0.0, 0.0)
const DAGGER_SCALE := 0.86

var _human_rig: Node3D
var _left_root: Node3D
var _right_root: Node3D
var _left_arm: Arm
var _right_arm: Arm
var _left_hand: ViewHand
var _right_hand: ViewHand
var _left_dagger: Node3D
var _right_dagger: Node3D

var _phase_cloak_l: Node3D
var _phase_cloak_r: Node3D
var _fp_wing_l: Node3D
var _fp_wing_r: Node3D

var _gesture_trail := ImmediateMesh.new()
var _gesture_trail_mat := ShaderMaterial.new()

var _crow := false
var _wing_phase := 0.0
var _faded := false
var _fade_material: ShaderMaterial
var _original_materials: Array[Material] = []


func _get_attack_duration(heavy: bool) -> float:
	return HEAVY_DURATION if heavy else QUICK_DURATION


func _get_impact_time(heavy: bool) -> float:
	return HEAVY_IMPACT if heavy else QUICK_IMPACT


func _get_equip_duration() -> float:
	return 0.55


func _get_inspect_duration() -> float:
	return 3.9


## A dagger that dips while the arm pumps would point along the forearm, where the wrist has nowhere to turn.
func _carry_hand(side: float) -> Array[Vector3]:
	var carry := super(side)
	carry[1].x = maxf(carry[1].x, 0.0) * 0.8 + maxf(-carry[1].x, 0.0) * 0.15
	return carry


## What the hands come from and go to while they lead an inspection.
func _inspect_hands(_time: float) -> Array[Vector3]:
	return [REST_POS * Vector3(-1.0, 1.0, 1.0), REST_ROT * Vector3(1.0, -1.0, -1.0), REST_POS, REST_ROT]


## Whether hands lead the daggers in cuts and in the inspection. Characters built on this one have their own ways.
func _leads() -> bool:
	return true


const RING := Vector3(0.0, -0.134, 0.0) * DAGGER_SCALE
const BALANCE := Vector3(0.0, 0.10, -0.01)
const GRIP := Vector3(0.0, -0.010, 0.0)
const GRIP_RADIUS := 0.019
const FIST: Array = [0.93, 0.92, 0.98, 1.0, 1.03]
const OPEN: Array = [0.12, 0.10, 0.16, 0.24, 0.34]
const HOOK: Array = [0.35, 0.10, 0.62, 0.74, 0.84]
const SPREAD: Array = [0.0, 0.05, 0.04, 0.08, 0.14]
## Moments of the inspection: the dagger runs up onto the finger, is caught backwards, let go again, thrown, caught.
const RUN_UP := 0.30
const CAUGHT := 1.16
const LET_GO := 1.72
const BACK_AGAIN := 2.36
const THROWN := 2.62
const LANDS := 3.14


## Point of the handle in the middle of the palm.
func _grip() -> Vector3:
	return GRIP


func _shoulder(side: float) -> Vector3:
	return Vector3(0.48 * side, -0.44, 0.26)


func _elbow_hint(side: float) -> Vector3:
	return Vector3(0.78 * side, -1.0, 0.0)


func _act(side: float, keys: Array, time: float, drag := 0.022) -> Transform3D:
	return HandAct.hand(keys, time, side, 1.0, _right_arm if side > 0.0 else _left_arm, _shoulder(side), _elbow_hint(side), drag)


## The right hand runs the dagger up onto the finger, lets it whirl, catches it backwards and shows it, whirls it
## back and throws it. The left one clears the stage and comes back with its own dagger at the end.
func _inspect_hand(side: float, time: float) -> Transform3D:
	if side < 0.0:
		return _act(side, [
			[0.0, Vector3(0.38, -0.36, -0.36), Vector3(10.0, 0.0, 70.0), HOLD],
			[0.45, Vector3(0.50, -0.80, -0.22), Vector3(-20.0, 0.0, 40.0), HOLD],
			[3.02, Vector3(0.50, -0.80, -0.22), Vector3(-25.0, 0.0, 40.0), HOLD],
			[3.34, Vector3(0.24, -0.27, -0.44), Vector3(22.0, 8.0, 96.0)],
			[3.52, Vector3(0.30, -0.33, -0.40), Vector3(0.0, -6.0, 62.0)],
			[3.9, Vector3(0.36, -0.36, -0.37), Vector3(10.0, 0.0, 70.0), HOLD],
		], time)
	return _act(side, [
		[0.0, Vector3(0.38, -0.36, -0.36), Vector3(10.0, 0.0, 70.0), HOLD],
		# Sinks, then flicks the dagger up through the open hand.
		[0.14, Vector3(0.36, -0.36, -0.40), Vector3(-26.0, -20.0, 58.0), HOLD],
		[RUN_UP, Vector3(0.28, -0.24, -0.50), Vector3(20.0, 14.0, 88.0)],
		[0.46, Vector3(0.26, -0.21, -0.54), Vector3(6.0, -16.0, 92.0)],
		# Every round gets its push from the wrist, and the hand turns over with it.
		[0.62, Vector3(0.25, -0.24, -0.56), Vector3(-14.0, -34.0, 96.0)],
		[0.80, Vector3(0.23, -0.20, -0.57), Vector3(16.0, -26.0, 112.0)],
		[0.98, Vector3(0.22, -0.22, -0.56), Vector3(-2.0, -34.0, 120.0)],
		# The fist closes, the weight drags it down.
		[CAUGHT, Vector3(0.21, -0.20, -0.53), Vector3(12.0, -10.0, 116.0)],
		[1.25, Vector3(0.17, -0.29, -0.50), Vector3(-26.0, -10.0, 88.0)],
		# Across the chest, the back of the hand to the eye.
		[1.42, Vector3(0.00, -0.22, -0.46), Vector3(-6.0, 8.0, 14.0), HOLD],
		[1.62, Vector3(-0.01, -0.21, -0.46), Vector3(-12.0, 8.0, 4.0)],
		[LET_GO, Vector3(0.03, -0.25, -0.47), Vector3(-34.0, -4.0, 10.0)],
		[1.86, Vector3(0.20, -0.18, -0.54), Vector3(-8.0, 6.0, 34.0)],
		[2.06, Vector3(0.25, -0.20, -0.57), Vector3(-34.0, -10.0, 48.0)],
		[2.20, Vector3(0.27, -0.21, -0.55), Vector3(-14.0, -16.0, 72.0)],
		[BACK_AGAIN, Vector3(0.28, -0.24, -0.51), Vector3(8.0, 0.0, 96.0)],
		# Sinks deep before the throw, reaches after it, waits open, gives way.
		[2.50, Vector3(0.29, -0.35, -0.46), Vector3(-34.0, -20.0, 104.0), HOLD],
		[THROWN, Vector3(0.25, -0.18, -0.54), Vector3(30.0, 8.0, 128.0)],
		[2.72, Vector3(0.25, -0.13, -0.56), Vector3(42.0, 4.0, 146.0)],
		[2.98, Vector3(0.27, -0.20, -0.52), Vector3(22.0, 0.0, 128.0)],
		[LANDS, Vector3(0.28, -0.23, -0.50), Vector3(12.0, -4.0, 104.0)],
		[3.25, Vector3(0.31, -0.34, -0.44), Vector3(-28.0, -16.0, 74.0)],
		[3.48, Vector3(0.36, -0.33, -0.38), Vector3(16.0, 4.0, 74.0)],
		[3.9, Vector3(0.38, -0.36, -0.36), Vector3(10.0, 0.0, 70.0), HOLD],
	], time)


## The right dagger in the space of its hand during the inspection, unless it flies.
func _inspect_carry(time: float) -> Transform3D:
	var fist := HandAct.in_fist(1.0, 1.0, GRIP_RADIUS, GRIP)
	var reverse := HandAct.in_fist(1.0, 1.0, GRIP_RADIUS, GRIP, 0.25, true)
	if time < CAUGHT:
		# Falls faster than it climbs.
		var turned := HandAct.value([[RUN_UP - 0.04, 0.0, HOLD], [0.46, 1.6], [0.70, 7.4], [0.92, 12.6], [CAUGHT, PI * 5.0]], time)
		var hung := HandAct.on_ring(1.0, 1.0, RING, turned)
		if time < 0.6:
			return fist.interpolate_with(hung, smoothstep(0.18, RUN_UP, time))
		return hung.interpolate_with(reverse, smoothstep(CAUGHT - 0.07, CAUGHT + 0.01, time))
	if time < 2.45:
		var turned := HandAct.value([[LET_GO - 0.02, PI, HOLD], [1.90, -1.2], [2.10, -7.2], [BACK_AGAIN, -PI * 4.0]], time)
		var hung := HandAct.on_ring(1.0, 1.0, RING, turned)
		if time < 1.9:
			return reverse.interpolate_with(hung, smoothstep(LET_GO - 0.03, LET_GO + 0.06, time))
		return hung.interpolate_with(fist, smoothstep(BACK_AGAIN - 0.05, BACK_AGAIN + 0.05, time))
	return fist


func _inspect_dagger(side: float, time: float, hand: Transform3D) -> Transform3D:
	if side < 0.0:
		return hand * HandAct.in_fist(side, 1.0, GRIP_RADIUS, GRIP)
	if time > THROWN and time < LANDS:
		return HandAct.thrown(_inspect_hand(1.0, THROWN) * _inspect_carry(THROWN), _inspect_hand(1.0, LANDS) * _inspect_carry(LANDS),
				BALANCE, (time - THROWN) / (LANDS - THROWN), Vector3(-0.05, 0.34, -0.16), -2.0)
	return hand * _inspect_carry(time)


func _inspect_fingers(side: float, time: float) -> PackedFloat32Array:
	if side < 0.0:
		return PackedFloat32Array(FIST)
	return HandAct.fingers([
		[0.0, FIST], [0.15, FIST], [0.24, OPEN], [0.44, HOOK], [0.70, SPREAD], [CAUGHT - 0.09, SPREAD], [CAUGHT, FIST],
		[LET_GO - 0.06, FIST], [LET_GO + 0.03, OPEN], [1.98, SPREAD], [BACK_AGAIN - 0.09, SPREAD], [BACK_AGAIN + 0.01, FIST],
		[THROWN - 0.03, FIST], [THROWN + 0.04, SPREAD], [LANDS - 0.05, OPEN], [LANDS + 0.02, FIST], [3.9, FIST]], time)


## How firmly the fingers close around the handle, 0 to 1.
func _inspect_shut(side: float, time: float) -> float:
	if side < 0.0:
		return 1.0
	if time < 1.45:
		return maxf(1.0 - smoothstep(0.15, 0.22, time), smoothstep(CAUGHT - 0.05, CAUGHT, time))
	if time < 2.55:
		return maxf(1.0 - smoothstep(LET_GO - 0.04, LET_GO, time), smoothstep(BACK_AGAIN - 0.03, BACK_AGAIN + 0.03, time))
	return maxf(1.0 - smoothstep(THROWN - 0.02, THROWN + 0.01, time), smoothstep(LANDS - 0.02, LANDS + 0.02, time))


## Three cuts taken in turn, each with the whole arm: across the picture with the palm turning up, back over the
## shoulder with the back of the hand ahead, and a straight thrust. After the blow the arm stays out for a moment.
func _cut_hand(side: float, time: float) -> Transform3D:
	var rest: Array = [QUICK_DURATION, Vector3(0.38, -0.36, -0.36), Vector3(10.0, 0.0, 70.0), HOLD]
	var from: Array = [0.0, Vector3(0.42, -0.30, -0.34), Vector3(20.0, 0.0, 70.0), HOLD]
	var keys: Array
	match _cut / 2 % 3:
		0:
			keys = [from,
				[0.032, Vector3(0.56, -0.10, -0.30), Vector3(52.0, 6.0, 118.0)],
				[QUICK_IMPACT, Vector3(0.20, -0.12, -0.60), Vector3(8.0, 0.0, 128.0)],
				[0.115, Vector3(-0.22, -0.20, -0.54), Vector3(-34.0, -8.0, 140.0)],
				[0.17, Vector3(-0.31, -0.25, -0.48), Vector3(-44.0, -10.0, 144.0), HOLD],
				[0.27, Vector3(-0.27, -0.28, -0.46), Vector3(-36.0, -6.0, 130.0)], rest]
		1:
			keys = [from,
				[0.032, Vector3(-0.10, -0.30, -0.42), Vector3(-40.0, 0.0, 40.0)],
				[QUICK_IMPACT, Vector3(0.14, -0.16, -0.62), Vector3(10.0, 6.0, 42.0)],
				[0.115, Vector3(0.48, -0.02, -0.50), Vector3(44.0, 12.0, 60.0)],
				[0.17, Vector3(0.55, 0.02, -0.42), Vector3(54.0, 14.0, 70.0), HOLD],
				[0.27, Vector3(0.52, -0.04, -0.40), Vector3(44.0, 10.0, 74.0)], rest]
		_:
			keys = [from,
				# Flat across the throat. A thrust looks like a punch from behind the hand.
				[0.032, Vector3(0.58, -0.14, -0.28), Vector3(46.0, 0.0, 96.0)],
				[QUICK_IMPACT, Vector3(0.24, -0.15, -0.60), Vector3(0.0, -6.0, 106.0)],
				[0.115, Vector3(-0.14, -0.22, -0.50), Vector3(-46.0, 4.0, 112.0)],
				[0.17, Vector3(-0.20, -0.26, -0.42), Vector3(-54.0, 8.0, 112.0), HOLD],
				[0.28, Vector3(-0.14, -0.30, -0.42), Vector3(-42.0, 0.0, 100.0)], rest]
	if _connected:
		# Bites, and is torn back out of the wound.
		keys = keys.slice(0, 3) + [[0.105, (keys[2][1] as Vector3) + Vector3(0.0, -0.01, -0.03), (keys[2][2] as Vector3) + Vector3(-8.0, 0.0, 6.0), HOLD],
			[0.22, Vector3(0.42, -0.14, -0.32), Vector3(38.0, 8.0, 92.0), HOLD], rest]
	return _act(side, keys, time, 0.012)


const TWIRL := Vector2(0.46, 0.86)


func _attack_left(time: float) -> float:
	return 1.0 - smoothstep(HEAVY_DURATION - 0.14, HEAVY_DURATION, time)


## Whether the heavy blow ends with a twirl around the ring; a blow that bit has none.
func _twirls() -> bool:
	return _leads() and not _connected


## The cut as far as the hand leads it, 0 to 1.
func _cut_weight(time: float) -> float:
	return 1.0 - smoothstep(QUICK_DURATION - 0.17, QUICK_DURATION, time)


## Turns of the left and the right dagger around the finger.
func _inspect_spin(time: float) -> Vector2:
	var last_right := 1.0 - pow(1.0 - clampf((time - 2.33) / 0.72, 0.0, 1.0), 2.0)
	var last_left := 1.0 - pow(1.0 - clampf((time - 2.42) / 0.76, 0.0, 1.0), 2.0)
	return Vector2(2.0 * _part(time, 0.95, 1.50) + last_left * 2.0, 3.0 * _part(time, 0.28, 0.98) + last_right * 2.0) * TAU


func _regrips(side: float) -> Array:
	match _gesture:
		&"inspect":
			return [1.10, 3.08] if side > 0.0 else [0.45, 3.20]
		&"soul_crow", &"umbra":
			return [0.20, 0.62]
		&"command", &"shade":
			return [0.26] if side < 0.0 else [0.02]
	return []


## The daggers grind along each other, closer and closer to the chest, until they are torn apart.
func _rip_pose(side: float, time: float) -> Array[Vector3]:
	var pose := act_keys([
		[0.0, REST_POS, REST_ROT, HOLD],
		[0.07, Vector3(0.40, -0.35, -0.40), Vector3(0.10, 0.10, 0.10), HOLD],
		[0.19, Vector3(0.080, -0.15, -0.50), Vector3(0.50, 0.04, 0.74)],
		[0.32, Vector3(0.105, -0.20, -0.44), Vector3(0.58, 0.06, 0.88)],
		[0.44, Vector3(0.125, -0.25, -0.37), Vector3(0.66, 0.06, 1.02), HOLD],
		[0.55, Vector3(0.60, -0.10, -0.46), Vector3(0.38, -0.66, -0.88)],
		[0.63, Vector3(0.56, -0.20, -0.42), Vector3(0.22, -0.52, -0.72)],
		[0.80, REST_POS, REST_ROT, HOLD],
	], time - (0.0 if side > 0.0 else 0.012 * sin(PI * clampf(time / 0.8, 0.0, 1.0))), 0.016)
	var strain := smoothstep(0.10, 0.42, time) * (1.0 - smoothstep(0.44, 0.52, time))
	pose[0] += Vector3(sin(time * 92.0), cos(time * 79.0), 0.0) * 0.007 * strain
	pose[1].z += sin(time * 34.0) * 0.05 * strain
	if side < 0.0:
		# One in front of the other.
		pose[0].z += 0.03 * (1.0 - smoothstep(0.44, 0.55, time))
	return [pose[0] * Vector3(side, 1.0, 1.0), pose[1] * Vector3(1.0, side, side)]



## Switches between twin-dagger hands and crow wing-tips at the lower edges; cheap every frame.
func set_crow(on: bool) -> void:
	_ensure_built()
	if _crow == on:
		return
	_crow = on
	_human_rig.visible = not on
	_fp_wing_l.visible = on
	_fp_wing_r.visible = on


## Switches hands, daggers, cloak feathers, and crow wing tips to a dark violet shimmer.
func set_faded(on: bool) -> void:
	_ensure_built()
	if _faded == on:
		return
	_faded = on
	_apply_fade_state()


func _apply_fade_state() -> void:
	for i in _meshes.size():
		if _faded:
			_meshes[i].material_override = _fade_material
		else:
			_meshes[i].material_override = _original_materials[i]


func _build_viewmodel(rig_root: Node3D) -> void:
	var plum := _register_material(MorviWeapon.create_plum_material(0.007, 0.0))
	var purple := _register_material(MorviWeapon.create_purple_material(0.006, 0.0))
	var bone := _register_material(MorviWeapon.create_bone_material(0.005, 0.0))
	var gold := _register_material(MorviWeapon.create_gold_material(0.005, 0.0))
	var glow := _register_material(MorviWeapon.create_glow_material(1.85, 0.004, 0.0))

	_fade_material = MorviWeapon.create_fade_material()
	_trail_color = Color(0.88, 0.30, 1.00)

	_human_rig = Node3D.new()
	_human_rig.name = "HumanRig"
	rig_root.add_child(_human_rig)

	_left_root = _build_dagger(-1.0)
	_right_root = _build_dagger(1.0)
	_human_rig.add_child(_left_root)
	_human_rig.add_child(_right_root)
	_left_hand = _build_hand(_human_rig, -1.0, plum, purple, bone, gold)
	_right_hand = _build_hand(_human_rig, 1.0, plum, purple, bone, gold)

	_left_arm = _build_arm(_human_rig, -1.0, plum, purple, gold)
	_right_arm = _build_arm(_human_rig, 1.0, plum, purple, gold)

	# First-person feather cloak curtains for `phase` gesture (sweeping from left & right).
	_phase_cloak_l = _build_phase_cloak(-1.0, plum, purple, glow)
	_phase_cloak_r = _build_phase_cloak(1.0, plum, purple, glow)
	_phase_cloak_l.visible = false
	_phase_cloak_r.visible = false
	rig_root.add_child(_phase_cloak_l)
	rig_root.add_child(_phase_cloak_r)

	# First-person crow wing tips beating at the lower left & right edges (center stays free!).
	_fp_wing_l = _build_fp_wing(-1.0, plum, purple, glow)
	_fp_wing_r = _build_fp_wing(1.0, plum, purple, glow)
	_fp_wing_l.visible = false
	_fp_wing_r.visible = false
	rig_root.add_child(_fp_wing_l)
	rig_root.add_child(_fp_wing_r)

	# Secondary trail mesh for fast gesture slashes (`flurry` and `soul_crow` rip).
	_gesture_trail_mat.shader = SLASH
	var g_trail_node := MeshInstance3D.new()
	g_trail_node.name = "GestureTrail"
	g_trail_node.mesh = _gesture_trail
	g_trail_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig_root.add_child(g_trail_node)

	_original_materials.clear()
	for mi in _meshes:
		_original_materials.append(mi.material_override)
	if _faded:
		_apply_fade_state()


func _build_arm(
	parent: Node3D,
	side: float,
	plum: Material,
	purple: Material,
	gold: Material
) -> Arm:
	var arm := Arm.new()
	arm.forearm_length = 0.42
	arm.upper_length = 0.56
	parent.add_child(arm.forearm)
	parent.add_child(arm.upper)

	var turn := Vector3(90.0, 0.0, 0.0)
	var tag := "l" if side < 0.0 else "r"

	var forearm_plum := ToonSculpt.cached("morvi_vm_forearm_plum_v1", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.036, 0.036, -0.02, 0.0, 0.80],
			[0.044, 0.044,  0.14, 0.0, 0.96],
			[0.056, 0.056,  0.30, 0.0, 1.04],
			[0.054, 0.054,  0.43, 0.0, 0.92],
		], 12, true, true, 0.02, 3.0, 0.0, 0.90)
	)
	_add_part(arm.forearm, forearm_plum, plum, "ForearmPlum", Vector3.ZERO, turn)

	# Layered deep-purple crow-feather cuff flaring gracefully back toward the elbow.
	var forearm_purple := MorviWeapon.merge_cached("morvi_vm_forearm_purple_v1_%s" % tag, func() -> Array:
		var bracer := ToonSculpt.sculpted_lathe([
			[0.044, 0.044, 0.035, 0.0, 0.84],
			[0.054, 0.054, 0.095, 0.0, 1.06],
			[0.052, 0.052, 0.165, 0.0, 1.00],
			[0.046, 0.046, 0.195, 0.0, 0.86],
		], 12, true, true, 0.03, 4.0, 0.0, 0.62)
		var f_cuff := MorviWeapon.build_feather(0.18, 0.054, 0.011, -0.016, 0.0, 0.62, 0.22, 0.66)
		return [
			[bracer, Transform3D.IDENTITY],
			[f_cuff, MorviWeapon.xf(Vector3(side * 0.048, 0.130,  0.005), Vector3(-76.0, side * 14.0, 0.0))],
			[f_cuff, MorviWeapon.xf(Vector3(side * 0.034, 0.145, -0.036), Vector3(-84.0, side * 34.0, 0.0))],
			[f_cuff, MorviWeapon.xf(Vector3(side * 0.028, 0.140,  0.038), Vector3(-70.0, side * -18.0, 0.0))],
		]
	)
	_add_part(arm.forearm, forearm_purple, purple, "ForearmFeathers", Vector3.ZERO, turn)

	# Dull gold double wrist bands.
	var wrist_gold := MorviWeapon.merge_cached("morvi_vm_wrist_gold_v1", func() -> Array:
		var band := ToonSculpt.sculpted_lathe([
			[0.043, 0.043, -0.008, 0.0, 0.84],
			[0.051, 0.051,  0.000, 0.0, 1.10],
			[0.043, 0.043,  0.008, 0.0, 0.84],
		], 12, true, true, 0.0, 2.0, 0.0, 0.44)
		return [
			[band, MorviWeapon.xf(Vector3(0.0, 0.032, 0.0))],
			[band, MorviWeapon.xf(Vector3(0.0, 0.062, 0.0))],
		]
	)
	_add_part(arm.forearm, wrist_gold, gold, "WristGold", Vector3.ZERO, turn)

	# Long slim upper sleeve extending deep behind shoulder so arm ends NEVER cut off at FOV 107!
	var upper_plum := ToonSculpt.cached("morvi_vm_upper_plum_v1", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.048, 0.048, -0.05, 0.0, 0.82],
			[0.064, 0.064,  0.08, 0.0, 0.98],
			[0.076, 0.076,  0.34, 0.0, 1.04],
			[0.082, 0.082,  0.82, 0.0, 0.88],
		], 12, true, true, 0.025, 4.0, 0.0, 0.88)
	)
	_add_part(arm.upper, upper_plum, plum, "UpperSleeve", Vector3.ZERO, turn)

	var upper_trim := ToonSculpt.cached("morvi_vm_upper_trim_v1", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.062, 0.062, 0.05, 0.0, 0.84],
			[0.074, 0.074, 0.11, 0.0, 1.08],
			[0.068, 0.068, 0.16, 0.0, 0.90],
		], 12, true, true, 0.0, 2.0, 0.0, 0.50)
	)
	_add_part(arm.upper, upper_trim, purple, "UpperTrim", Vector3.ZERO, turn)

	return arm


## Gloved hand with purple plate, gold rings and small bone claws.
func _build_hand(
	parent: Node3D,
	side: float,
	plum: Material,
	purple: Material,
	bone: Material,
	gold: Material
) -> ViewHand:
	var hand := ViewHand.new()
	parent.add_child(hand)
	hand.build(side, _add_part, plum, plum, plum)
	_add_part(hand.palm, ToonMesh.beveled_box(Vector3(0.066, 0.012, 0.054), 0.008), purple, "HandPlate", Vector3(0.0, 0.018, -0.004))
	_add_part(hand.palm, ToonMesh.beveled_box(Vector3(0.028, 0.012, 0.028), 0.008), gold, "HandCrest", Vector3(0.0, 0.024, -0.004))
	var ring := ToonMesh.lathe(PackedVector2Array([Vector2(0.0125, -0.005), Vector2(0.0150, 0.0), Vector2(0.0125, 0.005)]), 10)
	var claw := ToonMesh.lathe(PackedVector2Array([Vector2(0.0085, 0.0), Vector2(0.0070, 0.012), Vector2(0.0035, 0.026), Vector2(0.0005, 0.036)]), 8)
	for i in 4:
		_add_part(hand.tips[i], claw, bone, "Claw", Vector3(0.0, 0.002, -0.018), Vector3(-100.0, 0.0, 0.0))
		if i % 2 == 0:
			_add_part(hand.tips[i].get_parent().get_parent(), ring, gold, "Ring", Vector3(0.0, 0.0, -0.020), Vector3(90.0, 0.0, 0.0))
	return hand


func _build_dagger(side: float) -> Node3D:
	var root := Node3D.new()
	root.name = "LeftSide" if side < 0.0 else "RightSide"

	# Curved feather dagger firmly held inside the closed hand!
	var dagger_pivot := Node3D.new()
	dagger_pivot.name = "DaggerPivot"
	dagger_pivot.position = DAGGER_LOCAL_POS
	dagger_pivot.rotation_degrees = DAGGER_LOCAL_ROT_DEG
	root.add_child(dagger_pivot)

	var dagger := MorviWeapon.build_dagger(_materials, _meshes, 0.44, 0.0)
	dagger.scale = Vector3.ONE * DAGGER_SCALE
	_disable_shadows_recursive(dagger)
	dagger_pivot.add_child(dagger)

	if side < 0.0:
		_left_dagger = dagger_pivot
	else:
		_right_dagger = dagger_pivot
	return root


## Orthonormal feather transform: local +Z points along `length_dir`, broad face (+Y) faces `face_dir`.
static func _feather_xf(pos: Vector3, length_dir: Vector3, face_dir: Vector3) -> Transform3D:
	var z_ax := length_dir.normalized()
	var x_ax := face_dir.cross(z_ax).normalized()
	var y_ax := z_ax.cross(x_ax).normalized()
	return Transform3D(Basis(x_ax, y_ax, z_ax), pos)


## Builds a layered broad-faced fan of dark-plum & deep-purple cloak feathers for the `phase` sweep.
func _build_phase_cloak(
	side: float,
	plum: Material,
	purple: Material,
	glow: Material
) -> Node3D:
	var root := Node3D.new()
	root.name = "PhaseCloakL" if side < 0.0 else "PhaseCloakR"
	var tag := "l" if side < 0.0 else "r"
	var cam_face := Vector3(side * 0.14, 0.0, 1.0).normalized()

	var plum_fan := MorviWeapon.merge_cached("morvi_vm_phase_plum_v3_%s" % tag, func() -> Array:
		var f_lg := MorviWeapon.build_feather(0.96, 0.215, 0.016, 0.014, 0.0, 0.68, 0.26, 0.86)
		var f_md := MorviWeapon.build_feather(0.88, 0.195, 0.015, 0.012, 0.0, 0.66, 0.26, 0.84)
		return [
			[f_lg, _feather_xf(Vector3(0.0,  0.30,  0.010), Vector3(-side * 0.94, -0.30, -0.04), cam_face)],
			[f_lg, _feather_xf(Vector3(0.0,  0.14,  0.000), Vector3(-side * 0.98, -0.14, -0.03), cam_face)],
			[f_lg, _feather_xf(Vector3(0.0, -0.02,  0.012), Vector3(-side * 1.00,  0.02, -0.03), cam_face)],
			[f_md, _feather_xf(Vector3(0.0, -0.18,  0.002), Vector3(-side * 0.96,  0.18, -0.02), cam_face)],
			[f_md, _feather_xf(Vector3(0.0, -0.32,  0.014), Vector3(-side * 0.90,  0.32, -0.02), cam_face)],
		]
	)
	_add_part(root, plum_fan, plum, "PhasePlum")

	var purple_fan := MorviWeapon.merge_cached("morvi_vm_phase_purple_v3_%s" % tag, func() -> Array:
		var f_ac := MorviWeapon.build_feather(0.90, 0.160, 0.014, 0.012, 0.0, 0.70, 0.28, 0.80)
		return [
			[f_ac, _feather_xf(Vector3(-side * 0.02,  0.22, 0.024), Vector3(-side * 0.96, -0.22, -0.02), cam_face)],
			[f_ac, _feather_xf(Vector3(-side * 0.03,  0.04, 0.026), Vector3(-side * 0.99, -0.04, -0.02), cam_face)],
			[f_ac, _feather_xf(Vector3(-side * 0.02, -0.14, 0.024), Vector3(-side * 0.95,  0.14, -0.02), cam_face)],
		]
	)
	_add_part(root, purple_fan, purple, "PhasePurple")

	var glow_tips := MorviWeapon.merge_cached("morvi_vm_phase_glow_v3_%s" % tag, func() -> Array:
		var tip := MorviWeapon.build_feather(0.18, 0.020, 0.006, 0.003, 0.0, 0.62, 0.14, 0.22)
		return [
			[tip, _feather_xf(Vector3(-side * 0.70,  0.06, 0.032), Vector3(-side * 0.96, -0.22, -0.02), cam_face)],
			[tip, _feather_xf(Vector3(-side * 0.74,  0.01, 0.034), Vector3(-side * 0.99, -0.04, -0.02), cam_face)],
			[tip, _feather_xf(Vector3(-side * 0.70, -0.04, 0.032), Vector3(-side * 0.95,  0.14, -0.02), cam_face)],
		]
	)
	_add_part(root, glow_tips, glow, "PhaseGlow")
	return root


## Builds a broad splayed feathered crow wing-tip fan at the lower left/right edge (center stays free!).
func _build_fp_wing(
	side: float,
	plum: Material,
	purple: Material,
	glow: Material
) -> Node3D:
	var root := Node3D.new()
	root.name = "CrowWingTipL" if side < 0.0 else "CrowWingTipR"
	var tag := "l" if side < 0.0 else "r"
	# Face broad feather surfaces upward and back toward the camera so every pinion & notch reads crisply!
	var wing_face := Vector3(side * 0.18, 0.62, 0.76).normalized()

	var plum_mesh := MorviWeapon.merge_cached("morvi_vm_fpwing_plum_v2_%s" % tag, func() -> Array:
		var f_primary := MorviWeapon.build_feather(0.54, 0.138, 0.015, -0.020, 0.0, 0.68, 0.26, 0.88)
		var f_covert := MorviWeapon.build_feather(0.40, 0.145, 0.015, -0.015, 0.0, 0.62, 0.22, 0.84)
		return [
			[f_primary, _feather_xf(Vector3(0.0,  0.06,  0.03), Vector3(-side * 0.72, 0.42, -0.55), wing_face)],
			[f_primary, _feather_xf(Vector3(0.0,  0.01,  0.01), Vector3(-side * 0.82, 0.24, -0.52), wing_face)],
			[f_primary, _feather_xf(Vector3(0.0, -0.04, -0.01), Vector3(-side * 0.88, 0.06, -0.46), wing_face)],
			[f_covert,  _feather_xf(Vector3(0.0,  0.04,  0.06), Vector3(-side * 0.78, 0.30, -0.54), wing_face)],
		]
	)
	_add_part(root, plum_mesh, plum, "FpWingPlum")

	var purple_mesh := MorviWeapon.merge_cached("morvi_vm_fpwing_purple_v2_%s" % tag, func() -> Array:
		var f_tip := MorviWeapon.build_feather(0.50, 0.115, 0.013, -0.018, 0.0, 0.66, 0.26, 0.80)
		return [
			[f_tip, _feather_xf(Vector3(-side * 0.03,  0.04, 0.018), Vector3(-side * 0.76, 0.34, -0.54), wing_face)],
			[f_tip, _feather_xf(Vector3(-side * 0.03, -0.02, 0.002), Vector3(-side * 0.86, 0.14, -0.48), wing_face)],
		]
	)
	_add_part(root, purple_mesh, purple, "FpWingPurple")

	var glow_mesh := MorviWeapon.merge_cached("morvi_vm_fpwing_glow_v2_%s" % tag, func() -> Array:
		var f_edge := MorviWeapon.build_feather(0.22, 0.026, 0.007, -0.008, 0.0, 0.64, 0.16, 0.24)
		return [
			[f_edge, _feather_xf(Vector3(-side * 0.24, 0.14, -0.15), Vector3(-side * 0.76, 0.34, -0.54), wing_face)],
			[f_edge, _feather_xf(Vector3(-side * 0.27, 0.03, -0.16), Vector3(-side * 0.86, 0.14, -0.48), wing_face)],
		]
	)
	_add_part(root, glow_mesh, glow, "FpWingGlow")
	return root


## Hand position and Euler rotation for quick alternating cuts & heavy cross-rip.
func _hand_attack_pose(side: float, time: float) -> Array[Vector3]:
	var keys: Array
	if _attack_heavy:
		# Heavy (impact 0.24s, total 1.0s): both daggers cross sharply across center, then rip wide outwards!
		var contact := [HEAVY_IMPACT, Vector3(0.42, -0.14, -0.48), Vector3(0.32, -0.40, -0.72)]
		if time <= HEAVY_IMPACT:
			keys = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.145, Vector3(-0.08, -0.06, -0.44), Vector3(0.32, 0.92, 0.88), HOLD],
				[0.195, Vector3(0.12, -0.08, -0.52), Vector3(0.10, 0.12, 0.04)],
				contact,
			]
		elif _connected:
			# Both blades catch, then tear free to the sides and sink back slowly.
			keys = [
				contact,
				[0.30, Vector3(0.44, -0.15, -0.47), Vector3(0.24, -0.50, -0.80), HOLD],
				[0.41, Vector3(0.57, -0.18, -0.42), Vector3(-0.20, -0.94, -1.12)],
				[0.54, Vector3(0.55, -0.23, -0.42), Vector3(-0.20, -0.88, -1.06), HOLD],
				[0.76, Vector3(0.47, -0.30, -0.42), Vector3(-0.06, -0.40, -0.50)],
				[HEAVY_DURATION, REST_POS, REST_ROT, HOLD],
			]
		else:
			# Dramatic wide wing-spread overshoot and crisp settle.
			keys = [
				contact,
				[0.34, Vector3(0.58, -0.18, -0.42), Vector3(-0.24, -0.98, -1.16)],
				[0.48, Vector3(0.54, -0.24, -0.42), Vector3(-0.20, -0.88, -1.04), HOLD],
				[HEAVY_DURATION, REST_POS, REST_ROT, HOLD],
			]
	elif side == float(_attack_hand):
		var pose := dagger_cut(_cut / 2 % 2 == 1, _connected, QUICK_IMPACT, QUICK_DURATION, [REST_POS, REST_ROT, _weapon_in_hand()], time)
		pose[0].x *= side
		pose[1].y *= side
		pose[1].z *= side
		return _vary_cut(pose, side, time, [0.0, 0.16, -0.20])
	else:
		# Off-hand dips and counters cleanly for balance during quick slashes.
		keys = [
			[0.0, REST_POS, REST_ROT, HOLD],
			[0.07, Vector3(0.44, -0.36, -0.40), Vector3(0.04, 0.16, 0.10), HOLD],
			[QUICK_DURATION, REST_POS, REST_ROT, HOLD],
		]

	var pose := _swing_pose(keys, time) if _attack_heavy else sample_keys(keys, time)
	pose[0].x *= side
	pose[1].y *= side
	pose[1].z *= side
	if _attack_heavy:
		# While the arms cross, one passes over the other instead of through it.
		var apart := smoothstep(0.02, 0.13, time) * (1.0 - smoothstep(0.17, HEAVY_IMPACT, time))
		pose[0] += Vector3(0.0, 0.075, 0.045) * side * apart
	return pose


## The weapon as the right hand holds it, for `sword_pose`.
func _weapon_in_hand() -> Transform3D:
	return MorviWeapon.xf(DAGGER_LOCAL_POS, DAGGER_LOCAL_ROT_DEG)


## Computes hand poses for `flurry` (5 fast alternating cuts at 0.05, 0.15, 0.25, 0.35, 0.45s -> crouched stop).
func _flurry_hand_pose(side: float, time: float) -> Array[Vector3]:
	var keys: Array
	if side > 0.0:
		# Right hand strikes at 0.05, 0.25, and 0.45s -> crouched low guard at 0.54..0.60s!
		keys = [
			[0.00, REST_POS, REST_ROT, HOLD],
			[0.025, Vector3(0.50,  0.04, -0.38), Vector3(0.40, -0.52, -0.44)],
			[0.050, Vector3(-0.14, -0.12, -0.54), Vector3(-0.18, 0.96, 1.18)],
			[0.140, Vector3(0.46, -0.22, -0.42), Vector3(0.24, -0.38, -0.30)],
			[0.220, Vector3(0.52,  0.08, -0.36), Vector3(0.46, -0.60, -0.50)],
			[0.250, Vector3(-0.16, -0.06, -0.56), Vector3(-0.24, 1.06, 1.24)],
			[0.350, Vector3(0.48, -0.18, -0.40), Vector3(0.28, -0.44, -0.36)],
			[0.420, Vector3(-0.08, 0.04, -0.44), Vector3(0.32,  0.86,  0.82)],
			[0.450, Vector3(0.48, -0.16, -0.52), Vector3(-0.22, -0.78, -0.96)],
			[0.530, Vector3(0.38, -0.42, -0.46), Vector3(-0.18, -0.14, -0.26), HOLD],
			[0.600, Vector3(0.38, -0.42, -0.46), Vector3(-0.18, -0.14, -0.26), HOLD],
		]
	else:
		# Left hand strikes at 0.15 and 0.35s, plus twin cross-rip finisher at 0.45s -> crouched stop!
		var rest_l := Vector3(-REST_POS.x, REST_POS.y, REST_POS.z)
		var rot_l := Vector3(REST_ROT.x, -REST_ROT.y, -REST_ROT.z)
		keys = [
			[0.00, rest_l, rot_l, HOLD],
			[0.080, Vector3(-0.48, -0.26, -0.40), Vector3(0.18, 0.38, 0.28)],
			[0.120, Vector3(-0.52,  0.06, -0.36), Vector3(0.44, 0.58, 0.48)],
			[0.150, Vector3( 0.14, -0.10, -0.54), Vector3(-0.18, -0.98, -1.18)],
			[0.250, Vector3(-0.48, -0.22, -0.40), Vector3(0.24, 0.42, 0.34)],
			[0.320, Vector3(-0.52,  0.08, -0.36), Vector3(0.46, 0.62, 0.50)],
			[0.350, Vector3( 0.16, -0.06, -0.56), Vector3(-0.24, -1.06, -1.24)],
			[0.420, Vector3( 0.08,  0.04, -0.44), Vector3(0.32, -0.86, -0.82)],
			[0.450, Vector3(-0.48, -0.16, -0.52), Vector3(-0.22,  0.78,  0.96)],
			[0.530, Vector3(-0.38, -0.42, -0.46), Vector3(-0.18,  0.14,  0.26), HOLD],
			[0.600, Vector3(-0.38, -0.42, -0.46), Vector3(-0.18,  0.14,  0.26), HOLD],
		]
	return sample_keys(keys, time)


func _blade_edges_for_hand(hand_xf: Transform3D) -> PackedVector3Array:
	var dag_xf := hand_xf * MorviWeapon.xf(DAGGER_LOCAL_POS, DAGGER_LOCAL_ROT_DEG, Vector3.ONE * DAGGER_SCALE)
	return PackedVector3Array([
		dag_xf * Vector3(0.0, 0.48, -0.11),
		dag_xf * Vector3(0.0, 0.10, -0.03),
	])


func _edges_of_dagger(dagger: Transform3D) -> PackedVector3Array:
	return PackedVector3Array([dagger * (Vector3(0.0, 0.48, -0.11) * DAGGER_SCALE), dagger * (Vector3(0.0, 0.10, -0.03) * DAGGER_SCALE)])


func _blade_edges(time: float) -> Array[PackedVector3Array]:
	if _crow:
		return []
	var edges: Array[PackedVector3Array] = []
	for side: float in [-1.0, 1.0]:
		if not _attack_heavy and side != float(_attack_hand):
			continue
		if _leads() and not _attack_heavy:
			var dagger := _cut_hand(side, time) * HandAct.in_fist(side, 1.0, GRIP_RADIUS, _grip())
			edges.append(_blade_edges_for_hand(dagger * _weapon_in_hand().affine_inverse()))
			continue
		var pose := _hand_attack_pose(side, time)
		var hand := Transform3D(Basis.from_euler(pose[1]), pose[0])
		edges.append(_blade_edges_for_hand(hand))
	return edges


func _camera_pose(time: float) -> Vector3:
	var keys: Array
	if _attack_heavy:
		keys = [
			[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
			[0.145, Vector3(2.4, 0.0, 0.0), Vector3.ZERO, HOLD],
			[0.24, Vector3(-4.6, 0.0, 0.0), Vector3.ZERO, HOLD],
			[0.44, Vector3(1.2, 0.0, 0.0), Vector3.ZERO],
			[HEAVY_DURATION, Vector3.ZERO, Vector3.ZERO, HOLD],
		]
	else:
		var side := float(_attack_hand)
		keys = [
			[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
			[0.032, Vector3(0.8, -1.2 * side, -1.6 * side), Vector3.ZERO, HOLD],
			[0.085, Vector3(-1.4, 2.2 * side, 2.6 * side), Vector3.ZERO, HOLD],
			[QUICK_DURATION, Vector3.ZERO, Vector3.ZERO, HOLD],
		]
	return sample_keys(keys, time)[0] * (PI / 180.0)


func _gesture_camera(time: float) -> Vector3:
	var keys: Array = []
	match _gesture:
		&"inspect":
			keys = [
				[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
				[0.60, Vector3(-0.8, -1.2, -2.0), Vector3.ZERO],
				[1.25, Vector3(-0.8, 1.2, 2.0), Vector3.ZERO],
				[1.80, Vector3(1.4, 0.2, 0.4), Vector3.ZERO],
				[2.18, Vector3(1.8, 0.0, 0.0), Vector3.ZERO, HOLD],
				[2.36, Vector3(-2.8, 0.0, -0.5), Vector3.ZERO],
				[3.10, Vector3.ZERO, Vector3.ZERO, HOLD],
			]
		&"phase":
			keys = [
				[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
				[0.18, Vector3(-2.6, 0.0, 0.0), Vector3.ZERO, HOLD],
				[0.32, Vector3(1.8, 0.0, 0.0), Vector3.ZERO],
				[0.40, Vector3.ZERO, Vector3.ZERO, HOLD],
			]
		&"crow":
			keys = [
				[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
				[0.12, Vector3(3.2, 0.0, 0.0), Vector3.ZERO, HOLD],
				[0.28, Vector3(-5.0, 0.0, 0.0), Vector3.ZERO, HOLD],
				[0.35, Vector3(-2.4, 0.0, 0.0), Vector3.ZERO, HOLD],
			]
		&"flurry":
			keys = [
				[0.00, Vector3.ZERO, Vector3.ZERO, HOLD],
				[0.05, Vector3(-1.2,  2.4,  3.2), Vector3.ZERO],
				[0.15, Vector3(-1.0, -2.4, -3.2), Vector3.ZERO],
				[0.25, Vector3(-1.4,  2.6,  3.4), Vector3.ZERO],
				[0.35, Vector3(-1.2, -2.6, -3.4), Vector3.ZERO],
				[0.45, Vector3(-3.8,  0.0,  0.0), Vector3.ZERO, HOLD],
				[0.54, Vector3(-7.2,  0.0,  0.0), Vector3.ZERO, HOLD],
				[0.60, Vector3(-4.0,  0.0,  0.0), Vector3.ZERO, HOLD],
			]
		&"soul_crow":
			keys = [
				[0.00, Vector3.ZERO, Vector3.ZERO, HOLD],
				[0.20, Vector3(2.8, 0.0, 0.0), Vector3.ZERO, HOLD],
				[0.44, Vector3(3.4, 0.0, 0.0), Vector3.ZERO, HOLD],
				[0.54, Vector3(-5.8, 0.0, 0.0), Vector3.ZERO, HOLD],
				[0.80, Vector3.ZERO, Vector3.ZERO, HOLD],
			]
		_:
			return Vector3.ZERO
	return sample_keys(keys, time)[0]


func _draw_gesture_trail() -> void:
	_gesture_trail.clear_surfaces()
	if _crow:
		return
	var time := _gesture_time
	if _gesture == &"flurry" and time > 0.03 and time < 0.52:
		draw_slash(_gesture_trail, _gesture_trail_mat, func(at: float) -> Array[PackedVector3Array]:
			var edges: Array[PackedVector3Array] = []
			for side: float in [-1.0, 1.0]:
				var pose := _flurry_hand_pose(side, at)
				edges.append(_blade_edges_for_hand(Transform3D(Basis.from_euler(pose[1]), pose[0])))
			return edges, maxf(time - 0.085, 0.0), time, 1.0 - smoothstep(0.44, 0.52, time), _trail_color)
	elif _gesture == &"inspect" and _leads() and time > 0.36 and time < LANDS:
		# The whirling edge smears, as far as it is fast.
		var way := (_edges_of_dagger(_inspect_dagger(1.0, time, _inspect_hand(1.0, time)))[0]).distance_to(
				_edges_of_dagger(_inspect_dagger(1.0, time - 0.02, _inspect_hand(1.0, time - 0.02)))[0]) / 0.02
		var fast := smoothstep(3.0, 8.0, way)
		if fast > 0.0:
			draw_slash(_gesture_trail, _gesture_trail_mat, func(at: float) -> Array[PackedVector3Array]:
				return [_edges_of_dagger(_inspect_dagger(1.0, at, _inspect_hand(1.0, at)))], time - 0.055, time, fast * 0.55, _trail_color)
	elif _gesture == &"soul_crow" and time > 0.46 and time < 0.80:
		draw_slash(_gesture_trail, _gesture_trail_mat, func(at: float) -> Array[PackedVector3Array]:
			var edges: Array[PackedVector3Array] = []
			for side: float in [-1.0, 1.0]:
				var pose := _rip_pose(side, at)
				edges.append(_blade_edges_for_hand(Transform3D(Basis.from_euler(pose[1]), pose[0])))
			return edges, 0.45, minf(time, 0.56), 1.0 - clampf((time - 0.56) / TRAIL_LINGER, 0.0, 1.0), _trail_color)


func _apply_pose(delta: float) -> void:
	var draw := _equip_left()
	_move_rig(delta, 12.0, Vector2(6.8, 7.2), 0.021, 0.34 * draw, 0.0)
	var equip_spin := 1.40 * draw

	# --- FIRST-PERSON CROW WING TIPS (lower left & right edge, center completely free!) ---
	var glide := smoothstep(8.5, 12.2, _smooth_speed)
	_wing_phase += delta * lerpf(7.6, 13.0, clampf(_smooth_speed / 9.5, 0.0, 1.0))
	var wing_beat := sin(_wing_phase) * lerpf(1.0, 0.14, glide)

	if _crow:
		_phase_cloak_l.visible = false
		_phase_cloak_r.visible = false
		_fp_wing_l.visible = true
		_fp_wing_r.visible = true
		_pose_fp_wings(wing_beat, glide, 1.0)
		_gesture_trail.clear_surfaces()
		return

	_phase_cloak_l.visible = false
	_phase_cloak_r.visible = false
	_fp_wing_l.visible = false
	_fp_wing_r.visible = false

	var l_pos := Vector3(-REST_POS.x, REST_POS.y, REST_POS.z)
	var r_pos := REST_POS
	var l_rot := Vector3(REST_ROT.x, -REST_ROT.y, -REST_ROT.z - equip_spin)
	var r_rot := Vector3(REST_ROT.x, REST_ROT.y, REST_ROT.z + equip_spin)
	var dagger_scale := 1.0
	var dagger_extra_spin := 0.0
	var l_carry := _carry_hand(-1.0)
	var r_carry := _carry_hand(1.0)
	l_pos += l_carry[0]
	l_rot += l_carry[1]
	r_pos += r_carry[0]
	r_rot += r_carry[1]
	dagger_extra_spin = -TAU * draw

	if _attack_active:
		var lp := _hand_attack_pose(-1.0, _attack_time)
		var rp := _hand_attack_pose(1.0, _attack_time)
		l_pos = lp[0]
		l_rot = lp[1]
		r_pos = rp[0]
		r_rot = rp[1]

	if _gesture != &"":
		var t := _gesture_time
		match _gesture:
			&"inspect":
				var shown := _inspect_hands(t)
				l_pos = shown[0]
				l_rot = shown[1]
				r_pos = shown[2]
				r_rot = shown[3]
			&"phase":
				# Cloak feathers sweep cleanly over the view from both sides and open again (0.4s).
				var w := _gesture_weight(0.06, 0.10)
				var close_t := smoothstep(0.0, 0.17, t) * (1.0 - smoothstep(0.21, 0.39, t))
				_phase_cloak_l.visible = true
				_phase_cloak_r.visible = true
				var edge_x := lerpf(1.24, 0.82, close_t)
				var sweep_yaw := lerpf(0.36, -0.05, close_t)
				var z_depth := lerpf(-0.48, -0.36, close_t)
				_phase_cloak_l.position = Vector3(-edge_x, -0.02, z_depth)
				_phase_cloak_r.position = Vector3( edge_x, -0.02, z_depth)
				_phase_cloak_l.rotation = Vector3(0.05 * close_t, -sweep_yaw, 0.08 * (1.0 - close_t))
				_phase_cloak_r.rotation = Vector3(0.05 * close_t,  sweep_yaw, -0.08 * (1.0 - close_t))

				# Hands draw in behind the sweeping feather cloak then flare back open.
				l_pos = l_pos.lerp(Vector3(-0.18, -0.26, -0.44).lerp(Vector3(-0.54, -0.24, -0.42), 1.0 - close_t), w)
				r_pos = r_pos.lerp(Vector3( 0.18, -0.26, -0.44).lerp(Vector3( 0.54, -0.24, -0.42), 1.0 - close_t), w)
				l_rot = l_rot.lerp(Vector3(0.22, -0.70, -0.58), w * close_t)
				r_rot = r_rot.lerp(Vector3(0.22,  0.70,  0.58), w * close_t)
			&"crow":
				# Arms fling down and back and turn into beating crow wing tips (0.35s).
				var w := _gesture_weight(0.05, 0.08)
				var fling := smoothstep(0.06, 0.24, t)
				var gather_l := Vector3(-0.34, -0.14, -0.48)
				var gather_r := Vector3( 0.34, -0.14, -0.48)
				var back_l := Vector3(-0.62, -0.46, -0.24)
				var back_r := Vector3( 0.62, -0.46, -0.24)
				l_pos = l_pos.lerp(gather_l.lerp(back_l, fling), w)
				r_pos = r_pos.lerp(gather_r.lerp(back_r, fling), w)
				l_rot = l_rot.lerp(Vector3(-0.48, 0.58, 1.05), w * fling)
				r_rot = r_rot.lerp(Vector3(-0.48, -0.58, -1.05), w * fling)
				dagger_scale = maxf(1.0 - smoothstep(0.12, 0.25, t), 0.001)
				# Feathered wing tips unfurl dramatically at the lower edges as arms sweep back!
				var wing_appear := smoothstep(0.10, 0.26, t)
				if wing_appear > 0.01:
					_fp_wing_l.visible = true
					_fp_wing_r.visible = true
					_pose_fp_wings(lerpf(-0.7, 0.55, wing_appear), 0.0, wing_appear)
			&"flurry":
				# Five razor-fast alternating cuts at 0.05, 0.15, 0.25, 0.35, 0.45s -> crouched stop!
				var w := _gesture_weight(0.025, 0.07)
				var fl := _flurry_hand_pose(-1.0, t)
				var fr := _flurry_hand_pose(1.0, t)
				l_pos = l_pos.lerp(fl[0], w)
				l_rot = l_rot.lerp(fl[1], w)
				r_pos = r_pos.lerp(fr[0], w)
				r_rot = r_rot.lerp(fr[1], w)
			&"soul_crow":
				var rl := _rip_pose(-1.0, t)
				var rr := _rip_pose(1.0, t)
				l_pos = rl[0]
				l_rot = rl[1]
				r_pos = rr[0]
				r_rot = rr[1]
			_:
				var hands := _extra_gesture(t, [l_pos, l_rot, r_pos, r_rot])
				l_pos = hands[0]
				l_rot = hands[1]
				r_pos = hands[2]
				r_rot = hands[3]

	_left_dagger.scale = Vector3.ONE * dagger_scale
	_right_dagger.scale = Vector3.ONE * dagger_scale
	var each := _inspect_spin(_gesture_time) if _gesture == &"inspect" and not _leads() else Vector2.ZERO
	_left_dagger.rotation_degrees = DAGGER_LOCAL_ROT_DEG + Vector3(rad_to_deg(dagger_extra_spin + each.x), 0.0, 0.0)
	_right_dagger.rotation_degrees = DAGGER_LOCAL_ROT_DEG + Vector3(rad_to_deg(dagger_extra_spin + each.y), 0.0, 0.0)

	_left_root.transform = _settle(0, l_pos, l_rot)
	_right_root.transform = _settle(1, r_pos, r_rot)

	_pose_hands(delta, Vector2(dagger_extra_spin + each.x, dagger_extra_spin + each.y), 1.0 - dagger_scale)
	_draw_gesture_trail()


## `spin` holds the turns of both daggers around the fingers in radians.
func _pose_hands(delta: float, spin: Vector2, freedom: float) -> void:
	for side: float in [-1.0, 1.0]:
		var hand := _left_hand if side < 0.0 else _right_hand
		var root := _left_root if side < 0.0 else _right_root
		var grip := root.transform * MorviWeapon.xf(DAGGER_LOCAL_POS, DAGGER_LOCAL_ROT_DEG)
		var turned := absf(wrapf(spin.x if side < 0.0 else spin.y, -PI, PI))
		if _leads() and _pose_led(side, hand, root, grip):
			hand.advance(delta, 0.0)
			continue
		_hold(hand, maxf(smoothstep(0.1, 0.9, turned), freedom))
		_place_hand(hand, _left_arm if side < 0.0 else _right_arm, grip * _grip(), grip.basis.y, GRIP_RADIUS,
				root.transform * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.014, -0.044)), freedom,
				Vector3(0.48 * side, -0.44, 0.26), Vector3(0.78 * side, -1.0, 0.0))
		hand.advance(delta, _idle_time)


## Hands that lead their daggers. Returns false while they follow them.
func _pose_led(side: float, hand: ViewHand, root: Node3D, usual_dagger: Transform3D) -> bool:
	var led: Transform3D
	var carried := HandAct.in_fist(side, 1.0, GRIP_RADIUS, _grip())
	var weight := 0.0
	var shut := 1.0
	var fingers := PackedFloat32Array(FIST)
	var time := _gesture_time
	if _gesture == &"inspect":
		led = _inspect_hand(side, time)
		weight = smoothstep(0.0, 0.14, time) * (1.0 - smoothstep(_get_inspect_duration() - 0.35, _get_inspect_duration(), time))
		fingers = _inspect_fingers(side, time)
		shut = _inspect_shut(side, time)
		carried = led.affine_inverse() * _inspect_dagger(side, time, led)
	elif _attack_active and not _attack_heavy and side == float(_attack_hand):
		time = _attack_time
		led = _cut_hand(side, time)
		weight = _cut_weight(time)
		var near := (time - QUICK_IMPACT) / 0.05
		fingers[0] += 0.08 * exp(-near * near)
		for i in 4:
			fingers[i + 1] -= 0.10 * i * (1.0 - smoothstep(0.02, QUICK_IMPACT, time))
	elif _attack_active and _attack_heavy and _twirls() and _attack_time > TWIRL.x:
		# Both daggers run once around their fingers on the way home.
		time = _attack_time
		led = _act(side, [
			[TWIRL.x, Vector3(0.52, -0.24, -0.42), Vector3(6.0, -10.0, 70.0), HOLD],
			[0.62, Vector3(0.40, -0.24, -0.50), Vector3(-10.0, -30.0, 92.0)],
			[0.76, Vector3(0.36, -0.22, -0.48), Vector3(12.0, -14.0, 96.0)],
			[TWIRL.y, Vector3(0.36, -0.31, -0.42), Vector3(-12.0, -6.0, 76.0)],
			[HEAVY_DURATION, Vector3(0.38, -0.36, -0.36), Vector3(10.0, 0.0, 70.0), HOLD]], time)
		weight = smoothstep(TWIRL.x, TWIRL.x + 0.10, time) * _attack_left(time)
		var ringed := smoothstep(TWIRL.x + 0.02, TWIRL.x + 0.12, time) * (1.0 - smoothstep(TWIRL.y - 0.08, TWIRL.y, time))
		var turned := HandAct.value([[TWIRL.x + 0.04, 0.0, HOLD], [0.64, 2.0], [TWIRL.y - 0.02, TAU]], time)
		carried = carried.interpolate_with(HandAct.on_ring(side, 1.0, RING, turned), ringed)
		shut = 1.0 - smoothstep(0.0, 0.3, ringed)
		for i in 5:
			fingers[i] = lerpf(FIST[i], SPREAD[i], ringed)
	elif not _coming_back(hand) or _gesture != &"":
		return false
	usual_dagger = _goals[0 if side < 0.0 else 1] * MorviWeapon.xf(DAGGER_LOCAL_POS, DAGGER_LOCAL_ROT_DEG)
	var shoulder := _shoulder(side)
	var at := usual_dagger * _grip()
	var elbow := (at + shoulder) * 0.5 + _elbow_hint(side).normalized() * 0.22
	var usual := hand.grip_pose(at, usual_dagger.basis.y.normalized(), elbow - at, GRIP_RADIUS)
	var arm := _left_arm if side < 0.0 else _right_arm
	var dagger := _lead_hand(hand, arm, usual, usual_dagger, led, carried, weight, shut, _grip(), GRIP_RADIUS, shoulder, _elbow_hint(side))
	hand.set_goal(fingers, 1.0 - shut)
	root.transform = dagger * MorviWeapon.xf(DAGGER_LOCAL_POS, DAGGER_LOCAL_ROT_DEG).affine_inverse()
	_shown[0 if side < 0.0 else 1] = root.transform
	return true


## An empty hand led by its wrist, as far as `weight` says; otherwise it goes with its root.
func _lead_empty(side: float, led: Transform3D, weight: float) -> void:
	var root := _left_root if side < 0.0 else _right_root
	var palm := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.030))
	var index := 0 if side < 0.0 else 1
	root.transform = _settle_to(index, (_goals[index] * palm).interpolate_with(led, weight) * palm.affine_inverse())


## Gestures of characters built on this one: left position and rotation, then the right ones.
func _extra_gesture(_time: float, hands: Array[Vector3]) -> Array[Vector3]:
	return hands


## Positions first-person crow wing tips at the lower left & right edges with beating motion and open center.
func _pose_fp_wings(beat: float, glide: float, reveal: float) -> void:
	var x_out := lerpf(0.92, 0.66 + glide * 0.06, reveal)
	var y_base := -0.42 + beat * 0.10 - 0.04 * _air_blend
	var roll := beat * 0.30 + glide * 0.12
	var yaw := lerpf(0.06, 0.22, glide) + beat * 0.07
	_fp_wing_l.position = Vector3(-x_out, y_base, -0.28)
	_fp_wing_r.position = Vector3( x_out, y_base, -0.28)
	_fp_wing_l.rotation = Vector3(-0.06 * beat,  yaw, -roll)
	_fp_wing_r.rotation = Vector3(-0.06 * beat, -yaw,  roll)
	_fp_wing_l.scale = Vector3.ONE * reveal
	_fp_wing_r.scale = Vector3.ONE * reveal
