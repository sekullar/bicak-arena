extends ActingModel
## Bulli third-person model: huge broad-shouldered ox brute with cream horns, nose ring, axe-hammer.

const QUICK_IMPACT := 0.18
const QUICK_DURATION := 0.70
const HEAVY_IMPACT := 0.42
const HEAVY_DURATION := 1.35

var _weapon_pivot: Node3D
var _tail: Node3D


func _get_attack_duration(heavy: bool) -> float:
	return HEAVY_DURATION if heavy else QUICK_DURATION


func _get_attack_impact(heavy: bool) -> float:
	return HEAVY_IMPACT if heavy else QUICK_IMPACT


func _get_confetti_colors() -> PackedColorArray:
	return PackedColorArray([
		Color(0.95, 0.38, 0.22),
		Color(0.98, 0.88, 0.68),
		Color(0.98, 0.74, 0.16),
		Color(0.68, 0.24, 0.14),
	])


func _build_character(root: Node3D) -> void:
	var hide := _register_material(ToonMaterial.create(Color(0.90, 0.36, 0.20), 0.017))
	ToonMaterial.with_shadow_tint(hide, Color(0.50, 0.28, 0.44), 0.10)
	ToonMaterial.with_gradient(hide, 0.24, 0.0, 1.05, Color(0.76, 0.66, 0.78), Color(1.08, 1.04, 0.98))
	ToonMaterial.dress(hide, ToonMaterial.Kind.FUR, 0.026)

	var hide_dark := _register_material(ToonMaterial.create(Color(0.66, 0.23, 0.15), 0.016))
	ToonMaterial.with_shadow_tint(hide_dark, Color(0.46, 0.26, 0.44), 0.12)
	ToonMaterial.with_gradient(hide_dark, 0.22, -0.35, 0.40, Color(0.76, 0.68, 0.80), Color(1.06, 1.02, 0.98))
	ToonMaterial.dress(hide_dark, ToonMaterial.Kind.FUR, 0.03)

	var tuft_mat := _register_material(ToonMaterial.create(Color(0.56, 0.19, 0.13), 0.011))
	ToonMaterial.with_shadow_tint(tuft_mat, Color(0.46, 0.26, 0.44), 0.13)
	ToonMaterial.with_detail_outline(tuft_mat, 0.48)
	ToonMaterial.dress(tuft_mat, ToonMaterial.Kind.FUR, 0.03)

	var muzzle := _register_material(ToonMaterial.create(Color(0.95, 0.68, 0.46), 0.014))
	ToonMaterial.with_shadow_tint(muzzle, Color(0.54, 0.38, 0.52), 0.09)
	ToonMaterial.with_detail_outline(muzzle, 0.72)
	ToonMaterial.dress(muzzle, ToonMaterial.Kind.SKIN)

	var cream := _register_material(ToonMaterial.create(Color(0.97, 0.91, 0.76), 0.015, 0.06, 0.24))
	ToonMaterial.with_shadow_tint(cream, Color(0.52, 0.44, 0.58), 0.08)
	ToonMaterial.dress(cream, ToonMaterial.Kind.BONE)

	var brass := _register_material(ToonMaterial.create_metal(Color(0.96, 0.74, 0.18), 0.012))
	ToonMaterial.with_shadow_tint(brass, Color(0.56, 0.36, 0.48), 0.11)
	ToonMaterial.with_detail_outline(brass, 0.58)

	var brass_detail := _register_material(ToonMaterial.create_metal(Color(0.98, 0.78, 0.22), 0.008))
	ToonMaterial.with_shadow_tint(brass_detail, Color(0.56, 0.36, 0.48), 0.11)
	ToonMaterial.with_detail_outline(brass_detail, 0.36)

	var leather := _register_material(ToonMaterial.create(Color(0.34, 0.22, 0.18), 0.015))
	ToonMaterial.with_shadow_tint(leather, Color(0.46, 0.34, 0.50), 0.14)
	ToonMaterial.with_detail_outline(leather, 0.78)
	ToonMaterial.dress(leather, ToonMaterial.Kind.HIDE)

	var leather_detail := _register_material(ToonMaterial.create(Color(0.38, 0.24, 0.19), 0.010))
	ToonMaterial.with_shadow_tint(leather_detail, Color(0.46, 0.34, 0.50), 0.14)
	ToonMaterial.with_detail_outline(leather_detail, 0.46)
	ToonMaterial.dress(leather_detail, ToonMaterial.Kind.HIDE)

	var iron := _register_material(ToonMaterial.create_metal(Color(0.35, 0.39, 0.48), 0.016))
	ToonMaterial.with_shadow_tint(iron, Color(0.40, 0.42, 0.64), 0.13)

	var dark := _register_material(ToonMaterial.create(Color(0.18, 0.15, 0.20), 0.012))
	ToonMaterial.with_shadow_tint(dark, Color(0.36, 0.32, 0.52), 0.15)
	ToonMaterial.with_detail_outline(dark, 0.52)
	ToonMaterial.dress(dark, ToonMaterial.Kind.HIDE)

	var white := _register_material(ToonMaterial.create(Color(0.98, 0.98, 0.98), 0.008))
	ToonMaterial.with_detail_outline(white, 0.38)

	var glint_mat := _register_material(ToonMaterial.create_emissive(
		Color(1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0), 0.45, 0.0
	))

	# Low hips for classic top-heavy cartoon brute silhouette (small stout legs, huge upper body).
	_hips = Node3D.new()
	_hips.name = "Hips"
	_hips.position = Vector3(0.0, 0.68, 0.0)
	root.add_child(_hips)

	# Contoured heavy leather waist belt with top/bottom brass trim rims.
	var belt_mesh := ToonSculpt.cached("bulli_belt", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.345, 0.268, -0.105, 0.0, 0.78],
			[0.392, 0.308, -0.040, 0.0, 0.96],
			[0.404, 0.318,  0.035, 0.0, 1.04],
			[0.380, 0.298,  0.115, 0.0, 0.90],
			[0.342, 0.268,  0.135, 0.0, 0.74],
		], 16, true, true, 0.02, 4.0, 0.0, 0.92)
	)
	_add_part(_hips, belt_mesh, leather, "PelvisBelt")

	var belt_trim_mesh := ToonSculpt.cached("bulli_belt_trim", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.394, 0.312, -0.015, 0.0, 0.86],
			[0.412, 0.326,  0.000, 0.0, 1.08],
			[0.394, 0.312,  0.015, 0.0, 0.86],
		], 16, true, true, 0.0, 2.0, 0.0, 0.48)
	)
	_add_part(_hips, belt_trim_mesh, brass_detail, "BeltTrimTop", Vector3(0.0, 0.095, 0.0))
	_add_part(_hips, belt_trim_mesh, brass_detail, "BeltTrimBot", Vector3(0.0, -0.065, 0.0))

	# Layered brass belt buckle (outer frame + inset dark iron plate + raised brass boss).
	var buckle_frame := ToonSculpt.cached("bulli_buckle_frame", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.26, 0.20, 0.075), 0.022, 1.0, 0.92, 0.92, 0.65)
	)
	var buckle_inset := ToonSculpt.cached("bulli_buckle_inset", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.18, 0.125, 0.030), 0.008, 1.0, 0.92, 0.78, 0.35)
	)
	var buckle_boss := ToonSculpt.cached("bulli_buckle_boss", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.085, 0.070, 0.036), 0.010, 1.0, 0.76, 1.04, 0.35)
	)
	_add_part(_hips, buckle_frame, brass, "BeltBuckle", Vector3(0.0, 0.025, -0.315))
	_add_part(_hips, buckle_inset, iron, "BuckleInset", Vector3(0.0, 0.025, -0.348))
	_add_part(_hips, buckle_boss, brass_detail, "BuckleBoss", Vector3(0.0, 0.025, -0.360))

	# Side hip pouches / leather tassets with brass clasps.
	var hip_pouch := ToonSculpt.cached("bulli_hip_pouch", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.11, 0.17, 0.18), 0.024, 0.95, 0.95, 0.88, 0.62)
	)
	var pouch_flap := ToonSculpt.cached("bulli_pouch_flap", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.045, 0.055, 0.065), 0.010, 1.0, 0.88, 1.02, 0.35)
	)
	for side in [-1.0, 1.0]:
		_add_part(_hips, hip_pouch, leather_detail, "HipPouch",
			Vector3(side * 0.40, -0.02, -0.02), Vector3(0.0, 0.0, side * 10.0))
		_add_part(_hips, pouch_flap, brass_detail, "PouchClasp",
			Vector3(side * 0.445, 0.01, -0.02), Vector3(0.0, 0.0, side * 10.0))

	# Sculpted pleated loincloth front & back with brass hem trim.
	var loin_mesh := ToonSculpt.cached("bulli_loincloth", func() -> ArrayMesh:
		return ToonSculpt.pleated_ribbon(0.32, 0.25, 0.30, 0.044, 2, 0.014, 0.014, 0.0, 0.82)
	)
	_add_part(_hips, loin_mesh, hide_dark, "LoinCloth",
		Vector3(0.0, -0.04, -0.29), Vector3(84.0, 180.0, 0.0))
	var loin_trim := ToonSculpt.cached("bulli_loin_trim", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.26, 0.042, 0.048), 0.010, 1.0, 0.94, 0.96, 0.45)
	)
	_add_part(_hips, loin_trim, brass_detail, "LoinTrim", Vector3(0.0, -0.29, -0.315))

	# Tufted ox tail with multi-spike organic fur tip.
	_tail = Node3D.new()
	_tail.name = "Tail"
	_tail.position = Vector3(0.0, 0.02, 0.29)
	_hips.add_child(_tail)
	var tail_stem := ToonSculpt.cached("bulli_tail_stem", func() -> ArrayMesh:
		return ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(0.0, 0.0, 0.0),
				Vector3(0.0, -0.07, 0.14),
				Vector3(0.0, -0.20, 0.25),
				Vector3(0.0, -0.26, 0.31),
			]),
			PackedFloat32Array([0.048, 0.036, 0.026, 0.018]),
			PackedFloat32Array([0.82, 0.94, 1.0, 0.88]),
			10
		)
	)
	_add_part(_tail, tail_stem, hide_dark, "TailStem")
	var tail_tuft := ToonSculpt.cached("bulli_tail_tuft", func() -> ArrayMesh:
		return ToonSculpt.fur_tuft_cluster(4, 0.16, 0.042, 24.0, 0.03, 0.58)
	)
	_add_part(_tail, tail_tuft, dark, "TailTuft", Vector3(0.0, -0.24, 0.29), Vector3(132.0, 0.0, 0.0))

	# Small stout muscular legs with cloven hooves (reach world y = 0.0).
	_left_leg = _build_leg(-0.24, hide_dark, tuft_mat, leather, brass_detail, dark, true)
	_right_leg = _build_leg(0.24, hide_dark, tuft_mat, leather, brass_detail, dark, false)
	_hips.add_child(_left_leg)
	_hips.add_child(_right_leg)

	# Massive muscular barrel torso & hulking shoulders.
	_torso = Node3D.new()
	_torso.name = "Torso"
	_torso.position = Vector3(0.0, 0.08, 0.0)
	_hips.add_child(_torso)

	var barrel_mesh := ToonSculpt.cached("bulli_barrel_torso", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.355, 0.275, 0.00,  0.00, 0.78],
			[0.455, 0.345, 0.22, -0.01, 0.92],
			[0.585, 0.430, 0.50, -0.03, 1.02],
			[0.640, 0.460, 0.74, -0.02, 1.06],
			[0.545, 0.405, 0.94,  0.01, 1.00],
			[0.340, 0.295, 1.06,  0.04, 0.88],
		], 18, true, true, 0.035, 2.0, 0.0, 1.0)
	)
	_add_part(_torso, barrel_mesh, hide, "BarrelChest")

	# Sculpted muscular pectoral slabs (left & right) + contoured tan chest/belly patch!
	var pec_mesh := ToonSculpt.cached("bulli_pec_muscle", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.14, 0.09, -0.15, 0.0, 0.80],
			[0.24, 0.15, -0.03, 0.0, 1.02],
			[0.23, 0.14,  0.09, 0.0, 1.06],
			[0.14, 0.08,  0.17, 0.0, 0.92],
		], 12, true, true, 0.0, 2.0, 0.0, 0.45)
	)
	_add_part(_torso, pec_mesh, hide, "PecL", Vector3(-0.22, 0.62, -0.34), Vector3(12.0, 16.0, -8.0))
	_add_part(_torso, pec_mesh, hide, "PecR", Vector3( 0.22, 0.62, -0.34), Vector3(12.0, -16.0, 8.0))

	# Contoured organic tan chest & abs patch hugging the barrel front cleanly.
	var chest_patch_mesh := ToonSculpt.cached("bulli_chest_patch", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.20, 0.09, -0.26,  0.02, 0.84],
			[0.26, 0.12, -0.10,  0.00, 0.96],
			[0.30, 0.13,  0.08, -0.01, 1.04],
			[0.26, 0.11,  0.22,  0.01, 1.00],
			[0.15, 0.07,  0.29,  0.03, 0.88],
		], 14, true, true, 0.04, 2.0, 0.0, 0.45)
	)
	_add_part(_torso, chest_patch_mesh, muzzle, "ChestPatch", Vector3(0.0, 0.46, -0.375))

	# Huge sculpted hunched bull trapezius hump + layered dark mane fur tufts!
	var hump_mesh := ToonSculpt.cached("bulli_shoulder_hump", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.36, 0.30, -0.24,  0.02, 0.80],
			[0.44, 0.37, -0.05,  0.00, 0.96],
			[0.39, 0.34,  0.14, -0.02, 1.06],
			[0.24, 0.22,  0.27, -0.03, 1.04],
		], 16, true, true, 0.04, 2.0, 0.0, 0.95)
	)
	_add_part(_torso, hump_mesh, hide_dark, "ShoulderHump", Vector3(0.0, 0.92, 0.06))

	# Fur mane tuft clusters cascading cleanly down the neck/back ridge and upper shoulders.
	var mane_tuft := ToonSculpt.cached("bulli_mane_tuft", func() -> ArrayMesh:
		return ToonSculpt.fur_tuft_cluster(4, 0.25, 0.056, 30.0, 0.05, 0.55)
	)
	_add_part(_torso, mane_tuft, tuft_mat, "ManeTop", Vector3(0.0, 1.15, 0.14), Vector3(114.0, 0.0, 0.0))
	_add_part(_torso, mane_tuft, tuft_mat, "ManeBack", Vector3(0.0, 1.00, 0.39), Vector3(148.0, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:
		_add_part(_torso, mane_tuft, tuft_mat, "ManeSide",
			Vector3(side * 0.28, 1.06, 0.26), Vector3(132.0, side * 34.0, side * -18.0))

	# Body-hugging curved leather X-harness tucked smoothly into belt and behind medallions!
	var harness_a := ToonSculpt.cached("bulli_harness_a", func() -> ArrayMesh:
		return ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(-0.32, 0.06, -0.26),
				Vector3(-0.20, 0.27, -0.45),
				Vector3( 0.00, 0.48, -0.50),
				Vector3( 0.22, 0.72, -0.47),
				Vector3( 0.36, 0.94, -0.22),
				Vector3( 0.36, 0.99,  0.10),
				Vector3( 0.24, 0.76,  0.40),
				Vector3( 0.00, 0.50,  0.43),
				Vector3(-0.22, 0.26,  0.35),
				Vector3(-0.32, 0.06,  0.22),
			]),
			PackedFloat32Array([0.044, 0.046, 0.048, 0.048, 0.048, 0.048, 0.048, 0.048, 0.046, 0.044]),
			PackedFloat32Array([0.82, 0.96, 1.02, 1.02, 0.96, 0.92, 0.96, 0.98, 0.88, 0.82]),
			8, Vector2(0.42, 1.32), true, true, 0.46
		)
	)
	var harness_b := ToonSculpt.cached("bulli_harness_b", func() -> ArrayMesh:
		return ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3( 0.32, 0.06, -0.26),
				Vector3( 0.20, 0.27, -0.45),
				Vector3( 0.00, 0.48, -0.50),
				Vector3(-0.22, 0.72, -0.47),
				Vector3(-0.36, 0.94, -0.22),
				Vector3(-0.36, 0.99,  0.10),
				Vector3(-0.24, 0.76,  0.40),
				Vector3( 0.00, 0.50,  0.43),
				Vector3( 0.22, 0.26,  0.35),
				Vector3( 0.32, 0.06,  0.22),
			]),
			PackedFloat32Array([0.044, 0.046, 0.048, 0.048, 0.048, 0.048, 0.048, 0.048, 0.046, 0.044]),
			PackedFloat32Array([0.82, 0.96, 1.02, 1.02, 0.96, 0.92, 0.96, 0.98, 0.88, 0.82]),
			8, Vector2(0.42, 1.32), true, true, 0.46
		)
	)
	_add_part(_torso, harness_a, leather_detail, "HarnessStrapA")
	_add_part(_torso, harness_b, leather_detail, "HarnessStrapB")

	# Layered brass chest medallion + back harness ring seated cleanly proud of the X-straps!
	var medallion_base := ToonSculpt.cached("bulli_medallion_base", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.108, 0.108, -0.024, 0.0, 0.82],
			[0.122, 0.122,  0.000, 0.0, 1.06],
			[0.104, 0.104,  0.024, 0.0, 0.96],
		], 12, true, true, 0.0, 2.0, 0.0, 0.48)
	)
	var medallion_core := ToonSculpt.cached("bulli_medallion_core", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.112, 0.112, 0.040), 0.015, 1.0, 0.78, 0.92, 0.34)
	)
	_add_part(_torso, medallion_base, brass, "ChestMedallion", Vector3(0.0, 0.48, -0.525), Vector3(90.0, 0.0, 0.0))
	_add_part(_torso, medallion_core, iron, "MedallionCore", Vector3(0.0, 0.48, -0.542))
	_add_part(_torso, medallion_base, brass, "BackMedallion", Vector3(0.0, 0.50, 0.460), Vector3(90.0, 0.0, 0.0))
	_add_part(_torso, medallion_core, iron, "BackMedallionCore", Vector3(0.0, 0.50, 0.475))

	# Layered iron shoulder pauldrons with beveled brass trim rim & forged rivets (wide ~1.35m silhouette!).
	var pauldron_dome := ToonSculpt.cached("bulli_pauldron_dome", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.245, 0.255, -0.14, 0.0, 0.76],
			[0.275, 0.285, -0.03, 0.0, 0.98],
			[0.235, 0.245,  0.10, 0.0, 1.08],
			[0.125, 0.130,  0.19, 0.0, 1.04],
		], 14, true, true, 0.03, 4.0, 0.0, 0.96)
	)
	var pauldron_rim := ToonSculpt.cached("bulli_pauldron_rim", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.268, 0.278, -0.155, 0.0, 0.84],
			[0.286, 0.296, -0.115, 0.0, 1.08],
			[0.272, 0.282, -0.075, 0.0, 0.92],
		], 14, true, true, 0.0, 2.0, 0.0, 0.50)
	)
	var pauldron_rivets := ToonSculpt.cached("bulli_pauldron_rivets", func() -> ArrayMesh:
		return ToonSculpt.rivet_ring(6, 0.275, 0.285, -0.02, 0.020, 0.015, 0.0, 0.30)
	)
	var pauldron_boss := ToonSculpt.cached("bulli_pauldron_boss", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.115, 0.115, 0.115), 0.024, 1.0, 0.74, 1.02, 0.45)
	)
	for side in [-1.0, 1.0]:
		var p_node := Node3D.new()
		p_node.name = "PauldronL" if side < 0.0 else "PauldronR"
		p_node.position = Vector3(side * 0.58, 0.80, -0.02)
		p_node.rotation_degrees = Vector3(0.0, 0.0, -side * 22.0)
		_torso.add_child(p_node)
		_add_part(p_node, pauldron_dome, iron, "Pauldron")
		_add_part(p_node, pauldron_rim, brass, "PauldronRim")
		_add_part(p_node, pauldron_rivets, brass_detail, "PauldronRivets")
		_add_part(p_node, pauldron_boss, brass, "PauldronStud", Vector3(side * 0.14, 0.08, 0.0))

	# --- SCULPTED EXPRESSIVE OX HEAD (jaw, fierce eyebrows, snout, tusks, ridged horns, fur tufts) ---
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, 0.76, -0.30)
	_torso.add_child(_head)

	# Contoured organic bull cranium (wider cheekbones, sloped brow).
	var skull_mesh := ToonSculpt.cached("bulli_skull", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.185, 0.185, -0.08,  0.00, 0.80],
			[0.235, 0.215,  0.04, -0.02, 0.96],
			[0.245, 0.220,  0.16, -0.03, 1.04],
			[0.210, 0.195,  0.28, -0.01, 1.06],
			[0.135, 0.135,  0.34,  0.01, 0.98],
		], 16, true, true, 0.045, 4.0, 0.785, 1.0)
	)
	_add_part(_head, skull_mesh, hide, "Skull", Vector3(0.0, -0.02, -0.04))

	# Forehead dark fur tuft between the horns + cheek/jawline fur tufts.
	var brow_tuft := ToonSculpt.cached("bulli_brow_tuft", func() -> ArrayMesh:
		return ToonSculpt.fur_tuft_cluster(3, 0.15, 0.038, 28.0, -0.04, 0.45)
	)
	_add_part(_head, brow_tuft, tuft_mat, "ForeheadTuft", Vector3(0.0, 0.29, -0.14), Vector3(32.0, 0.0, 0.0))
	var cheek_tuft := ToonSculpt.cached("bulli_cheek_tuft", func() -> ArrayMesh:
		return ToonSculpt.fur_tuft_cluster(3, 0.11, 0.026, 26.0, 0.02, 0.42)
	)
	for side in [-1.0, 1.0]:
		_add_part(_head, cheek_tuft, tuft_mat, "CheekTuft",
			Vector3(side * 0.21, 0.03, -0.08), Vector3(15.0, side * 12.0, -side * 105.0))

	# Thick angled fierce eyebrows (distinct left/right fur wedges scowling inward!).
	var eyebrow_mesh := ToonSculpt.cached("bulli_eyebrow", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.20, 0.072, 0.115), 0.020, 0.90, 1.04, 0.88, 0.52)
	)
	_add_part(_head, eyebrow_mesh, tuft_mat, "EyebrowL",
		Vector3(-0.105, 0.228, -0.215), Vector3(14.0, 12.0, 14.0))
	_add_part(_head, eyebrow_mesh, tuft_mat, "EyebrowR",
		Vector3( 0.105, 0.228, -0.215), Vector3(14.0, -12.0, -14.0))

	# Recessed dark eye sockets + expressive fierce eyes with crisp white glint dots!
	var socket_eye := ToonSculpt.cached("bulli_eye_socket", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.115, 0.082, 0.036), 0.014, 1.0, 0.92, 0.72, 0.35)
	)
	var eye_sclera := ToonSculpt.cached("bulli_eye_sclera", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.088, 0.058, 0.034), 0.012, 1.0, 0.90, 1.02, 0.35)
	)
	var eye_pupil := ToonSculpt.cached("bulli_eye_pupil", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.040, 0.044, 0.024), 0.008, 1.0, 0.88, 1.0, 0.28)
	)
	var eye_glint := ToonSculpt.cached("bulli_eye_glint", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.014, 0.014, 0.012), 0.003, 1.0, 0.85, 1.0, 0.0)
	)
	for side in [-1.0, 1.0]:
		var sfx := "L" if side < 0.0 else "R"
		_add_part(_head, socket_eye, hide_dark, "EyeSocket" + sfx,
			Vector3(side * 0.108, 0.158, -0.222), Vector3(0.0, -side * 10.0, -side * 8.0))
		_add_part(_head, eye_sclera, white, "Eye" + sfx,
			Vector3(side * 0.108, 0.156, -0.236), Vector3(0.0, -side * 10.0, -side * 8.0))
		_add_part(_head, eye_pupil, dark, "Pupil" + sfx,
			Vector3(side * 0.098, 0.152, -0.249), Vector3(0.0, -side * 10.0, 0.0))
		_add_part(_head, eye_glint, glint_mat, "Glint" + sfx,
			Vector3(side * 0.092, 0.163, -0.258))

	# Broad sculpted ox snout / muzzle + nostrils + prominent beveled brass nose ring!
	var snout_mesh := ToonSculpt.cached("bulli_snout", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.165, 0.115, -0.095,  0.00, 0.82],
			[0.198, 0.135, -0.010, -0.01, 1.00],
			[0.186, 0.125,  0.075, -0.01, 1.06],
			[0.145, 0.098,  0.115,  0.01, 0.94],
		], 14, true, true, 0.04, 4.0, 0.785, 0.82)
	)
	_add_part(_head, snout_mesh, muzzle, "Snout", Vector3(0.0, 0.025, -0.255))

	# Prominent heavy lower jaw & determined chin with crisp mouth line + blunt cartoon side tusks!
	var jaw_mesh := ToonSculpt.cached("bulli_jaw", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.32, 0.115, 0.23), 0.032, 0.94, 0.88, 0.88, 0.78)
	)
	_add_part(_head, jaw_mesh, hide_dark, "LowerJaw", Vector3(0.0, -0.078, -0.220), Vector3(8.0, 0.0, 0.0))
	var chin_mesh := ToonSculpt.cached("bulli_chin", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.19, 0.072, 0.105), 0.020, 0.96, 0.84, 0.94, 0.45)
	)
	_add_part(_head, chin_mesh, muzzle, "Chin", Vector3(0.0, -0.088, -0.305), Vector3(12.0, 0.0, 0.0))

	var tusk_mesh := ToonSculpt.cached("bulli_tusk", func() -> ArrayMesh:
		return ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(0.0, 0.0, 0.0),
				Vector3(0.0, 0.032, -0.016),
				Vector3(0.0, 0.062, -0.012),
			]),
			PackedFloat32Array([0.022, 0.016, 0.005]),
			PackedFloat32Array([0.86, 1.02, 1.12]),
			7, Vector2.ONE, true, true, 0.35
		)
	)
	for side: float in [-1.0, 1.0]:
		_add_part(_head, tusk_mesh, cream, "Tusk",
			Vector3(side * 0.116, -0.048, -0.328), Vector3(6.0, -side * 10.0, -side * 16.0))

	# Flared nostrils + brass septum clasp + heavy brass nose ring.
	var nostril_mesh := ToonSculpt.cached("bulli_nostril", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.062, 0.052, 0.040), 0.014, 1.0, 0.85, 0.80, 0.34)
	)
	_add_part(_head, nostril_mesh, dark, "NostrilL", Vector3(-0.088, 0.052, -0.370), Vector3(0.0, 18.0, 10.0))
	_add_part(_head, nostril_mesh, dark, "NostrilR", Vector3( 0.088, 0.052, -0.370), Vector3(0.0, -18.0, -10.0))

	var nose_ring_mesh := ToonSculpt.cached("bulli_nose_ring", func() -> ArrayMesh:
		var pts := PackedVector3Array()
		var rads := PackedFloat32Array()
		var shs := PackedFloat32Array()
		var segs := 18
		for i in segs + 1:
			var a := TAU * float(i) / float(segs)
			pts.append(Vector3(cos(a) * 0.072, 0.0, sin(a) * 0.072))
			rads.append(0.019 + 0.003 * maxf(sin(a), 0.0))
			shs.append(0.92 + 0.14 * sin(a))
		return ToonSculpt.curved_tube_shaded(pts, rads, shs, 10, Vector2.ONE, false, false, 0.58)
	)
	_add_part(_head, nose_ring_mesh, brass, "NoseRing", Vector3(0.0, -0.052, -0.375), Vector3(74.0, 0.0, 0.0))

	# Contoured ox ears (outer hide + inner tan ear hollow) & ridged sweeping cream horns!
	var ear_outer := ToonSculpt.cached("bulli_ear_outer", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.19, 0.088, 0.095), 0.024, 0.90, 0.82, 0.90, 0.72)
	)
	var ear_inner := ToonSculpt.cached("bulli_ear_inner", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.135, 0.052, 0.040), 0.012, 0.90, 0.82, 0.82, 0.30)
	)
	for side in [-1.0, 1.0]:
		var ear_rot := Vector3(0.0, -side * 16.0, -side * 22.0)
		_add_part(_head, ear_outer, hide_dark, "Ear", Vector3(side * 0.27, 0.175, -0.02), ear_rot)
		_add_part(_head, ear_inner, muzzle, "EarInner", Vector3(side * 0.275, 0.170, -0.058), ear_rot)

		# Thick ridged cream horn sweeping outward, forward, and high upward (reaches ~2.05m!).
		var horn_key := "bulli_horn_l" if side < 0.0 else "bulli_horn_r"
		var horn_mesh := ToonSculpt.cached(horn_key, func() -> ArrayMesh:
			return ToonSculpt.curved_tube_shaded(
				PackedVector3Array([
					Vector3(side * 0.15, 0.25, -0.03),
					Vector3(side * 0.27, 0.29, -0.06),
					Vector3(side * 0.39, 0.37, -0.12),
					Vector3(side * 0.46, 0.48, -0.19),
					Vector3(side * 0.43, 0.61, -0.24),
					Vector3(side * 0.34, 0.72, -0.22),
				]),
				PackedFloat32Array([0.088, 0.078, 0.064, 0.048, 0.029, 0.008]),
				PackedFloat32Array([0.74, 0.90, 1.02, 1.06, 0.98, 0.76]),
				12, Vector2.ONE, true, true, 0.96, 0.055, 5.5
			)
		)
		_add_part(_head, horn_mesh, cream, "Horn")

		# Dark brass horn-base ring band for extra craft detail.
		var horn_band := ToonSculpt.cached("bulli_horn_band", func() -> ArrayMesh:
			return ToonSculpt.sculpted_lathe([
				[0.086, 0.086, -0.022, 0.0, 0.84],
				[0.096, 0.096,  0.000, 0.0, 1.08],
				[0.086, 0.086,  0.022, 0.0, 0.84],
			], 12, true, true, 0.0, 2.0, 0.0, 0.42)
		)
		_add_part(_head, horn_band, brass_detail, "HornBand",
			Vector3(side * 0.22, 0.27, -0.05), Vector3(0.0, -side * 14.0, -side * 72.0))

	# Massive muscular arms & giant sculpted fists.
	_left_arm = _build_arm(-0.62, hide, tuft_mat, leather, iron, brass, brass_detail, true)
	_right_arm = _build_arm(0.62, hide, tuft_mat, leather, iron, brass, brass_detail, false)
	_torso.add_child(_left_arm)
	_torso.add_child(_right_arm)

	# Massive two-handed axe-hammer attached to right forearm pivot (grip sits in right fist!).
	_weapon_pivot = Node3D.new()
	_weapon_pivot.name = "WeaponPivot"
	_weapon_pivot.position = Vector3(-0.02, -0.37, -0.04)
	_right_forearm.add_child(_weapon_pivot)

	var axe := WeaponBuilder.build_bulli_axe_hammer(_toon_materials, _meshes, 1.05)
	axe.scale = Vector3.ONE * 1.15
	axe.position = Vector3(0.0, 0.16, 0.0)
	_weapon_pivot.add_child(axe)


func _build_leg(
	x_offset: float,
	fur_mat: Material,
	tuft_mat: Material,
	strap_mat: Material,
	brass_mat: Material,
	hoof_mat: Material,
	is_left: bool
) -> Node3D:
	var hip := Node3D.new()
	hip.name = "LeftLeg" if is_left else "RightLeg"
	hip.position = Vector3(x_offset, -0.04, 0.0)

	# Muscular contoured short leg.
	var leg_mesh := ToonSculpt.cached("bulli_leg_mesh", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.112, 0.118, -0.46,  0.00, 0.78],
			[0.132, 0.140, -0.30, -0.01, 0.94],
			[0.156, 0.162, -0.14, -0.01, 1.04],
			[0.162, 0.158,  0.00,  0.00, 0.94],
		], 12, true, true, 0.03, 2.0, 0.0, 0.95)
	)
	_add_part(hip, leg_mesh, fur_mat, "LegMesh")

	# Wrapped leather shin guard + brass strap buckle.
	var shin_mesh := ToonSculpt.cached("bulli_shin_guard", func() -> ArrayMesh:
		return ToonSculpt.helical_wrap(-0.445, -0.265, 0.126, 0.138, 3.0, 0.007, 12, 5, Vector2.ONE, 0.55)
	)
	_add_part(hip, shin_mesh, strap_mat, "ShinGuard")

	var knee_pad := ToonSculpt.cached("bulli_knee_pad", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.145, 0.11, 0.065), 0.018, 0.96, 0.84, 0.92, 0.48)
	)
	_add_part(hip, knee_pad, brass_mat, "KneeGuard", Vector3(0.0, -0.23, -0.14))

	# Ankle fur tuft crown above the hoof.
	var ankle_tuft := ToonSculpt.cached("bulli_ankle_tuft", func() -> ArrayMesh:
		return ToonSculpt.fur_tuft_cluster(3, 0.11, 0.028, 30.0, 0.02, 0.45)
	)
	_add_part(hip, ankle_tuft, tuft_mat, "AnkleTuft", Vector3(0.0, -0.44, 0.11), Vector3(155.0, 0.0, 0.0))

	# Heavy cloven hoof (two distinct front hoof toes + heel pad; bottom at y = -0.64 => world y = 0.0!).
	var hoof_heel := ToonSculpt.cached("bulli_hoof_heel", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.225, 0.185, 0.175), 0.032, 0.92, 0.96, 0.86, 0.95)
	)
	var hoof_toe := ToonSculpt.cached("bulli_hoof_toe", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.110, 0.180, 0.170), 0.026, 1.0, 0.86, 0.96, 0.88)
	)
	_add_part(hip, hoof_heel, hoof_mat, "HoofHeel", Vector3(0.0, -0.548, 0.018))
	_add_part(hip, hoof_toe, hoof_mat, "HoofToeL", Vector3(-0.064, -0.550, -0.105), Vector3(0.0, 6.0, 0.0))
	_add_part(hip, hoof_toe, hoof_mat, "HoofToeR", Vector3( 0.064, -0.550, -0.105), Vector3(0.0, -6.0, 0.0))

	return hip


func _build_arm(
	x_offset: float,
	hide_mat: Material,
	tuft_mat: Material,
	leather_mat: Material,
	iron_mat: Material,
	brass_mat: Material,
	brass_detail: Material,
	is_left: bool
) -> Node3D:
	var shoulder := Node3D.new()
	shoulder.name = "LeftArm" if is_left else "RightArm"
	shoulder.position = Vector3(x_offset, 0.72, -0.02)

	# Huge sculpted muscular upper arm (bicep/tricep contour).
	var upper_arm := ToonSculpt.cached("bulli_upper_arm", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.125, 0.128, -0.34,  0.00, 0.80],
			[0.165, 0.172, -0.19, -0.015, 1.05],
			[0.168, 0.164, -0.07, -0.01, 1.04],
			[0.148, 0.148,  0.02,  0.00, 0.88],
		], 14, true, true, 0.04, 2.0, 0.0, 0.95)
	)
	_add_part(shoulder, upper_arm, hide_mat, "UpperArm")

	# Elbow fur tuft peeking behind the bicep/forearm joint.
	var elbow_tuft := ToonSculpt.cached("bulli_elbow_tuft", func() -> ArrayMesh:
		return ToonSculpt.fur_tuft_cluster(3, 0.12, 0.028, 28.0, 0.03, 0.45)
	)
	_add_part(shoulder, elbow_tuft, tuft_mat, "ElbowTuft", Vector3(0.0, -0.31, 0.13), Vector3(122.0, 0.0, 0.0))

	var forearm := Node3D.new()
	forearm.name = "Forearm"
	forearm.position = Vector3(0.0, -0.34, 0.0)
	shoulder.add_child(forearm)

	# Oversized Popeye forearm with wrapped leather bracer & riveted iron band!
	var forearm_mesh := ToonSculpt.cached("bulli_forearm_bracer", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.145, 0.145, -0.30, 0.0, 0.80],
			[0.182, 0.178, -0.18, 0.0, 1.04],
			[0.168, 0.165, -0.08, 0.0, 0.98],
			[0.135, 0.135,  0.00, 0.0, 0.82],
		], 14, true, true, 0.03, 4.0, 0.0, 0.92)
	)
	_add_part(forearm, forearm_mesh, leather_mat, "ForearmBracer")

	var bracer_band := ToonSculpt.cached("bulli_bracer_band", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.176, 0.174, -0.250, 0.0, 0.84],
			[0.194, 0.192, -0.185, 0.0, 1.08],
			[0.176, 0.174, -0.120, 0.0, 0.84],
		], 14, true, true, 0.0, 2.0, 0.0, 0.60)
	)
	var bracer_rivets := ToonSculpt.cached("bulli_bracer_rivets", func() -> ArrayMesh:
		return ToonSculpt.rivet_ring(6, 0.192, 0.190, -0.185, 0.015, 0.011, 0.0, 0.28)
	)
	_add_part(forearm, bracer_band, iron_mat, "BracerBand")
	_add_part(forearm, bracer_rivets, brass_detail, "BracerRivets")

	# Giant heavy sculpted fist with curled finger ridge, thumb block, and riveted brass knuckle plate!
	var fist_mesh := ToonSculpt.cached("bulli_heavy_fist", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.245, 0.235, 0.245), 0.055, 0.96, 0.92, 0.94, 0.96)
	)
	var thumb_mesh := ToonSculpt.cached("bulli_fist_thumb", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.105, 0.125, 0.135), 0.030, 0.95, 0.88, 0.96, 0.55)
	)
	var knuckle_mesh := ToonSculpt.cached("bulli_knuckle_guard", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.258, 0.088, 0.145), 0.020, 1.0, 0.90, 0.98, 0.50)
	)
	var knuckle_studs := ToonSculpt.cached("bulli_knuckle_studs", func() -> ArrayMesh:
		var pos := PackedVector3Array([
			Vector3(-0.075, 0.0, -0.072),
			Vector3(-0.025, 0.0, -0.074),
			Vector3( 0.025, 0.0, -0.074),
			Vector3( 0.075, 0.0, -0.072),
		])
		var nrm := PackedVector3Array([
			Vector3(0.0, 0.0, -1.0),
			Vector3(0.0, 0.0, -1.0),
			Vector3(0.0, 0.0, -1.0),
			Vector3(0.0, 0.0, -1.0),
		])
		return ToonSculpt.rivet_set(pos, nrm, 0.017, 0.013, 0.28)
	)
	var thumb_side := 1.0 if is_left else -1.0
	_add_part(forearm, fist_mesh, hide_mat, "HeavyFist", Vector3(0.0, -0.37, -0.02))
	_add_part(forearm, thumb_mesh, hide_mat, "Thumb",
		Vector3(thumb_side * 0.115, -0.355, -0.08), Vector3(12.0, -thumb_side * 22.0, 0.0))
	_add_part(forearm, knuckle_mesh, brass_mat, "KnuckleGuard", Vector3(0.0, -0.37, -0.105))
	_add_part(forearm, knuckle_studs, brass_detail, "KnuckleStuds", Vector3(0.0, -0.37, -0.105))

	if is_left:
		_left_forearm = forearm
	else:
		_right_forearm = forearm
	return shoulder


func _apply_pose(delta: float) -> void:
	_act(delta)
	var run_ratio := clampf(_speed / 9.0, 0.0, 1.35)
	_tail.rotation.y = sin(_idle_time * (3.2 + run_ratio * 5.0)) * 0.35 - _chest_turn() * 0.4


## A mountain that rarely hurries. The axe lies on his shoulder, and every blow drags him along.
func _make_moves() -> void:
	_heft = 23.0
	_shrug = 0.24
	_pace = 1.7
	_life = 2.2
	_lead = 0.045
	_armed[0] = false
	_right_weapon = _weapon_pivot
	_palm = Vector3(-0.02, 0.0, -0.04)
	_whole.append_array([&"roar", &"lift", &"charge"])
	var s := change(rest(), {
		HIPS: Vector3(0.0, -0.05, 0.0), HIPS_TURN: Vector3(-0.04, -0.16, 0.0), TORSO: Vector3(-0.10, 0.06, 0.0), HEAD: Vector3(0.10, 0.10, 0.0),
		R: Vector3(0.60, 0.42, -0.50), R_BLADE: Vector3(0.10, 0.70, 0.70), R_EDGE: Vector3(0.0, 0.7, -0.7), R_ELBOW: Vector3(0.7, -0.9, 0.2),
		L: Vector3(-0.70, 0.20, -0.36), L_ELBOW: Vector3(-0.9, -0.2, 0.5), L_EDGE: Vector3(1.0, 0.0, 0.3),
		FOOT_L: Vector3(-0.27, 0.0, -0.12), FOOT_R: Vector3(0.28, 0.0, 0.14),
	})
	_stance = s
	_run = change(s, {
		HIPS: Vector3(0.0, -0.06, 0.0), HIPS_TURN: Vector3(-0.18, 0.0, 0.0), TORSO: Vector3(-0.24, 0.0, 0.0), HEAD: Vector3(0.30, 0.0, 0.0),
		L: Vector3(-0.66, 0.22, -0.34), FOOT_L: Vector3(-0.22, 0.0, 0.0), FOOT_R: Vector3(0.22, 0.0, 0.0),
	})
	_air = change(s, {
		HIPS: Vector3(0.0, 0.04, 0.0), TORSO: Vector3(-0.16, 0.0, 0.0), L: Vector3(-0.98, 0.72, -0.30), R: Vector3(0.80, 0.70, -0.44), R_BLADE: Vector3(0.40, 0.84, 0.36),
		FOOT_L: Vector3(-0.26, 0.20, -0.20), FOOT_R: Vector3(0.26, 0.12, 0.20), MISC: Vector3(0.0, -0.4, -0.7),
	})
	# Shoulder first, then hips, then half a hundredweight of iron: the left hand comes to the shaft, both arms drag the
	# axe off the shoulder, and it pulls the whole mountain along when it flies.
	var both := Vector3(1.0, 0.0, 0.0)
	var step := change(s, {HIPS: Vector3(0.0, -0.15, -0.16), FOOT_R: Vector3(0.28, 0.0, -0.34), FOOT_L: Vector3(-0.28, 0.0, 0.26), MISC: Vector3(1.0, -0.4, 0.0), L_ELBOW: Vector3(-0.9, -0.5, 0.1), R_ELBOW: Vector3(0.9, -0.5, 0.1)})
	_moves[&"right"] = [
		[0.0, null, SMOOTH],
		[0.10, change(s, {HIPS: Vector3(0.0, -0.16, 0.10), HIPS_TURN: Vector3(-0.04, -0.52, 0.0), TORSO: Vector3(0.04, -0.66, -0.10), HEAD: Vector3(0.0, 0.86, 0.0), R: Vector3(0.44, 0.50, -0.46), R_BLADE: Vector3(0.74, 0.60, 0.42), R_EDGE: Vector3(0.6, 0.0, -0.8), MISC: both}), SETTLE],
		[QUICK_IMPACT, change(step, {HIPS_TURN: Vector3(-0.12, 0.10, 0.0), TORSO: Vector3(-0.24, 0.12, 0.0), HEAD: Vector3(0.24, -0.10, 0.0), R: Vector3(0.16, 0.36, -0.68), R_BLADE: Vector3(0.10, 0.10, -0.98), R_EDGE: Vector3(-1.0, -0.1, 0.0)}), FAST],
		[0.27, change(step, {HIPS: Vector3(-0.03, -0.20, -0.20), HIPS_TURN: Vector3(-0.14, 0.52, 0.04), TORSO: Vector3(-0.32, 0.78, 0.12), HEAD: Vector3(0.28, -0.60, 0.0), R: Vector3(-0.12, 0.26, -0.58), R_BLADE: Vector3(-0.90, -0.26, -0.34), R_EDGE: Vector3(-0.3, -0.1, 0.95)}), EVEN],
		[0.36, change(step, {HIPS: Vector3(-0.05, -0.22, -0.18), HIPS_TURN: Vector3(-0.14, 0.66, 0.06), TORSO: Vector3(-0.34, 0.92, 0.14), HEAD: Vector3(0.28, -0.74, 0.0), R: Vector3(-0.16, 0.22, -0.54), R_BLADE: Vector3(-0.86, -0.40, 0.10), R_EDGE: Vector3(0.2, -0.1, 0.95)}), SETTLE],
		[0.54, change(s, {HIPS: Vector3(0.0, -0.14, 0.02), HIPS_TURN: Vector3(-0.06, 0.10, 0.0), TORSO: Vector3(-0.02, 0.06, -0.06), HEAD: Vector3(0.10, -0.06, 0.0), R: Vector3(0.24, 0.46, -0.62), R_BLADE: Vector3(-0.10, 0.96, -0.24), R_EDGE: Vector3(0.0, -0.2, -1.0), MISC: Vector3(0.8, 0.0, 0.0)}), SMOOTH],
		[QUICK_DURATION, null, SMOOTH],
	]
	# Back again, out of the momentum of the first.
	var other := change(s, {HIPS: Vector3(0.0, -0.15, -0.14), FOOT_L: Vector3(-0.28, 0.0, -0.36), FOOT_R: Vector3(0.28, 0.0, 0.26), MISC: both, L_ELBOW: Vector3(-0.9, -0.5, 0.1), R_ELBOW: Vector3(0.9, -0.5, 0.1)})
	_moves[&"left"] = [
		[0.0, null, SMOOTH],
		[0.10, change(s, {HIPS: Vector3(0.0, -0.20, 0.04), HIPS_TURN: Vector3(-0.10, 0.44, 0.0), TORSO: Vector3(-0.20, 0.84, 0.10), HEAD: Vector3(0.14, -0.86, 0.0), R: Vector3(-0.10, 0.24, -0.56), R_BLADE: Vector3(-0.90, -0.06, 0.34), R_EDGE: Vector3(-0.5, 0.0, -0.86), MISC: both}), SETTLE],
		[QUICK_IMPACT, change(other, {HIPS_TURN: Vector3(-0.08, -0.10, 0.0), TORSO: Vector3(-0.14, 0.0, 0.0), HEAD: Vector3(0.14, 0.04, 0.0), R: Vector3(0.12, 0.38, -0.68), R_BLADE: Vector3(0.0, 0.14, -0.98), R_EDGE: Vector3(1.0, 0.1, 0.0)}), FAST],
		[0.27, change(other, {HIPS_TURN: Vector3(-0.04, -0.46, 0.0), TORSO: Vector3(0.04, -0.62, -0.10), HEAD: Vector3(0.04, 0.60, 0.0), R: Vector3(0.42, 0.52, -0.52), R_BLADE: Vector3(0.88, 0.46, -0.10), R_EDGE: Vector3(0.1, 0.0, 1.0)}), EVEN],
		[0.37, change(other, {HIPS: Vector3(0.04, -0.14, -0.08), HIPS_TURN: Vector3(-0.02, -0.58, 0.0), TORSO: Vector3(0.10, -0.76, -0.14), HEAD: Vector3(0.0, 0.76, 0.0), R: Vector3(0.48, 0.58, -0.44), R_BLADE: Vector3(0.74, 0.60, 0.36), R_EDGE: Vector3(-0.4, 0.1, 0.9)}), SETTLE],
		[0.54, change(s, {HIPS: Vector3(0.0, -0.12, 0.02), TORSO: Vector3(-0.08, -0.16, 0.0), R: Vector3(0.50, 0.44, -0.52), R_BLADE: Vector3(0.40, 0.78, 0.48), R_EDGE: Vector3(-0.2, 0.6, -0.7), MISC: Vector3(0.6, 0.0, 0.0)}), SMOOTH],
		[QUICK_DURATION, null, SMOOTH],
	]
	# Heaves the axe over his head on tiptoe, drops his whole weight behind it, has to pull it out of the ground: the
	# first tug fails.
	var buried := change(s, {HIPS: Vector3(0.0, -0.26, -0.24), HIPS_TURN: Vector3(-0.32, 0.0, 0.0), TORSO: Vector3(-0.54, 0.0, 0.0), HEAD: Vector3(0.64, 0.0, 0.0), R: Vector3(0.10, 0.16, -0.68), R_BLADE: Vector3(0.0, -0.16, -1.0), R_EDGE: Vector3(0.0, -1.0, 0.1),
			FOOT_L: Vector3(-0.32, 0.0, -0.36), FOOT_R: Vector3(0.32, 0.0, 0.26), MISC: Vector3(1.0, 0.0, -0.5), L_ELBOW: Vector3(-0.9, -0.3, 0.2), R_ELBOW: Vector3(0.9, -0.3, 0.2)})
	_moves[&"heavy"] = [
		[0.0, null, SMOOTH],
		[0.11, change(s, {HIPS: Vector3(0.0, -0.24, 0.08), HIPS_TURN: Vector3(-0.10, -0.24, 0.0), TORSO: Vector3(-0.30, -0.34, 0.0), HEAD: Vector3(0.30, 0.44, 0.0), R: Vector3(0.40, 0.26, -0.56), R_BLADE: Vector3(0.70, 0.56, 0.44), MISC: both}), SETTLE],
		[0.32, change(s, {HIPS: Vector3(0.0, 0.05, 0.08), HIPS_TURN: Vector3(0.14, -0.10, 0.0), TORSO: Vector3(0.36, -0.10, 0.0), HEAD: Vector3(-0.20, 0.08, 0.0), R: Vector3(0.26, 1.16, -0.32), R_BLADE: Vector3(0.40, 0.46, 0.80), R_EDGE: Vector3(0.0, 0.9, -0.45), MISC: Vector3(1.0, -0.7, -0.7),
				L_ELBOW: Vector3(-1.0, 0.2, -0.4), R_ELBOW: Vector3(1.0, 0.2, -0.2)}), SMOOTH],
		[HEAVY_IMPACT, buried, FAST],
		[0.48, change(buried, {HIPS: Vector3(0.0, -0.20, -0.22), TORSO: Vector3(-0.46, 0.0, 0.0), R: Vector3(0.10, 0.22, -0.66)}), SETTLE],
		[0.56, change(buried, {HIPS: Vector3(0.0, -0.28, -0.20), TORSO: Vector3(-0.58, 0.0, 0.0)}), SMOOTH],
		[0.66, change(buried, {HIPS: Vector3(0.0, -0.22, -0.04), HIPS_TURN: Vector3(-0.22, 0.06, 0.0), TORSO: Vector3(-0.42, 0.06, 0.04), HEAD: Vector3(0.52, 0.0, 0.0), R: Vector3(0.10, 0.20, -0.68)}), FLOW],
		[0.72, change(buried, {HIPS: Vector3(0.0, -0.27, -0.12), TORSO: Vector3(-0.52, 0.04, 0.02)}), FLOW],
		[0.88, change(buried, {HIPS: Vector3(0.0, -0.16, 0.12), HIPS_TURN: Vector3(-0.04, -0.20, 0.0), TORSO: Vector3(-0.08, -0.24, 0.0), HEAD: Vector3(0.20, 0.3, 0.0), R: Vector3(0.24, 0.40, -0.62), R_BLADE: Vector3(0.20, 0.44, -0.88)}), FLOW],
		[1.06, change(s, {HIPS: Vector3(0.0, -0.08, 0.06), TORSO: Vector3(0.10, -0.22, 0.0), R: Vector3(0.40, 0.64, -0.52), R_BLADE: Vector3(0.34, 0.92, 0.10), R_EDGE: Vector3(0.0, 0.3, -1.0), MISC: Vector3(0.7, 0.0, 0.0)}), FLOW],
		[HEAVY_DURATION, null, FLOW],
	]
	# Breathes in until the chest is full, then roars with the whole body and beats the axe through the air.
	var roar := change(s, {HIPS: Vector3(0.0, -0.18, 0.0), HIPS_TURN: Vector3(0.06, 0.0, 0.0), TORSO: Vector3(0.28, 0.0, 0.0), HEAD: Vector3(0.42, 0.0, 0.0), R: Vector3(1.10, 0.96, -0.20), R_BLADE: Vector3(0.45, 0.88, 0.0), R_EDGE: Vector3(0.0, 0.0, -1.0), L: Vector3(-1.10, 0.90, -0.24),
			L_EDGE: Vector3(0.0, 0.0, -1.0), FOOT_L: Vector3(-0.36, 0.0, -0.06), FOOT_R: Vector3(0.36, 0.0, 0.06)})
	_moves[&"roar"] = [
		[0.0, null, SMOOTH],
		[0.13, change(s, {HIPS: Vector3(0.0, -0.22, 0.0), HIPS_TURN: Vector3(-0.16, 0.0, 0.0), TORSO: Vector3(-0.46, 0.0, 0.0), HEAD: Vector3(-0.20, 0.0, 0.0), R: Vector3(0.40, 0.30, -0.54), R_BLADE: Vector3(0.70, 0.60, -0.40), L: Vector3(-0.40, 0.30, -0.54), FOOT_L: Vector3(-0.36, 0.0, -0.06), FOOT_R: Vector3(0.36, 0.0, 0.06)}), SETTLE],
		[0.24, roar, FAST],
		[0.31, change(roar, {TORSO: Vector3(0.22, 0.08, 0.05), HEAD: Vector3(0.36, 0.10, 0.0)}), SMOOTH],
		[0.39, change(roar, {TORSO: Vector3(0.30, -0.08, -0.05), HEAD: Vector3(0.44, -0.10, 0.0)}), SMOOTH],
		[0.48, change(roar, {TORSO: Vector3(0.24, 0.04, 0.02), HEAD: Vector3(0.36, 0.05, 0.0)}), SMOOTH],
		[0.70, null, SMOOTH],
	]
	# Both fists in the ground, the back tears the rock out, it goes overhead and is thrown with a step.
	var down := change(s, {HIPS: Vector3(0.0, -0.32, 0.12), HIPS_TURN: Vector3(-0.42, 0.0, 0.0), TORSO: Vector3(-0.62, 0.0, 0.0), HEAD: Vector3(0.62, 0.0, 0.0), R: Vector3(0.50, 0.16, -0.46), L: Vector3(-0.50, 0.16, -0.46), R_BLADE: Vector3(0.90, 0.20, 0.40), L_EDGE: Vector3(1.0, 0.0, 0.0),
			R_ELBOW: Vector3(1.0, 0.0, 0.3), L_ELBOW: Vector3(-1.0, 0.0, 0.3), FOOT_L: Vector3(-0.36, 0.0, -0.10), FOOT_R: Vector3(0.36, 0.0, -0.06)})
	var overhead := change(s, {HIPS: Vector3(0.0, -0.06, 0.02), HIPS_TURN: Vector3(0.04, 0.0, 0.0), TORSO: Vector3(0.14, 0.0, 0.0), HEAD: Vector3(0.0, 0.0, 0.0), R: Vector3(0.52, 1.36, -0.16), L: Vector3(-0.52, 1.36, -0.16), R_BLADE: Vector3(0.80, 0.10, 0.60), L_EDGE: Vector3(0.0, 1.0, 0.0),
			R_ELBOW: Vector3(1.0, 0.0, 0.2), L_ELBOW: Vector3(-1.0, 0.0, 0.2), FOOT_L: Vector3(-0.34, 0.0, -0.10), FOOT_R: Vector3(0.34, 0.0, 0.10)})
	_moves[&"lift"] = [
		[0.0, null, SMOOTH],
		[0.16, down, SETTLE],
		[0.26, change(down, {HIPS: Vector3(0.0, -0.28, 0.14), TORSO: Vector3(-0.56, 0.0, 0.03)}), SMOOTH],
		[0.42, change(down, {HIPS: Vector3(0.0, -0.22, 0.08), HIPS_TURN: Vector3(-0.16, 0.0, 0.0), TORSO: Vector3(-0.20, 0.0, 0.0), HEAD: Vector3(0.24, 0.0, 0.0), R: Vector3(0.50, 0.50, -0.66), L: Vector3(-0.50, 0.50, -0.66)}), FLOW],
		[0.58, change(overhead, {HIPS: Vector3(0.0, 0.0, 0.02), R: Vector3(0.52, 1.30, -0.32), L: Vector3(-0.52, 1.30, -0.32)}), FLOW],
		[0.66, overhead, SMOOTH],
		[0.72, change(overhead, {HIPS: Vector3(0.0, -0.10, 0.10), TORSO: Vector3(0.34, 0.0, 0.0), HEAD: Vector3(-0.20, 0.0, 0.0), R: Vector3(0.52, 1.26, 0.10), L: Vector3(-0.52, 1.26, 0.10)}), SMOOTH],
		[0.79, change(overhead, {HIPS: Vector3(0.0, -0.20, -0.24), HIPS_TURN: Vector3(-0.24, 0.0, 0.0), TORSO: Vector3(-0.46, 0.0, 0.0), HEAD: Vector3(0.56, 0.0, 0.0), R: Vector3(0.50, 0.62, -0.70), L: Vector3(-0.50, 0.62, -0.70), R_BLADE: Vector3(0.80, 0.50, -0.30), FOOT_L: Vector3(-0.30, 0.0, -0.46), FOOT_R: Vector3(0.32, 0.0, 0.26), MISC: Vector3(0.0, 0.0, -0.7)}), FAST],
		[0.88, change(overhead, {HIPS: Vector3(0.0, -0.22, -0.22), HIPS_TURN: Vector3(-0.26, 0.0, 0.0), TORSO: Vector3(-0.56, 0.0, 0.0), HEAD: Vector3(0.62, 0.0, 0.0), R: Vector3(0.54, 0.24, -0.56), L: Vector3(-0.54, 0.24, -0.56), R_BLADE: Vector3(0.80, 0.40, -0.40), FOOT_L: Vector3(-0.30, 0.0, -0.46), FOOT_R: Vector3(0.32, 0.0, 0.26), MISC: Vector3(0.0, 0.0, -0.7)}), SETTLE],
		[1.05, null, SMOOTH],
	]
	# Horns down, fists drawn back, thundering on.
	var charge := change(_run, {HIPS: Vector3(0.0, -0.16, -0.06), HIPS_TURN: Vector3(-0.36, 0.0, 0.0), TORSO: Vector3(-0.58, 0.0, 0.0), HEAD: Vector3(0.20, 0.0, 0.0), R: Vector3(0.90, 0.50, 0.20), R_BLADE: Vector3(0.50, 0.20, 0.84), L: Vector3(-0.90, 0.42, 0.20), L_EDGE: Vector3(0.6, 0.0, 0.8)})
	_moves[&"charge"] = [[0.0, null, SMOOTH], [0.10, change(charge, {HIPS: Vector3(0.0, -0.24, 0.04)}), SETTLE]]
	for i in 6:
		var left := 1.0 if i % 2 == 0 else -1.0
		_moves[&"charge"].append([0.10 + 0.085 * (i + 1), change(charge, {HIPS: Vector3(0.0, -0.18, -0.06), HIPS_TURN: Vector3(-0.36, 0.14 * left, 0.06 * left), TORSO: Vector3(-0.58, -0.16 * left, 0.0),
				FOOT_L: Vector3(-0.24, 0.0 if left > 0.0 else 0.20, -0.36 * left), FOOT_R: Vector3(0.24, 0.20 if left > 0.0 else 0.0, 0.36 * left), MISC: Vector3(0.0, 0.0 if left > 0.0 else -1.0, -1.0 if left > 0.0 else 0.0)}), SMOOTH])
	_moves[&"charge"].append([0.65, null, SMOOTH])


## The left hand slides along the shaft: far down while the axe is lifted, up to the other one as it falls.
func _gap(way: Vector3) -> float:
	return lerpf(0.20, 0.42, smoothstep(-0.8, 0.1, way.z))


func weapon_nodes() -> Array[Node3D]:
	return [_weapon_pivot]


func _skin_key() -> String:
	return "bulli"


func skin_stand() -> float:
	return 0.68


func skin_width() -> float:
	return 0.34


func lower_arm() -> float:
	return 0.37


func tail_bends(count: int) -> Array[Basis]:
	var bends: Array[Basis] = []
	for i in count:
		bends.append(_share_bend(_tail.rotation, count))
	return bends
