extends ActingModel
## Windy third-person model: slim agile wind fighter with swept hood, trailing scarf, twin floating blades.

const QUICK_IMPACT := 0.06
const QUICK_DURATION := 0.32
const HEAVY_IMPACT := 0.22
const HEAVY_DURATION := 0.90

var _left_blade: Node3D
var _right_blade: Node3D
var _scarf_segs: Array[Node3D] = []
var _hair_crest: Node3D


func _get_attack_duration(heavy: bool) -> float:
	return HEAVY_DURATION if heavy else QUICK_DURATION


func _get_attack_impact(heavy: bool) -> float:
	return HEAVY_IMPACT if heavy else QUICK_IMPACT


func _get_confetti_colors() -> PackedColorArray:
	return PackedColorArray([
		Color(0.16, 0.92, 0.84),
		Color(1.0, 0.84, 0.16),
		Color(0.96, 0.98, 1.0),
		Color(0.12, 0.62, 0.72),
	])


func _build_character(root: Node3D) -> void:
	var teal := _register_material(ToonMaterial.create(Color(0.14, 0.84, 0.78), 0.014))
	ToonMaterial.with_shadow_tint(teal, Color(0.28, 0.44, 0.68), 0.10)
	ToonMaterial.with_gradient(teal, 0.22, -0.25, 0.55, Color(0.74, 0.82, 0.92), Color(1.08, 1.06, 1.02))
	ToonMaterial.dress(teal, ToonMaterial.Kind.WOOL)

	var teal_detail := _register_material(ToonMaterial.create(Color(0.12, 0.76, 0.72), 0.009))
	ToonMaterial.with_shadow_tint(teal_detail, Color(0.28, 0.44, 0.68), 0.10)
	ToonMaterial.with_detail_outline(teal_detail, 0.46)
	ToonMaterial.dress(teal_detail, ToonMaterial.Kind.WOOL)

	var deep_teal := _register_material(ToonMaterial.create(Color(0.10, 0.46, 0.56), 0.014))
	ToonMaterial.with_shadow_tint(deep_teal, Color(0.32, 0.40, 0.68), 0.13)
	ToonMaterial.with_gradient(deep_teal, 0.22, -0.45, 0.15, Color(0.76, 0.80, 0.92), Color(1.06, 1.06, 1.04))
	ToonMaterial.dress(deep_teal, ToonMaterial.Kind.WOOL)

	var hair_mat := _register_material(ToonMaterial.create(Color(0.09, 0.44, 0.54), 0.010, 0.02, 0.24))
	ToonMaterial.with_shadow_tint(hair_mat, Color(0.28, 0.36, 0.64), 0.14)
	ToonMaterial.with_detail_outline(hair_mat, 0.46)
	ToonMaterial.dress(hair_mat, ToonMaterial.Kind.HAIR)

	var white := _register_material(ToonMaterial.create(Color(0.95, 0.97, 0.99), 0.014))
	ToonMaterial.with_shadow_tint(white, Color(0.56, 0.62, 0.80), 0.06)
	ToonMaterial.with_gradient(white, 0.18, -0.35, 0.45, Color(0.84, 0.88, 0.96), Color(1.04, 1.04, 1.02))
	ToonMaterial.dress(white, ToonMaterial.Kind.LINEN)

	var white_detail := _register_material(ToonMaterial.create(Color(0.96, 0.98, 1.00), 0.008))
	ToonMaterial.with_shadow_tint(white_detail, Color(0.56, 0.62, 0.80), 0.06)
	ToonMaterial.with_detail_outline(white_detail, 0.42)
	ToonMaterial.dress(white_detail, ToonMaterial.Kind.LINEN)

	var yellow := _register_material(ToonMaterial.create_metal(Color(1.0, 0.82, 0.16), 0.012))
	yellow.set_shader_parameter("metal_sheen", 0.42)
	ToonMaterial.with_shadow_tint(yellow, Color(0.56, 0.38, 0.50), 0.10)
	ToonMaterial.with_detail_outline(yellow, 0.62)

	var yellow_detail := _register_material(ToonMaterial.create_metal(Color(1.0, 0.84, 0.20), 0.008))
	yellow_detail.set_shader_parameter("metal_sheen", 0.45)
	ToonMaterial.with_shadow_tint(yellow_detail, Color(0.56, 0.38, 0.50), 0.10)
	ToonMaterial.with_detail_outline(yellow_detail, 0.38)

	var skin := _register_material(ToonMaterial.create(Color(0.96, 0.80, 0.68), 0.012))
	ToonMaterial.with_shadow_tint(skin, Color(0.62, 0.44, 0.56), 0.07)
	ToonMaterial.with_gradient(skin, 0.14, 0.0, 0.26, Color(0.90, 0.82, 0.84), Color(1.04, 1.02, 1.00))
	ToonMaterial.dress(skin, ToonMaterial.Kind.SKIN)

	var dark := _register_material(ToonMaterial.create(Color(0.18, 0.23, 0.32), 0.012))
	ToonMaterial.with_shadow_tint(dark, Color(0.36, 0.40, 0.62), 0.14)
	ToonMaterial.with_detail_outline(dark, 0.52)
	ToonMaterial.dress(dark, ToonMaterial.Kind.HIDE)

	var dark_detail := _register_material(ToonMaterial.create(Color(0.16, 0.20, 0.28), 0.007))
	ToonMaterial.with_shadow_tint(dark_detail, Color(0.36, 0.40, 0.62), 0.14)
	ToonMaterial.with_detail_outline(dark_detail, 0.32)
	ToonMaterial.dress(dark_detail, ToonMaterial.Kind.HIDE)

	var glow := _register_material(ToonMaterial.create_emissive(
		Color(0.22, 0.96, 0.90), Color(0.16, 0.96, 0.88), 1.15, 0.006
	))
	ToonMaterial.with_detail_outline(glow, 0.32)

	var glint_mat := _register_material(ToonMaterial.create_emissive(
		Color(1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0), 0.45, 0.0
	))

	_hips = Node3D.new()
	_hips.name = "Hips"
	_hips.position = Vector3(0.0, 0.90, 0.0)
	root.add_child(_hips)

	# Contoured pelvis & layered sash belt with clasp buckle + side pouches.
	var pelvis_mesh := ToonSculpt.cached("windy_pelvis", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.140, 0.112, -0.085, 0.0, 0.82],
			[0.172, 0.136,  0.000, 0.0, 1.00],
			[0.152, 0.120,  0.085, 0.0, 0.94],
		], 14, true, true, 0.02, 2.0, 0.0, 0.95)
	)
	_add_part(_hips, pelvis_mesh, deep_teal, "Pelvis")

	var belt_sash := ToonSculpt.cached("windy_belt_sash", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.172, 0.138, 0.008, 0.0, 0.84],
			[0.192, 0.154, 0.052, 0.0, 1.06],
			[0.174, 0.140, 0.098, 0.0, 0.88],
		], 16, true, true, 0.025, 4.0, 0.0, 0.65)
	)
	_add_part(_hips, belt_sash, yellow, "BeltSash")

	var belt_clasp := ToonSculpt.cached("windy_belt_clasp", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.095, 0.072, 0.036), 0.010, 1.0, 0.88, 0.92, 0.40)
	)
	var belt_gem := ToonSculpt.cached("windy_belt_gem", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.042, 0.036, 0.020), 0.006, 1.0, 0.75, 1.0, 0.25)
	)
	_add_part(_hips, belt_clasp, dark_detail, "BeltClasp", Vector3(0.0, 0.052, -0.152))
	_add_part(_hips, belt_gem, glow, "BeltGem", Vector3(0.0, 0.052, -0.168))

	# Side utility hip pouches framing the tunic tails.
	var side_pouch := ToonSculpt.cached("windy_hip_pouch", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.058, 0.092, 0.088), 0.014, 0.94, 0.94, 0.88, 0.42)
	)
	for side in [-1.0, 1.0]:
		_add_part(_hips, side_pouch, dark_detail, "HipPouch",
			Vector3(side * 0.185, 0.025, -0.02), Vector3(0.0, 0.0, side * 10.0))

	# Pleated fabric coat-tails draping down from hips (left, right, and rear fold panel).
	var side_tail_mesh := ToonSculpt.cached("windy_sash_tail_side", func() -> ArrayMesh:
		return ToonSculpt.pleated_ribbon(0.15, 0.105, 0.36, 0.026, 2, 0.010, 0.012, 0.035, 0.82)
	)
	var back_tail_mesh := ToonSculpt.cached("windy_sash_tail_back", func() -> ArrayMesh:
		return ToonSculpt.pleated_ribbon(0.19, 0.135, 0.34, 0.026, 3, 0.012, 0.014, 0.045, 0.80)
	)
	_add_part(_hips, side_tail_mesh, white, "SashTailL", Vector3(-0.145, 0.025, 0.04), Vector3(72.0, -28.0, 0.0))
	_add_part(_hips, side_tail_mesh, white, "SashTailR", Vector3( 0.145, 0.025, 0.04), Vector3(72.0,  28.0, 0.0))
	_add_part(_hips, back_tail_mesh, teal, "SashTailBack", Vector3(0.0, 0.030, 0.12), Vector3(74.0, 0.0, 0.0))

	# Slim athletic legs with knee guards, wrapped calves, and detailed runner boots (total height = 0.90m).
	_left_leg = _build_leg(-0.115, deep_teal, white, white_detail, teal, teal_detail, yellow, dark, true)
	_right_leg = _build_leg(0.115, deep_teal, white, white_detail, teal, teal_detail, yellow, dark, false)
	_hips.add_child(_left_leg)
	_hips.add_child(_right_leg)

	# Upper torso.
	_torso = Node3D.new()
	_torso.name = "Torso"
	_torso.position = Vector3(0.0, 0.08, 0.0)
	_hips.add_child(_torso)

	# Contoured athletic V-tapered white tunic with subtle waist fabric creases.
	var tunic_mesh := ToonSculpt.cached("windy_chest_tunic", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.146, 0.108, 0.00,  0.00, 0.80],
			[0.168, 0.122, 0.13, -0.005, 0.96],
			[0.214, 0.152, 0.29, -0.01, 1.04],
			[0.194, 0.138, 0.42,  0.00, 1.02],
			[0.105, 0.090, 0.47,  0.00, 0.88],
		], 16, true, true, 0.028, 6.0, 0.0, 0.98)
	)
	_add_part(_torso, tunic_mesh, white, "ChestTunic")

	# Cropped aerodynamic teal wind vest cleanly proud of tunic with crisp trim hem!
	var vest_mesh := ToonSculpt.cached("windy_wind_vest", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.184, 0.138, 0.155, -0.004, 0.82],
			[0.204, 0.150, 0.205, -0.007, 0.96],
			[0.236, 0.170, 0.315, -0.012, 1.05],
			[0.214, 0.154, 0.425,  0.000, 1.02],
			[0.128, 0.108, 0.465,  0.000, 0.86],
		], 16, true, true, 0.0, 2.0, 0.0, 0.96)
	)
	_add_part(_torso, vest_mesh, teal, "WindVest")

	var vest_hem := ToonSculpt.cached("windy_vest_hem", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.186, 0.140, 0.148, -0.004, 0.84],
			[0.194, 0.146, 0.162, -0.004, 1.04],
			[0.186, 0.140, 0.176, -0.004, 0.88],
		], 16, true, true, 0.0, 2.0, 0.0, 0.42)
	)
	_add_part(_torso, vest_hem, deep_teal, "VestHem")

	# Clean angled front V-trim framing the layered yellow chest emblem & glowing wind-gem.
	var lapel_mesh := ToonSculpt.cached("windy_vest_lapel", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.036, 0.115, 0.024), 0.006, 0.95, 0.90, 0.94, 0.34)
	)
	for side: float in [-1.0, 1.0]:
		_add_part(_torso, lapel_mesh, deep_teal, "VestLapel",
			Vector3(side * 0.048, 0.382, -0.156), Vector3(-12.0, -side * 16.0, side * 24.0))

	var emblem_v := ToonSculpt.cached("windy_chest_emblem", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.165, 0.058, 0.042), 0.012, 1.0, 0.86, 0.98, 0.46)
	)
	var emblem_core := ToonSculpt.cached("windy_chest_gem", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.054, 0.040, 0.024), 0.006, 1.0, 0.76, 1.0, 0.26)
	)
	_add_part(_torso, emblem_v, yellow_detail, "ChestEmblem", Vector3(0.0, 0.325, -0.168))
	_add_part(_torso, emblem_core, glow, "ChestGem", Vector3(0.0, 0.325, -0.184))

	# Sleek back vest spine trim so her rear view in first-person combat reads crisp and detailed!
	var back_trim := ToonSculpt.cached("windy_back_trim", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.072, 0.24, 0.036), 0.010, 0.96, 0.88, 0.94, 0.42)
	)
	var back_chevron := ToonSculpt.cached("windy_back_chevron", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.155, 0.048, 0.032), 0.009, 1.0, 0.88, 0.98, 0.38)
	)
	_add_part(_torso, back_trim, deep_teal, "BackSpinePanel", Vector3(0.0, 0.31, 0.148))
	_add_part(_torso, back_chevron, yellow_detail, "BackChevron", Vector3(0.0, 0.24, 0.156))

	# Swept layered aerodynamic shoulder fins (white outer wing + teal inset stripe + yellow trim).
	var pauldron_mesh := ToonSculpt.cached("windy_shoulder_fin", func() -> ArrayMesh:
		var sections: Array = [
			[ 0.105, -0.068, -0.015, 0.020, 0.072, 0.026, 0.018, 0.88],
			[ 0.005, -0.095, -0.022, 0.028, 0.098, 0.032, 0.022, 1.04],
			[-0.105, -0.052, -0.012, 0.016, 0.056, 0.018, 0.012, 0.96],
		]
		return ToonSculpt.ridged_knife_blade(sections, 0.90)
	)
	var pauldron_stripe := ToonSculpt.cached("windy_shoulder_stripe", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.125, 0.024, 0.085), 0.006, 0.94, 0.86, 0.96, 0.35)
	)
	for side in [-1.0, 1.0]:
		var sfx := "L" if side < 0.0 else "R"
		var fin_rot := Vector3(-10.0, -side * 12.0, -side * 26.0)
		_add_part(_torso, pauldron_mesh, white, "ShoulderFin" + sfx, Vector3(side * 0.235, 0.405, 0.01), fin_rot)
		_add_part(_torso, pauldron_stripe, yellow_detail, "ShoulderTrim" + sfx,
			Vector3(side * 0.248, 0.422, 0.01), fin_rot)

	# --- LAYERED NECK SCARF WITH FOLDS + 4 ARTICULATED PLEATED TRAILING SCARF SEGMENTS ---
	var scarf_lower := ToonSculpt.cached("windy_scarf_lower", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.142, 0.140, 0.425,  0.00, 0.78],
			[0.184, 0.178, 0.462, -0.008, 1.02],
			[0.168, 0.162, 0.495,  0.00, 0.94],
		], 16, true, true, 0.045, 5.0, 0.4, 0.88)
	)
	var scarf_upper := ToonSculpt.cached("windy_scarf_upper", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.155, 0.152, 0.478,  0.00, 0.84],
			[0.174, 0.170, 0.512, -0.006, 1.06],
			[0.145, 0.142, 0.542,  0.00, 0.92],
		], 16, true, true, 0.050, 4.0, 1.2, 0.82)
	)
	var scarf_trim := ToonSculpt.cached("windy_scarf_trim", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.176, 0.172, 0.470, -0.006, 0.88],
			[0.186, 0.182, 0.486, -0.006, 1.08],
			[0.176, 0.172, 0.502, -0.006, 0.88],
		], 16, true, true, 0.025, 4.0, 0.5, 0.42)
	)
	_add_part(_torso, scarf_lower, deep_teal, "ScarfCollarBase")
	_add_part(_torso, scarf_upper, teal, "ScarfCollar")
	_add_part(_torso, scarf_trim, yellow_detail, "ScarfCollarTrim")

	# 4 articulated pleated fabric scarf tails!
	var scarf_parent: Node3D = _torso
	var seg_lengths := [0.28, 0.27, 0.25, 0.24]
	var seg_widths := [0.23, 0.21, 0.18, 0.14]
	for i in seg_lengths.size():
		var seg_node := Node3D.new()
		seg_node.name = "ScarfSeg%d" % i
		if i == 0:
			seg_node.position = Vector3(0.0, 0.475, 0.135)
		else:
			seg_node.position = Vector3(0.0, 0.0, seg_lengths[i - 1])
		scarf_parent.add_child(seg_node)
		var seg_mat := yellow if i == 3 else (white if i == 2 else teal)
		var seg_key := "windy_scarf_seg_%d" % i
		var seg_len: float = seg_lengths[i]
		var w0: float = seg_widths[i]
		var w1: float = w0 * (0.76 if i == 3 else 0.90)
		var split: float = 0.065 if i == 3 else 0.0
		var seg_thick: float = 0.028 - float(i) * 0.0022
		var seg_mesh := ToonSculpt.cached(seg_key, func() -> ArrayMesh:
			return ToonSculpt.pleated_ribbon(w0, w1, seg_len + 0.032, seg_thick, 2, 0.012, 0.010, split, 0.88)
		)
		_add_part(seg_node, seg_mesh, seg_mat, "ScarfCloth%d" % i)
		if i == 1:
			var band_mesh := ToonSculpt.cached("windy_scarf_stripe", func() -> ArrayMesh:
				return ToonSculpt.pleated_ribbon(0.204, 0.198, 0.044, 0.032, 2, 0.012, 0.005, 0.0, 0.34)
			)
			_add_part(seg_node, band_mesh, yellow_detail, "ScarfStripe", Vector3(0.0, 0.002, 0.205))
		_scarf_segs.append(seg_node)
		scarf_parent = seg_node

	# --- SCULPTED HEAD, EXPRESSIVE FACE, SWEPT HAIR BANGS, CLEAN OPEN HOOD & GOGGLES ---
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, 0.50, 0.0)
	_torso.add_child(_head)

	# Contoured anime-cartoon head with gentle jawline & chin taper.
	var head_mesh := ToonSculpt.cached("windy_head_mesh", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.068, 0.068, 0.000, -0.012, 0.80],
			[0.112, 0.116, 0.045, -0.018, 0.94],
			[0.142, 0.144, 0.110, -0.014, 1.02],
			[0.148, 0.148, 0.175, -0.008, 1.05],
			[0.132, 0.136, 0.235,  0.000, 1.00],
			[0.085, 0.090, 0.275,  0.006, 0.94],
		], 16, true, true, 0.02, 2.0, 0.0, 0.88)
	)
	_add_part(_head, head_mesh, skin, "HeadMesh")

	# Small cute sculpted nose tip & subtle confident smirk.
	var nose_mesh := ToonSculpt.cached("windy_nose", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.018, 0.020, 0.020), 0.006, 1.0, 0.72, 0.94, 0.0)
	)
	var mouth_mesh := ToonSculpt.cached("windy_mouth", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.036, 0.007, 0.010), 0.0025, 1.0, 0.85, 0.88, 0.16)
	)
	_add_part(_head, nose_mesh, skin, "Nose", Vector3(0.0, 0.104, -0.144), Vector3(12.0, 0.0, 0.0))
	_add_part(_head, mouth_mesh, dark_detail, "Mouth", Vector3(0.004, 0.068, -0.136), Vector3(0.0, 0.0, 8.0))

	# Expressive cartoon eyes: white sclera, slanted upper lash, glowing cyan iris, dark pupil, bright glint + brows!
	var sclera_mesh := ToonSculpt.cached("windy_eye_sclera", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.056, 0.042, 0.022), 0.008, 1.0, 0.90, 1.02, 0.28)
	)
	var lash_mesh := ToonSculpt.cached("windy_eye_lash", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.066, 0.015, 0.024), 0.004, 1.0, 0.90, 0.90, 0.26)
	)
	var iris_mesh := ToonSculpt.cached("windy_eye_iris", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.032, 0.032, 0.018), 0.006, 1.0, 0.88, 1.0, 0.22)
	)
	var pupil_mesh := ToonSculpt.cached("windy_eye_pupil", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.016, 0.018, 0.014), 0.004, 1.0, 0.85, 1.0, 0.0)
	)
	var glint_mesh := ToonSculpt.cached("windy_eye_glint", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.010, 0.010, 0.010), 0.002, 1.0, 0.85, 1.0, 0.0)
	)
	var brow_mesh := ToonSculpt.cached("windy_eyebrow", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.060, 0.013, 0.016), 0.004, 1.0, 0.88, 0.92, 0.24)
	)
	for side: float in [-1.0, 1.0]:
		var sfx := "L" if side < 0.0 else "R"
		var yaw: float = -side * 16.0
		var roll: float = -side * 8.0
		_add_part(_head, sclera_mesh, white_detail, "EyeSclera" + sfx,
			Vector3(side * 0.056, 0.132, -0.142), Vector3(0.0, yaw, roll))
		_add_part(_head, lash_mesh, dark_detail, "EyeLash" + sfx,
			Vector3(side * 0.058, 0.153, -0.145), Vector3(0.0, yaw, roll * 1.4))
		_add_part(_head, iris_mesh, glow, "Iris" + sfx,
			Vector3(side * 0.054, 0.131, -0.149), Vector3(0.0, yaw, roll))
		_add_part(_head, pupil_mesh, dark_detail, "Pupil" + sfx,
			Vector3(side * 0.052, 0.131, -0.155), Vector3(0.0, yaw, 0.0))
		_add_part(_head, glint_mesh, glint_mat, "Glint" + sfx,
			Vector3(side * 0.048, 0.139, -0.159))
		_add_part(_head, brow_mesh, hair_mat, "Eyebrow" + sfx,
			Vector3(side * 0.058, 0.174, -0.144), Vector3(0.0, yaw, -side * 12.0))

	# Swept stylized dark-teal hair bangs framing the forehead & cheeks under the hood!
	var bang_center := ToonSculpt.cached("windy_hair_bang_c", func() -> ArrayMesh:
		return ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3( 0.010, 0.220, -0.115),
				Vector3(-0.018, 0.195, -0.148),
				Vector3(-0.042, 0.162, -0.156),
				Vector3(-0.055, 0.138, -0.148),
			]),
			PackedFloat32Array([0.036, 0.032, 0.022, 0.006]),
			PackedFloat32Array([0.84, 1.00, 1.06, 0.94]),
			7, Vector2(1.15, 0.62), true, true, 0.42
		)
	)
	_add_part(_head, bang_center, hair_mat, "HairBangCenter")
	for side in [-1.0, 1.0]:
		var side_key := "windy_hair_lock_%s" % ("l" if side < 0.0 else "r")
		var side_lock := ToonSculpt.cached(side_key, func() -> ArrayMesh:
			return ToonSculpt.curved_tube_shaded(
				PackedVector3Array([
					Vector3(side * 0.095, 0.215, -0.088),
					Vector3(side * 0.132, 0.165, -0.110),
					Vector3(side * 0.138, 0.100, -0.106),
					Vector3(side * 0.122, 0.048, -0.092),
				]),
				PackedFloat32Array([0.034, 0.032, 0.024, 0.007]),
				PackedFloat32Array([0.82, 0.98, 1.04, 0.90]),
				7, Vector2(0.85, 1.15), true, true, 0.44
			)
		)
		_add_part(_head, side_lock, hair_mat, "HairSideLock")

	# Clean smooth sculpted open-front white aerodynamic wind-hood (zero rear pinch or cross!).
	var hood_mesh := ToonSculpt.cached("windy_sculpted_hood", func() -> ArrayMesh:
		return ToonSculpt.sculpted_hood(0.95)
	)
	_add_part(_head, hood_mesh, white, "SweptHood")

	# Sleek aerodynamic teal fin stripe along top crown of the hood (never intersects side straps!).
	var hood_stripe := ToonSculpt.cached("windy_hood_stripe", func() -> ArrayMesh:
		return ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(0.0, 0.300, -0.02),
				Vector3(0.0, 0.342,  0.07),
				Vector3(0.0, 0.312,  0.17),
				Vector3(0.0, 0.238,  0.28),
				Vector3(0.0, 0.148,  0.37),
			]),
			PackedFloat32Array([0.024, 0.028, 0.024, 0.016, 0.006]),
			PackedFloat32Array([0.92, 1.06, 1.04, 0.98, 0.90]),
			8, Vector2(1.15, 0.48), true, true, 0.34
		)
	)
	_add_part(_head, hood_stripe, teal_detail, "HoodCrestStripe")

	# Detailed forehead wind goggles seated high on the hood brow with neat temple mounts!
	var goggle_frame := ToonSculpt.cached("windy_goggle_frame", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.240, 0.060, 0.070), 0.016, 0.94, 0.96, 0.90, 0.55)
	)
	var goggle_lens := ToonSculpt.cached("windy_goggle_lens", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.086, 0.042, 0.032), 0.010, 1.0, 0.88, 1.04, 0.34)
	)
	var goggle_shine := ToonSculpt.cached("windy_goggle_shine", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.026, 0.011, 0.010), 0.003, 1.0, 0.85, 1.0, 0.0)
	)
	var goggle_tab := ToonSculpt.cached("windy_goggle_tab", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.024, 0.038, 0.075), 0.006, 0.92, 0.92, 0.88, 0.32)
	)
	_add_part(_head, goggle_frame, teal, "GoggleFrame", Vector3(0.0, 0.232, -0.106), Vector3(-22.0, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:
		var sfx := "L" if side < 0.0 else "R"
		_add_part(_head, goggle_lens, yellow_detail, "GoggleLens" + sfx,
			Vector3(side * 0.058, 0.232, -0.132), Vector3(-22.0, -side * 12.0, 0.0))
		_add_part(_head, goggle_shine, glint_mat, "GoggleShine" + sfx,
			Vector3(side * 0.050, 0.240, -0.145), Vector3(-22.0, -side * 12.0, -24.0))
		_add_part(_head, goggle_tab, dark_detail, "GoggleMount" + sfx,
			Vector3(side * 0.142, 0.218, -0.055), Vector3(-16.0, -side * 18.0, 0.0))

	# Swept twin sculpted teal-and-yellow wind-crest plumes streaming off the hood.
	_hair_crest = Node3D.new()
	_hair_crest.name = "HairCrest"
	_hair_crest.position = Vector3(0.0, 0.21, 0.11)
	_head.add_child(_hair_crest)
	for side in [-1.0, 1.0]:
		var plume_key := "windy_crest_plume_%s" % ("l" if side < 0.0 else "r")
		var plume_mesh := ToonSculpt.cached(plume_key, func() -> ArrayMesh:
			return ToonSculpt.curved_tube_shaded(
				PackedVector3Array([
					Vector3(side * 0.065,  0.012, 0.00),
					Vector3(side * 0.130,  0.036, 0.11),
					Vector3(side * 0.152, -0.008, 0.24),
					Vector3(side * 0.132, -0.072, 0.34),
					Vector3(side * 0.105, -0.115, 0.40),
				]),
				PackedFloat32Array([0.048, 0.044, 0.032, 0.018, 0.005]),
				PackedFloat32Array([0.82, 0.98, 1.06, 1.02, 0.90]),
				10, Vector2(0.68, 1.25), true, true, 0.72
			)
		)
		_add_part(_hair_crest, plume_mesh, teal if side < 0.0 else yellow, "CrestPlume")

	# Arms + detailed gloves + floating throwing blades (one in each hand).
	_left_arm = _build_arm(-0.235, white, teal, teal_detail, yellow, dark_detail, glow, true)
	_right_arm = _build_arm(0.235, white, teal, teal_detail, yellow, dark_detail, glow, false)
	_torso.add_child(_left_arm)
	_torso.add_child(_right_arm)


func _build_leg(
	x_offset: float,
	pants_mat: Material,
	wrap_mat: Material,
	white_detail: Material,
	boot_mat: Material,
	teal_detail: Material,
	wing_mat: Material,
	sole_mat: Material,
	is_left: bool
) -> Node3D:
	var hip := Node3D.new()
	hip.name = "LeftLeg" if is_left else "RightLeg"
	hip.position = Vector3(x_offset, -0.02, 0.0)
	var side := -1.0 if is_left else 1.0

	# Contoured athletic upper thigh.
	var thigh_mesh := ToonSculpt.cached("windy_thigh", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.062, 0.064, -0.44,  0.00, 0.80],
			[0.074, 0.078, -0.28, -0.006, 0.96],
			[0.086, 0.090, -0.12, -0.004, 1.04],
			[0.088, 0.088,  0.00,  0.00, 0.92],
		], 12, true, true, 0.02, 2.0, 0.0, 0.94)
	)
	_add_part(hip, thigh_mesh, pants_mat, "Thigh")

	# Side teal athletic stripe along outer thigh.
	var thigh_stripe := ToonSculpt.cached("windy_thigh_stripe", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.022, 0.30, 0.036), 0.006, 0.92, 0.92, 0.98, 0.34)
	)
	_add_part(hip, thigh_stripe, teal_detail, "ThighStripe", Vector3(side * 0.072, -0.21, 0.0))

	# Layered white knee guard pad + dark knee strap!
	var knee_pad := ToonSculpt.cached("windy_knee_pad", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.090, 0.088, 0.048), 0.016, 0.92, 0.84, 0.98, 0.48)
	)
	_add_part(hip, knee_pad, white_detail, "KneePad", Vector3(0.0, -0.41, -0.062))

	var shin := Node3D.new()
	shin.name = "Shin"
	shin.position = Vector3(0.0, -0.44, 0.0)
	hip.add_child(shin)

	# Contoured athletic calf with helical wrapped white leg-wraps!
	var shin_wrap := ToonSculpt.cached("windy_shin_wrap", func() -> ArrayMesh:
		return ToonSculpt.helical_wrap(-0.34, 0.0, 0.054, 0.064, 4.5, 0.0042, 12, 5, Vector2(0.96, 1.06), 0.72)
	)
	_add_part(shin, shin_wrap, wrap_mat, "ShinWrap")

	# Detailed runner boot (sole reaches y = -0.44 relative to shin => world y = 0.0!).
	var boot_upper := ToonSculpt.cached("windy_boot_upper", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.118, 0.104, 0.242), 0.028, 0.94, 0.88, 0.94, 0.92)
	)
	var boot_collar := ToonSculpt.cached("windy_boot_collar", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.058, 0.068, -0.355, -0.01, 0.86],
			[0.068, 0.078, -0.330, -0.01, 1.06],
			[0.060, 0.070, -0.310, -0.01, 0.90],
		], 12, true, true, 0.0, 2.0, 0.0, 0.48)
	)
	var boot_toecap := ToonSculpt.cached("windy_boot_toecap", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.106, 0.056, 0.088), 0.018, 1.0, 0.82, 1.02, 0.45)
	)
	var boot_lace := ToonSculpt.cached("windy_boot_lace", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.084, 0.020, 0.026), 0.005, 1.0, 0.90, 1.0, 0.30)
	)
	var boot_sole := ToonSculpt.cached("windy_boot_sole", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.124, 0.040, 0.256), 0.012, 0.98, 0.94, 0.86, 0.72)
	)
	_add_part(shin, boot_upper, boot_mat, "Boot", Vector3(0.0, -0.388, -0.04))
	_add_part(shin, boot_collar, wing_mat, "BootCollar")
	_add_part(shin, boot_toecap, white_detail, "BootToeCap", Vector3(0.0, -0.398, -0.128))
	_add_part(shin, boot_lace, white_detail, "BootStrap1", Vector3(0.0, -0.350, -0.088), Vector3(24.0, 0.0, 0.0))
	_add_part(shin, boot_lace, white_detail, "BootStrap2", Vector3(0.0, -0.372, -0.114), Vector3(24.0, 0.0, 0.0))
	_add_part(shin, boot_sole, sole_mat, "BootSole", Vector3(0.0, -0.420, -0.04))

	# Sculpted aerodynamic yellow ankle speed-wing on outer side of each boot.
	var wing_mesh := ToonSculpt.cached("windy_boot_wing", func() -> ArrayMesh:
		var sections: Array = [
			[ 0.135, -0.014, -0.002, 0.008, 0.018, 0.011, 0.007, 0.90],
			[ 0.045, -0.056, -0.012, 0.010, 0.024, 0.014, 0.009, 1.06],
			[-0.045, -0.026, -0.004, 0.008, 0.018, 0.010, 0.006, 0.96],
		]
		return ToonSculpt.ridged_knife_blade(sections, 0.65)
	)
	_add_part(shin, wing_mesh, wing_mat, "BootWing",
		Vector3(side * 0.070, -0.34, 0.02), Vector3(22.0, side * -18.0, 90.0))

	if is_left:
		_left_shin = shin
	else:
		_right_shin = shin
	return hip


func _build_arm(
	x_offset: float,
	sleeve_mat: Material,
	wrap_mat: Material,
	teal_detail: Material,
	accent_mat: Material,
	dark_detail: Material,
	glow_mat: Material,
	is_left: bool
) -> Node3D:
	var shoulder := Node3D.new()
	shoulder.name = "LeftArm" if is_left else "RightArm"
	shoulder.position = Vector3(x_offset, 0.37, 0.0)
	var side := -1.0 if is_left else 1.0

	# Contoured athletic sleeve with slight elbow crease fold.
	var upper_arm := ToonSculpt.cached("windy_upper_arm", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.048, 0.048, -0.28, 0.0, 0.80],
			[0.058, 0.058, -0.15, 0.0, 1.00],
			[0.064, 0.062, -0.04, 0.0, 1.04],
			[0.060, 0.058,  0.00, 0.0, 0.90],
		], 12, true, true, 0.025, 3.0, 0.0, 0.92)
	)
	_add_part(shoulder, upper_arm, sleeve_mat, "UpperArm")

	var forearm := Node3D.new()
	forearm.name = "Forearm"
	forearm.position = Vector3(0.0, -0.28, 0.0)
	shoulder.add_child(forearm)

	# Helical wrapped teal forearm wind-wrap!
	var forearm_wrap := ToonSculpt.cached("windy_forearm_wrap", func() -> ArrayMesh:
		return ToonSculpt.helical_wrap(-0.255, 0.0, 0.044, 0.052, 4.0, 0.0038, 12, 5, Vector2.ONE, 0.72)
	)
	_add_part(forearm, forearm_wrap, wrap_mat, "ForearmMesh")

	# Flared layered yellow wrist cuff with dark inner trim.
	var cuff_mesh := ToonSculpt.cached("windy_wrist_cuff", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.052, 0.052, -0.232, 0.0, 0.84],
			[0.064, 0.064, -0.192, 0.0, 1.08],
			[0.058, 0.058, -0.158, 0.0, 0.98],
			[0.048, 0.048, -0.142, 0.0, 0.82],
		], 12, true, true, 0.0, 2.0, 0.0, 0.52)
	)
	_add_part(forearm, cuff_mesh, accent_mat, "Cuff")

	# Detailed agile fingerless glove (sculpted palm, curled finger pad, thumb, knuckle guard + glow accent).
	var palm_mesh := ToonSculpt.cached("windy_glove_palm", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.078, 0.088, 0.082), 0.020, 0.96, 0.90, 0.96, 0.82)
	)
	var thumb_mesh := ToonSculpt.cached("windy_glove_thumb", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.032, 0.048, 0.046), 0.010, 0.94, 0.84, 0.98, 0.45)
	)
	var knuckle_pad := ToonSculpt.cached("windy_glove_knuckle", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.074, 0.036, 0.042), 0.008, 1.0, 0.88, 0.90, 0.36)
	)
	var glove_gem := ToonSculpt.cached("windy_glove_gem", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.026, 0.018, 0.014), 0.004, 1.0, 0.80, 1.0, 0.22)
	)
	_add_part(forearm, palm_mesh, sleeve_mat, "Glove", Vector3(0.0, -0.288, -0.012))
	_add_part(forearm, thumb_mesh, teal_detail, "GloveThumb",
		Vector3(-side * 0.042, -0.278, -0.032), Vector3(16.0, side * 18.0, 0.0))
	_add_part(forearm, knuckle_pad, dark_detail, "GloveKnuckle", Vector3(0.0, -0.296, -0.042))
	_add_part(forearm, glove_gem, glow_mat, "GloveAccent", Vector3(0.0, -0.266, -0.048))

	# Floating razor throwing-knife blade orbiting/held near the hand!
	var blade_holder := Node3D.new()
	blade_holder.name = "BladeHolder"
	blade_holder.position = Vector3(-0.045 if is_left else 0.045, -0.32, -0.08)
	forearm.add_child(blade_holder)

	var blade := WeaponBuilder.build_windy_blade(_toon_materials, _meshes, 1.0)
	blade.scale = Vector3.ONE * 1.15
	blade_holder.add_child(blade)

	if is_left:
		_left_forearm = forearm
		_left_blade = blade_holder
	else:
		_right_forearm = forearm
		_right_blade = blade_holder
	return shoulder


func _apply_pose(delta: float) -> void:
	_act(delta)
	var run_ratio := clampf(_speed / 11.0, 0.0, 1.35)
	# Flowing trailing scarf physics wave (positive X rotation drapes +Z downward).
	var wind_speed := 3.8 + run_ratio * 10.0
	var base_drape := lerpf(0.95, 0.36, clampf(run_ratio, 0.0, 1.0)) - (0.18 if not _on_floor else 0.0)
	for i in _scarf_segs.size():
		var seg := _scarf_segs[i]
		var wave_x := sin(_idle_time * wind_speed - float(i) * 0.95) * (0.08 + 0.12 * run_ratio)
		var wave_y := cos(_idle_time * (wind_speed * 0.7) - float(i) * 0.8) * (0.10 + 0.14 * run_ratio)
		var seg_drape := base_drape if i == 0 else lerpf(0.16, 0.04, clampf(run_ratio, 0.0, 1.0))
		seg.rotation.x = seg_drape + wave_x
		seg.rotation.y = wave_y

	_hair_crest.rotation.x = sin(_idle_time * (wind_speed * 0.8)) * 0.07 + 0.10 * run_ratio


## Never stands still: light on her toes, one foot ahead, the knives low and wide.
func _make_moves() -> void:
	_heft = 62.0
	_pace = 4.6
	_life = 1.5
	_right_weapon = _right_blade
	_left_weapon = _left_blade
	_right_seat = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	_left_seat = _right_seat
	_palm = Vector3(0.0, 0.0, -0.03)
	_whole.append_array([&"crouch", &"wall"])
	var s := change(rest(), {
		HIPS: Vector3(0.0, -0.075, 0.0), HIPS_TURN: Vector3(-0.08, -0.34, 0.0), TORSO: Vector3(-0.14, 0.20, 0.03), HEAD: Vector3(0.18, 0.14, 0.0),
		L: Vector3(-0.24, 0.14, -0.38), L_BLADE: Vector3(0.45, 0.40, -0.80), L_EDGE: Vector3(-0.3, -1.0, -0.4),
		R: Vector3(0.38, 0.02, -0.14), R_BLADE: Vector3(-0.05, -0.18, -0.98), R_EDGE: Vector3(0.4, -1.0, 0.2),
		FOOT_L: Vector3(-0.13, 0.0, -0.22), FOOT_R: Vector3(0.16, 0.0, 0.24), MISC: Vector3(0.0, 0.0, -0.45),
	})
	_stance = s
	_run = change(rest(), {
		HIPS: Vector3(0.0, -0.06, 0.0), HIPS_TURN: Vector3(-0.24, 0.0, 0.0), TORSO: Vector3(-0.26, 0.0, 0.0), HEAD: Vector3(0.42, 0.0, 0.0),
		R: Vector3(0.33, 0.10, -0.10), L: Vector3(-0.33, 0.10, -0.10), R_BLADE: Vector3(0.35, 0.25, -0.90), L_BLADE: Vector3(-0.35, 0.25, -0.90),
		R_ELBOW: Vector3(0.6, -0.2, 0.9), L_ELBOW: Vector3(-0.6, -0.2, 0.9),
	})
	_air = change(s, {
		HIPS: Vector3(0.0, 0.03, 0.0), HIPS_TURN: Vector3(-0.22, -0.12, 0.0), TORSO: Vector3(-0.10, 0.10, 0.0), HEAD: Vector3(0.28, 0.0, 0.0),
		R: Vector3(0.50, 0.30, -0.06), R_BLADE: Vector3(0.80, 0.20, -0.56), L: Vector3(-0.50, 0.36, -0.10), L_BLADE: Vector3(-0.80, 0.30, -0.52),
		FOOT_L: Vector3(-0.12, 0.46, -0.24), FOOT_R: Vector3(0.13, 0.14, 0.30), MISC: Vector3(0.0, -0.4, -1.1),
	})
	# A cut from the shoulder; the other knife covers the face and is already on its way back.
	var step := change(s, {HIPS: Vector3(0.0, -0.13, -0.16), FOOT_R: Vector3(0.14, 0.0, -0.46), FOOT_L: Vector3(-0.14, 0.0, 0.24), L: Vector3(-0.36, 0.16, 0.04), L_BLADE: Vector3(-0.6, 0.3, -0.7), MISC: Vector3(0.0, -0.8, 0.0)})
	_moves[&"right"] = [
		[0.0, null, SMOOTH],
		[0.025, change(s, {HIPS_TURN: Vector3(-0.08, -0.50, 0.0), TORSO: Vector3(-0.02, -0.55, 0.0), R: Vector3(0.44, 0.40, 0.0), R_BLADE: Vector3(0.50, 0.70, 0.45), R_EDGE: Vector3(0.4, 0.3, -0.8)}), SETTLE],
		[QUICK_IMPACT, change(step, {HIPS_TURN: Vector3(-0.14, 0.20, 0.0), TORSO: Vector3(-0.24, 0.20, 0.0), R: Vector3(0.08, 0.28, -0.52), R_BLADE: Vector3(0.10, 0.14, -0.98), R_EDGE: Vector3(-0.9, -0.4, 0.0)}), EVEN],
		[0.115, change(step, {HIPS_TURN: Vector3(-0.16, 0.44, 0.0), TORSO: Vector3(-0.28, 0.66, 0.10), R: Vector3(-0.30, 0.10, -0.34), R_BLADE: Vector3(-0.92, -0.20, -0.30), R_EDGE: Vector3(-0.2, -0.4, 0.9)}), EVEN],
		[0.17, change(step, {HIPS_TURN: Vector3(-0.14, 0.50, 0.0), TORSO: Vector3(-0.24, 0.76, 0.12), R: Vector3(-0.32, 0.08, -0.26), R_BLADE: Vector3(-0.90, -0.24, 0.30), R_EDGE: Vector3(0.3, -0.4, 0.9)}), SETTLE],
		[QUICK_DURATION, null, SMOOTH],
	]
	# The second one comes from below, out of the turn of the first.
	var up := change(s, {HIPS: Vector3(0.0, -0.10, -0.12), FOOT_L: Vector3(-0.13, 0.0, -0.46), FOOT_R: Vector3(0.16, 0.0, 0.26), R: Vector3(0.42, 0.06, 0.06), R_BLADE: Vector3(0.5, -0.2, -0.8)})
	_moves[&"left"] = [
		[0.0, null, SMOOTH],
		[0.025, change(s, {HIPS: Vector3(0.0, -0.17, 0.0), HIPS_TURN: Vector3(-0.12, 0.24, 0.0), TORSO: Vector3(-0.28, 0.50, 0.0), L: Vector3(-0.44, -0.06, -0.02), L_BLADE: Vector3(-0.55, -0.62, 0.45), L_EDGE: Vector3(-0.2, -0.5, -0.8)}), SETTLE],
		[QUICK_IMPACT, change(up, {HIPS_TURN: Vector3(-0.10, -0.24, 0.0), TORSO: Vector3(-0.08, -0.16, 0.0), L: Vector3(-0.06, 0.24, -0.53), L_BLADE: Vector3(-0.10, 0.10, -0.98), L_EDGE: Vector3(0.7, 0.7, 0.0)}), EVEN],
		[0.115, change(up, {HIPS: Vector3(0.0, 0.0, -0.14), HIPS_TURN: Vector3(-0.04, -0.46, 0.0), TORSO: Vector3(0.10, -0.60, -0.12), L: Vector3(0.24, 0.56, -0.34), L_BLADE: Vector3(0.66, 0.72, -0.20), L_EDGE: Vector3(0.3, 0.3, 0.9), MISC: Vector3(0.0, -0.7, -0.7)}), EVEN],
		[0.17, change(up, {HIPS: Vector3(0.0, 0.0, -0.12), HIPS_TURN: Vector3(-0.04, -0.50, 0.0), TORSO: Vector3(0.12, -0.68, -0.12), L: Vector3(0.22, 0.62, -0.28), L_BLADE: Vector3(0.60, 0.74, 0.30), L_EDGE: Vector3(0.0, 0.3, 0.9), MISC: Vector3(0.0, -0.6, -0.6)}), SETTLE],
		[QUICK_DURATION, null, SMOOTH],
	]
	# Leaps in with both knives over her head, crosses them and lands low.
	var cross := change(s, {HIPS: Vector3(0.0, -0.24, -0.20), HIPS_TURN: Vector3(-0.20, 0.0, 0.0), HEAD: Vector3(0.34, 0.0, 0.0), FOOT_L: Vector3(-0.16, 0.0, -0.52), FOOT_R: Vector3(0.18, 0.0, 0.30), MISC: Vector3(0.0, 0.0, -0.9)})
	_moves[&"heavy"] = [
		[0.0, null, SMOOTH],
		[0.07, change(s, {HIPS: Vector3(0.0, -0.22, 0.02), TORSO: Vector3(-0.36, 0.0, 0.0), HEAD: Vector3(0.40, 0.0, 0.0), R: Vector3(0.42, 0.0, 0.10), L: Vector3(-0.42, 0.0, 0.10), R_BLADE: Vector3(0.5, -0.5, 0.7), L_BLADE: Vector3(-0.5, -0.5, 0.7)}), SETTLE],
		[0.17, change(s, {HIPS: Vector3(0.0, 0.10, -0.08), HIPS_TURN: Vector3(-0.02, 0.0, 0.0), TORSO: Vector3(0.26, 0.0, 0.0), HEAD: Vector3(-0.10, 0.0, 0.0), R: Vector3(0.40, 0.72, -0.02), L: Vector3(-0.40, 0.72, -0.02), R_BLADE: Vector3(0.55, 0.70, 0.45), L_BLADE: Vector3(-0.55, 0.70, 0.45),
			R_EDGE: Vector3(0.0, 0.5, -0.8), L_EDGE: Vector3(0.0, 0.5, -0.8), FOOT_L: Vector3(-0.13, 0.30, -0.30), FOOT_R: Vector3(0.14, 0.10, 0.26), MISC: Vector3(0.0, -0.3, -1.0)}), SMOOTH],
		[HEAVY_IMPACT, change(cross, {TORSO: Vector3(-0.30, 0.0, 0.0), R: Vector3(0.10, 0.30, -0.50), L: Vector3(-0.10, 0.24, -0.50), R_BLADE: Vector3(-0.25, 0.15, -0.95), L_BLADE: Vector3(0.25, 0.10, -0.95), R_EDGE: Vector3(-0.8, -0.6, 0.0), L_EDGE: Vector3(0.8, -0.6, 0.0)}), FAST],
		[0.30, change(cross, {TORSO: Vector3(-0.50, 0.0, 0.0), R: Vector3(-0.22, 0.02, -0.38), L: Vector3(0.22, -0.02, -0.40), R_BLADE: Vector3(-0.78, -0.55, -0.30), L_BLADE: Vector3(0.78, -0.55, -0.30), R_EDGE: Vector3(-0.5, -0.5, 0.7), L_EDGE: Vector3(0.5, -0.5, 0.7)}), EVEN],
		[0.46, change(cross, {TORSO: Vector3(-0.52, 0.0, 0.0), R: Vector3(-0.24, 0.0, -0.34), L: Vector3(0.24, -0.04, -0.36), R_BLADE: Vector3(-0.80, -0.55, -0.10), L_BLADE: Vector3(0.80, -0.55, -0.10), R_EDGE: Vector3(-0.3, -0.5, 0.8), L_EDGE: Vector3(0.3, -0.5, 0.8)}), SETTLE],
		[0.64, change(s, {HIPS: Vector3(0.0, -0.06, -0.06), TORSO: Vector3(-0.06, 0.0, 0.0), R: Vector3(0.46, 0.10, -0.10), L: Vector3(-0.46, 0.14, -0.14), R_BLADE: Vector3(0.7, -0.3, -0.6), L_BLADE: Vector3(-0.7, -0.2, -0.6)}), SMOOTH],
		[HEAVY_DURATION, null, SMOOTH],
	]
	# A sprinter in the blocks: fingers on the ground, then the whole body shoots out.
	var blocks := change(s, {HIPS: Vector3(0.0, -0.32, 0.10), HIPS_TURN: Vector3(-0.70, 0.0, 0.0), TORSO: Vector3(-0.50, 0.0, 0.0), HEAD: Vector3(0.80, 0.0, 0.0), R: Vector3(0.26, -0.02, -0.50), L: Vector3(-0.26, -0.02, -0.50),
			R_BLADE: Vector3(0.8, 0.1, -0.5), L_BLADE: Vector3(-0.8, 0.1, -0.5), FOOT_L: Vector3(-0.12, 0.0, -0.16), FOOT_R: Vector3(0.12, 0.0, 0.50), MISC: Vector3(0.0, 0.0, -1.0)})
	_moves[&"crouch"] = [
		[0.0, null, SMOOTH],
		[0.12, blocks, SETTLE],
		[0.20, change(blocks, {HIPS: Vector3(0.0, -0.28, 0.06), HIPS_TURN: Vector3(-0.84, 0.0, 0.0)}), SMOOTH],
		[0.27, change(_run, {HIPS: Vector3(0.0, -0.12, -0.16), HIPS_TURN: Vector3(-0.55, 0.0, 0.0), TORSO: Vector3(-0.40, 0.0, 0.0), HEAD: Vector3(0.75, 0.0, 0.0), R: Vector3(0.40, 0.12, 0.26), L: Vector3(-0.40, 0.12, 0.26), R_BLADE: Vector3(0.4, 0.0, 0.9), L_BLADE: Vector3(-0.4, 0.0, 0.9), FOOT_L: Vector3(-0.12, 0.30, -0.30), FOOT_R: Vector3(0.12, 0.04, 0.60), MISC: Vector3(0.0, 0.0, -1.2)}), FAST],
		[0.40, null, SMOOTH],
	]
	var wall := change(_air, {HIPS: Vector3(0.0, -0.08, 0.08), HIPS_TURN: Vector3(0.10, 0.0, 0.0), TORSO: Vector3(-0.16, 0.0, 0.0), HEAD: Vector3(0.30, 0.0, 0.0), R: Vector3(0.24, 0.62, -0.42), L: Vector3(-0.24, 0.62, -0.42), R_BLADE: Vector3(0.7, 0.7, 0.0), L_BLADE: Vector3(-0.7, 0.7, 0.0),
			FOOT_L: Vector3(-0.14, 0.52, -0.36), FOOT_R: Vector3(0.14, 0.24, -0.34), MISC: Vector3(0.0, 0.8, 0.7)})
	_moves[&"wall"] = [
		[0.0, null, SMOOTH],
		[0.05, wall, SETTLE],
		[0.15, change(wall, {HIPS: Vector3(0.0, -0.18, 0.02), TORSO: Vector3(-0.34, 0.0, 0.0)}), SMOOTH],
		[0.21, change(_air, {HIPS: Vector3(0.0, 0.12, 0.10), HIPS_TURN: Vector3(-0.10, 0.0, 0.0), TORSO: Vector3(0.14, 0.0, 0.0), R: Vector3(0.46, 0.10, 0.10), L: Vector3(-0.46, 0.10, 0.10), FOOT_L: Vector3(-0.12, 0.10, -0.10), FOOT_R: Vector3(0.12, 0.0, 0.04), MISC: Vector3(0.0, -1.0, -1.0)}), FAST],
		[0.30, null, SMOOTH],
	]
	# Winds the air up around one arm and throws it from the hip.
	_moves[&"cast"] = [
		[0.0, null, SMOOTH],
		[0.07, change(s, {HIPS: Vector3(0.0, -0.14, 0.06), HIPS_TURN: Vector3(-0.06, -0.60, 0.0), TORSO: Vector3(-0.04, -0.50, 0.0), HEAD: Vector3(0.10, 0.90, 0.0), R: Vector3(0.46, 0.20, 0.10), R_BLADE: Vector3(0.6, 0.3, 0.7), L: Vector3(0.02, 0.30, -0.42), L_BLADE: Vector3(0.9, 0.3, -0.2)}), FLOW],
		[0.14, change(s, {HIPS: Vector3(0.0, -0.18, 0.02), HIPS_TURN: Vector3(-0.10, -0.40, 0.0), TORSO: Vector3(-0.22, -0.40, 0.0), HEAD: Vector3(0.24, 0.74, 0.0), R: Vector3(0.42, -0.10, 0.02), R_BLADE: Vector3(0.5, -0.8, 0.2), L: Vector3(-0.10, 0.20, -0.46)}), FLOW],
		[0.22, change(step, {HIPS: Vector3(0.0, -0.14, -0.18), HIPS_TURN: Vector3(-0.16, 0.30, 0.0), TORSO: Vector3(-0.20, 0.42, 0.06), HEAD: Vector3(0.24, -0.60, 0.0), R: Vector3(0.06, 0.40, -0.54), R_BLADE: Vector3(-0.1, 0.8, -0.6), L: Vector3(-0.44, 0.10, 0.14), L_BLADE: Vector3(-0.6, 0.0, 0.8)}), FLOW],
		[0.32, change(step, {HIPS: Vector3(0.0, -0.12, -0.16), HIPS_TURN: Vector3(-0.12, 0.38, 0.0), TORSO: Vector3(-0.10, 0.52, 0.08), HEAD: Vector3(0.16, -0.70, 0.0), R: Vector3(0.0, 0.56, -0.48), R_BLADE: Vector3(-0.4, 0.9, -0.1), L: Vector3(-0.44, 0.08, 0.16), L_BLADE: Vector3(-0.6, 0.0, 0.8)}), FLOW],
		[0.50, null, SMOOTH],
	]
	# A whole pirouette on one foot gathers the storm, both arms let it go.
	var whirl := change(s, {HIPS: Vector3(0.0, -0.02, 0.0), HIPS_TURN: Vector3(0.0, 0.0, 0.0), TORSO: Vector3(0.10, -0.30, 0.0), HEAD: Vector3(-0.10, 0.0, 0.0), R: Vector3(0.46, 0.62, -0.10), L: Vector3(-0.46, 0.50, -0.10), R_BLADE: Vector3(0.6, 0.8, 0.0), L_BLADE: Vector3(-0.7, 0.7, 0.0),
			FOOT_L: Vector3(-0.04, 0.0, 0.0), FOOT_R: Vector3(0.18, 0.26, 0.06), MISC: Vector3(0.0, -0.9, -0.8)})
	_moves[&"cast_big"] = [
		[0.0, null, SMOOTH],
		[0.08, change(s, {HIPS: Vector3(0.0, -0.20, 0.0), HIPS_TURN: Vector3(-0.10, -0.60, 0.0), TORSO: Vector3(-0.20, -0.60, 0.0), R: Vector3(0.36, -0.04, 0.10), L: Vector3(0.10, 0.02, -0.40)}), SMOOTH],
		[0.17, turned(change(whirl, {HIPS: Vector3(0.0, -0.08, 0.0)}), 1.2), EVEN],
		[0.25, turned(whirl, 3.2), EVEN],
		[0.34, turned(whirl, 5.2), EVEN],
		[0.39, change(whirl, {TORSO: Vector3(0.26, 0.0, 0.0), HIPS_TURN: Vector3(0.0, TAU, 0.0), R: Vector3(0.26, 0.86, 0.02), L: Vector3(-0.26, 0.86, 0.02), R_BLADE: Vector3(0.2, 0.7, 0.7), L_BLADE: Vector3(-0.2, 0.7, 0.7), FOOT_R: Vector3(0.14, 0.16, -0.20)}), SETTLE],
		[0.3901, change(whirl, {TORSO: Vector3(0.26, 0.0, 0.0), HIPS_TURN: Vector3.ZERO, R: Vector3(0.26, 0.86, 0.02), L: Vector3(-0.26, 0.86, 0.02), R_BLADE: Vector3(0.2, 0.7, 0.7), L_BLADE: Vector3(-0.2, 0.7, 0.7), FOOT_R: Vector3(0.14, 0.16, -0.20)}), EVEN],
		[0.47, change(cross, {TORSO: Vector3(-0.40, 0.0, 0.0), HEAD: Vector3(0.50, 0.0, 0.0), FOOT_R: Vector3(0.16, 0.0, -0.52), FOOT_L: Vector3(-0.18, 0.0, 0.30), MISC: Vector3(0.0, -0.9, 0.0), R: Vector3(0.18, 0.34, -0.52), L: Vector3(-0.18, 0.34, -0.52), R_BLADE: Vector3(0.5, 0.8, -0.3), L_BLADE: Vector3(-0.5, 0.8, -0.3)}), FAST],
		[0.62, change(cross, {HIPS: Vector3(0.0, -0.20, -0.18), TORSO: Vector3(-0.30, 0.0, 0.0), HEAD: Vector3(0.42, 0.0, 0.0), FOOT_R: Vector3(0.16, 0.0, -0.52), FOOT_L: Vector3(-0.18, 0.0, 0.30), MISC: Vector3(0.0, -0.8, 0.0), R: Vector3(0.30, 0.40, -0.44), L: Vector3(-0.30, 0.40, -0.44), R_BLADE: Vector3(0.6, 0.8, -0.1), L_BLADE: Vector3(-0.6, 0.8, -0.1)}), SETTLE],
		[0.80, null, SMOOTH],
	]


func weapon_nodes() -> Array[Node3D]:
	return [_left_blade, _right_blade]


func _skin_key() -> String:
	return "windy"


func skin_stand() -> float:
	return 0.90


func skin_width() -> float:
	return 0.12
