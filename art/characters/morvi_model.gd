extends ActingModel
## Morvi third-person model: slim hooded crow assassin with bone beak mask, glowing violet eyes,
## ragged folded-wing feather cloak, twin curved feather daggers, and animated crow form.

const QUICK_IMPACT := 0.07
const QUICK_DURATION := 0.32
const HEAVY_IMPACT := 0.24
const HEAVY_DURATION := 1.00

var _human_root: Node3D
var _left_dagger: Node3D
var _right_dagger: Node3D
var _dagger_materials: Array[Material] = []
var _crow_root: Node3D

var _cloak_left: Node3D
var _cloak_right: Node3D

var _crow_body: Node3D
var _crow_wing_l: Node3D
var _crow_wing_r: Node3D
var _crow_wing_tip_l: Node3D
var _crow_wing_tip_r: Node3D
var _crow_tail: Node3D

var _crow := false
var _wing_phase := 0.0

# Springy follow-through state for the folded-wing feather cloak.
var _cloak_pitch := 0.0
var _cloak_pitch_vel := 0.0
var _cloak_flare := 0.0
var _cloak_flare_vel := 0.0
var _cloak_yaw := 0.0
var _cloak_yaw_vel := 0.0
var _prev_torso_yaw := 0.0
var _prev_hips_y := 0.90


func _get_attack_duration(heavy: bool) -> float:
	return HEAVY_DURATION if heavy else QUICK_DURATION


func _get_attack_impact(heavy: bool) -> float:
	return HEAVY_IMPACT if heavy else QUICK_IMPACT


func _get_confetti_colors() -> PackedColorArray:
	return PackedColorArray([
		MorviWeapon.PLUM_DARK,
		MorviWeapon.PURPLE_DEEP,
		MorviWeapon.GLOW_ALBEDO,
		MorviWeapon.BONE_WHITE,
	])


## Toggles between hooded assassin body and stylised crow form; cheap to call every frame.
func set_crow(on: bool) -> void:
	_ensure_built()
	if _crow == on:
		return
	_crow = on
	_human_root.visible = not on
	_crow_root.visible = on


func _build_character(root: Node3D) -> void:
	var plum := _register_material(MorviWeapon.create_plum_material(0.014, 0.0022))
	var purple := _register_material(MorviWeapon.create_purple_material(0.013, 0.0022))
	var bone := _register_material(MorviWeapon.create_bone_material(0.012, 0.0022))
	var gold := _register_material(MorviWeapon.create_gold_material(0.010, 0.0022))
	var glow := _register_material(MorviWeapon.create_glow_material(1.85, 0.006, 0.0020))

	_human_root = Node3D.new()
	_human_root.name = "HumanRoot"
	root.add_child(_human_root)

	_crow_root = Node3D.new()
	_crow_root.name = "CrowRoot"
	_crow_root.visible = false
	root.add_child(_crow_root)

	_dagger_materials = [plum, purple, glow, gold]
	_build_human(_human_root, plum, purple, bone, gold, glow)
	_build_crow(_crow_root, plum, purple, bone, glow)


func _build_human(
	root: Node3D,
	plum: Material,
	purple: Material,
	bone: Material,
	gold: Material,
	glow: Material
) -> void:
	# --- HIPS (y = 0.918 so clawed boot soles rest cleanly at y = 0.00) ---
	_hips = Node3D.new()
	_hips.name = "Hips"
	_hips.position = Vector3(0.0, 0.918, 0.0)
	root.add_child(_hips)

	var hips_plum := MorviWeapon.merge_cached("morvi_hips_plum_v1", func() -> Array:
		var pelvis := ToonSculpt.sculpted_lathe([
			[0.126, 0.102, -0.088, 0.0, 0.80],
			[0.154, 0.122,  0.000, 0.0, 0.98],
			[0.136, 0.108,  0.084, 0.0, 0.94],
		], 10, true, true, 0.02, 2.0, 0.0, 0.94)
		var f_skirt := MorviWeapon.build_feather(0.36, 0.105, 0.018, -0.03, 0.01, 0.62, 0.22, 0.80)
		var b_skirt := MorviWeapon.build_feather(0.42, 0.125, 0.018, -0.03, 0.00, 0.60, 0.24, 0.82)
		return [
			[pelvis, Transform3D.IDENTITY],
			[f_skirt, MorviWeapon.xf(Vector3(-0.140, 0.020, -0.020), Vector3(76.0, -72.0, 0.0))],
			[f_skirt, MorviWeapon.xf(Vector3( 0.140, 0.020, -0.020), Vector3(76.0,  72.0, 0.0))],
			[b_skirt, MorviWeapon.xf(Vector3( 0.000, 0.018,  0.115), Vector3(78.0,   0.0, 0.0))],
		]
	)
	_add_part(_hips, hips_plum, plum, "HipsPlum")

	var hips_purple := MorviWeapon.merge_cached("morvi_hips_purple_v1", func() -> Array:
		var sash := ToonSculpt.sculpted_lathe([
			[0.156, 0.126, 0.008, 0.0, 0.84],
			[0.174, 0.142, 0.052, 0.0, 1.06],
			[0.158, 0.128, 0.098, 0.0, 0.88],
		], 12, true, true, 0.025, 4.0, 0.0, 0.70)
		var tasset := MorviWeapon.build_feather(0.33, 0.092, 0.016, -0.025, 0.02, 0.58, 0.24, 0.74)
		return [
			[sash, Transform3D.IDENTITY],
			[tasset, MorviWeapon.xf(Vector3(-0.075, 0.018, -0.124), Vector3(78.0, -162.0, 0.0))],
			[tasset, MorviWeapon.xf(Vector3( 0.075, 0.018, -0.124), Vector3(78.0,  162.0, 0.0))],
			[tasset, MorviWeapon.xf(Vector3(-0.142, 0.016,  0.045), Vector3(74.0,  -45.0, 0.0))],
			[tasset, MorviWeapon.xf(Vector3( 0.142, 0.016,  0.045), Vector3(74.0,   45.0, 0.0))],
		]
	)
	_add_part(_hips, hips_purple, purple, "HipsPurple")

	# --- LEGS & CLAWED BOOTS (soles at world y = 0.00) ---
	_left_leg = _build_leg(-0.106, plum, bone, true)
	_right_leg = _build_leg(0.106, plum, bone, false)
	_hips.add_child(_left_leg)
	_hips.add_child(_right_leg)

	# --- SLIM TORSO & LAYERED FEATHER COLLAR ---
	_torso = Node3D.new()
	_torso.name = "Torso"
	_torso.position = Vector3(0.0, 0.07, 0.0)
	_hips.add_child(_torso)

	var torso_plum := MorviWeapon.merge_cached("morvi_torso_plum_v2", func() -> Array:
		var vest := ToonSculpt.sculpted_lathe([
			[0.128, 0.098, 0.00,  0.000, 0.80],
			[0.152, 0.114, 0.14, -0.006, 0.96],
			[0.204, 0.142, 0.31, -0.012, 1.06],
			[0.188, 0.132, 0.43,  0.000, 1.02],
			[0.096, 0.088, 0.48,  0.000, 0.88],
		], 12, true, true, 0.025, 4.0, 0.0, 0.96)
		var neck := ToonSculpt.sculpted_lathe([
			[0.072, 0.072, 0.44, 0.0, 0.80],
			[0.068, 0.068, 0.52, 0.0, 0.92],
		], 8, true, true, 0.0, 2.0, 0.0, 0.72)
		var f_collar := MorviWeapon.build_feather(0.22, 0.095, 0.016, -0.032, 0.0, 0.62, 0.22, 0.86)
		var entries: Array = [
			[vest, Transform3D.IDENTITY],
			[neck, Transform3D.IDENTITY],
		]
		# Layered crow-hackle feather collar draping cleanly down and out around neck and shoulders.
		for i in 10:
			var a := -145.0 + float(i) * (290.0 / 9.0)
			var rad := deg_to_rad(a)
			var pos := Vector3(sin(rad) * 0.112, 0.442, cos(rad) * 0.096)
			entries.append([f_collar, MorviWeapon.xf(pos, Vector3(44.0, a, 0.0))])
		return entries
	)
	_add_part(_torso, torso_plum, plum, "TorsoPlum")

	var torso_purple := MorviWeapon.merge_cached("morvi_torso_purple_v2", func() -> Array:
		var lapel := ToonSculpt.chamfered_block(Vector3(0.068, 0.275, 0.030), 0.008, 0.94, 0.86, 0.96, 0.56)
		var f_outer := MorviWeapon.build_feather(0.24, 0.090, 0.015, -0.035, 0.0, 0.60, 0.24, 0.84)
		var entries: Array = [
			[lapel, MorviWeapon.xf(Vector3(-0.076, 0.270, -0.126), Vector3(-6.0,  16.0,  16.0))],
			[lapel, MorviWeapon.xf(Vector3( 0.076, 0.270, -0.126), Vector3(-6.0, -16.0, -16.0))],
		]
		# Outer tier of deep purple crow feathers fanning over the upper chest and shoulders.
		for i in 8:
			var a := -138.0 + float(i) * (276.0 / 7.0)
			var rad := deg_to_rad(a)
			var pos := Vector3(sin(rad) * 0.132, 0.422, cos(rad) * 0.106)
			entries.append([f_outer, MorviWeapon.xf(pos, Vector3(58.0, a, 0.0))])
		return entries
	)
	_add_part(_torso, torso_purple, purple, "TorsoPurple")

	var torso_gold := MorviWeapon.merge_cached("morvi_torso_gold_v1", func() -> Array:
		var clasp := ToonSculpt.chamfered_block(Vector3(0.084, 0.044, 0.030), 0.008, 1.0, 0.84, 1.00, 0.46)
		var belt_buckle := ToonSculpt.chamfered_block(Vector3(0.082, 0.062, 0.034), 0.009, 1.0, 0.84, 0.98, 0.46)
		var pin := ToonSculpt.chamfered_block(Vector3(0.034, 0.056, 0.022), 0.005, 1.0, 0.80, 1.02, 0.38)
		var ring_pts := PackedVector3Array()
		var ring_r := PackedFloat32Array()
		var ring_sh := PackedFloat32Array()
		for i in 9:
			var a := TAU * float(i) / 8.0
			ring_pts.append(Vector3(cos(a) * 0.024, sin(a) * 0.024, 0.0))
			ring_r.append(0.0052)
			ring_sh.append(0.90 + 0.14 * sin(a))
		var charm_ring := ToonSculpt.curved_tube_shaded(ring_pts, ring_r, ring_sh, 5, Vector2.ONE, false, false, 0.42)
		return [
			[clasp, MorviWeapon.xf(Vector3(0.0, 0.395, -0.142), Vector3(-12.0, 0.0, 0.0))],
			[charm_ring, MorviWeapon.xf(Vector3(0.0, 0.358, -0.152))],
			[pin, MorviWeapon.xf(Vector3(-0.145, 0.395, -0.095), Vector3(0.0,  28.0,  22.0))],
			[pin, MorviWeapon.xf(Vector3( 0.145, 0.395, -0.095), Vector3(0.0, -28.0, -22.0))],
			[belt_buckle, MorviWeapon.xf(Vector3(0.0, -0.018, -0.144))],
		]
	)
	_add_part(_torso, torso_gold, gold, "TorsoGold")

	# --- RAGGED FOLDED-WING FEATHER CLOAK (left & right articulated crow wings!) ---
	_build_feather_cloak(plum, purple)

	# --- CROW-HEAD HOOD, BONE-WHITE BEAK MASK & GLOWING VIOLET EYES ---
	_build_head(plum, purple, bone, gold, glow)

	# --- ARMS, CLAWED GLOVES, GOLD RINGS & TWIN FEATHER DAGGERS ---
	_left_arm = _build_arm(-0.214, plum, purple, gold, glow, true)
	_right_arm = _build_arm(0.214, plum, purple, gold, glow, false)
	_torso.add_child(_left_arm)
	_torso.add_child(_right_arm)


func _build_feather_cloak(plum: Material, purple: Material) -> void:
	_cloak_left = Node3D.new()
	_cloak_left.name = "CloakLeft"
	_cloak_left.position = Vector3(-0.075, 0.425, 0.095)
	_torso.add_child(_cloak_left)

	_cloak_right = Node3D.new()
	_cloak_right.name = "CloakRight"
	_cloak_right.position = Vector3(0.075, 0.425, 0.095)
	_torso.add_child(_cloak_right)

	for side_idx in 2:
		var side := -1.0 if side_idx == 0 else 1.0
		var pivot := _cloak_left if side_idx == 0 else _cloak_right
		var tag := "l" if side_idx == 0 else "r"

		# Layered overlapping crow feathers shaped into a sleek folded wing silhouette!
		var cloak_plum := MorviWeapon.merge_cached("morvi_cloak_plum_v1_%s" % tag, func() -> Array:
			var covert := MorviWeapon.build_feather(0.38, 0.145, 0.022, -0.04, side * 0.03, 0.62, 0.22, 0.90)
			var mid_f := MorviWeapon.build_feather(0.64, 0.155, 0.022, -0.06, side * 0.04, 0.64, 0.26, 0.92)
			var long_f := MorviWeapon.build_feather(0.92, 0.140, 0.020, -0.08, side * 0.05, 0.68, 0.28, 0.96)
			var outer_f := MorviWeapon.build_feather(0.78, 0.128, 0.020, -0.07, side * 0.06, 0.60, 0.28, 0.92)
			return [
				# Upper shoulder wing-bend coverts
				[covert, MorviWeapon.xf(Vector3(side * 0.070, 0.015, 0.015), Vector3(68.0, side * 26.0, side * -12.0))],
				[covert, MorviWeapon.xf(Vector3(side * 0.125, -0.005, -0.025), Vector3(72.0, side * 52.0, side * -20.0))],
				# Mid-wing secondaries layered down the back
				[mid_f, MorviWeapon.xf(Vector3(side * 0.035, -0.035, 0.035), Vector3(76.0, side * 12.0, side * -6.0))],
				[mid_f, MorviWeapon.xf(Vector3(side * 0.115, -0.045, 0.010), Vector3(74.0, side * 32.0, side * -14.0))],
				# Long ragged primary wing tips converging toward spine like folded wings!
				[long_f, MorviWeapon.xf(Vector3(side * 0.025, -0.060, 0.045), Vector3(80.0, side * 5.0, side * -4.0))],
				[long_f, MorviWeapon.xf(Vector3(side * 0.088, -0.070, 0.028), Vector3(78.0, side * 18.0, side * -10.0))],
				[outer_f, MorviWeapon.xf(Vector3(side * 0.148, -0.065, -0.010), Vector3(76.0, side * 38.0, side * -18.0))],
			]
		)
		_add_part(pivot, cloak_plum, plum, "CloakPlum")

		var cloak_purple := MorviWeapon.merge_cached("morvi_cloak_purple_v1_%s" % tag, func() -> Array:
			var accent_top := MorviWeapon.build_feather(0.46, 0.118, 0.018, -0.045, side * 0.035, 0.60, 0.24, 0.84)
			var accent_tip := MorviWeapon.build_feather(0.84, 0.112, 0.018, -0.075, side * 0.045, 0.66, 0.28, 0.88)
			return [
				[accent_top, MorviWeapon.xf(Vector3(side * 0.095, 0.005, 0.038), Vector3(66.0, side * 36.0, side * -16.0))],
				[accent_tip, MorviWeapon.xf(Vector3(side * 0.062, -0.065, 0.056), Vector3(79.0, side * 14.0, side * -8.0))],
				[accent_tip, MorviWeapon.xf(Vector3(side * 0.132, -0.068, 0.015), Vector3(76.0, side * 30.0, side * -15.0))],
			]
		)
		_add_part(pivot, cloak_purple, purple, "CloakPurple")


func _build_head(
	plum: Material,
	purple: Material,
	bone: Material,
	gold: Material,
	glow: Material
) -> void:
	# Head sits at world y = 1.46; crow-hood crown peaks at local y = 0.335 => ~1.80m tall.
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, 0.47, 0.0)
	_torso.add_child(_head)

	var head_plum := MorviWeapon.merge_cached("morvi_head_plum_v2", func() -> Array:
		# Recessed shadowed inner head inside hood so glowing eyes & bone beak pop dramatically.
		var inner_head := ToonSculpt.sculpted_lathe([
			[0.072, 0.074, 0.010, -0.004, 0.58],
			[0.116, 0.120, 0.095, -0.008, 0.64],
			[0.122, 0.126, 0.175, -0.004, 0.68],
			[0.088, 0.094, 0.235,  0.004, 0.66],
		], 10, true, true, 0.0, 2.0, 0.0, 0.68)
		var hood_cowl := _build_crow_hood()
		var nape_feather := MorviWeapon.build_feather(0.24, 0.084, 0.015, -0.030, 0.0, 0.62, 0.22, 0.86)
		return [
			[inner_head, Transform3D.IDENTITY],
			[hood_cowl, Transform3D.IDENTITY],
			[nape_feather, MorviWeapon.xf(Vector3( 0.000, 0.215, 0.175), Vector3(26.0,   0.0,  0.0))],
			[nape_feather, MorviWeapon.xf(Vector3(-0.056, 0.200, 0.155), Vector3(30.0, -18.0, 12.0))],
			[nape_feather, MorviWeapon.xf(Vector3( 0.056, 0.200, 0.155), Vector3(30.0,  18.0, -12.0))],
		]
	)
	_add_part(_head, head_plum, plum, "HeadHoodPlum")

	var head_purple := MorviWeapon.merge_cached("morvi_head_purple_v2", func() -> Array:
		# Sleek swept crow-crest feathers hugging the hood ridge (no sticking-out side horns).
		var crest := MorviWeapon.build_feather(0.25, 0.076, 0.014, -0.036, 0.0, 0.64, 0.22, 0.84)
		var side_trim := MorviWeapon.build_feather(0.20, 0.064, 0.012, -0.025, 0.0, 0.60, 0.20, 0.78)
		return [
			[crest, MorviWeapon.xf(Vector3(0.0, 0.280, -0.025), Vector3(6.0, 0.0, 0.0))],
			[side_trim, MorviWeapon.xf(Vector3(-0.112, 0.210, -0.050), Vector3(14.0, -16.0,  62.0))],
			[side_trim, MorviWeapon.xf(Vector3( 0.112, 0.210, -0.050), Vector3(14.0,  16.0, -62.0))],
		]
	)
	_add_part(_head, head_purple, purple, "HeadHoodPurple")

	# Iconic long sculpted bone-white crow beak mask with bold cheekbones and hooked beak tip!
	var head_beak := MorviWeapon.merge_cached("morvi_head_beak_v2", func() -> Array:
		var upper_beak := _build_beak_mask()
		var lower_jaw := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(0.0, 0.074, -0.090),
				Vector3(0.0, 0.064, -0.185),
				Vector3(0.0, 0.056, -0.275),
			]),
			PackedFloat32Array([0.056, 0.036, 0.008]),
			PackedFloat32Array([0.84, 0.96, 1.06]),
			8, Vector2(1.04, 0.56), true, true, 0.80
		)
		var cheek := ToonSculpt.chamfered_block(Vector3(0.092, 0.072, 0.040), 0.012, 0.92, 0.82, 0.96, 0.72)
		var brow_mask := ToonSculpt.chamfered_block(Vector3(0.145, 0.038, 0.044), 0.010, 0.94, 0.82, 0.98, 0.66)
		return [
			[upper_beak, Transform3D.IDENTITY],
			[lower_jaw, Transform3D.IDENTITY],
			[cheek, MorviWeapon.xf(Vector3(-0.062, 0.102, -0.118), Vector3(8.0,  28.0, -14.0))],
			[cheek, MorviWeapon.xf(Vector3( 0.062, 0.102, -0.118), Vector3(8.0, -28.0,  14.0))],
			[brow_mask, MorviWeapon.xf(Vector3(0.0, 0.178, -0.128), Vector3(14.0, 0.0, 0.0))],
		]
	)
	_add_part(_head, head_beak, bone, "HeadBeakBone")

	var head_gold := MorviWeapon.merge_cached("morvi_head_gold_v2", func() -> Array:
		var bridge := ToonSculpt.chamfered_block(Vector3(0.024, 0.076, 0.028), 0.005, 1.0, 0.80, 1.04, 0.36)
		var brow := ToonSculpt.chamfered_block(Vector3(0.080, 0.015, 0.020), 0.004, 1.0, 0.84, 1.04, 0.34)
		var rivets := ToonSculpt.rivet_set(
			PackedVector3Array([
				Vector3(-0.086, 0.112, -0.112), Vector3(0.086, 0.112, -0.112),
				Vector3(-0.046, 0.100, -0.168), Vector3(0.046, 0.100, -0.168),
			]),
			PackedVector3Array([
				Vector3(-0.6, 0.1, -0.8), Vector3(0.6, 0.1, -0.8),
				Vector3(-0.5, 0.2, -0.85), Vector3(0.5, 0.2, -0.85),
			]),
			0.007, 0.005, 0.25
		)
		return [
			[bridge, MorviWeapon.xf(Vector3(0.0, 0.166, -0.146), Vector3(26.0, 0.0, 0.0))],
			[brow, MorviWeapon.xf(Vector3(-0.056, 0.172, -0.142), Vector3(0.0,  22.0, -20.0))],
			[brow, MorviWeapon.xf(Vector3( 0.056, 0.172, -0.142), Vector3(0.0, -22.0,  20.0))],
			[rivets, Transform3D.IDENTITY],
		]
	)
	_add_part(_head, head_gold, gold, "HeadGold")

	# Two fierce angled glowing magenta-violet eyes shining sharply beneath the crow hood!
	var head_glow := MorviWeapon.merge_cached("morvi_head_glow_v2", func() -> Array:
		var eye := ToonSculpt.chamfered_block(Vector3(0.056, 0.026, 0.022), 0.005, 1.0, 0.78, 1.0, 0.18)
		return [
			[eye, MorviWeapon.xf(Vector3(-0.054, 0.150, -0.142), Vector3(0.0,  22.0, -20.0))],
			[eye, MorviWeapon.xf(Vector3( 0.054, 0.150, -0.142), Vector3(0.0, -22.0,  20.0))],
		]
	)
	_add_part(_head, head_glow, glow, "HeadGlow")


## Sculpted angular crow-head hood: sharp overhanging brow peak at -Z, swept tail at +Z, peaks at y=0.33.
func _build_crow_hood() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	# [z, center_y, rx, ry, peak_y, bottom_flat, shade]
	var stations: Array = [
		[-0.155, 0.160, 0.126, 0.114, 0.048, 0.34, 0.88],
		[-0.088, 0.164, 0.156, 0.140, 0.036, 0.24, 1.02],
		[-0.005, 0.170, 0.166, 0.148, 0.028, 0.18, 1.08],
		[ 0.088, 0.176, 0.150, 0.136, 0.022, 0.12, 1.04],
		[ 0.175, 0.170, 0.110, 0.100, 0.016, 0.06, 0.96],
		[ 0.258, 0.152, 0.062, 0.056, 0.010, 0.00, 0.90],
		[ 0.330, 0.132, 0.016, 0.016, 0.004, 0.00, 0.84],
	]
	var segs := 14
	var rings: Array[PackedVector3Array] = []
	var cols: Array[PackedColorArray] = []

	for s_raw in stations:
		var s: Array = s_raw
		var z: float = float(s[0])
		var cy: float = float(s[1])
		var rx: float = float(s[2])
		var ry: float = float(s[3])
		var peak: float = float(s[4])
		var flat: float = float(s[5])
		var sh: float = float(s[6])

		var pts := PackedVector3Array()
		var c_arr := PackedColorArray()
		pts.resize(segs)
		c_arr.resize(segs)
		for k in segs:
			var a := TAU * float(k) / float(segs)
			var ca := cos(a)
			var sa := sin(a)
			var crow_ridge := pow(maxf(sa, 0.0), 3.0) * peak
			var y_off := sa * ry + crow_ridge
			if sa < 0.0:
				y_off *= (1.0 - flat)
			pts[k] = Vector3(ca * rx, cy + y_off, z)
			var crease := 1.0 - 0.12 * maxf(-sa, 0.0)
			c_arr[k] = Color(sh * crease, sh * crease, sh * crease, 0.96)
		rings.append(pts)
		cols.append(c_arr)

	for i in rings.size() - 1:
		for k in segs:
			var nk := (k + 1) % segs
			MorviWeapon._quad_c(st, rings[i][k], cols[i][k], rings[i + 1][k], cols[i + 1][k],
				rings[i + 1][nk], cols[i + 1][nk], rings[i][nk], cols[i][nk])

	# Folded inner hood rim at front opening.
	var rim := rings[0]
	var inner_rim := PackedVector3Array()
	inner_rim.resize(segs)
	var col_in := Color(0.62, 0.60, 0.72, 0.82)
	for k in segs:
		var p := rim[k]
		inner_rim[k] = Vector3(p.x * 0.84, 0.155 + (p.y - 0.155) * 0.84, p.z + 0.045)
	for k in segs:
		var nk := (k + 1) % segs
		MorviWeapon._quad_c(st, rim[k], cols[0][k], rim[nk], cols[0][nk], inner_rim[nk], col_in, inner_rim[k], col_in)

	var last := rings[rings.size() - 1]
	var tip := Vector3(0.0, 0.132, 0.345)
	var col_tip := Color(0.84, 0.82, 0.90, 0.94)
	for k in segs:
		var nk := (k + 1) % segs
		MorviWeapon._tri_c(st, tip, col_tip, last[nk], cols[rings.size() - 1][nk], last[k], cols[rings.size() - 1][k])

	st.index()
	st.generate_normals()
	return st.commit()


## Sharp sculpted bone-white crow beak extending forward from face (-0.09 -> -0.31) with hooked tip.
func _build_beak_mask() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	# [z, top_y, bot_y, half_w, shade]
	var stations: Array = [
		[-0.095, 0.164, 0.084, 0.072, 0.86],
		[-0.155, 0.152, 0.080, 0.058, 0.98],
		[-0.220, 0.134, 0.076, 0.038, 1.06],
		[-0.285, 0.106, 0.068, 0.020, 1.08],
		[-0.335, 0.068, 0.050, 0.006, 1.12],
	]
	var rings: Array[PackedVector3Array] = []
	var cols: Array[PackedColorArray] = []
	for s_raw in stations:
		var s: Array = s_raw
		var z: float = float(s[0])
		var ty: float = float(s[1])
		var by: float = float(s[2])
		var hw: float = float(s[3])
		var sh: float = float(s[4])
		var my := lerpf(by, ty, 0.42)
		rings.append(PackedVector3Array([
			Vector3(0.0, ty, z),
			Vector3(hw, my, z),
			Vector3(hw * 0.72, by, z),
			Vector3(0.0, by - 0.006, z),
			Vector3(-hw * 0.72, by, z),
			Vector3(-hw, my, z),
		]))
		cols.append(PackedColorArray([
			Color(sh * 1.08, sh * 1.08, sh * 1.06, 0.92),
			Color(sh * 0.96, sh * 0.95, sh * 0.98, 0.92),
			Color(sh * 0.82, sh * 0.80, sh * 0.86, 0.92),
			Color(sh * 0.76, sh * 0.74, sh * 0.82, 0.92),
			Color(sh * 0.82, sh * 0.80, sh * 0.86, 0.92),
			Color(sh * 0.96, sh * 0.95, sh * 0.98, 0.92),
		]))

	# Stations progress along -Z, so reverse quad & cap winding for outward normals.
	for i in rings.size() - 1:
		for k in 6:
			var nk := (k + 1) % 6
			MorviWeapon._quad_c(st, rings[i][k], cols[i][k], rings[i + 1][k], cols[i + 1][k],
				rings[i + 1][nk], cols[i + 1][nk], rings[i][nk], cols[i][nk])

	var tip := Vector3(0.0, 0.044, -0.352)
	var c_tip := Color(1.12, 1.10, 1.08, 0.94)
	var last := rings[rings.size() - 1]
	var cl := cols[rings.size() - 1]
	for k in 6:
		var nk := (k + 1) % 6
		MorviWeapon._tri_c(st, tip, c_tip, last[nk], cl[nk], last[k], cl[k])

	var back_c := Vector3(0.0, 0.120, -0.095)
	var c_back := Color(0.76, 0.74, 0.82, 0.86)
	var first := rings[0]
	var cf := cols[0]
	for k in 6:
		var nk := (k + 1) % 6
		MorviWeapon._tri_c(st, back_c, c_back, first[k], cf[k], first[nk], cf[nk])

	st.index()
	st.generate_normals()
	return st.commit()


func _build_leg(x_offset: float, plum: Material, bone: Material, is_left: bool) -> Node3D:
	var hip := Node3D.new()
	hip.name = "LeftLeg" if is_left else "RightLeg"
	hip.position = Vector3(x_offset, -0.02, 0.0)

	var thigh_plum := MorviWeapon.merge_cached("morvi_thigh_plum_v1", func() -> Array:
		var leg := ToonSculpt.sculpted_lathe([
			[0.054, 0.056, -0.42,  0.000, 0.80],
			[0.068, 0.072, -0.26, -0.006, 0.96],
			[0.080, 0.084, -0.10, -0.004, 1.04],
			[0.080, 0.080,  0.00,  0.000, 0.92],
		], 10, true, true, 0.02, 2.0, 0.0, 0.94)
		var knee := ToonSculpt.chamfered_block(Vector3(0.082, 0.084, 0.044), 0.012, 0.92, 0.78, 1.00, 0.54)
		return [
			[leg, Transform3D.IDENTITY],
			[knee, MorviWeapon.xf(Vector3(0.0, -0.395, -0.054))],
		]
	)
	_add_part(hip, thigh_plum, plum, "ThighPlum")

	var shin := Node3D.new()
	shin.name = "Shin"
	shin.position = Vector3(0.0, -0.42, 0.0)
	hip.add_child(shin)

	# Slim shin + clawed assassin boot (sole bottom at y = -0.460 => world y = 0.000!).
	var shin_plum := MorviWeapon.merge_cached("morvi_shin_plum_v1", func() -> Array:
		var calf := ToonSculpt.sculpted_lathe([
			[0.048, 0.052, -0.37,  0.000, 0.80],
			[0.058, 0.064, -0.18,  0.004, 0.98],
			[0.056, 0.058,  0.00,  0.000, 0.92],
		], 10, true, true, 0.02, 2.0, 0.0, 0.90)
		var wrap := ToonSculpt.helical_wrap(-0.33, -0.04, 0.052, 0.062, 3.5, 0.0038, 8, 3, Vector2(0.96, 1.06), 0.56)
		var boot := ToonSculpt.chamfered_block(Vector3(0.106, 0.098, 0.232), 0.022, 0.94, 0.80, 0.96, 0.92)
		var sole := ToonSculpt.chamfered_block(Vector3(0.114, 0.036, 0.244), 0.009, 0.98, 0.90, 0.84, 0.72)
		var heel_spur := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([Vector3(0.0, -0.415, 0.075), Vector3(0.0, -0.422, 0.135)]),
			PackedFloat32Array([0.015, 0.004]),
			PackedFloat32Array([0.88, 1.08]),
			6, Vector2.ONE, true, true, 0.55
		)
		return [
			[calf, Transform3D.IDENTITY],
			[wrap, Transform3D.IDENTITY],
			[boot, MorviWeapon.xf(Vector3(0.0, -0.402, -0.042))],
			[sole, MorviWeapon.xf(Vector3(0.0, -0.442, -0.042))],
			[heel_spur, Transform3D.IDENTITY],
		]
	)
	_add_part(shin, shin_plum, plum, "ShinBootPlum")

	# Sharp bone-white crow talons tipping each boot!
	var shin_claws := MorviWeapon.merge_cached("morvi_shin_claws_v1", func() -> Array:
		var claw := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(0.0, 0.000,  0.000),
				Vector3(0.0, -0.006, -0.036),
				Vector3(0.0, -0.020, -0.068),
			]),
			PackedFloat32Array([0.014, 0.009, 0.002]),
			PackedFloat32Array([0.88, 1.02, 1.12]),
			6, Vector2(0.85, 1.10), true, true, 0.52
		)
		return [
			[claw, MorviWeapon.xf(Vector3(-0.034, -0.428, -0.145), Vector3(0.0,  12.0, 0.0))],
			[claw, MorviWeapon.xf(Vector3( 0.000, -0.424, -0.152), Vector3(0.0,   0.0, 0.0))],
			[claw, MorviWeapon.xf(Vector3( 0.034, -0.428, -0.145), Vector3(0.0, -12.0, 0.0))],
		]
	)
	_add_part(shin, shin_claws, bone, "ShinClawBone")

	if is_left:
		_left_shin = shin
	else:
		_right_shin = shin
	return hip


func _build_arm(
	x_offset: float,
	plum: Material,
	purple: Material,
	gold: Material,
	glow: Material,
	is_left: bool
) -> Node3D:
	var shoulder := Node3D.new()
	shoulder.name = "LeftArm" if is_left else "RightArm"
	shoulder.position = Vector3(x_offset, 0.375, 0.0)
	var side := -1.0 if is_left else 1.0
	var tag := "l" if is_left else "r"

	var upper_arm := ToonSculpt.cached("morvi_upper_arm_v1", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.042, 0.042, -0.27, 0.0, 0.80],
			[0.052, 0.052, -0.14, 0.0, 0.98],
			[0.058, 0.058, -0.04, 0.0, 1.04],
			[0.052, 0.052,  0.00, 0.0, 0.90],
		], 8, true, true, 0.02, 3.0, 0.0, 0.92)
	)
	_add_part(shoulder, upper_arm, plum, "UpperArmPlum")

	var forearm := Node3D.new()
	forearm.name = "Forearm"
	forearm.position = Vector3(0.0, -0.27, 0.0)
	shoulder.add_child(forearm)

	# Dagger transform firmly seated inside the closed clawed glove!
	var dag_xf := _dagger_place(side)
	var dag_meshes := MorviWeapon.get_dagger_meshes()

	# Merge sleeve + clawed glove + dagger dark feather blade (1 MeshInstance3D per forearm!).
	var forearm_plum := MorviWeapon.merge_cached("morvi_forearm_plum_v1_%s" % tag, func() -> Array:
		var bracer := ToonSculpt.sculpted_lathe([
			[0.038, 0.038, -0.245, 0.0, 0.80],
			[0.048, 0.048, -0.120, 0.0, 0.98],
			[0.046, 0.046,  0.000, 0.0, 0.92],
		], 8, true, true, 0.02, 3.0, 0.0, 0.88)
		var palm := ToonSculpt.chamfered_block(Vector3(0.068, 0.080, 0.072), 0.016, 0.96, 0.86, 0.96, 0.80)
		var fingers := ToonSculpt.chamfered_block(Vector3(0.064, 0.042, 0.048), 0.011, 0.92, 0.74, 0.78, 0.54)
		var thumb := ToonSculpt.chamfered_block(Vector3(0.026, 0.044, 0.042), 0.008, 0.94, 0.80, 0.88, 0.48)
		return [
			[bracer, Transform3D.IDENTITY],
			[palm, MorviWeapon.xf(Vector3(0.0, -0.278, -0.012))],
			[fingers, MorviWeapon.xf(Vector3(0.0, -0.312, -0.038), Vector3(-28.0, 0.0, 0.0))],
			[thumb, MorviWeapon.xf(Vector3(-side * 0.036, -0.270, -0.034), Vector3(16.0, side * 18.0, 0.0))],
			[dag_meshes[0], dag_xf],
		]
	)
	_add_part(forearm, forearm_plum, plum, "ForearmPlum")

	# Layered deep purple feather wrist cuff + dagger purple feather vane.
	var forearm_purple := MorviWeapon.merge_cached("morvi_forearm_purple_v1_%s" % tag, func() -> Array:
		var cuff := ToonSculpt.sculpted_lathe([
			[0.046, 0.046, -0.235, 0.0, 0.86],
			[0.056, 0.056, -0.185, 0.0, 1.06],
			[0.050, 0.050, -0.135, 0.0, 0.90],
		], 8, true, true, 0.03, 4.0, 0.0, 0.60)
		var cuff_f := MorviWeapon.build_feather(0.16, 0.054, 0.012, -0.018, 0.0, 0.60, 0.22, 0.68)
		return [
			[cuff, Transform3D.IDENTITY],
			[cuff_f, MorviWeapon.xf(Vector3(side * 0.044, -0.155, 0.012), Vector3(-165.0, side * 24.0, 0.0))],
			[dag_meshes[1], dag_xf],
		]
	)
	_add_part(forearm, forearm_purple, purple, "ForearmPurple")

	# Dull gold wrist ring, finger rings/claws + dagger gold winged guard & pommel.
	var forearm_gold := MorviWeapon.merge_cached("morvi_forearm_gold_v1_%s" % tag, func() -> Array:
		var w_ring := ToonSculpt.sculpted_lathe([
			[0.044, 0.044, -0.244, 0.0, 0.86],
			[0.052, 0.052, -0.232, 0.0, 1.10],
			[0.044, 0.044, -0.220, 0.0, 0.86],
		], 8, true, true, 0.0, 2.0, 0.0, 0.45)
		var k_ring := ToonSculpt.chamfered_block(Vector3(0.068, 0.016, 0.022), 0.004, 1.0, 0.86, 1.04, 0.34)
		return [
			[w_ring, Transform3D.IDENTITY],
			[k_ring, MorviWeapon.xf(Vector3(0.0, -0.305, -0.052))],
			[dag_meshes[3], dag_xf],
		]
	)
	_add_part(forearm, forearm_gold, gold, "ForearmGold")

	# Dagger glowing magenta-violet edge & central quill.
	var forearm_glow := MorviWeapon.merge_cached("morvi_forearm_glow_v1_%s" % tag, func() -> Array:
		return [[dag_meshes[2], dag_xf]]
	)
	_add_part(forearm, forearm_glow, glow, "ForearmGlow")

	if is_left:
		_left_forearm = forearm
	else:
		_right_forearm = forearm
	return shoulder


static func _dagger_place(side: float) -> Transform3D:
	return MorviWeapon.xf(Vector3(0.0, -0.295, -0.038), Vector3(-82.0, side * -12.0, side * 14.0), Vector3.ONE * 1.18)


## Builds Morvi's stylised purple-black crow form (1.3m wingspan, centered ~1.0m above origin, facing -Z).
func _build_crow(
	root: Node3D,
	plum: Material,
	purple: Material,
	bone: Material,
	glow: Material
) -> void:
	_crow_body = Node3D.new()
	_crow_body.name = "CrowBody"
	_crow_body.position = Vector3(0.0, 1.00, 0.0)
	root.add_child(_crow_body)

	# Sleek aerodynamic crow torso, head, crown crest, and tucked clawed talons.
	var crow_plum := MorviWeapon.merge_cached("morvi_crow_body_plum_v1", func() -> Array:
		var torso := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(0.0,  0.020,  0.260),
				Vector3(0.0,  0.000,  0.120),
				Vector3(0.0, -0.010, -0.040),
				Vector3(0.0,  0.032, -0.175),
				Vector3(0.0,  0.092, -0.255),
				Vector3(0.0,  0.112, -0.335),
			]),
			PackedFloat32Array([0.052, 0.106, 0.124, 0.096, 0.072, 0.068]),
			PackedFloat32Array([0.82, 0.96, 1.06, 1.02, 0.98, 1.04]),
			10, Vector2(0.92, 1.08), true, true, 0.96
		)
		var head_crest := MorviWeapon.build_feather(0.18, 0.064, 0.014, 0.025, 0.0, 0.62, 0.20, 0.86)
		var talon := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(0.0, -0.090, 0.04),
				Vector3(0.0, -0.135, 0.11),
				Vector3(0.0, -0.145, 0.18),
			]),
			PackedFloat32Array([0.020, 0.014, 0.006]),
			PackedFloat32Array([0.84, 0.96, 1.02]),
			6, Vector2.ONE, true, true, 0.56
		)
		return [
			[torso, Transform3D.IDENTITY],
			[head_crest, MorviWeapon.xf(Vector3(0.0, 0.155, -0.310), Vector3(14.0, 0.0, 0.0))],
			[talon, MorviWeapon.xf(Vector3(-0.048, 0.0, 0.0))],
			[talon, MorviWeapon.xf(Vector3( 0.048, 0.0, 0.0))],
		]
	)
	_add_part(_crow_body, crow_plum, plum, "CrowPlum")

	# Deep purple layered mantle & hackle feathers around crow neck and chest.
	var crow_purple := MorviWeapon.merge_cached("morvi_crow_body_purple_v1", func() -> Array:
		var hackle := MorviWeapon.build_feather(0.22, 0.076, 0.014, -0.025, 0.0, 0.60, 0.22, 0.80)
		return [
			[hackle, MorviWeapon.xf(Vector3( 0.000, 0.105, -0.220), Vector3(-10.0,   0.0, 0.0))],
			[hackle, MorviWeapon.xf(Vector3(-0.068, 0.078, -0.185), Vector3( -6.0, -28.0, 14.0))],
			[hackle, MorviWeapon.xf(Vector3( 0.068, 0.078, -0.185), Vector3( -6.0,  28.0, -14.0))],
			[hackle, MorviWeapon.xf(Vector3( 0.000, -0.070, -0.155), Vector3(14.0,   0.0, 180.0))],
		]
	)
	_add_part(_crow_body, crow_purple, purple, "CrowPurple")

	# Big unmistakable bone-white predatory crow beak facing -Z!
	var crow_beak := MorviWeapon.merge_cached("morvi_crow_beak_v1", func() -> Array:
		var upper := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(0.0, 0.120, -0.365),
				Vector3(0.0, 0.114, -0.435),
				Vector3(0.0, 0.098, -0.505),
				Vector3(0.0, 0.072, -0.548),
			]),
			PackedFloat32Array([0.048, 0.036, 0.020, 0.004]),
			PackedFloat32Array([0.88, 1.00, 1.08, 1.12]),
			8, Vector2(0.76, 1.16), true, true, 0.90
		)
		var lower := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(0.0, 0.088, -0.365),
				Vector3(0.0, 0.084, -0.435),
				Vector3(0.0, 0.080, -0.495),
			]),
			PackedFloat32Array([0.038, 0.024, 0.005]),
			PackedFloat32Array([0.82, 0.94, 1.04]),
			8, Vector2(0.78, 0.72), true, true, 0.74
		)
		return [
			[upper, Transform3D.IDENTITY],
			[lower, Transform3D.IDENTITY],
		]
	)
	_add_part(_crow_body, crow_beak, bone, "CrowBeakBone")

	# Two fierce glowing magenta-violet crow eyes.
	var crow_glow := MorviWeapon.merge_cached("morvi_crow_glow_v2", func() -> Array:
		var eye := ToonSculpt.chamfered_block(Vector3(0.026, 0.030, 0.052), 0.006, 1.0, 0.78, 1.0, 0.20)
		return [
			[eye, MorviWeapon.xf(Vector3(-0.056, 0.134, -0.348), Vector3(-14.0,  24.0, 0.0))],
			[eye, MorviWeapon.xf(Vector3( 0.056, 0.134, -0.348), Vector3(-14.0, -24.0, 0.0))],
		]
	)
	_add_part(_crow_body, crow_glow, glow, "CrowGlow")

	# Articulated ~1.30m wingspan: inner plum coverts (0.085..0.34m) + outer purple splayed primaries (0.34..0.64m).
	for side_idx in 2:
		var side := -1.0 if side_idx == 0 else 1.0
		var tag := "l" if side_idx == 0 else "r"

		var inner_wing := Node3D.new()
		inner_wing.name = "CrowWingL" if side_idx == 0 else "CrowWingR"
		inner_wing.position = Vector3(side * 0.085, 0.045, -0.045)
		_crow_body.add_child(inner_wing)

		var inner_mesh := MorviWeapon.merge_cached("morvi_crow_wing_in_v2_%s" % tag, func() -> Array:
			var arm_edge := ToonSculpt.curved_tube_shaded(
				PackedVector3Array([
					Vector3(0.0, 0.0, 0.0),
					Vector3(side * 0.125, 0.016, -0.040),
					Vector3(side * 0.255, 0.022, -0.052),
				]),
				PackedFloat32Array([0.046, 0.036, 0.026]),
				PackedFloat32Array([0.84, 1.00, 1.04]),
				8, Vector2(0.85, 1.22), true, true, 0.90
			)
			var sec_f := MorviWeapon.build_feather(0.30, 0.122, 0.018, -0.024, 0.0, 0.62, 0.20, 0.90)
			var cov_f := MorviWeapon.build_feather(0.22, 0.110, 0.016, -0.018, 0.0, 0.60, 0.18, 0.86)
			return [
				[arm_edge, Transform3D.IDENTITY],
				[sec_f, MorviWeapon.xf(Vector3(side * 0.045, 0.002, -0.022), Vector3(-4.0, side * 10.0, 0.0))],
				[sec_f, MorviWeapon.xf(Vector3(side * 0.115, 0.008, -0.032), Vector3(-4.0, side * 16.0, 0.0))],
				[sec_f, MorviWeapon.xf(Vector3(side * 0.185, 0.014, -0.042), Vector3(-4.0, side * 24.0, 0.0))],
				[cov_f, MorviWeapon.xf(Vector3(side * 0.095, 0.018, -0.038), Vector3(-2.0, side * 20.0, 0.0))],
				[cov_f, MorviWeapon.xf(Vector3(side * 0.195, 0.022, -0.048), Vector3(-2.0, side * 32.0, 0.0))],
			]
		)
		_add_part(inner_wing, inner_mesh, plum, "CrowWingPlum")

		var outer_tip := Node3D.new()
		outer_tip.name = "CrowWingTipL" if side_idx == 0 else "CrowWingTipR"
		outer_tip.position = Vector3(side * 0.250, 0.020, -0.050)
		inner_wing.add_child(outer_tip)

		# 5 splayed deep-purple primary pinion feathers reaching x = ±0.64m (~1.30m full wingspan!).
		var tip_mesh := MorviWeapon.merge_cached("morvi_crow_wing_tip_v2_%s" % tag, func() -> Array:
			var p_long := MorviWeapon.build_feather(0.305, 0.086, 0.015, -0.018, 0.0, 0.68, 0.24, 0.92)
			var p_mid := MorviWeapon.build_feather(0.285, 0.082, 0.015, -0.020, 0.0, 0.66, 0.24, 0.90)
			var p_short := MorviWeapon.build_feather(0.245, 0.076, 0.014, -0.018, 0.0, 0.64, 0.22, 0.88)
			return [
				[p_long,  MorviWeapon.xf(Vector3(0.0, 0.008, -0.010), Vector3(0.0, side * 86.0, 0.0))],
				[p_long,  MorviWeapon.xf(Vector3(0.0, 0.004,  0.012), Vector3(0.0, side * 72.0, 0.0))],
				[p_mid,   MorviWeapon.xf(Vector3(0.0, 0.000,  0.036), Vector3(0.0, side * 56.0, 0.0))],
				[p_mid,   MorviWeapon.xf(Vector3(0.0, -0.004, 0.062), Vector3(0.0, side * 40.0, 0.0))],
				[p_short, MorviWeapon.xf(Vector3(0.0, -0.008, 0.088), Vector3(0.0, side * 24.0, 0.0))],
			]
		)
		_add_part(outer_tip, tip_mesh, purple, "CrowTipPurple")

		if side_idx == 0:
			_crow_wing_l = inner_wing
			_crow_wing_tip_l = outer_tip
		else:
			_crow_wing_r = inner_wing
			_crow_wing_tip_r = outer_tip

	# Broad 5-feather crow tail fan at +Z.
	_crow_tail = Node3D.new()
	_crow_tail.name = "CrowTail"
	_crow_tail.position = Vector3(0.0, 0.018, 0.245)
	_crow_body.add_child(_crow_tail)

	var tail_mesh := MorviWeapon.merge_cached("morvi_crow_tail_v1", func() -> Array:
		var f_center := MorviWeapon.build_feather(0.36, 0.105, 0.015, -0.015, 0.0, 0.66, 0.18, 0.90)
		var f_side := MorviWeapon.build_feather(0.33, 0.095, 0.014, -0.015, 0.0, 0.64, 0.20, 0.88)
		return [
			[f_center, MorviWeapon.xf(Vector3( 0.000, 0.006, 0.00), Vector3(-6.0,   0.0, 0.0))],
			[f_side,   MorviWeapon.xf(Vector3(-0.025, 0.003, 0.00), Vector3(-5.0, -18.0, 0.0))],
			[f_side,   MorviWeapon.xf(Vector3( 0.025, 0.003, 0.00), Vector3(-5.0,  18.0, 0.0))],
			[f_side,   MorviWeapon.xf(Vector3(-0.045, 0.000, 0.01), Vector3(-4.0, -34.0, 0.0))],
			[f_side,   MorviWeapon.xf(Vector3( 0.045, 0.000, 0.01), Vector3(-4.0,  34.0, 0.0))],
		]
	)
	_add_part(_crow_tail, tail_mesh, plum, "CrowTailPlum")


func _apply_pose(delta: float) -> void:
	if _crow:
		_apply_crow_pose(delta)
		return
	_apply_human_pose(delta)


func _apply_crow_pose(delta: float) -> void:
	var speed_t := clampf(_speed / 12.0, 0.0, 1.35)
	var glide := smoothstep(8.2, 11.8, _speed)
	var beat_rate := lerpf(7.8, 13.5, clampf(_speed / 9.0, 0.0, 1.0))
	_wing_phase += delta * beat_rate

	var flap := sin(_wing_phase)
	var tip_lag := sin(_wing_phase - 0.72)

	# Wingbeat weakens smoothly into a sleek swept-back glide at high speed.
	var flap_amp := lerpf(0.68, 0.07, glide)
	var tip_amp := lerpf(0.46, 0.06, glide)
	var dihedral := lerpf(0.08, 0.22, glide)
	var sweep := lerpf(0.08, 0.36, glide) + maxf(-_look_pitch, 0.0) * 0.22

	# Subtle banking and pitch following look pitch and air currents.
	var bank := sin(_idle_time * 2.2) * (0.06 + 0.08 * speed_t) + _look_pitch * 0.28 * sin(_idle_time * 1.4)
	var hover_y := -flap * 0.065 * (1.0 - glide) + sin(_idle_time * 3.4) * 0.025 * glide
	_crow_body.position = Vector3(0.0, 1.00 + hover_y, 0.0)
	_crow_body.rotation = Vector3(_look_pitch * 0.72 - 0.08 * glide, 0.0, bank)

	# Left wing (+Z rolls wing down, -Z rolls wing up); right wing is mirrored.
	var l_flap_z := flap * flap_amp + dihedral
	var l_tip_z := tip_lag * tip_amp - 0.10 * glide
	_crow_wing_l.rotation = Vector3(0.08 * flap * (1.0 - glide), sweep, -l_flap_z)
	_crow_wing_r.rotation = Vector3(0.08 * flap * (1.0 - glide), -sweep, l_flap_z)
	_crow_wing_tip_l.rotation = Vector3(0.0, 0.08 * glide, -l_tip_z)
	_crow_wing_tip_r.rotation = Vector3(0.0, -0.08 * glide, l_tip_z)

	_crow_tail.rotation = Vector3(
		-0.08 - _look_pitch * 0.28 + flap * 0.06 * (1.0 - glide),
		sin(_idle_time * 2.6) * 0.05,
		0.0
	)
	_crow_tail.scale = Vector3(lerpf(1.06, 0.88, glide), 1.0, 1.0)


func _apply_human_pose(delta: float) -> void:
	var swing := _act(delta)
	_swing_cloak(delta, _chest_turn(), swing)


## Creeps like a carrion crow: low, hunched, both daggers folded in front, the head always ahead of the body.
func _make_moves() -> void:
	_heft = 56.0
	_pace = 2.0
	_palm = Vector3(0.0, -0.01, -0.038)
	_whole.append_array([&"phase", &"flurry", &"soul_crow"])
	var s := change(rest(), {
		HIPS: Vector3(0.0, -0.20, 0.04), HIPS_TURN: Vector3(-0.22, -0.24, 0.0), TORSO: Vector3(-0.34, 0.16, 0.0), HEAD: Vector3(0.44, 0.10, 0.08),
		R: Vector3(0.26, 0.10, -0.34), R_BLADE: Vector3(-0.52, 0.30, -0.80), R_EDGE: Vector3(-0.3, -0.9, -0.2), L: Vector3(-0.22, 0.18, -0.40), L_BLADE: Vector3(0.56, 0.40, -0.72), L_EDGE: Vector3(0.3, -0.9, -0.2),
		R_ELBOW: Vector3(1.0, -0.2, 0.3), L_ELBOW: Vector3(-1.0, -0.2, 0.3), FOOT_L: Vector3(-0.15, 0.0, -0.28), FOOT_R: Vector3(0.18, 0.0, 0.26), MISC: Vector3(0.0, 0.0, -0.35),
	})
	_stance = s
	_run = change(rest(), {
		HIPS: Vector3(0.0, -0.13, 0.0), HIPS_TURN: Vector3(-0.34, 0.0, 0.0), TORSO: Vector3(-0.46, 0.0, 0.0), HEAD: Vector3(0.70, 0.0, 0.0),
		R: Vector3(0.30, 0.02, 0.10), L: Vector3(-0.30, 0.02, 0.10), R_BLADE: Vector3(0.10, -0.40, 0.90), L_BLADE: Vector3(-0.10, -0.40, 0.90), R_ELBOW: Vector3(0.8, 0.6, 0.5), L_ELBOW: Vector3(-0.8, 0.6, 0.5),
	})
	_arm_swing = 0.5
	_air = change(s, {
		HIPS: Vector3(0.0, 0.0, 0.0), HIPS_TURN: Vector3(-0.40, 0.0, 0.0), TORSO: Vector3(-0.24, 0.0, 0.0), HEAD: Vector3(0.56, 0.0, 0.0), R: Vector3(0.54, 0.36, 0.04), L: Vector3(-0.54, 0.36, 0.04), R_BLADE: Vector3(0.80, -0.20, 0.56), L_BLADE: Vector3(-0.80, -0.20, 0.56),
		FOOT_L: Vector3(-0.12, 0.50, -0.16), FOOT_R: Vector3(0.12, 0.36, 0.20), MISC: Vector3(0.0, -0.6, -1.2),
	})
	# Pecks: a short stab of the whole body behind a crossing cut.
	var step := change(s, {HIPS: Vector3(0.0, -0.25, -0.18), FOOT_R: Vector3(0.14, 0.0, -0.50), FOOT_L: Vector3(-0.16, 0.0, 0.30), L: Vector3(-0.30, 0.20, -0.14), L_BLADE: Vector3(0.3, 0.7, -0.6), MISC: Vector3(0.0, -0.9, 0.0)})
	var cut: Array = [
		[0.0, null, SMOOTH],
		[0.03, change(s, {HIPS: Vector3(0.0, -0.24, 0.08), HIPS_TURN: Vector3(-0.16, -0.46, 0.0), TORSO: Vector3(-0.22, -0.46, 0.0), HEAD: Vector3(0.34, 0.80, 0.0), R: Vector3(0.42, 0.34, 0.06), R_BLADE: Vector3(0.40, 0.70, 0.60), R_EDGE: Vector3(0.4, 0.2, -0.9)}), SETTLE],
		[QUICK_IMPACT, change(step, {HIPS_TURN: Vector3(-0.24, 0.16, 0.0), TORSO: Vector3(-0.38, 0.24, 0.0), HEAD: Vector3(0.56, -0.30, 0.0), R: Vector3(0.06, 0.24, -0.54), R_BLADE: Vector3(0.0, 0.16, -0.98), R_EDGE: Vector3(-0.8, -0.6, 0.0)}), EVEN],
		[0.125, change(step, {HIPS_TURN: Vector3(-0.26, 0.40, 0.0), TORSO: Vector3(-0.46, 0.66, 0.12), HEAD: Vector3(0.64, -0.80, 0.0), R: Vector3(-0.28, 0.04, -0.36), R_BLADE: Vector3(-0.86, -0.40, -0.30), R_EDGE: Vector3(-0.2, -0.4, 0.9)}), EVEN],
		[0.185, change(step, {HIPS_TURN: Vector3(-0.26, 0.44, 0.0), TORSO: Vector3(-0.46, 0.74, 0.12), HEAD: Vector3(0.64, -0.86, 0.0), R: Vector3(-0.30, 0.02, -0.28), R_BLADE: Vector3(-0.88, -0.42, 0.20), R_EDGE: Vector3(0.2, -0.4, 0.9)}), SETTLE],
		[QUICK_DURATION, null, SMOOTH],
	]
	_moves[&"right"] = cut
	_moves[&"left"] = mirror_keys(cut)
	# Wraps itself in its own wings, then the whole bird bursts open.
	var folded := change(s, {HIPS: Vector3(0.0, -0.36, 0.06), HIPS_TURN: Vector3(-0.28, 0.0, 0.0), TORSO: Vector3(-0.62, 0.0, 0.0), HEAD: Vector3(0.40, 0.0, 0.0), R: Vector3(-0.16, 0.30, -0.32), L: Vector3(0.16, 0.24, -0.38), R_BLADE: Vector3(-0.80, 0.60, 0.0), L_BLADE: Vector3(0.80, 0.60, 0.0), R_EDGE: Vector3(-0.4, -0.4, -0.8), L_EDGE: Vector3(0.4, -0.4, -0.8)})
	var burst := change(s, {HIPS: Vector3(0.0, -0.10, -0.16), HIPS_TURN: Vector3(0.0, 0.0, 0.0), TORSO: Vector3(0.22, 0.0, 0.0), HEAD: Vector3(0.06, 0.0, 0.0), R: Vector3(0.58, 0.36, -0.10), L: Vector3(-0.58, 0.36, -0.10), R_BLADE: Vector3(0.90, 0.20, 0.30), L_BLADE: Vector3(-0.90, 0.20, 0.30), R_EDGE: Vector3(-0.3, 0.0, 0.9), L_EDGE: Vector3(0.3, 0.0, 0.9),
			FOOT_L: Vector3(-0.20, 0.0, -0.46), FOOT_R: Vector3(0.20, 0.0, 0.32), MISC: Vector3(0.0, 0.0, -0.8)})
	_moves[&"heavy"] = [
		[0.0, null, SMOOTH],
		[0.11, folded, SETTLE],
		[0.17, change(folded, {HIPS: Vector3(0.0, -0.39, 0.06), TORSO: Vector3(-0.68, 0.0, 0.0)}), SMOOTH],
		[HEAVY_IMPACT, change(burst, {TORSO: Vector3(-0.04, 0.0, 0.0), HEAD: Vector3(0.24, 0.0, 0.0), R: Vector3(0.26, 0.34, -0.50), L: Vector3(-0.26, 0.34, -0.50), R_BLADE: Vector3(0.40, 0.20, -0.90), L_BLADE: Vector3(-0.40, 0.20, -0.90), R_EDGE: Vector3(0.9, 0.0, 0.4), L_EDGE: Vector3(-0.9, 0.0, 0.4)}), FAST],
		[0.32, burst, EVEN],
		[0.52, change(burst, {HIPS: Vector3(0.0, -0.14, -0.14), TORSO: Vector3(0.26, 0.0, 0.0), R: Vector3(0.56, 0.24, 0.08), L: Vector3(-0.56, 0.24, 0.08), R_BLADE: Vector3(0.80, -0.10, 0.60), L_BLADE: Vector3(-0.80, -0.10, 0.60)}), SETTLE],
		[0.78, change(s, {HIPS: Vector3(0.0, -0.22, 0.0), TORSO: Vector3(-0.40, 0.10, 0.0), R: Vector3(0.38, 0.0, -0.14), L: Vector3(-0.36, 0.04, -0.18)}), SMOOTH],
		[HEAVY_DURATION, null, SMOOTH],
	]
	# Pulls the cloak over itself in one turn and sinks into the shadow.
	_moves[&"phase"] = [
		[0.0, null, SMOOTH],
		[0.08, change(folded, {HIPS: Vector3(0.0, -0.22, 0.0), HIPS_TURN: Vector3(-0.16, 0.50, 0.0), R: Vector3(-0.06, 0.52, -0.34), L: Vector3(0.06, 0.46, -0.40)}), SETTLE],
		[0.17, turned(change(folded, {HIPS: Vector3(0.0, -0.32, 0.0), R: Vector3(-0.12, 0.46, -0.32), L: Vector3(0.12, 0.40, -0.38)}), -1.8), EVEN],
		[0.25, turned(change(folded, {HIPS: Vector3(0.0, -0.40, 0.0)}), -4.4), EVEN],
		[0.31, turned(change(folded, {HIPS: Vector3(0.0, -0.42, 0.0)}), -TAU), SETTLE],
		[0.3101, change(folded, {HIPS: Vector3(0.0, -0.42, 0.0)}), EVEN],
		[0.40, null, SMOOTH],
	]
	# Five cuts on the run; every one turns the chest over.
	_moves[&"flurry"] = [[0.0, null, SMOOTH]]
	for i in 5:
		var way := 1.0 if i % 2 == 0 else -1.0
		var pose := change(s, {HIPS: Vector3(0.0, -0.24, -0.12), HIPS_TURN: Vector3(-0.34, 0.34, 0.0), TORSO: Vector3(-0.44, 0.66, 0.14), HEAD: Vector3(0.70, -0.80, 0.0), R: Vector3(-0.28, 0.16, -0.40), R_BLADE: Vector3(-0.86, 0.0, -0.50), R_EDGE: Vector3(-0.4, -0.3, 0.8),
				L: Vector3(-0.48, 0.36, 0.06), L_BLADE: Vector3(-0.60, 0.50, 0.60), L_EDGE: Vector3(-0.4, 0.2, -0.8), FOOT_R: Vector3(0.13, 0.0, -0.44), FOOT_L: Vector3(-0.13, 0.12, 0.44), MISC: Vector3(0.0, -1.1, 0.0)})
		_moves[&"flurry"].append([0.05 + 0.1 * i, pose if way > 0.0 else mirror(pose), SMOOTH])
	_moves[&"flurry"].append([0.60, null, SMOOTH])
	# Holds the crow under its cloak, feels it grow, and tears itself open.
	_moves[&"soul_crow"] = [
		[0.0, null, SMOOTH],
		[0.16, change(folded, {HIPS: Vector3(0.0, -0.40, 0.08)}), SETTLE],
		[0.40, change(folded, {HIPS: Vector3(0.0, -0.30, 0.10), TORSO: Vector3(-0.48, 0.0, 0.0), HEAD: Vector3(0.10, 0.0, 0.0), R: Vector3(-0.10, 0.36, -0.40), L: Vector3(0.10, 0.30, -0.46)}), SMOOTH],
		[0.48, change(burst, {HIPS: Vector3(0.0, -0.04, -0.18), TORSO: Vector3(0.36, 0.0, 0.0), HEAD: Vector3(0.20, 0.0, 0.0), R: Vector3(0.58, 0.56, 0.0), L: Vector3(-0.58, 0.56, 0.0), R_BLADE: Vector3(0.80, 0.60, 0.20), L_BLADE: Vector3(-0.80, 0.60, 0.20)}), FAST],
		[0.62, change(burst, {HIPS: Vector3(0.0, -0.08, -0.16), TORSO: Vector3(0.30, 0.0, 0.0), HEAD: Vector3(0.10, 0.0, 0.0), R: Vector3(0.58, 0.46, 0.04), L: Vector3(-0.58, 0.46, 0.04), R_BLADE: Vector3(0.84, 0.40, 0.30), L_BLADE: Vector3(-0.84, 0.40, 0.30)}), SETTLE],
		[0.80, null, SMOOTH],
	]


## Springy follow-through of whatever hangs from the back.
func _swing_cloak(delta: float, torso_yaw: float, attack_flare: float) -> void:
	var run_ratio := clampf(_speed / 12.0, 0.0, 1.35)
	var dt := clampf(delta, 0.0, 0.05)
	var wind_speed := 3.6 + run_ratio * 9.0
	var target_pitch := lerpf(-0.04, -0.52, clampf(run_ratio, 0.0, 1.0)) + (-0.32 if not _on_floor else 0.0) - attack_flare * 0.22
	var target_flare := lerpf(0.02, 0.34, clampf(run_ratio, 0.0, 1.0)) + (0.28 if not _on_floor else 0.0) + attack_flare * 0.42
	if dt > 0.0001:
		var y_delta := _hips.position.y - _prev_hips_y
		var yaw_delta := torso_yaw - _prev_torso_yaw
		_cloak_pitch_vel -= y_delta * 18.0
		_cloak_yaw_vel -= yaw_delta * 12.0
		_cloak_pitch_vel += ((target_pitch - _cloak_pitch) * 44.0 - _cloak_pitch_vel * 6.2) * dt
		_cloak_flare_vel += ((target_flare - _cloak_flare) * 48.0 - _cloak_flare_vel * 6.4) * dt
		_cloak_yaw_vel += ((-torso_yaw * 0.28 - _cloak_yaw) * 38.0 - _cloak_yaw_vel * 5.6) * dt
		_cloak_pitch = clampf(_cloak_pitch + _cloak_pitch_vel * dt, -0.95, 0.25)
		_cloak_flare = clampf(_cloak_flare + _cloak_flare_vel * dt, -0.18, 0.85)
		_cloak_yaw = clampf(_cloak_yaw + _cloak_yaw_vel * dt, -0.55, 0.55)
	else:
		_cloak_pitch = target_pitch
		_cloak_flare = target_flare
		_cloak_yaw = 0.0
	_prev_hips_y = _hips.position.y
	_prev_torso_yaw = torso_yaw

	var flutter := sin(_idle_time * wind_speed) * (0.04 + 0.09 * run_ratio)
	var flutter_b := cos(_idle_time * (wind_speed * 0.82)) * (0.03 + 0.07 * run_ratio)
	_cloak_left.rotation = Vector3(_cloak_pitch + flutter, _cloak_yaw - _cloak_flare * 0.65, -_cloak_flare * 0.55 + flutter_b)
	_cloak_right.rotation = Vector3(_cloak_pitch - flutter * 0.8, _cloak_yaw + _cloak_flare * 0.65, _cloak_flare * 0.55 - flutter_b)


func weapon_nodes() -> Array[Node3D]:
	if _left_weapon != null:
		return [_left_dagger, _right_dagger]
	return [_left_forearm, _right_forearm]


func light_color() -> Color:
	return Color(0.85, 0.45, 1.0)


func _skin_key() -> String:
	return "morvi"


func _skin_keeps() -> Array[Node3D]:
	return [_left_dagger, _right_dagger, _crow_root]


func skin_stand() -> float:
	return 0.922


## The daggers are one piece with the sleeves otherwise.
func _on_skin(on: bool) -> void:
	if _left_dagger == null:
		_left_dagger = _build_skin_dagger(_left_forearm, -1.0)
		_right_dagger = _build_skin_dagger(_right_forearm, 1.0)
	_left_dagger.visible = on
	_right_dagger.visible = on
	_left_weapon = _left_dagger if on else null
	_right_weapon = _right_dagger if on else null


func _build_skin_dagger(forearm: Node3D, side: float) -> Node3D:
	var dagger := Node3D.new()
	dagger.name = "Dagger"
	dagger.transform = _dagger_place(side)
	forearm.add_child(dagger)
	var meshes := MorviWeapon.get_dagger_meshes()
	for i in 4:
		_add_skin_part(dagger, meshes[i], _dagger_materials[i], "Blade")
	return dagger
