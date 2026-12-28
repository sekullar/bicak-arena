extends ActingModel
## Fismo third-person model: athletic fire warrior with living flame hair, torn ember coat, and huge two-handed scythe.

const QUICK_IMPACT := 0.16
const QUICK_DURATION := 0.60
const HEAVY_IMPACT := 0.36
const HEAVY_DURATION := 1.20

var _coat_tail_l: Node3D
var _coat_tail_r: Node3D
var _coat_tail_back: Node3D
var _weapon_pivot: Node3D
var _scythe: Node3D
var _burning := false


func _get_attack_duration(heavy: bool) -> float:
	return HEAVY_DURATION if heavy else QUICK_DURATION


func _get_attack_impact(heavy: bool) -> float:
	return HEAVY_IMPACT if heavy else QUICK_IMPACT


func _get_confetti_colors() -> PackedColorArray:
	return PackedColorArray([
		Color(1.0, 0.52, 0.08),
		Color(1.0, 0.88, 0.24),
		Color(0.76, 0.12, 0.10),
		Color(0.22, 0.18, 0.20),
	])


func set_burning(on: bool) -> void:
	_ensure_built()
	_burning = on
	FismoWeapon.set_weapon_burning(_scythe, on)


func _build_character(root: Node3D) -> void:
	var skin_body := _register_material(FismoWeapon.create_lava_skin_material(0.013, 0.0022, 16.5, 1.0, 0.0))
	var skin_face := _register_material(FismoWeapon.create_lava_skin_material(0.011, 0.0020, 21.0, 0.45, 0.95))
	var flame_hair_mat := _register_material(FismoWeapon.create_flame_material(0.011, 0.0019, 7.2, 0.045, 0.040, 1.55))
	var coat_mat := _register_material(FismoWeapon.create_ember_coat_material(Color(0.62, 0.11, 0.12), 0.014, 0.0022))
	var bronze := _register_material(FismoWeapon.create_bronze_material(0.012, 0.0022))

	var dark_cloth := _register_material(ToonMaterial.create(Color(0.16, 0.13, 0.16), 0.013))
	ToonMaterial.with_shadow_tint(dark_cloth, Color(0.32, 0.22, 0.38), 0.16)
	ToonMaterial.with_gradient(dark_cloth, 0.18, -0.45, 0.25, Color(0.76, 0.72, 0.82), Color(1.06, 1.02, 1.00))
	ToonMaterial.dress(dark_cloth, ToonMaterial.Kind.WOOL)

	var wrap_mat := _register_material(ToonMaterial.create(Color(0.32, 0.23, 0.22), 0.010))
	ToonMaterial.with_shadow_tint(wrap_mat, Color(0.38, 0.24, 0.38), 0.14)
	ToonMaterial.with_detail_outline(wrap_mat, 0.52)
	ToonMaterial.dress(wrap_mat, ToonMaterial.Kind.LINEN)

	var eye_glow := _register_material(ToonMaterial.create_emissive(
		Color(1.0, 0.86, 0.22), Color(1.0, 0.60, 0.08), 1.90, 0.005
	))
	ToonMaterial.with_detail_outline(eye_glow, 0.28)

	var face_dark := _register_material(ToonMaterial.create(Color(0.07, 0.05, 0.07), 0.005))
	ToonMaterial.with_detail_outline(face_dark, 0.22)

	_hips = Node3D.new()
	_hips.name = "Hips"
	_hips.position = Vector3(0.0, 0.90, 0.0)
	root.add_child(_hips)

	# Contoured athletic pelvis + warrior sash belt + ornate bronze buckle & clasps.
	var pelvis_mesh := ToonSculpt.cached("fismo_pelvis", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.145, 0.115, -0.09, 0.0, 0.80],
			[0.176, 0.138,  0.00, 0.0, 1.00],
			[0.158, 0.124,  0.09, 0.0, 0.92],
		], 14, true, true, 0.02, 2.0, 0.0, 0.94)
	)
	_add_part(_hips, pelvis_mesh, dark_cloth, "Pelvis")

	var belt_mesh := FismoWeapon.merge_cached("fismo_belt_straps", func() -> Array:
		var sash := ToonSculpt.sculpted_lathe([
			[0.176, 0.142, 0.010, 0.0, 0.82],
			[0.196, 0.156, 0.058, 0.0, 1.06],
			[0.178, 0.144, 0.106, 0.0, 0.86],
		], 14, true, true, 0.03, 5.0, 0.0, 0.65)
		var pouch := ToonSculpt.chamfered_block(Vector3(0.056, 0.095, 0.082), 0.013, 0.94, 0.92, 0.88, 0.44)
		return [
			[sash, Transform3D.IDENTITY],
			[pouch, FismoWeapon.xf(Vector3(-0.188, 0.022, -0.02), Vector3(0.0, 0.0, -8.0))],
			[pouch, FismoWeapon.xf(Vector3( 0.188, 0.022, -0.02), Vector3(0.0, 0.0,  8.0))],
		]
	)
	_add_part(_hips, belt_mesh, wrap_mat, "BeltStraps")

	var belt_bronze := FismoWeapon.merge_cached("fismo_belt_bronze", func() -> Array:
		var buckle := ToonSculpt.chamfered_block(Vector3(0.112, 0.082, 0.040), 0.012, 1.0, 0.86, 0.94, 0.48)
		var trim := ToonSculpt.sculpted_lathe([
			[0.194, 0.154, -0.010, 0.0, 0.86],
			[0.203, 0.162,  0.000, 0.0, 1.08],
			[0.194, 0.154,  0.010, 0.0, 0.86],
		], 14, true, true, 0.0, 2.0, 0.0, 0.42)
		var clasp := ToonSculpt.chamfered_block(Vector3(0.034, 0.044, 0.046), 0.008, 1.0, 0.86, 1.0, 0.34)
		return [
			[buckle, FismoWeapon.xf(Vector3(0.0, 0.058, -0.155))],
			[trim, FismoWeapon.xf(Vector3(0.0, 0.098, 0.0))],
			[clasp, FismoWeapon.xf(Vector3(-0.210, 0.045, -0.02))],
			[clasp, FismoWeapon.xf(Vector3( 0.210, 0.045, -0.02))],
		]
	)
	_add_part(_hips, belt_bronze, bronze, "BeltBronze")

	# Three articulated torn dark-red long coat tails with smoldering ember edges.
	var side_tail_mesh := ToonSculpt.cached("fismo_coat_tail_side", func() -> ArrayMesh:
		return FismoWeapon.build_torn_panel(0.205, 0.265, 0.62, 0.026, 3, 0.105, 0.020, 0.86)
	)
	var back_tail_mesh := ToonSculpt.cached("fismo_coat_tail_back", func() -> ArrayMesh:
		return FismoWeapon.build_torn_panel(0.295, 0.385, 0.68, 0.028, 4, 0.125, 0.024, 0.88)
	)
	_coat_tail_l = Node3D.new()
	_coat_tail_l.name = "CoatTailL"
	_coat_tail_l.position = Vector3(-0.165, 0.04, 0.005)
	_hips.add_child(_coat_tail_l)
	_add_part(_coat_tail_l, side_tail_mesh, coat_mat, "CoatTailLMesh", Vector3.ZERO, Vector3(78.0, -72.0, 0.0))

	_coat_tail_r = Node3D.new()
	_coat_tail_r.name = "CoatTailR"
	_coat_tail_r.position = Vector3(0.165, 0.04, 0.005)
	_hips.add_child(_coat_tail_r)
	_add_part(_coat_tail_r, side_tail_mesh, coat_mat, "CoatTailRMesh", Vector3.ZERO, Vector3(78.0, 72.0, 0.0))

	_coat_tail_back = Node3D.new()
	_coat_tail_back.name = "CoatTailBack"
	_coat_tail_back.position = Vector3(0.0, 0.045, 0.125)
	_hips.add_child(_coat_tail_back)
	_add_part(_coat_tail_back, back_tail_mesh, coat_mat, "CoatTailBackMesh", Vector3.ZERO, Vector3(76.0, 0.0, 0.0))

	# Athletic legs with wrapped calves, bronze knee guards, and armored boots (feet at y = 0).
	_left_leg = _build_leg(-0.122, dark_cloth, wrap_mat, bronze, true)
	_right_leg = _build_leg(0.122, dark_cloth, wrap_mat, bronze, false)
	_hips.add_child(_left_leg)
	_hips.add_child(_right_leg)

	# Athletic muscular torso with bold open-front torn crimson coat and snug bronze pauldron.
	_torso = Node3D.new()
	_torso.name = "Torso"
	_torso.position = Vector3(0.0, 0.08, 0.0)
	_hips.add_child(_torso)

	var torso_skin_mesh := FismoWeapon.merge_cached("fismo_torso_skin", func() -> Array:
		var chest := ToonSculpt.sculpted_lathe([
			[0.148, 0.112, 0.00,  0.00, 0.80],
			[0.175, 0.128, 0.14, -0.006, 0.96],
			[0.232, 0.162, 0.30, -0.014, 1.05],
			[0.222, 0.152, 0.42, -0.004, 1.02],
			[0.105, 0.096, 0.47,  0.000, 0.88],
		], 16, true, true, 0.032, 2.0, 0.0, 0.98)
		var pec := ToonSculpt.sculpted_lathe([
			[0.072, 0.046, -0.068, 0.0, 0.84],
			[0.102, 0.062,  0.000, 0.0, 1.05],
			[0.076, 0.046,  0.065, 0.0, 0.92],
		], 10, true, true, 0.0, 2.0, 0.0, 0.38)
		var neck := ToonSculpt.sculpted_lathe([
			[0.076, 0.074, 0.43, 0.0, 0.84],
			[0.068, 0.068, 0.51, 0.0, 0.96],
			[0.065, 0.066, 0.56, 0.0, 0.94],
		], 10, true, true, 0.0, 2.0, 0.0, 0.85)
		return [
			[chest, Transform3D.IDENTITY],
			[pec, FismoWeapon.xf(Vector3(-0.088, 0.315, -0.128), Vector3(8.0, 14.0, -6.0))],
			[pec, FismoWeapon.xf(Vector3( 0.088, 0.315, -0.128), Vector3(8.0, -14.0, 6.0))],
			[neck, Transform3D.IDENTITY],
		]
	)
	_add_part(_torso, torso_skin_mesh, skin_body, "TorsoSkin")

	# Open-front torn dark red coat with wider front lapels framing chest + bold upturned collar.
	var coat_upper := ToonSculpt.cached("fismo_coat_upper_v2", func() -> ArrayMesh:
		return _build_open_coat_upper()
	)
	_add_part(_torso, coat_upper, coat_mat, "CoatUpper")

	# Asymmetric forged layered bronze shoulder piece (seated snug on left shoulder) + clasps.
	var bronze_armor := FismoWeapon.merge_cached("fismo_torso_bronze_v2", func() -> Array:
		var pauldron_main := ToonSculpt.sculpted_lathe([
			[0.132, 0.144, -0.078, 0.0, 0.78],
			[0.156, 0.168, -0.012, 0.0, 1.02],
			[0.122, 0.132,  0.062, 0.0, 1.08],
			[0.056, 0.062,  0.108, 0.0, 1.02],
		], 10, true, true, 0.055, 4.0, 0.0, 0.95)
		var pauldron_tier := ToonSculpt.sculpted_lathe([
			[0.148, 0.160, -0.092, 0.0, 0.84],
			[0.166, 0.178, -0.066, 0.0, 1.08],
			[0.150, 0.162, -0.042, 0.0, 0.90],
		], 10, true, true, 0.03, 4.0, 0.0, 0.56)
		var pauldron_fin := ToonSculpt.ridged_knife_blade([
			[ 0.02, -0.038, -0.008, 0.010, 0.042, 0.026, 0.018, 0.88],
			[-0.08, -0.048, -0.010, 0.012, 0.050, 0.022, 0.014, 1.06],
			[-0.18, -0.012, -0.002, 0.004, 0.014, 0.008, 0.005, 1.12],
		], 0.82)
		var pauldron_rivets := ToonSculpt.rivet_ring(6, 0.154, 0.166, -0.012, 0.011, 0.008, 0.0, 0.28)
		var chest_clasp := ToonSculpt.chamfered_block(Vector3(0.064, 0.072, 0.030), 0.010, 1.0, 0.80, 0.98, 0.44)
		var back_emblem := ToonSculpt.chamfered_block(Vector3(0.118, 0.155, 0.036), 0.014, 1.0, 0.82, 0.96, 0.46)
		var px := FismoWeapon.xf(Vector3(-0.242, 0.395, -0.006), Vector3(4.0, 8.0, 32.0))
		var fin_x := px * FismoWeapon.xf(Vector3(-0.04, 0.085, 0.0), Vector3(-28.0, -90.0, 0.0))
		return [
			[pauldron_main, px],
			[pauldron_tier, px],
			[pauldron_fin, fin_x],
			[pauldron_rivets, px],
			[chest_clasp, FismoWeapon.xf(Vector3(-0.102, 0.342, -0.174), Vector3(-6.0, 14.0, -24.0))],
			[chest_clasp, FismoWeapon.xf(Vector3( 0.132, 0.382, -0.150), Vector3(-8.0, -18.0, 14.0), Vector3(0.76, 0.76, 0.76))],
			[back_emblem, FismoWeapon.xf(Vector3(0.0, 0.305, 0.180))],
		]
	)
	_add_part(_torso, bronze_armor, bronze, "BronzeArmor")

	# Diagonal charred leather chest strap anchoring the bronze pauldron.
	var straps_mesh := ToonSculpt.cached("fismo_chest_strap", func() -> ArrayMesh:
		return ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(-0.22, 0.43, -0.07),
				Vector3(-0.10, 0.33, -0.175),
				Vector3( 0.05, 0.18, -0.165),
				Vector3( 0.16, 0.05, -0.105),
				Vector3( 0.17, 0.04,  0.085),
				Vector3( 0.06, 0.22,  0.172),
				Vector3(-0.12, 0.38,  0.155),
				Vector3(-0.22, 0.43,  0.04),
			]),
			PackedFloat32Array([0.026, 0.027, 0.026, 0.025, 0.025, 0.026, 0.027, 0.026]),
			PackedFloat32Array([0.85, 1.00, 1.02, 0.90, 0.88, 0.98, 0.96, 0.86]),
			8, Vector2(0.42, 1.25), true, true, 0.46
		)
	)
	_add_part(_torso, straps_mesh, dark_cloth, "ChestStrap")

	# --- HEAD, CHEEKY FIERCE FACE & LIVING FLAME HAIR (MAIN SILHOUETTE) ---
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, 0.50, 0.0)
	_torso.add_child(_head)

	var head_skin_mesh := FismoWeapon.merge_cached("fismo_head_skin", func() -> Array:
		var skull := ToonSculpt.sculpted_lathe([
			[0.062, 0.066, 0.005, -0.015, 0.82],
			[0.108, 0.114, 0.052, -0.022, 0.96],
			[0.136, 0.142, 0.118, -0.014, 1.04],
			[0.140, 0.146, 0.182, -0.006, 1.06],
			[0.120, 0.128, 0.238,  0.002, 1.00],
			[0.076, 0.084, 0.268,  0.006, 0.92],
		], 14, true, true, 0.025, 2.0, 0.0, 0.92)
		var nose := ToonSculpt.chamfered_block(Vector3(0.022, 0.032, 0.028), 0.006, 1.0, 0.68, 0.96, 0.0)
		var ear := ToonSculpt.chamfered_block(Vector3(0.026, 0.056, 0.042), 0.008, 0.92, 0.86, 0.88, 0.55)
		return [
			[skull, Transform3D.IDENTITY],
			[nose, FismoWeapon.xf(Vector3(0.0, 0.108, -0.142), Vector3(14.0, 0.0, 0.0))],
			[ear, FismoWeapon.xf(Vector3(-0.138, 0.125, 0.005), Vector3(0.0, 14.0, -10.0))],
			[ear, FismoWeapon.xf(Vector3( 0.138, 0.125, 0.005), Vector3(0.0, -14.0, 10.0))],
		]
	)
	_add_part(_head, head_skin_mesh, skin_face, "HeadSkin")

	# Bright molten amber eyes + bright cheeky side-grin glint!
	var eyes_mesh := FismoWeapon.merge_cached("fismo_eyes_v2", func() -> Array:
		var eye := ToonSculpt.chamfered_block(Vector3(0.054, 0.030, 0.022), 0.006, 1.0, 0.84, 1.04, 0.24)
		var smirk_glint := ToonSculpt.chamfered_block(Vector3(0.042, 0.011, 0.012), 0.003, 1.0, 0.85, 1.02, 0.16)
		return [
			[eye, FismoWeapon.xf(Vector3(-0.052, 0.132, -0.140), Vector3(0.0,  16.0, -14.0))],
			[eye, FismoWeapon.xf(Vector3( 0.052, 0.132, -0.140), Vector3(0.0, -16.0,  14.0))],
			[smirk_glint, FismoWeapon.xf(Vector3( 0.012, 0.068, -0.137), Vector3(0.0, -10.0, 16.0))],
		]
	)
	_add_part(_head, eyes_mesh, eye_glow, "BrightEyes")

	# Fierce dark eye-liner, asymmetric cocked eyebrows, and smirk framing.
	var face_details := FismoWeapon.merge_cached("fismo_face_details_v2", func() -> Array:
		var liner := ToonSculpt.chamfered_block(Vector3(0.066, 0.013, 0.024), 0.003, 1.0, 0.88, 0.90, 0.22)
		var brow := ToonSculpt.chamfered_block(Vector3(0.064, 0.015, 0.020), 0.004, 1.0, 0.86, 0.92, 0.24)
		var mouth_bg := ToonSculpt.chamfered_block(Vector3(0.056, 0.018, 0.014), 0.004, 1.0, 0.86, 0.90, 0.20)
		return [
			[liner, FismoWeapon.xf(Vector3(-0.054, 0.147, -0.142), Vector3(0.0,  16.0, -15.0))],
			[liner, FismoWeapon.xf(Vector3( 0.054, 0.147, -0.142), Vector3(0.0, -16.0,  15.0))],
			[brow,  FismoWeapon.xf(Vector3(-0.054, 0.168, -0.143), Vector3(0.0,  16.0, -20.0))],
			[brow,  FismoWeapon.xf(Vector3( 0.054, 0.176, -0.143), Vector3(0.0, -16.0,   8.0))],
			[mouth_bg, FismoWeapon.xf(Vector3(0.008, 0.068, -0.132), Vector3(0.0, -8.0, 14.0))],
		]
	)
	_add_part(_head, face_details, face_dark, "FaceDetails")

	# Cohesive sweeping living flame hair mane (scalp blaze base + 12 flowing flame locks).
	var flame_hair_mesh := ToonSculpt.cached("fismo_flame_hair_v2", func() -> ArrayMesh:
		return _build_flame_hair()
	)
	var hair_node := _add_part(_head, flame_hair_mesh, flame_hair_mat, "FlameHair")
	hair_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Muscular arms with torn sleeves, wrapped forearms, bronze cuffs, and charcoal-lava hands.
	_left_arm = _build_arm(-0.258, skin_body, coat_mat, wrap_mat, bronze, true)
	_right_arm = _build_arm(0.258, skin_body, coat_mat, wrap_mat, bronze, false)
	_torso.add_child(_left_arm)
	_torso.add_child(_right_arm)

	# Huge two-handed scythe attached to right forearm pivot (pommel clears ground y = 0 cleanly!).
	_weapon_pivot = Node3D.new()
	_weapon_pivot.name = "WeaponPivot"
	_weapon_pivot.position = Vector3(-0.02, -0.285, -0.025)
	_right_forearm.add_child(_weapon_pivot)

	_scythe = FismoWeapon.build_scythe(_toon_materials, _meshes, 1.0, 0.0022, true)
	_scythe.scale = Vector3.ONE * 1.10
	_scythe.position = Vector3(0.0, 0.12, 0.0)
	_weapon_pivot.add_child(_scythe)


func _build_open_coat_upper() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	# Open-front long coat wrapping around back, sides, and flaring into bold chest lapels + high popped collar!
	var y_rings: Array = [
		[0.01, 0.214, 0.172, 1.00], # Bottom hem -> ember edge
		[0.09, 0.216, 0.172, 0.50],
		[0.24, 0.254, 0.194, 0.16],
		[0.39, 0.264, 0.194, 0.10],
		[0.45, 0.186, 0.156, 0.25], # Neckline base
		[0.54, 0.212, 0.188, 0.65], # High upturned popped collar mid
		[0.62, 0.232, 0.204, 1.00], # Top jagged popped collar rim -> ember edge
	]
	var a_segs := 14
	var thick := 0.024
	var out_grid: Array[PackedVector3Array] = []
	var in_grid: Array[PackedVector3Array] = []
	var col_grid: Array[PackedColorArray] = []
	var uv_grid: Array[PackedVector2Array] = []

	for r in y_rings.size():
		var spec: Array = y_rings[r]
		var y_base: float = float(spec[0])
		var rx: float = float(spec[1])
		var rz: float = float(spec[2])
		var uvy: float = float(spec[3])
		# Wider wrap (150 deg) shows bold dark-red lapels framing the open lava chest!
		var max_ang := deg_to_rad(148.0 if r < 4 else (136.0 if r == 4 else 118.0))
		var vo := PackedVector3Array()
		var vi := PackedVector3Array()
		var vc := PackedColorArray()
		var vu := PackedVector2Array()
		vo.resize(a_segs + 1)
		vi.resize(a_segs + 1)
		vc.resize(a_segs + 1)
		vu.resize(a_segs + 1)
		for s in a_segs + 1:
			var u := float(s) / float(a_segs)
			var ang := lerpf(-max_ang, max_ang, u)
			var sx := sin(ang)
			var cz := cos(ang)
			var y := y_base
			if r >= 5:
				y += (0.048 * cz + 0.020 * absf(sx)) * (1.0 if r == 6 else 0.5)
			elif r == 0:
				y -= absf(sin(u * PI * 5.0)) * 0.025
			vo[s] = Vector3(sx * rx, y, cz * rz)
			vi[s] = Vector3(sx * (rx - thick), y, cz * (rz - thick))
			var sh := 0.88 + 0.16 * maxf(cz, -0.3)
			vc[s] = Color(sh, sh, sh, 0.92)
			# Lapel front vertical edges also catch subtle ember char near bottom/top.
			vu[s] = Vector2(u, uvy)
		out_grid.append(vo)
		in_grid.append(vi)
		col_grid.append(vc)
		uv_grid.append(vu)

	var r_last := y_rings.size() - 1
	for r in r_last:
		for s in a_segs:
			_quad_uv(st, out_grid[r][s], col_grid[r][s], uv_grid[r][s],
				out_grid[r][s + 1], col_grid[r][s + 1], uv_grid[r][s + 1],
				out_grid[r + 1][s + 1], col_grid[r + 1][s + 1], uv_grid[r + 1][s + 1],
				out_grid[r + 1][s], col_grid[r + 1][s], uv_grid[r + 1][s])
			_quad_uv(st, in_grid[r][s], col_grid[r][s], uv_grid[r][s],
				in_grid[r + 1][s], col_grid[r + 1][s], uv_grid[r + 1][s],
				in_grid[r + 1][s + 1], col_grid[r + 1][s + 1], uv_grid[r + 1][s + 1],
				in_grid[r][s + 1], col_grid[r][s + 1], uv_grid[r][s + 1])

	for r in r_last:
		_quad_uv(st, out_grid[r][0], col_grid[r][0], uv_grid[r][0],
			out_grid[r + 1][0], col_grid[r + 1][0], uv_grid[r + 1][0],
			in_grid[r + 1][0], col_grid[r + 1][0], uv_grid[r + 1][0],
			in_grid[r][0], col_grid[r][0], uv_grid[r][0])
		_quad_uv(st, out_grid[r][a_segs], col_grid[r][a_segs], uv_grid[r][a_segs],
			in_grid[r][a_segs], col_grid[r][a_segs], uv_grid[r][a_segs],
			in_grid[r + 1][a_segs], col_grid[r + 1][a_segs], uv_grid[r + 1][a_segs],
			out_grid[r + 1][a_segs], col_grid[r + 1][a_segs], uv_grid[r + 1][a_segs])
	for s in a_segs:
		_quad_uv(st, out_grid[0][s], col_grid[0][s], uv_grid[0][s],
			in_grid[0][s], col_grid[0][s], uv_grid[0][s],
			in_grid[0][s + 1], col_grid[0][s + 1], uv_grid[0][s + 1],
			out_grid[0][s + 1], col_grid[0][s + 1], uv_grid[0][s + 1])
		_quad_uv(st, out_grid[r_last][s], col_grid[r_last][s], uv_grid[r_last][s],
			out_grid[r_last][s + 1], col_grid[r_last][s + 1], uv_grid[r_last][s + 1],
			in_grid[r_last][s + 1], col_grid[r_last][s + 1], uv_grid[r_last][s + 1],
			in_grid[r_last][s], col_grid[r_last][s], uv_grid[r_last][s])

	st.index()
	st.generate_normals()
	return st.commit()


func _build_flame_hair() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	# Cohesive blazing scalp cap hugging the upper cranium so flame locks emerge seamlessly from his head!
	var cap_rings := [
		[0.144, 0.150, 0.168,  0.008, 0.10],
		[0.148, 0.156, 0.215,  0.015, 0.22],
		[0.130, 0.142, 0.258,  0.022, 0.36],
		[0.082, 0.092, 0.292,  0.032, 0.52],
	]
	var segs := 12
	var rings: Array[PackedVector3Array] = []
	var cols: Array[Color] = []
	for r_raw in cap_rings:
		var d: Array = r_raw
		var rx: float = float(d[0])
		var rz: float = float(d[1])
		var y: float = float(d[2])
		var zo: float = float(d[3])
		var h: float = float(d[4])
		var pts := PackedVector3Array()
		pts.resize(segs)
		for s in segs:
			var a := TAU * float(s) / float(segs)
			# Dip hairline cleanly around temples/nape while framing forehead high!
			var front_lift := maxf(-sin(a), 0.0) * 0.025
			pts[s] = Vector3(cos(a) * rx, y + front_lift, sin(a) * rz + zo)
		rings.append(pts)
		cols.append(Color(h, 0.0, 1.0, 0.85))
	for r in rings.size() - 1:
		for s in segs:
			var ns := (s + 1) % segs
			FismoWeapon._quad_c(st, rings[r][s], cols[r], rings[r][ns], cols[r],
				rings[r + 1][ns], cols[r + 1], rings[r + 1][s], cols[r + 1])

	# Swept-back, overlapping anime fire-warrior flame locks (strong cohesive orange-red blazing mane!).
	var tongues: Array = [
		# Tall hero central flame crest sweeping dramatically up and back.
		[PackedVector3Array([
			Vector3( 0.00, 0.22, -0.04),
			Vector3( 0.01, 0.31,  0.01),
			Vector3(-0.01, 0.40,  0.09),
			Vector3( 0.00, 0.48,  0.19),
		]), PackedFloat32Array([0.092, 0.076, 0.046, 0.007]), 0.05, Vector2(1.05, 0.82), 0.14],
		# Bold front-left flame wave sweeping backward & slightly up (cheeky asymmetric hair!).
		[PackedVector3Array([
			Vector3(-0.05, 0.21, -0.08),
			Vector3(-0.10, 0.29, -0.05),
			Vector3(-0.13, 0.37,  0.03),
			Vector3(-0.12, 0.44,  0.13),
		]), PackedFloat32Array([0.078, 0.064, 0.038, 0.007]), 0.18, Vector2(0.96, 0.80), 0.16],
		# Bold front-right flame wave sweeping backward.
		[PackedVector3Array([
			Vector3( 0.06, 0.21, -0.07),
			Vector3( 0.11, 0.28, -0.03),
			Vector3( 0.14, 0.36,  0.05),
			Vector3( 0.13, 0.42,  0.15),
		]), PackedFloat32Array([0.074, 0.060, 0.036, 0.007]), 0.31, Vector2(0.94, 0.80), 0.16],
		# Swept forehead fire bang curving cheekily over left temple.
		[PackedVector3Array([
			Vector3( 0.03, 0.22, -0.11),
			Vector3(-0.02, 0.20, -0.150),
			Vector3(-0.07, 0.16, -0.156),
		]), PackedFloat32Array([0.046, 0.032, 0.006]), 0.44, Vector2(1.15, 0.50), 0.20],
		# Left & right temple flare locks sweeping back past ears.
		[PackedVector3Array([
			Vector3(-0.11, 0.18, -0.03),
			Vector3(-0.16, 0.23,  0.05),
			Vector3(-0.19, 0.29,  0.15),
			Vector3(-0.17, 0.34,  0.25),
		]), PackedFloat32Array([0.068, 0.054, 0.034, 0.006]), 0.56, Vector2(0.84, 0.96), 0.18],
		[PackedVector3Array([
			Vector3( 0.11, 0.18, -0.03),
			Vector3( 0.16, 0.23,  0.05),
			Vector3( 0.19, 0.29,  0.15),
			Vector3( 0.17, 0.34,  0.25),
		]), PackedFloat32Array([0.068, 0.054, 0.034, 0.006]), 0.68, Vector2(0.84, 0.96), 0.18],
		# Long flowing rear blaze mane (unmistakable silhouette from side & back!).
		[PackedVector3Array([
			Vector3( 0.00, 0.20,  0.07),
			Vector3( 0.00, 0.26,  0.16),
			Vector3( 0.01, 0.33,  0.27),
			Vector3( 0.00, 0.39,  0.37),
		]), PackedFloat32Array([0.092, 0.074, 0.044, 0.007]), 0.79, Vector2(1.08, 0.82), 0.20],
		[PackedVector3Array([
			Vector3(-0.08, 0.17,  0.08),
			Vector3(-0.12, 0.21,  0.18),
			Vector3(-0.13, 0.26,  0.30),
		]), PackedFloat32Array([0.068, 0.050, 0.007]), 0.87, Vector2(0.88, 0.92), 0.22],
		[PackedVector3Array([
			Vector3( 0.08, 0.17,  0.08),
			Vector3( 0.12, 0.21,  0.18),
			Vector3( 0.13, 0.26,  0.30),
		]), PackedFloat32Array([0.068, 0.050, 0.007]), 0.94, Vector2(0.88, 0.92), 0.22],
		# Lower nape fire wisps wrapping cleanly above collar.
		[PackedVector3Array([
			Vector3(-0.08, 0.12,  0.07),
			Vector3(-0.10, 0.13,  0.16),
			Vector3(-0.08, 0.17,  0.25),
		]), PackedFloat32Array([0.054, 0.038, 0.007]), 0.24, Vector2(0.85, 0.90), 0.24],
		[PackedVector3Array([
			Vector3( 0.08, 0.12,  0.07),
			Vector3( 0.10, 0.13,  0.16),
			Vector3( 0.08, 0.17,  0.25),
		]), PackedFloat32Array([0.054, 0.038, 0.007]), 0.61, Vector2(0.85, 0.90), 0.24],
	]

	for t_raw in tongues:
		var t: Array = t_raw
		FismoWeapon.add_flame_tongue(st, t[0] as PackedVector3Array, t[1] as PackedFloat32Array,
			float(t[2]), 6, t[3] as Vector2, 0.84, float(t[4]))

	st.index()
	st.generate_normals()
	return st.commit()


func _build_leg(
	x_offset: float,
	pants_mat: Material,
	wrap_mat: Material,
	bronze_mat: Material,
	is_left: bool
) -> Node3D:
	var hip := Node3D.new()
	hip.name = "LeftLeg" if is_left else "RightLeg"
	hip.position = Vector3(x_offset, -0.02, 0.0)

	var thigh_mesh := ToonSculpt.cached("fismo_thigh", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.068, 0.070, -0.44,  0.000, 0.80],
			[0.082, 0.086, -0.28, -0.006, 0.96],
			[0.094, 0.096, -0.12, -0.004, 1.04],
			[0.094, 0.092,  0.00,  0.000, 0.92],
		], 12, true, true, 0.025, 2.0, 0.0, 0.94)
	)
	_add_part(hip, thigh_mesh, pants_mat, "Thigh")

	var shin := Node3D.new()
	shin.name = "Shin"
	shin.position = Vector3(0.0, -0.44, 0.0)
	hip.add_child(shin)

	# Merged wrapped shin + heavy rugged warrior boot (sole bottom reaches y = -0.44 => world y = 0.0!).
	var shin_boot_mesh := FismoWeapon.merge_cached("fismo_shin_boot", func() -> Array:
		var wrap := ToonSculpt.helical_wrap(-0.34, 0.01, 0.056, 0.068, 4.5, 0.0045, 10, 5, Vector2(0.96, 1.06), 0.72)
		var boot := ToonSculpt.chamfered_block(Vector3(0.126, 0.112, 0.256), 0.028, 0.94, 0.86, 0.92, 0.94)
		var sole := ToonSculpt.chamfered_block(Vector3(0.134, 0.040, 0.268), 0.012, 0.98, 0.92, 0.82, 0.74)
		return [
			[wrap, Transform3D.IDENTITY],
			[boot, FismoWeapon.xf(Vector3(0.0, -0.384, -0.044))],
			[sole, FismoWeapon.xf(Vector3(0.0, -0.420, -0.044))],
		]
	)
	_add_part(shin, shin_boot_mesh, wrap_mat, "ShinBoot")

	var shin_bronze := FismoWeapon.merge_cached("fismo_shin_bronze", func() -> Array:
		var knee := ToonSculpt.chamfered_block(Vector3(0.102, 0.106, 0.056), 0.016, 0.94, 0.80, 0.98, 0.56)
		var collar := ToonSculpt.sculpted_lathe([
			[0.066, 0.074, -0.355, -0.01, 0.84],
			[0.076, 0.086, -0.325, -0.01, 1.08],
			[0.068, 0.076, -0.300, -0.01, 0.90],
		], 10, true, true, 0.0, 2.0, 0.0, 0.48)
		var toecap := ToonSculpt.chamfered_block(Vector3(0.112, 0.058, 0.090), 0.016, 1.0, 0.78, 1.02, 0.48)
		return [
			[knee, FismoWeapon.xf(Vector3(0.0, 0.008, -0.066), Vector3(-8.0, 0.0, 0.0))],
			[collar, Transform3D.IDENTITY],
			[toecap, FismoWeapon.xf(Vector3(0.0, -0.394, -0.136))],
		]
	)
	_add_part(shin, shin_bronze, bronze_mat, "ShinBronze")

	if is_left:
		_left_shin = shin
	else:
		_right_shin = shin
	return hip


func _build_arm(
	x_offset: float,
	skin_mat: Material,
	coat_mat: Material,
	wrap_mat: Material,
	bronze_mat: Material,
	is_left: bool
) -> Node3D:
	var shoulder := Node3D.new()
	shoulder.name = "LeftArm" if is_left else "RightArm"
	shoulder.position = Vector3(x_offset, 0.38, 0.0)
	var side := -1.0 if is_left else 1.0

	var upper_arm := ToonSculpt.cached("fismo_upper_arm", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.054, 0.054, -0.28,  0.000, 0.80],
			[0.068, 0.070, -0.15, -0.004, 1.02],
			[0.074, 0.072, -0.04, -0.002, 1.05],
			[0.066, 0.064,  0.01,  0.000, 0.90],
		], 12, true, true, 0.03, 2.0, 0.0, 0.94)
	)
	_add_part(shoulder, upper_arm, skin_mat, "UpperArmSkin")

	# Bold torn crimson sleeve with glowing ember edge (longer on left, ragged short on right!).
	var sleeve_key := "fismo_sleeve_v2_l" if is_left else "fismo_sleeve_v2_r"
	var sleeve_len := 0.25 if is_left else 0.17
	var sleeve_mesh := ToonSculpt.cached(sleeve_key, func() -> ArrayMesh:
		return _build_torn_sleeve(0.084, 0.094, sleeve_len)
	)
	_add_part(shoulder, sleeve_mesh, coat_mat, "TornSleeve")

	var forearm := Node3D.new()
	forearm.name = "Forearm"
	forearm.position = Vector3(0.0, -0.28, 0.0)
	shoulder.add_child(forearm)

	var forearm_wrap := FismoWeapon.merge_cached("fismo_forearm_wrap", func() -> Array:
		var wrap := ToonSculpt.helical_wrap(-0.260, 0.005, 0.048, 0.059, 4.5, 0.0042, 12, 5, Vector2.ONE, 0.74)
		var palm_wrap := ToonSculpt.chamfered_block(Vector3(0.082, 0.068, 0.078), 0.018, 0.96, 0.92, 0.92, 0.68)
		return [
			[wrap, Transform3D.IDENTITY],
			[palm_wrap, FismoWeapon.xf(Vector3(0.0, -0.278, -0.008))],
		]
	)
	_add_part(forearm, forearm_wrap, wrap_mat, "ForearmWrap")

	var hand_key := "fismo_hand_skin_%s" % ("l" if is_left else "r")
	var hand_skin := FismoWeapon.merge_cached(hand_key, func() -> Array:
		var fingers := ToonSculpt.chamfered_block(Vector3(0.074, 0.058, 0.062), 0.016, 0.94, 0.86, 0.96, 0.62)
		var thumb := ToonSculpt.chamfered_block(Vector3(0.032, 0.048, 0.046), 0.010, 0.94, 0.84, 0.98, 0.44)
		return [
			[fingers, FismoWeapon.xf(Vector3(0.0, -0.312, -0.022))],
			[thumb, FismoWeapon.xf(Vector3(-side * 0.044, -0.284, -0.034), Vector3(16.0, side * 18.0, 0.0))],
		]
	)
	_add_part(forearm, hand_skin, skin_mat, "HandSkin")

	var forearm_bronze := FismoWeapon.merge_cached("fismo_forearm_bronze", func() -> Array:
		var cuff := ToonSculpt.sculpted_lathe([
			[0.058, 0.058, -0.236, 0.0, 0.82],
			[0.070, 0.070, -0.196, 0.0, 1.08],
			[0.064, 0.064, -0.156, 0.0, 0.96],
			[0.054, 0.054, -0.140, 0.0, 0.80],
		], 12, true, true, 0.0, 2.0, 0.0, 0.54)
		var rivets := ToonSculpt.rivet_ring(5, 0.069, 0.069, -0.196, 0.0085, 0.006, 0.0, 0.26)
		var knuckle := ToonSculpt.chamfered_block(Vector3(0.086, 0.032, 0.048), 0.008, 1.0, 0.88, 0.98, 0.36)
		return [
			[cuff, Transform3D.IDENTITY],
			[rivets, Transform3D.IDENTITY],
			[knuckle, FismoWeapon.xf(Vector3(0.0, -0.298, -0.040))],
		]
	)
	_add_part(forearm, forearm_bronze, bronze_mat, "ForearmBronze")

	if is_left:
		_left_forearm = forearm
	else:
		_right_forearm = forearm
	return shoulder


func _build_torn_sleeve(r_top: float, r_bot: float, length: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var segs := 12
	var y_steps := 4
	var rings: Array[PackedVector3Array] = []
	var cols: Array[PackedColorArray] = []
	var uvs: Array[PackedVector2Array] = []

	for iy in y_steps + 1:
		var v := float(iy) / float(y_steps)
		var r := lerpf(r_top, r_bot, v)
		var pts := PackedVector3Array()
		var c_arr := PackedColorArray()
		var u_arr := PackedVector2Array()
		pts.resize(segs)
		c_arr.resize(segs)
		u_arr.resize(segs)
		for s in segs:
			var u := float(s) / float(segs)
			var a := TAU * u
			var jag := sin(u * TAU * 3.0 + 0.7) * 0.026 * smoothstep(0.45, 1.0, v)
			var y := 0.015 - v * length + jag
			pts[s] = Vector3(cos(a) * r, y, sin(a) * r)
			var sh := 0.88 + 0.14 * cos(a * 2.0)
			c_arr[s] = Color(sh, sh, sh, 0.84)
			u_arr[s] = Vector2(u, v)
		rings.append(pts)
		cols.append(c_arr)
		uvs.append(u_arr)

	for iy in y_steps:
		for s in segs:
			var ns := (s + 1) % segs
			_quad_uv(st, rings[iy][s], cols[iy][s], uvs[iy][s],
				rings[iy][ns], cols[iy][ns], uvs[iy][ns],
				rings[iy + 1][ns], cols[iy + 1][ns], uvs[iy + 1][ns],
				rings[iy + 1][s], cols[iy + 1][s], uvs[iy + 1][s])

	st.index()
	st.generate_normals()
	return st.commit()


func _apply_pose(delta: float) -> void:
	_act(delta)
	var run_ratio := clampf(_speed / 10.5, 0.0, 1.35)
	var torso_yaw := _chest_turn()

	# Dynamic billowing coat-tails responding to run speed, jump air, and body spin.
	var coat_speed := 3.4 + run_ratio * 8.5
	var flare := 0.14 + 0.42 * run_ratio + (0.28 if not _on_floor else 0.0)
	var wave := sin(_idle_time * coat_speed) * (0.06 + 0.12 * run_ratio)
	_coat_tail_back.rotation = Vector3(-flare + wave, -torso_yaw * 0.25, 0.0)
	_coat_tail_l.rotation = Vector3(wave * 0.7, 0.0, -flare * 0.75 - wave * 0.4)
	_coat_tail_r.rotation = Vector3(-wave * 0.7, 0.0, flare * 0.75 + wave * 0.4)


## Proud: chest out, chin up, the scythe across the body like a banner. He swings it from the hips.
func _make_moves() -> void:
	_heft = 30.0
	_pace = 2.6
	_life = 1.4
	_lead = 0.034
	_armed[0] = false
	_grip_gap = 0.24
	_right_weapon = _weapon_pivot
	_palm = Vector3(-0.02, 0.0, -0.025)
	_whole.append_array([&"slam", &"erupt"])
	var s := change(rest(), {
		HIPS: Vector3(0.0, -0.07, 0.0), HIPS_TURN: Vector3(0.0, -0.40, 0.0), TORSO: Vector3(0.02, 0.14, 0.0), HEAD: Vector3(0.0, 0.26, 0.04),
		R: Vector3(0.14, 0.14, -0.36), R_BLADE: Vector3(0.42, 0.88, -0.14), R_EDGE: Vector3(-0.7, 0.2, -0.7), MISC: Vector3(1.0, 0.0, 0.0),
		FOOT_L: Vector3(-0.15, 0.0, -0.22), FOOT_R: Vector3(0.18, 0.0, 0.20),
	})
	_stance = s
	_run = change(s, {
		HIPS: Vector3(0.0, -0.07, 0.0), HIPS_TURN: Vector3(-0.18, 0.0, 0.0), TORSO: Vector3(-0.22, 0.0, 0.0), HEAD: Vector3(0.36, 0.0, 0.0), R: Vector3(0.26, 0.10, -0.24), R_BLADE: Vector3(0.62, 0.56, 0.55), R_EDGE: Vector3(-0.3, 0.6, -0.7),
		FOOT_L: Vector3(-0.12, 0.0, 0.0), FOOT_R: Vector3(0.12, 0.0, 0.0),
	})
	_air = change(s, {
		HIPS: Vector3(0.0, 0.02, 0.0), HIPS_TURN: Vector3(-0.16, -0.20, 0.0), TORSO: Vector3(-0.06, 0.0, 0.0), HEAD: Vector3(0.20, 0.10, 0.0), R: Vector3(0.22, 0.36, -0.34), R_BLADE: Vector3(0.50, 0.80, 0.30),
		FOOT_L: Vector3(-0.13, 0.40, -0.26), FOOT_R: Vector3(0.14, 0.14, 0.28), MISC: Vector3(1.0, -0.3, -1.0),
	})
	# Reaps in a wide flat circle; the hips open it and close it.
	var step := change(s, {HIPS: Vector3(0.0, -0.17, -0.12), FOOT_R: Vector3(0.18, 0.0, -0.44), FOOT_L: Vector3(-0.18, 0.0, 0.26), MISC: Vector3(1.0, -0.7, 0.0)})
	_moves[&"right"] = [
		[0.0, null, SMOOTH],
		[0.085, change(s, {HIPS: Vector3(0.0, -0.13, 0.06), HIPS_TURN: Vector3(-0.04, -0.72, 0.0), TORSO: Vector3(-0.04, -0.72, -0.05), HEAD: Vector3(0.04, 1.10, 0.0), R: Vector3(0.40, 0.24, -0.10), R_BLADE: Vector3(0.80, 0.24, 0.54), R_EDGE: Vector3(0.5, -0.1, -0.84)}), SETTLE],
		[QUICK_IMPACT, change(step, {HIPS_TURN: Vector3(-0.10, 0.10, 0.0), TORSO: Vector3(-0.22, 0.20, 0.0), HEAD: Vector3(0.24, -0.20, 0.0), R: Vector3(0.12, 0.26, -0.44), R_BLADE: Vector3(0.24, 0.10, -0.96), R_EDGE: Vector3(-0.96, -0.05, -0.24)}), FAST],
		[0.24, change(step, {HIPS_TURN: Vector3(-0.10, 0.48, 0.0), TORSO: Vector3(-0.24, 0.70, 0.08), HEAD: Vector3(0.24, -0.80, 0.0), R: Vector3(-0.20, 0.20, -0.32), R_BLADE: Vector3(-0.92, 0.02, -0.36), R_EDGE: Vector3(-0.3, 0.0, 0.95)}), EVEN],
		[0.35, change(step, {HIPS_TURN: Vector3(-0.08, 0.56, 0.0), TORSO: Vector3(-0.20, 0.84, 0.10), HEAD: Vector3(0.20, -0.90, 0.0), R: Vector3(-0.22, 0.20, -0.22), R_BLADE: Vector3(-0.90, 0.10, 0.36), R_EDGE: Vector3(0.36, 0.0, 0.92)}), SETTLE],
		[0.48, change(s, {HIPS: Vector3(0.0, -0.08, 0.0), TORSO: Vector3(0.0, 0.30, 0.0), R: Vector3(0.0, 0.30, -0.42), R_BLADE: Vector3(-0.30, 0.94, 0.0), R_EDGE: Vector3(-0.6, -0.1, -0.7)}), SMOOTH],
		[QUICK_DURATION, null, SMOOTH],
	]
	var other := change(s, {HIPS: Vector3(0.0, -0.15, -0.10), FOOT_L: Vector3(-0.17, 0.0, -0.42), FOOT_R: Vector3(0.20, 0.0, 0.26)})
	_moves[&"left"] = [
		[0.0, null, SMOOTH],
		[0.085, change(s, {HIPS: Vector3(0.0, -0.20, 0.04), HIPS_TURN: Vector3(-0.10, 0.50, 0.0), TORSO: Vector3(-0.22, 0.72, 0.05), HEAD: Vector3(0.20, -0.90, 0.0), R: Vector3(-0.16, 0.06, -0.28), R_BLADE: Vector3(-0.84, -0.10, 0.52), R_EDGE: Vector3(-0.5, 0.1, -0.86)}), SETTLE],
		[QUICK_IMPACT, change(other, {HIPS_TURN: Vector3(-0.06, -0.14, 0.0), TORSO: Vector3(-0.12, -0.08, 0.0), HEAD: Vector3(0.14, 0.10, 0.0), R: Vector3(0.12, 0.28, -0.44), R_BLADE: Vector3(-0.10, 0.16, -0.98), R_EDGE: Vector3(0.98, 0.1, 0.0)}), FAST],
		[0.24, change(other, {HIPS_TURN: Vector3(-0.02, -0.56, 0.0), TORSO: Vector3(0.04, -0.60, -0.06), HEAD: Vector3(0.0, 0.90, 0.0), R: Vector3(0.38, 0.42, -0.22), R_BLADE: Vector3(0.88, 0.42, -0.20), R_EDGE: Vector3(0.2, 0.05, 0.98)}), EVEN],
		[0.35, change(other, {HIPS_TURN: Vector3(-0.02, -0.64, 0.0), TORSO: Vector3(0.06, -0.72, -0.08), HEAD: Vector3(0.0, 1.0, 0.0), R: Vector3(0.38, 0.48, -0.06), R_BLADE: Vector3(0.70, 0.56, 0.44), R_EDGE: Vector3(-0.5, 0.0, 0.86)}), SETTLE],
		[QUICK_DURATION, null, SMOOTH],
	]
	# Turns his back for an instant, the blade comes around over the shoulder and takes everything with it.
	var reap := change(step, {HIPS: Vector3(0.0, -0.26, -0.18), FOOT_R: Vector3(0.22, 0.0, -0.52), FOOT_L: Vector3(-0.22, 0.0, 0.32), MISC: Vector3(1.0, -0.9, 0.0)})
	_moves[&"heavy"] = [
		[0.0, null, SMOOTH],
		[0.12, change(s, {HIPS: Vector3(0.0, -0.20, 0.06), HIPS_TURN: Vector3(-0.06, -0.80, 0.0), TORSO: Vector3(-0.16, -0.70, 0.0), HEAD: Vector3(0.10, 1.10, 0.0), R: Vector3(0.36, 0.04, -0.14), R_BLADE: Vector3(0.70, -0.20, 0.68), R_EDGE: Vector3(0.6, 0.1, -0.7)}), SETTLE],
		[0.25, change(s, {HIPS: Vector3(0.0, -0.02, 0.04), HIPS_TURN: Vector3(0.06, -0.86, 0.0), TORSO: Vector3(0.24, -0.70, -0.10), HEAD: Vector3(-0.06, 1.20, 0.0), R: Vector3(0.34, 0.72, 0.0), R_BLADE: Vector3(0.36, 0.76, 0.54), R_EDGE: Vector3(0.5, 0.3, -0.8), MISC: Vector3(1.0, -0.4, -0.6)}), SMOOTH],
		[HEAVY_IMPACT, change(reap, {HIPS_TURN: Vector3(-0.14, 0.16, 0.0), TORSO: Vector3(-0.34, 0.22, 0.0), HEAD: Vector3(0.40, -0.20, 0.0), R: Vector3(0.12, 0.26, -0.46), R_BLADE: Vector3(0.20, 0.06, -0.98), R_EDGE: Vector3(-0.8, -0.6, -0.1)}), FAST],
		[0.46, change(reap, {HIPS_TURN: Vector3(-0.16, 0.60, 0.0), TORSO: Vector3(-0.42, 0.80, 0.12), HEAD: Vector3(0.46, -0.90, 0.0), R: Vector3(-0.20, 0.04, -0.30), R_BLADE: Vector3(-0.84, -0.42, -0.34), R_EDGE: Vector3(-0.3, -0.2, 0.94)}), EVEN],
		[0.66, change(reap, {HIPS_TURN: Vector3(-0.16, 0.70, 0.0), TORSO: Vector3(-0.44, 0.94, 0.14), HEAD: Vector3(0.48, -1.0, 0.0), R: Vector3(-0.22, 0.02, -0.18), R_BLADE: Vector3(-0.84, -0.44, 0.30), R_EDGE: Vector3(0.3, -0.1, 0.94)}), SETTLE],
		[0.90, change(s, {HIPS: Vector3(0.0, -0.10, -0.04), TORSO: Vector3(0.04, 0.36, 0.0), HEAD: Vector3(0.0, -0.1, 0.0), R: Vector3(-0.02, 0.32, -0.42), R_BLADE: Vector3(-0.34, 0.92, 0.10), R_EDGE: Vector3(-0.6, -0.2, -0.7)}), SMOOTH],
		[HEAVY_DURATION, null, SMOOTH],
	]
	# Rips the fire out of the ground: down into the knees, then up and wide with an open hand.
	_moves[&"erupt"] = [
		[0.0, null, SMOOTH],
		[0.13, change(s, {HIPS: Vector3(0.0, -0.36, 0.0), HIPS_TURN: Vector3(-0.26, -0.20, 0.0), TORSO: Vector3(-0.56, 0.20, 0.0), HEAD: Vector3(0.60, 0.0, 0.0), R: Vector3(0.44, 0.10, 0.02), R_BLADE: Vector3(0.70, 0.50, 0.50), L: Vector3(-0.10, -0.08, -0.46), L_EDGE: Vector3(0.0, -1.0, 0.0), FOOT_L: Vector3(-0.20, 0.0, -0.32), FOOT_R: Vector3(0.20, 0.0, 0.26), MISC: Vector3(0.0, 0.0, -0.7)}), SETTLE],
		[0.18, change(s, {HIPS: Vector3(0.0, -0.38, 0.0), HIPS_TURN: Vector3(-0.26, -0.20, 0.0), TORSO: Vector3(-0.60, 0.20, 0.0), HEAD: Vector3(0.62, 0.0, 0.0), R: Vector3(0.44, 0.10, 0.02), R_BLADE: Vector3(0.70, 0.50, 0.50), L: Vector3(-0.10, -0.10, -0.44), L_EDGE: Vector3(0.0, -1.0, 0.0), FOOT_L: Vector3(-0.20, 0.0, -0.32), FOOT_R: Vector3(0.20, 0.0, 0.26), MISC: Vector3(0.0, 0.0, -0.7)}), SMOOTH],
		[0.27, change(s, {HIPS: Vector3(0.0, -0.02, -0.04), HIPS_TURN: Vector3(0.10, -0.20, 0.0), TORSO: Vector3(0.24, -0.20, 0.0), HEAD: Vector3(-0.06, 0.20, 0.0), R: Vector3(0.52, 0.24, 0.02), R_BLADE: Vector3(0.70, 0.70, 0.10), L: Vector3(-0.34, 0.86, -0.26), L_EDGE: Vector3(0.3, 0.9, 0.0), FOOT_L: Vector3(-0.20, 0.0, -0.32), FOOT_R: Vector3(0.20, 0.0, 0.26), MISC: Vector3(0.0, 0.0, -0.8)}), FAST],
		[0.42, change(s, {HIPS: Vector3(0.0, -0.05, -0.02), HIPS_TURN: Vector3(0.06, -0.20, 0.0), TORSO: Vector3(0.18, -0.26, 0.0), HEAD: Vector3(0.0, 0.30, 0.0), R: Vector3(0.50, 0.20, 0.02), R_BLADE: Vector3(0.70, 0.70, 0.0), L: Vector3(-0.42, 0.78, -0.24), L_EDGE: Vector3(0.3, 0.9, 0.0), FOOT_L: Vector3(-0.20, 0.0, -0.32), FOOT_R: Vector3(0.20, 0.0, 0.26), MISC: Vector3(0.0, 0.0, -0.6)}), SETTLE],
		[0.60, null, SMOOTH],
	]
	# Paints the ring of fire around himself with the free hand.
	_moves[&"shield"] = [
		[0.0, null, SMOOTH],
		[0.10, change(s, {TORSO: Vector3(-0.10, 0.60, 0.0), HEAD: Vector3(0.06, -0.30, 0.0), L: Vector3(-0.46, 0.10, -0.10), L_EDGE: Vector3(0.0, 0.0, -1.0), R: Vector3(0.40, 0.16, -0.10), R_BLADE: Vector3(0.50, 0.84, 0.20), MISC: Vector3(0.0, 0.0, 0.0)}), FLOW],
		[0.21, change(s, {HIPS: Vector3(0.0, -0.12, 0.0), TORSO: Vector3(-0.06, 0.10, 0.0), HEAD: Vector3(0.0, 0.10, 0.0), L: Vector3(-0.10, 0.60, -0.48), L_EDGE: Vector3(0.0, 0.0, -1.0), R: Vector3(0.44, 0.16, -0.06), R_BLADE: Vector3(0.50, 0.84, 0.10), MISC: Vector3(0.0, 0.0, 0.0)}), FLOW],
		[0.32, change(s, {HIPS: Vector3(0.0, -0.14, 0.02), TORSO: Vector3(0.10, -0.40, 0.0), HEAD: Vector3(-0.04, 0.50, 0.0), L: Vector3(0.26, 0.36, -0.46), L_EDGE: Vector3(0.0, 0.0, -1.0), R: Vector3(0.48, 0.14, 0.0), R_BLADE: Vector3(0.50, 0.84, 0.0), MISC: Vector3(0.0, 0.0, 0.0)}), FLOW],
		[0.50, null, FLOW],
	]
	# Draws his palm along the blade and sets it alight.
	_moves[&"ignite"] = [
		[0.0, null, SMOOTH],
		[0.11, change(s, {HIPS_TURN: Vector3(0.0, -0.20, 0.0), TORSO: Vector3(-0.10, 0.10, 0.0), HEAD: Vector3(-0.16, 0.20, 0.0), R: Vector3(0.28, 0.10, -0.32), R_BLADE: Vector3(-0.50, 0.80, -0.26), L: Vector3(0.02, 0.36, -0.44), L_EDGE: Vector3(0.4, 0.0, -0.8), MISC: Vector3(0.0, 0.0, 0.0)}), SETTLE],
		[0.24, change(s, {HIPS_TURN: Vector3(0.0, -0.20, 0.0), TORSO: Vector3(0.06, 0.20, 0.0), HEAD: Vector3(0.10, 0.10, 0.0), R: Vector3(0.28, 0.12, -0.30), R_BLADE: Vector3(-0.50, 0.80, -0.26), L: Vector3(-0.26, 0.80, -0.36), L_EDGE: Vector3(0.4, 0.0, -0.8), MISC: Vector3(0.0, 0.0, 0.0)}), SMOOTH],
		[0.40, null, SMOOTH],
	]
	# Jumps, hangs with a hollow back, and brings the blade down with both knees.
	var hit := change(s, {HIPS: Vector3(0.0, -0.38, -0.14), HIPS_TURN: Vector3(-0.34, 0.0, 0.0), TORSO: Vector3(-0.56, 0.0, 0.0), HEAD: Vector3(0.66, 0.0, 0.0), R: Vector3(0.08, 0.04, -0.46), R_BLADE: Vector3(0.0, -0.16, -0.98), R_EDGE: Vector3(0.0, -1.0, 0.16), FOOT_L: Vector3(-0.24, 0.0, -0.34), FOOT_R: Vector3(0.24, 0.0, 0.22), MISC: Vector3(1.0, 0.0, -0.8)})
	_moves[&"slam"] = [
		[0.0, null, SMOOTH],
		[0.08, change(s, {HIPS: Vector3(0.0, -0.28, 0.0), TORSO: Vector3(-0.34, 0.0, 0.0), HEAD: Vector3(0.40, 0.0, 0.0), R: Vector3(0.20, -0.04, -0.30), R_BLADE: Vector3(0.30, -0.30, 0.90), R_EDGE: Vector3(0.0, 0.9, 0.3)}), SETTLE],
		[0.23, change(s, {HIPS: Vector3(0.0, 0.16, 0.06), HIPS_TURN: Vector3(0.20, 0.0, 0.0), TORSO: Vector3(0.40, 0.0, 0.0), HEAD: Vector3(-0.20, 0.0, 0.0), R: Vector3(0.10, 0.86, 0.02), R_BLADE: Vector3(0.10, 0.50, 0.86), R_EDGE: Vector3(0.0, 0.86, -0.5), FOOT_L: Vector3(-0.16, 0.34, 0.24), FOOT_R: Vector3(0.16, 0.30, 0.34), MISC: Vector3(1.0, -1.1, -1.1)}), SMOOTH],
		[0.35, hit, FAST],
		[0.42, change(hit, {HIPS: Vector3(0.0, -0.33, -0.14), TORSO: Vector3(-0.50, 0.0, 0.0)}), SETTLE],
		[0.52, change(hit, {HIPS: Vector3(0.0, -0.36, -0.12)}), SMOOTH],
		[0.75, null, SMOOTH],
	]
	# Draws the heat in at the hip until it shakes him, then holds the stream with both arms.
	var stream := change(s, {HIPS: Vector3(0.0, -0.24, -0.10), HIPS_TURN: Vector3(-0.18, -0.24, 0.0), TORSO: Vector3(-0.24, 0.20, 0.0), HEAD: Vector3(0.36, 0.06, 0.0), R: Vector3(0.20, 0.30, -0.50), R_BLADE: Vector3(0.66, 0.70, 0.26), L: Vector3(-0.10, 0.36, -0.54), L_EDGE: Vector3(0.0, 0.0, -1.0),
			FOOT_L: Vector3(-0.19, 0.0, -0.40), FOOT_R: Vector3(0.22, 0.0, 0.36), MISC: Vector3(0.0, 0.0, -0.4)})
	_moves[&"beam"] = [
		[0.0, null, SMOOTH],
		[0.20, change(s, {HIPS: Vector3(0.0, -0.22, 0.10), HIPS_TURN: Vector3(-0.06, -0.70, 0.0), TORSO: Vector3(-0.12, -0.40, 0.0), HEAD: Vector3(0.16, 1.0, 0.0), R: Vector3(0.44, 0.02, 0.04), R_BLADE: Vector3(0.40, 0.70, 0.56), L: Vector3(0.20, 0.02, -0.26), L_EDGE: Vector3(1.0, 0.0, 0.0), FOOT_L: Vector3(-0.18, 0.0, -0.36), FOOT_R: Vector3(0.22, 0.0, 0.34), MISC: Vector3(0.0, 0.0, 0.0)}), SMOOTH],
		[0.57, change(s, {HIPS: Vector3(0.0, -0.28, 0.14), HIPS_TURN: Vector3(-0.06, -0.80, 0.0), TORSO: Vector3(-0.18, -0.52, 0.0), HEAD: Vector3(0.22, 1.16, 0.0), R: Vector3(0.44, -0.02, 0.10), R_BLADE: Vector3(0.40, 0.70, 0.56), L: Vector3(0.24, -0.02, -0.20), L_EDGE: Vector3(1.0, 0.0, 0.0), FOOT_L: Vector3(-0.18, 0.0, -0.36), FOOT_R: Vector3(0.22, 0.0, 0.34), MISC: Vector3(0.0, 0.0, 0.0)}), SMOOTH],
		[0.65, stream, FAST],
		[0.70, change(stream, {HIPS: Vector3(0.0, -0.25, -0.04), TORSO: Vector3(-0.18, 0.20, 0.0)}), SETTLE],
		[0.80, stream, SMOOTH],
		[1.00, null, SMOOTH],
	]


func _adjust(pose: PackedVector3Array, _live: PackedVector3Array) -> PackedVector3Array:
	if _gesture == &"beam":
		var shake := smoothstep(0.10, 0.55, _gesture_time) * (1.0 - smoothstep(0.80, 0.95, _gesture_time))
		pose[L] += Vector3(sin(_idle_time * 53.0), sin(_idle_time * 47.0), 0.0) * 0.009 * shake
		pose[R] += Vector3(sin(_idle_time * 49.0), sin(_idle_time * 58.0), 0.0) * 0.007 * shake
		pose[TORSO] += Vector3(sin(_idle_time * 31.0), 0.0, sin(_idle_time * 37.0)) * 0.012 * shake
	return pose


static func _quad_uv(
	st: SurfaceTool,
	a: Vector3, ca: Color, ua: Vector2,
	b: Vector3, cb: Color, ub: Vector2,
	c: Vector3, cc: Color, uc: Vector2,
	d: Vector3, cd: Color, ud: Vector2
) -> void:
	st.set_color(ca)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_color(cb)
	st.set_uv(ub)
	st.add_vertex(b)
	st.set_color(cc)
	st.set_uv(uc)
	st.add_vertex(c)

	st.set_color(ca)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_color(cc)
	st.set_uv(uc)
	st.add_vertex(c)
	st.set_color(cd)
	st.set_uv(ud)
	st.add_vertex(d)


func weapon_nodes() -> Array[Node3D]:
	return [_scythe]


func _skin_key() -> String:
	return "fismo"


func _skin_look() -> Dictionary:
	return {"glow_own": 1.0, "glow_energy": 1.9}


func skin_stand() -> float:
	return 0.90


func skin_width() -> float:
	return 0.13
