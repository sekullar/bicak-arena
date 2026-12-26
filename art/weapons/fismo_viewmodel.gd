extends ViewmodelBase
## Fismo first-person viewmodel: lava-cracked wrapped arms gripping huge fire scythe + 5 ability gestures.

const QUICK_IMPACT := 0.16
const QUICK_DURATION := 0.60
const HEAVY_IMPACT := 0.36
const HEAVY_DURATION := 1.20

const SCYTHE_TURN := 26.0
## Low right framing: shows curved molten blade clearly while keeping the center crosshair completely free.
const REST_POS := Vector3(0.32, -0.45, -0.50)
const REST_ROT := Vector3(-0.16, -0.08, -0.40)
const SCYTHE_SCALE := 0.66
## Where both hands grip the wrapped shaft along local Y.
const HAND_SCALE := 1.08
const SHAFT_RADIUS := 0.023

const LEFT_GRIP := -0.15
const RIGHT_GRIP := 0.15

var _weapon_assembly: Node3D
var _scythe: Node3D
var _left_hand: ViewHand
var _right_hand: ViewHand
var _left_arm: Arm
var _right_arm: Arm
var _burning := false


func _get_attack_duration(heavy: bool) -> float:
	return HEAVY_DURATION if heavy else QUICK_DURATION


func _get_equip_duration() -> float:
	return 0.7


func _get_heft() -> float:
	return 0.6


func _get_inspect_duration() -> float:
	return 4.0


## Moments of the inspection: the shaft wheels in the fork of the hand, is caught, the free palm lies on the blade
## and runs along it to the point.
const WHEEL := Vector2(0.44, 1.36)
const LAID := Vector2(1.86, 2.74)


## The right hand of the inspection. While the scythe wheels the palm looks away, so that the shaft turns in front
## of the hand and clears the arm.
func _inspect_hand(time: float) -> Transform3D:
	return HandAct.hand([
		[0.0, Vector3(0.38, -0.36, -0.42), Vector3(0.0, 6.0, 80.0), HOLD],
		[0.22, Vector3(0.38, -0.46, -0.44), Vector3(-10.0, -28.0, 70.0), HOLD],
		[WHEEL.x, Vector3(0.31, -0.17, -0.54), Vector3(44.0, 0.0, 30.0)],
		[0.68, Vector3(0.26, -0.12, -0.57), Vector3(60.0, 14.0, 6.0)],
		[0.94, Vector3(0.24, -0.16, -0.58), Vector3(52.0, -12.0, 2.0)],
		[1.20, Vector3(0.29, -0.13, -0.56), Vector3(56.0, 8.0, 16.0)],
		[WHEEL.y, Vector3(0.32, -0.19, -0.53), Vector3(22.0, 0.0, 58.0)],
		# The long shaft pulls the arm down after it.
		[1.50, Vector3(0.36, -0.34, -0.48), Vector3(-18.0, -20.0, 70.0)],
		[1.82, Vector3(0.44, -0.34, -0.58), Vector3(-4.0, 0.0, 14.0), HOLD],
		[2.30, Vector3(0.43, -0.32, -0.59), Vector3(0.0, 4.0, 20.0)],
		[LAID.y, Vector3(0.44, -0.34, -0.57), Vector3(-6.0, 0.0, 8.0), HOLD],
		[2.98, Vector3(0.36, -0.40, -0.46), Vector3(-20.0, -20.0, 40.0)],
		[3.22, Vector3(0.42, -0.18, -0.50), Vector3(14.0, 6.0, 96.0)],
		[3.44, Vector3(0.40, -0.40, -0.45), Vector3(-14.0, -12.0, 76.0)],
		[4.0, Vector3(0.38, -0.36, -0.42), Vector3(0.0, 6.0, 80.0), HOLD],
	], time, 1.0, HAND_SCALE, _right_arm, Vector3(0.48, -0.43, 0.24), Vector3(0.95, -0.55, 0.0), 0.028)


## 0 to 1: how loose the shaft lies between thumb and index finger.
func _wheeling(time: float) -> float:
	return smoothstep(WHEEL.x - 0.10, WHEEL.x + 0.03, time) * (1.0 - smoothstep(WHEEL.y - 0.10, WHEEL.y, time))


func _inspect_carry(time: float) -> Transform3D:
	var grip := Vector3(0.0, RIGHT_GRIP, 0.0)
	var fist := HandAct.in_fist(1.0, HAND_SCALE, SHAFT_RADIUS, grip, 0.42)
	var loose := _wheeling(time)
	if loose <= 0.0:
		return fist
	# Two rounds; the heavy blade falls faster than it climbs.
	var turned := HandAct.value([[WHEEL.x - 0.08, 0.0, HOLD], [0.62, 1.6], [0.88, 6.8], [1.14, 10.4], [WHEEL.y - 0.02, TAU * 2.0]], time)
	return fist.interpolate_with(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.018, -0.004)) * HandAct.in_fork(1.0, HAND_SCALE, grip, turned), loose)


## Turn of the blade around the shaft: for the palm it stands up behind the shaft and shows its side.
func _inspect_yaw(time: float) -> float:
	return HandAct.value([[0.0, SCYTHE_TURN, HOLD], [1.40, SCYTHE_TURN, HOLD], [1.84, -54.0, HOLD], [2.76, -54.0, HOLD], [3.24, SCYTHE_TURN, HOLD]], time)


## The free left hand: balances the wheel, lies down on the blade, runs along it, flicks the embers off.
func _inspect_left(time: float, scythe: Transform3D) -> Transform3D:
	var pose := HandAct.hand([
		[0.0, Vector3(0.10, -0.46, -0.44), Vector3(0.0, 0.0, 60.0), HOLD],
		[0.40, Vector3(0.46, -0.44, -0.34), Vector3(-14.0, 0.0, 40.0)],
		[0.90, Vector3(0.44, -0.34, -0.40), Vector3(16.0, 0.0, 20.0)],
		[1.44, Vector3(0.46, -0.44, -0.34), Vector3(-10.0, 0.0, 50.0)],
		[LAID.x, Vector3(0.34, -0.22, -0.40), Vector3(20.0, 0.0, 30.0)],
		[LAID.y, Vector3(0.42, -0.10, -0.44), Vector3(10.0, 0.0, 30.0)],
		[2.92, Vector3(0.50, -0.02, -0.40), Vector3(50.0, 0.0, 70.0)],
		[3.10, Vector3(0.44, -0.28, -0.42), Vector3(-10.0, 0.0, 50.0)],
		[3.40, Vector3(0.22, -0.42, -0.44), Vector3(6.0, 0.0, 70.0)],
		[4.0, Vector3(0.10, -0.46, -0.44), Vector3(0.0, 0.0, 60.0), HOLD],
	], time, -1.0, HAND_SCALE, _left_arm, Vector3(-0.48, -0.45, 0.24), Vector3(-0.85, -0.75, 0.10))
	var near := smoothstep(LAID.x - 0.22, LAID.x, time) * (1.0 - smoothstep(LAID.y - 0.06, LAID.y + 0.10, time))
	if near <= 0.0:
		return pose
	var way := lerpf(0.10, 0.48, smoothstep(LAID.x + 0.04, LAID.y - 0.02, time))
	var blade := FismoWeapon._blade_profile_point(way)
	var at := scythe * Vector3(float(blade[4]), lerpf(float(blade[0]), float(blade[2]), 0.5), lerpf(float(blade[1]), float(blade[3]), 0.5))
	var out := scythe.basis.x.normalized()
	var laid := HandAct.laid_on(HAND_SCALE, at, out, Vector3(0.45, 0.70, -0.60), 0.006 + 0.05 * (1.0 - near))
	return pose.interpolate_with(laid, near)


func cancel_gesture() -> void:
	super()
	# The hands may be turned over by then.
	_settle_length = 0.26


func _regrips(side: float) -> Array:
	match _gesture:
		&"inspect":
			return []
		&"slam", &"erupt":
			return [0.02, 0.50]
	return []


func set_burning(on: bool) -> void:
	_ensure_built()
	_burning = on
	FismoWeapon.set_weapon_burning(_scythe, on)


func _build_viewmodel(rig_root: Node3D) -> void:
	var skin := _register_material(FismoWeapon.create_lava_skin_material(0.006, 0.0, 22.0, 1.0, 0.0))
	var coat := _register_material(FismoWeapon.create_ember_coat_material(Color(0.62, 0.11, 0.12), 0.007, 0.0))
	var wrap := _register_material(ToonMaterial.create(Color(0.32, 0.23, 0.22), 0.006, 0.0, 0.20, Color.BLACK, 0.0, 0.0))
	ToonMaterial.dress(wrap, ToonMaterial.Kind.LINEN)
	ToonMaterial.with_shadow_tint(wrap, Color(0.38, 0.24, 0.38), 0.14)
	var bronze := _register_material(FismoWeapon.create_bronze_material(0.006, 0.0))

	_trail_color = Color(1.0, 0.56, 0.12)

	_weapon_assembly = Node3D.new()
	_weapon_assembly.name = "WeaponAssembly"
	rig_root.add_child(_weapon_assembly)

	_scythe = FismoWeapon.build_scythe(_materials, _meshes, 0.44, 0.0, true)
	_scythe.scale = Vector3.ONE * SCYTHE_SCALE
	_scythe.rotation_degrees = Vector3(0.0, SCYTHE_TURN, 0.0)
	_disable_shadows_recursive(_scythe)
	_weapon_assembly.add_child(_scythe)

	_right_hand = _build_hand(rig_root, 1.0, skin, wrap, bronze)
	_left_hand = _build_hand(rig_root, -1.0, skin, wrap, bronze)
	_right_arm = _build_arm(rig_root, 1.0, skin, wrap, bronze, coat)
	_left_arm = _build_arm(rig_root, -1.0, skin, wrap, bronze, coat)


## Anatomical flat hand: palm faces -Y, back of hand +Y, fingers extend along -Z side-by-side along X.
func _build_hand(rig_root: Node3D, side: float, skin: Material, wrap: Material, bronze: Material) -> ViewHand:
	var hand := ViewHand.new()
	rig_root.add_child(hand)
	hand.build(side, _add_part, wrap, skin, skin)
	hand.scale = Vector3.ONE * HAND_SCALE

	# Forged bronze knuckle plate + 4 studs on the back (+Y) of the hand!
	var knuckle_bronze := FismoWeapon.merge_cached("fismo_vm_knuckle_bronze_v2", func() -> Array:
		var plate := ToonSculpt.chamfered_block(Vector3(0.098, 0.018, 0.036), 0.006, 1.0, 0.92, 0.98, 0.42)
		var studs := ToonSculpt.rivet_set(
			PackedVector3Array([
				Vector3(-0.032, 0.010, -0.022), Vector3(-0.011, 0.010, -0.024),
				Vector3( 0.011, 0.010, -0.024), Vector3( 0.032, 0.010, -0.022),
			]),
			PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]),
			0.007, 0.005, 0.24
		)
		return [
			[plate, FismoWeapon.xf(Vector3(0.0, 0.018, -0.022))],
			[studs, FismoWeapon.xf(Vector3(0.0, 0.018, 0.0))],
		]
	)
	_add_part(hand.palm, knuckle_bronze, bronze, "KnuckleBronze", Vector3(0.0, 0.002, 0.004))
	return hand


func _build_arm(
	rig_root: Node3D,
	side: float,
	skin: Material,
	wrap: Material,
	bronze: Material,
	coat: Material
) -> Arm:
	var arm := Arm.new()
	arm.forearm_length = 0.42
	arm.upper_length = 0.54
	rig_root.add_child(arm.forearm)
	rig_root.add_child(arm.upper)

	var turn := Vector3(90.0, 0.0, 0.0)

	# Muscular lava-cracked forearm core (tucked cleanly inside helical wrap radius so zero clipping!).
	var forearm_skin := ToonSculpt.cached("fismo_vm_forearm_skin_v2", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.042, 0.042, -0.02, 0.0, 0.82],
			[0.048, 0.048,  0.08, 0.0, 0.96],
			[0.058, 0.056,  0.24, 0.0, 1.04],
			[0.062, 0.060,  0.42, 0.0, 0.94],
		], 12, true, true, 0.025, 2.0, 0.0, 0.85)
	)
	_add_part(arm.forearm, forearm_skin, skin, "ForearmSkin", Vector3.ZERO, turn)

	# 3D helical ash-umber bandage wrap sitting cleanly proud of the inner forearm skin.
	var forearm_wrap := ToonSculpt.cached("fismo_vm_forearm_wrap_v2", func() -> ArrayMesh:
		return ToonSculpt.helical_wrap(0.02, 0.34, 0.054, 0.068, 6.0, 0.0052, 14, 5, Vector2.ONE, 0.65)
	)
	_add_part(arm.forearm, forearm_wrap, wrap, "ForearmWrap", Vector3.ZERO, turn)

	# Forged bronze wrist bracer + rivets + upper forearm band merged!
	var forearm_bronze := FismoWeapon.merge_cached("fismo_vm_forearm_bronze_v2", func() -> Array:
		var cuff := ToonSculpt.sculpted_lathe([
			[0.058, 0.058, 0.035, 0.0, 0.84],
			[0.069, 0.069, 0.075, 0.0, 1.08],
			[0.067, 0.067, 0.125, 0.0, 1.02],
			[0.059, 0.059, 0.145, 0.0, 0.82],
		], 12, true, true, 0.0, 2.0, 0.0, 0.52)
		var rivets := ToonSculpt.rivet_ring(6, 0.068, 0.068, 0.095, 0.0072, 0.0052, 0.0, 0.25)
		var band := ToonSculpt.sculpted_lathe([
			[0.066, 0.066, 0.275, 0.0, 0.84],
			[0.075, 0.075, 0.292, 0.0, 1.08],
			[0.066, 0.066, 0.309, 0.0, 0.84],
		], 12, true, true, 0.0, 2.0, 0.0, 0.45)
		return [
			[cuff, Transform3D.IDENTITY],
			[rivets, Transform3D.IDENTITY],
			[band, Transform3D.IDENTITY],
		]
	)
	_add_part(arm.forearm, forearm_bronze, bronze, "ForearmBronze", Vector3.ZERO, turn)

	# Long muscular upper arm extending deep past the shoulder so arm ends NEVER appear!
	var upper_skin := ToonSculpt.cached("fismo_vm_upper_skin", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.054, 0.054, -0.05, 0.0, 0.82],
			[0.070, 0.070,  0.05, 0.0, 0.98],
			[0.084, 0.082,  0.22, 0.0, 1.04],
			[0.088, 0.086,  0.44, 0.0, 1.00],
			[0.084, 0.084,  0.76, 0.0, 0.88],
		], 12, true, true, 0.03, 2.0, 0.0, 0.88)
	)
	_add_part(arm.upper, upper_skin, skin, "UpperArmSkin", Vector3.ZERO, turn)

	# Torn crimson coat sleeve with tight, crisp glowing ember border right along the jagged elbow cuff!
	var sleeve_mesh := ToonSculpt.cached("fismo_vm_torn_sleeve_v3", func() -> ArrayMesh:
		return _build_vm_torn_sleeve(0.084, 0.102, 0.02, 0.76)
	)
	_add_part(arm.upper, sleeve_mesh, coat, "TornSleeve", Vector3.ZERO, turn)

	if side < 0.0:
		var pauldron_rim := ToonSculpt.cached("fismo_vm_pauldron_rim", func() -> ArrayMesh:
			return ToonSculpt.sculpted_lathe([
				[0.104, 0.104, 0.36, 0.0, 0.86],
				[0.122, 0.122, 0.46, 0.0, 1.08],
				[0.118, 0.118, 0.62, 0.0, 1.00],
			], 12, true, true, 0.03, 4.0, 0.0, 0.56)
		)
		_add_part(arm.upper, pauldron_rim, bronze, "PauldronRim", Vector3.ZERO, turn)

	return arm


func _build_vm_torn_sleeve(r_cuff: float, r_shoulder: float, y_cuff: float, y_shoulder: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var segs := 12
	var y_fracs := [0.0, 0.04, 0.10, 0.22, 0.55, 1.0]
	var uv_vals := [1.0, 0.86, 0.62, 0.18, 0.04, 0.0]
	var y_steps := y_fracs.size() - 1
	var rings: Array[PackedVector3Array] = []
	var cols: Array[PackedColorArray] = []
	var uvs: Array[PackedVector2Array] = []

	for iy in y_steps + 1:
		var t: float = float(y_fracs[iy])
		var uvy: float = float(uv_vals[iy])
		var r := lerpf(r_cuff, r_shoulder, t)
		var pts := PackedVector3Array()
		var c_arr := PackedColorArray()
		var u_arr := PackedVector2Array()
		pts.resize(segs)
		c_arr.resize(segs)
		u_arr.resize(segs)
		for s in segs:
			var u := float(s) / float(segs)
			var a := TAU * u
			var jag := sin(u * TAU * 3.0 + 0.4) * 0.024 * smoothstep(0.18, 0.0, t)
			var y := lerpf(y_cuff, y_shoulder, t) + jag
			pts[s] = Vector3(cos(a) * r, y, sin(a) * r)
			var sh := 0.88 + 0.14 * cos(a * 2.0)
			c_arr[s] = Color(sh, sh, sh, 0.78)
			u_arr[s] = Vector2(u, uvy)
		rings.append(pts)
		cols.append(c_arr)
		uvs.append(u_arr)

	for iy in y_steps:
		for s in segs:
			var ns := (s + 1) % segs
			st.set_color(cols[iy][s]); st.set_uv(uvs[iy][s]); st.add_vertex(rings[iy][s])
			st.set_color(cols[iy][ns]); st.set_uv(uvs[iy][ns]); st.add_vertex(rings[iy][ns])
			st.set_color(cols[iy + 1][ns]); st.set_uv(uvs[iy + 1][ns]); st.add_vertex(rings[iy + 1][ns])
			st.set_color(cols[iy][s]); st.set_uv(uvs[iy][s]); st.add_vertex(rings[iy][s])
			st.set_color(cols[iy + 1][ns]); st.set_uv(uvs[iy + 1][ns]); st.add_vertex(rings[iy + 1][ns])
			st.set_color(cols[iy + 1][s]); st.set_uv(uvs[iy + 1][s]); st.add_vertex(rings[iy + 1][s])

	st.index()
	st.generate_normals()
	return st.commit()


func _get_impact_time(heavy: bool) -> float:
	return HEAVY_IMPACT if heavy else QUICK_IMPACT


## Keyframed weapon assembly position and Euler rotation for quick/heavy scythe reaps.
func _attack_pose(time: float) -> Array[Vector3]:
	var keys: Array
	if _attack_heavy:
		# Heavy (impact 0.36s, total 1.20s): full spin-up visible over right shoulder -> diagonal reap through center.
		var contact := [HEAVY_IMPACT, Vector3(0.04, -0.34, -0.46), Vector3(-0.98, 0.16, 0.56)]
		if time <= HEAVY_IMPACT:
			keys = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.08, Vector3(0.36, -0.56, -0.52), Vector3(-0.42, -0.05, -0.18)],
				[0.21, Vector3(0.36, -0.14, -0.48), Vector3(0.48, -0.38, -0.72)],
				[0.295, Vector3(0.38, -0.06, -0.44), Vector3(0.76, -0.48, -0.88), HOLD],
				[0.332, Vector3(0.34, -0.04, -0.52), Vector3(0.05, -0.32, -0.52)],
				contact,
			]
		elif _connected:
			keys = [
				contact,
				[0.45, Vector3(0.30, -0.12, -0.44), Vector3(0.28, -0.35, -0.22)],
				[0.56, Vector3(0.40, -0.06, -0.44), Vector3(0.58, -0.46, -0.52), HOLD],
				[0.78, Vector3(0.24, -0.54, -0.54), Vector3(-0.48, -0.04, -0.22)],
				[HEAVY_DURATION, REST_POS, REST_ROT, HOLD],
			]
		else:
			keys = [
				contact,
				[0.43, Vector3(-0.32, -0.52, -0.44), Vector3(-1.58, 0.52, 1.25)],
				[0.56, Vector3(-0.42, -0.60, -0.46), Vector3(-1.74, 0.66, 1.48), HOLD],
				[0.88, Vector3(0.22, -0.50, -0.54), Vector3(-0.34, -0.06, -0.24)],
				[HEAVY_DURATION, REST_POS, REST_ROT, HOLD],
			]
	elif _attack_hand > 0:
		# Quick 1 (impact 0.16s, total 0.60s): wide sweeping reap from RIGHT to LEFT.
		var contact := [QUICK_IMPACT, Vector3(0.05, -0.30, -0.46), Vector3(-0.88, 0.10, 0.34)]
		if time <= QUICK_IMPACT:
			keys = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.095, Vector3(0.58, -0.26, -0.38), Vector3(0.08, -0.68, -1.28), HOLD],
				[0.132, Vector3(0.40, -0.22, -0.52), Vector3(-0.48, -0.34, -0.64)],
				contact,
			]
		elif _connected:
			keys = [
				contact,
				[0.24, Vector3(0.36, -0.22, -0.45), Vector3(-0.18, -0.38, -0.74)],
				[0.33, Vector3(0.42, -0.26, -0.46), Vector3(-0.08, -0.42, -0.86), HOLD],
				[QUICK_DURATION, REST_POS, REST_ROT, HOLD],
			]
		else:
			keys = [
				contact,
				[0.22, Vector3(-0.34, -0.34, -0.42), Vector3(-0.78, 0.58, 1.42)],
				[0.32, Vector3(-0.44, -0.42, -0.42), Vector3(-0.62, 0.72, 1.72), HOLD],
				[QUICK_DURATION, REST_POS, REST_ROT, HOLD],
			]
	else:
		# Quick 2 (impact 0.16s, total 0.60s): wide sweeping backhand reap from LEFT to RIGHT!
		var contact := [QUICK_IMPACT, Vector3(-0.04, -0.30, -0.46), Vector3(-0.86, -0.14, -0.42)]
		if time <= QUICK_IMPACT:
			keys = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.095, Vector3(-0.46, -0.36, -0.40), Vector3(-0.42, 0.68, 1.48), HOLD],
				[0.132, Vector3(-0.30, -0.26, -0.52), Vector3(-0.68, 0.30, 0.62)],
				contact,
			]
		elif _connected:
			keys = [
				contact,
				[0.24, Vector3(-0.30, -0.28, -0.46), Vector3(-0.48, 0.36, 0.72)],
				[0.33, Vector3(-0.34, -0.32, -0.46), Vector3(-0.40, 0.44, 0.88), HOLD],
				[QUICK_DURATION, REST_POS, REST_ROT, HOLD],
			]
		else:
			keys = [
				contact,
				[0.22, Vector3(0.44, -0.26, -0.42), Vector3(-0.60, -0.62, -1.48)],
				[0.32, Vector3(0.54, -0.32, -0.42), Vector3(-0.42, -0.74, -1.72), HOLD],
				[QUICK_DURATION, REST_POS, REST_ROT, HOLD],
			]
	var pose := _swing_pose(keys, time)
	return pose if _attack_heavy else _vary_cut(pose, float(_attack_hand), time, [0.0, 0.20, -0.20])


func _get_swing_start(heavy: bool) -> float:
	return _get_impact_time(heavy) * (0.88 if heavy else 0.72)


func _scythe_turn(time: float) -> float:
	if _attack_heavy:
		var spin_up := smoothstep(0.06, 0.28, time) * TAU
		var align := smoothstep(0.24, 0.35, time) * (1.0 - smoothstep(0.68, 1.15, time))
		return deg_to_rad(lerpf(SCYTHE_TURN, 78.0, align)) + spin_up
	if _attack_hand > 0:
		var slice := smoothstep(0.02, 0.11, time) * (1.0 - smoothstep(0.34, 0.58, time))
		return deg_to_rad(lerpf(SCYTHE_TURN, 76.0, slice))
	var flip := smoothstep(0.01, 0.095, time) * (1.0 - smoothstep(0.36, 0.58, time))
	return deg_to_rad(lerpf(SCYTHE_TURN, -88.0, flip))


func _right_grip(time: float) -> float:
	var impact := _get_impact_time(_attack_heavy)
	var lift := smoothstep(0.0, impact * 0.6, time) * (1.0 - smoothstep(impact * 0.82, impact, time))
	var slide := smoothstep(impact * 0.82, impact, time) * (1.0 - smoothstep(impact + 0.10, impact + 0.34, time))
	return RIGHT_GRIP + 0.12 * lift - 0.12 * slide


func _blade_edges(time: float) -> Array[PackedVector3Array]:
	var pose := _attack_pose(time)
	var holder := Transform3D(Basis.from_euler(pose[1]), pose[0])
	var blade_xform := holder * Transform3D(Basis(Vector3.UP, _scythe_turn(time)).scaled(Vector3.ONE * SCYTHE_SCALE), Vector3.ZERO)
	return [PackedVector3Array([
		blade_xform * Vector3(0.0, 0.28, -0.90),
		blade_xform * Vector3(0.0, 0.84, -0.34),
	])]


func _camera_pose(time: float) -> Vector3:
	var keys: Array
	if _attack_heavy:
		keys = [
			[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
			[0.29, Vector3(3.4, -2.8, -3.8), Vector3.ZERO, HOLD],
			[0.41, Vector3(-5.8, 3.4, 4.2), Vector3.ZERO, HOLD],
			[0.68, Vector3(0.7, -0.4, -0.5), Vector3.ZERO],
			[1.05, Vector3.ZERO, Vector3.ZERO, HOLD],
		]
	else:
		var dir := float(_attack_hand)
		keys = [
			[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
			[0.095, Vector3(0.7, -1.7 * dir, -1.8 * dir), Vector3.ZERO, HOLD],
			[0.20, Vector3(-1.4, 2.7 * dir, 2.5 * dir), Vector3.ZERO, HOLD],
			[0.52, Vector3.ZERO, Vector3.ZERO, HOLD],
		]
	return sample_keys(keys, time)[0] * (PI / 180.0)


func _gesture_camera(time: float) -> Vector3:
	match _gesture:
		&"inspect":
			return sample_keys([
				[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
				[0.24, Vector3(-1.6, 0.0, -0.8), Vector3.ZERO, HOLD],
				[0.60, Vector3(1.2, -0.4, 1.8), Vector3.ZERO],
				[1.20, Vector3(0.6, 0.0, -1.6), Vector3.ZERO],
				[1.52, Vector3(-2.8, 0.4, 0.8), Vector3.ZERO, HOLD],
				[1.95, Vector3(-0.6, 0.8, 0.6), Vector3.ZERO],
				[2.70, Vector3(-0.2, 2.0, 1.4), Vector3.ZERO, HOLD],
				[3.02, Vector3(-1.8, 0.0, -0.6), Vector3.ZERO],
				[3.24, Vector3(1.4, -0.8, -1.2), Vector3.ZERO],
				[3.48, Vector3(-1.4, 0.0, 0.3), Vector3.ZERO],
				[3.9, Vector3.ZERO, Vector3.ZERO, HOLD],
			], time)[0]
		&"erupt":
			var keys := [
				[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
				[0.12, Vector3(2.8, 0.0, 0.0), Vector3.ZERO, HOLD],
				[0.22, Vector3(-5.5, 0.0, 1.6), Vector3.ZERO, HOLD],
				[0.36, Vector3(3.2, 0.0, -1.2), Vector3.ZERO, HOLD],
				[_gesture_length, Vector3.ZERO, Vector3.ZERO, HOLD],
			]
			var cam := sample_keys(keys, time)[0]
			var shake := smoothstep(0.18, 0.24, time) * (1.0 - smoothstep(0.34, 0.50, time))
			return cam + Vector3(sin(_idle_time * 75.0), cos(_idle_time * 68.0), sin(_idle_time * 82.0)) * 0.9 * shake
		&"shield":
			var arc := smoothstep(0.05, 0.14, time) * (1.0 - smoothstep(0.38, _gesture_length, time))
			var ang := (time / maxf(_gesture_length, 0.01)) * TAU
			return Vector3(sin(ang) * 1.6, -cos(ang) * 1.8, -cos(ang) * 1.4) * arc
		&"ignite":
			var keys := [
				[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
				[0.10, Vector3(-1.8, -1.5, -1.2), Vector3.ZERO, HOLD],
				[0.28, Vector3(-1.2, 2.0, 1.6), Vector3.ZERO, HOLD],
				[_gesture_length, Vector3.ZERO, Vector3.ZERO, HOLD],
			]
			return sample_keys(keys, time)[0]
		&"slam":
			var keys := [
				[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
				[0.24, Vector3(6.2, 0.0, -1.5), Vector3.ZERO, HOLD],
				[0.36, Vector3(-9.5, 0.0, 2.2), Vector3.ZERO, HOLD],
				[0.52, Vector3(-7.8, 0.0, 1.0), Vector3.ZERO, HOLD],
				[0.64, Vector3(2.4, 0.0, -0.8), Vector3.ZERO, HOLD],
				[_gesture_length, Vector3.ZERO, Vector3.ZERO, HOLD],
			]
			var cam := sample_keys(keys, time)[0]
			var impact_shake := smoothstep(0.34, 0.36, time) * (1.0 - smoothstep(0.42, 0.52, time))
			return cam + Vector3(sin(_idle_time * 88.0), 0.0, cos(_idle_time * 79.0)) * 1.2 * impact_shake
		&"beam":
			var charge := smoothstep(0.05, 0.56, time) * (1.0 - smoothstep(0.58, 0.66, time))
			var thrust := smoothstep(0.60, 0.69, time) * (1.0 - smoothstep(0.76, _gesture_length, time))
			var recoil := Vector3(
				sin(_idle_time * 68.0) * 0.65,
				cos(_idle_time * 74.0) * 0.55,
				sin(_idle_time * 61.0) * 0.85
			) * thrust
			return Vector3(2.5 * charge + 3.2 * thrust, -3.2 * charge, -2.0 * charge) + recoil
	return Vector3.ZERO


func _apply_pose(delta: float) -> void:
	var draw := _equip_left()
	_move_rig(delta, 10.5, Vector2(5.2, 5.6), 0.028, 0.40 * draw, -0.40 * draw)
	var equip_spin := 1.15 * draw

	var pos := REST_POS
	var rot := REST_ROT + _wrist_drift(1.0) * 0.8
	var scythe_yaw := deg_to_rad(SCYTHE_TURN) + equip_spin
	var right_grip := RIGHT_GRIP
	var stretch := 0.0

	# Sprinting: the scythe trails low and swings from side to side.
	var carry := _sprint * _calm
	var step := sin(_bob_phase * 0.5)
	pos += Vector3(-0.03 + 0.07 * step, 0.00 - 0.04 * absf(step), 0.05) * carry
	rot += Vector3(0.18, 0.08 - 0.12 * step, -0.28 - 0.20 * step) * carry

	if _attack_active:
		var pose := _attack_pose(_attack_time)
		pos = pose[0]
		rot = pose[1]
		scythe_yaw = _scythe_turn(_attack_time)
		right_grip = _right_grip(_attack_time)
		var impact := _get_impact_time(_attack_heavy)
		stretch = smoothstep(impact - 0.06, impact - 0.015, _attack_time) * (1.0 - smoothstep(impact, impact + 0.055, _attack_time))

	# Finger curl: 0.0 = tightly gripped around shaft, 1.0 = flat open palm!
	var left_open := 0.0
	var right_open := 0.0
	var left_override := false
	var left_weight := -1.0
	var right_override := false
	var left_target_pos := Vector3.ZERO
	var left_target_rot := Vector3.ZERO
	var right_target_pos := Vector3.ZERO
	var right_target_rot := Vector3.ZERO
	var left_shoulder := Vector3(-0.48, -0.45, 0.24)
	var right_shoulder := Vector3(0.48, -0.43, 0.24)
	var left_elbow := Vector3(-0.85, -0.85, 0.0)
	var right_elbow := Vector3(0.95, -0.55, 0.0)
	var gesture_flame_flare := false

	if _gesture != &"":
		var w := _gesture_weight(0.07, 0.14)
		var gt := _gesture_time
		match _gesture:
			&"inspect":
				pass
			&"erupt":
				# Pound shaft butt straight down (0..0.22s), then burst both arms wide outward!
				var slam_keys := [
					[0.0, REST_POS, REST_ROT, HOLD],
					[0.11, Vector3(0.06, -0.14, -0.50), Vector3(0.10, 0.0, -0.05), HOLD],
					[0.21, Vector3(0.06, -0.66, -0.54), Vector3(-0.08, 0.0, -0.04), HOLD],
					[0.34, Vector3(0.54, -0.16, -0.48), Vector3(-0.22, -0.55, -0.92), HOLD],
					[0.48, Vector3(0.50, -0.22, -0.48), Vector3(-0.18, -0.45, -0.78)],
					[_gesture_length, REST_POS, REST_ROT, HOLD],
				]
				var sp := sample_keys(slam_keys, gt)
				pos = pos.lerp(sp[0], w)
				rot = rot.lerp(sp[1], w)
				scythe_yaw = lerpf(scythe_yaw, deg_to_rad(22.0), w)
				var burst := smoothstep(0.20, 0.30, gt) * (1.0 - smoothstep(0.46, 0.58, gt))
				if burst > 0.01:
					left_override = true
					left_open = burst
					left_target_pos = Vector3(-0.42, -0.10, -0.58) + Vector3(sin(_idle_time * 65.0) * 0.01, 0.0, 0.0) * burst
					# Wide open palm bursting outward-left (+X = fingers up, palm facing -Z/left).
					left_target_rot = Vector3(1.38, 0.42, -0.22)
					left_elbow = Vector3(-1.0, -0.5, 0.1)
			&"shield":
				# Right hand steadies scythe slightly right; wide open left palm draws a circle in front!
				pos = pos.lerp(Vector3(0.44, -0.48, -0.52), w)
				rot = rot.lerp(Vector3(-0.18, -0.22, -0.55), w)
				left_override = true
				left_open = w
				var arc_t := clampf((gt - 0.05) / 0.36, 0.0, 1.0)
				var ang := -PI * 0.5 + arc_t * TAU
				left_target_pos = Vector3(-0.04 + cos(ang) * 0.22, -0.08 + sin(ang) * 0.18, -0.58)
				# Palm faces directly forward (-Z) with 4 open fingers pointing upward (+Y)!
				left_target_rot = Vector3(1.50, 0.16 * cos(ang), -0.24 * sin(ang))
				left_elbow = Vector3(-0.95, -0.75, 0.05)
			&"ignite":
				# Hold curved scythe blade horizontally right across front; left hand strokes along the molten edge!
				pos = pos.lerp(Vector3(0.32, -0.22, -0.58), w)
				rot = rot.lerp(Vector3(0.06, 0.18, 1.24), w)
				scythe_yaw = lerpf(scythe_yaw, deg_to_rad(28.0), w)
				left_override = true
				left_open = 0.88 * w
				var stroke_t := smoothstep(0.06, 0.32, gt)
				var bp := FismoWeapon._blade_profile_point(lerpf(0.08, 0.94, stroke_t))
				var local_blade_pt := Vector3(-0.04, lerpf(float(bp[0]), float(bp[2]), 0.72), lerpf(float(bp[1]), float(bp[3]), 0.72))
				var tmp_holder := Transform3D(Basis.from_euler(rot), pos)
				var tmp_blade := tmp_holder * Transform3D(Basis(Vector3.UP, scythe_yaw).scaled(Vector3.ONE * SCYTHE_SCALE), Vector3.ZERO)
				left_target_pos = tmp_blade * local_blade_pt
				# Open palm skimming smoothly along the blade face.
				left_target_rot = Vector3(0.65, -0.62, -0.35)
				left_elbow = Vector3(-0.85, -0.75, 0.10)
				if stroke_t > 0.15:
					gesture_flame_flare = true
			&"slam":
				# Raise high overhead (0..0.24s), drive crescent blade diagonally into ground at 0.36s, hold, pull out!
				var slam_keys := [
					[0.0, REST_POS, REST_ROT, HOLD],
					[0.24, Vector3(0.12, 0.16, -0.46), Vector3(0.88, -0.05, -0.12), HOLD],
					[0.36, Vector3(0.14, -0.44, -0.60), Vector3(-0.96, 0.12, -0.10), HOLD],
					[0.54, Vector3(0.14, -0.42, -0.59), Vector3(-0.92, 0.12, -0.10), HOLD],
					[0.64, Vector3(0.20, -0.20, -0.52), Vector3(-0.34, -0.04, -0.22)],
					[_gesture_length, REST_POS, REST_ROT, HOLD],
				]
				var sp := sample_keys(slam_keys, gt)
				var stuck_tremor := Vector3.ZERO
				if gt >= 0.35 and gt <= 0.48:
					var fade := 1.0 - smoothstep(0.36, 0.48, gt)
					stuck_tremor = Vector3(sin(_idle_time * 90.0), cos(_idle_time * 82.0), 0.0) * 0.015 * fade
				pos = pos.lerp(sp[0] + stuck_tremor, w)
				rot = rot.lerp(sp[1], w)
				scythe_yaw = lerpf(scythe_yaw, deg_to_rad(30.0), w)
			&"beam":
				# Scythe goes aside; both hands cup beside right hip (0..0.6s), thrust forward to (0.10, -0.20, -0.75)
				# with palms together and wide open, trembling with recoil while held at 0.7s, then return!
				var bw := _gesture_weight(0.08, 0.22)
				pos = pos.lerp(Vector3(-0.92, -1.30, 0.18), bw)
				rot = rot.lerp(Vector3(-0.35, 0.65, 0.95), bw)
				left_override = true
				right_override = true

				var charge_t := smoothstep(0.0, 0.55, gt)
				var thrust_t := smoothstep(0.60, 0.695, gt)
				var hold_tremble := Vector3(
					sin(_idle_time * 66.0) * 0.010,
					cos(_idle_time * 78.0) * 0.008,
					sin(_idle_time * 54.0) * 0.012
				) * thrust_t
				var charge_tremble := Vector3(
					sin(_idle_time * 48.0),
					cos(_idle_time * 53.0),
					0.0
				) * 0.009 * charge_t * (1.0 - thrust_t)

				# Cupped beside right hip during 0..0.6s (palms facing each other around charging flame!).
				var hip_center := Vector3(0.32, -0.30, -0.44) + charge_tremble
				var l_hip := hip_center + Vector3(-0.036, 0.055, -0.025)
				var r_hip := hip_center + Vector3( 0.036, -0.055, 0.015)
				# Thrust pose: wide open palms side-by-side centered right at rig (0.10, -0.20, -0.75)!
				var thrust_center := Vector3(0.10, -0.20, -0.75) + hold_tremble
				var l_thrust := thrust_center + Vector3(-0.056, 0.004, 0.0)
				var r_thrust := thrust_center + Vector3( 0.056, -0.004, 0.0)

				left_target_pos = l_hip.lerp(l_thrust, thrust_t)
				right_target_pos = r_hip.lerp(r_thrust, thrust_t)
				# At hip: left palm faces down (-Y), right palm faces up (+Y); on thrust: both open palms face forward (-Z), fingers up (+Y)!
				left_target_rot = Vector3(0.18, -0.58, -0.25).lerp(Vector3(1.52, 0.14, 0.10), thrust_t)
				right_target_rot = Vector3(0.18, 0.58, 2.85).lerp(Vector3(1.52, -0.14, -0.10), thrust_t)
				left_open = lerpf(0.55, 1.0, thrust_t) * bw
				right_open = lerpf(0.55, 1.0, thrust_t) * bw
				left_shoulder = Vector3(lerpf(-0.48, -0.34, thrust_t), -0.44, 0.24)
				right_shoulder = Vector3(lerpf(0.48, 0.44, thrust_t), -0.42, 0.24)
				left_elbow = Vector3(-0.85, -0.65, 0.10)
				right_elbow = Vector3(0.95, -0.55, 0.10)

	FismoWeapon.set_weapon_burning(_scythe, _burning or gesture_flame_flare, 1.15 if gesture_flame_flare else 1.0)

	_weapon_assembly.transform = _settle(0, pos, rot)
	_scythe.position = Vector3.ZERO
	_scythe.rotation = Vector3(0.0, scythe_yaw, 0.0)
	_scythe.scale = Vector3(1.0 - 0.05 * stretch, 1.0 + 0.14 * stretch, 1.0 + 0.10 * stretch) * SCYTHE_SCALE

	if _gesture == &"inspect":
		_pose_inspection(delta)
		return
	var holder := _weapon_assembly.transform
	var w_blend := _gesture_weight(0.07, 0.16)
	var reach := 0.0
	if left_override:
		reach = w_blend if left_weight < 0.0 else left_weight
	_hold(_left_hand, left_open)
	_hold(_right_hand, right_open)
	_place_hand(_left_hand, _left_arm, holder * Vector3(0.0, LEFT_GRIP, 0.0), holder.basis.y, SHAFT_RADIUS,
			Transform3D(Basis.from_euler(left_target_rot), left_target_pos), reach, left_shoulder, left_elbow)
	_place_hand(_right_hand, _right_arm, holder * Vector3(0.0, right_grip, 0.0), holder.basis.y, SHAFT_RADIUS,
			Transform3D(Basis.from_euler(right_target_rot), right_target_pos), w_blend if right_override else 0.0,
			right_shoulder, right_elbow)
	_left_hand.advance(delta, _idle_time)
	_right_hand.advance(delta, _idle_time)


func _pose_inspection(delta: float) -> void:
	var time := _gesture_time
	var weight := smoothstep(0.0, 0.18, time) * (1.0 - smoothstep(3.60, 4.0, time))
	var usual_scythe := _weapon_assembly.transform
	var at := usual_scythe * Vector3(0.0, RIGHT_GRIP, 0.0)
	var shoulder := Vector3(0.48, -0.43, 0.24)
	var hint := Vector3(0.95, -0.55, 0.0)
	var elbow := (at + shoulder) * 0.5 + hint.normalized() * 0.22
	var usual := _right_hand.grip_pose(at, usual_scythe.basis.y, elbow - at, SHAFT_RADIUS)
	var loose := _wheeling(time)
	var held := _lead_hand(_right_hand, _right_arm, usual, usual_scythe, _inspect_hand(time), _inspect_carry(time), weight,
			1.0 - loose, Vector3(0.0, RIGHT_GRIP, 0.0), SHAFT_RADIUS, shoulder, hint)
	var bend := PackedFloat32Array([0.93, 0.92, 0.98, 1.0, 1.03])
	var eased := PackedFloat32Array([0.20, -0.05, -0.05, 0.0, 0.05])
	for i in 5:
		bend[i] = lerpf(bend[i], eased[i], loose)
	_right_hand.set_goal(bend, loose * 0.4)
	_weapon_assembly.transform = held
	_shown[0] = held
	_scythe.rotation = Vector3(0.0, deg_to_rad(_inspect_yaw(time)), 0.0)
	_scythe.scale = Vector3.ONE * SCYTHE_SCALE
	var off := smoothstep(0.12, 0.30, time) * (1.0 - smoothstep(3.42, 3.70, time))
	_hold(_left_hand, minf(off * 3.0, 1.0))
	if time > 1.6 and time < 2.9:
		_left_hand.set_goal(PackedFloat32Array([0.05, 0.02, 0.0, 0.02, 0.06]), 0.5)
	_place_hand(_left_hand, _left_arm, held * Vector3(0.0, LEFT_GRIP, 0.0), held.basis.y, SHAFT_RADIUS,
			_inspect_left(time, held * _scythe.transform), off, Vector3(-0.48, -0.45, 0.24) + Vector3(0.0, -0.18, 0.0) * _part(time, 1.5, LAID.x) * (1.0 - _part(time, LAID.y, 3.1)), Vector3(-0.85, -0.75, 0.10))
	_right_hand.advance(delta, 0.0)
	_left_hand.advance(delta, 0.0)
