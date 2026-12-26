class_name WeaponBuilder
extends RefCounted
## Builds unique-material cartoon weapons with statically cached sculpted meshes.


static func build_windy_blade(
	material_bucket: Array[ShaderMaterial],
	mesh_bucket: Array[MeshInstance3D],
	outline_scale := 1.0,
	distance_scale := 0.0022
) -> Node3D:
	var root := Node3D.new()
	root.name = "WindyBlade"

	var steel_mat := ToonMaterial.create_metal(
		Color(0.70, 0.80, 0.90), 0.010 * outline_scale, distance_scale
	)
	ToonMaterial.with_gradient(steel_mat, 0.22, -0.04, 0.04, Color(0.68, 0.78, 0.90), Color(1.06, 1.08, 1.10))

	var bevel_mat := ToonMaterial.create_metal(
		Color(0.95, 0.98, 1.00), 0.008 * outline_scale, distance_scale
	)
	bevel_mat.set_shader_parameter("metal_sheen", 0.85)
	bevel_mat.set_shader_parameter("specular_strength", 1.25)
	ToonMaterial.with_detail_outline(bevel_mat, 0.72)

	var fuller_dark_mat := ToonMaterial.create_metal(
		Color(0.16, 0.24, 0.34), 0.006 * outline_scale, distance_scale
	)
	ToonMaterial.with_detail_outline(fuller_dark_mat, 0.35)

	var edge_mat := ToonMaterial.create_emissive(
		Color(0.20, 0.96, 0.90), Color(0.14, 0.96, 0.90), 1.35, 0.008 * outline_scale, distance_scale
	)
	ToonMaterial.with_detail_outline(edge_mat, 0.48)

	var grip_mat := ToonMaterial.create(
		Color(0.15, 0.23, 0.33), 0.010 * outline_scale, 0.04, 0.22, Color.BLACK, 0.0, distance_scale
	)
	ToonMaterial.with_detail_outline(grip_mat, 0.75)
	ToonMaterial.dress(grip_mat, ToonMaterial.Kind.HIDE)

	var wrap_mat := ToonMaterial.create(
		Color(0.10, 0.48, 0.56), 0.007 * outline_scale, 0.05, 0.24, Color.BLACK, 0.0, distance_scale
	)
	ToonMaterial.with_detail_outline(wrap_mat, 0.42)
	ToonMaterial.dress(wrap_mat, ToonMaterial.Kind.LINEN)

	var gold_mat := ToonMaterial.create_metal(
		Color(1.00, 0.80, 0.18), 0.009 * outline_scale, distance_scale
	)
	ToonMaterial.with_shadow_tint(gold_mat, Color(0.56, 0.36, 0.46), 0.10)
	ToonMaterial.with_detail_outline(gold_mat, 0.68)

	material_bucket.append_array([
		steel_mat, bevel_mat, fuller_dark_mat, edge_mat, grip_mat, wrap_mat, gold_mat
	])

	# Main sculpted 6-facet steel blade along -Z with crisp central ridge and bevel.
	var blade_mesh := ToonSculpt.cached("windy_knife_main", func() -> ArrayMesh:
		var sections: Array = [
			[0.020,  -0.014, -0.001, 0.010, 0.018, 0.0125, 0.0075, 0.82],
			[-0.025, -0.024, -0.002, 0.017, 0.030, 0.0150, 0.0090, 0.94],
			[-0.105, -0.034, -0.002, 0.024, 0.046, 0.0155, 0.0092, 1.02],
			[-0.205, -0.028, -0.001, 0.022, 0.042, 0.0135, 0.0080, 1.04],
			[-0.315, -0.017,  0.000, 0.015, 0.030, 0.0100, 0.0058, 1.06],
			[-0.410, -0.006,  0.001, 0.007, 0.014, 0.0055, 0.0032, 1.08],
			[-0.468,  0.000,  0.001, 0.002, 0.003, 0.0018, 0.0012, 1.12],
		]
		return ToonSculpt.ridged_knife_blade(sections, 1.0)
	)
	_add_wpart(root, blade_mesh, steel_mat, "SteelBlade", mesh_bucket)

	# Separate bright sharpened bevel strip along the swept cutting edge (+X side).
	var bevel_mesh := ToonSculpt.cached("windy_knife_bevel", func() -> ArrayMesh:
		var sections: Array = [
			[-0.022, 0.016, 0.022, 0.028, 0.035, 0.0082, 0.0046, 0.98],
			[-0.108, 0.023, 0.032, 0.042, 0.053, 0.0086, 0.0048, 1.05],
			[-0.215, 0.021, 0.029, 0.039, 0.049, 0.0075, 0.0042, 1.08],
			[-0.330, 0.013, 0.019, 0.026, 0.033, 0.0052, 0.0028, 1.10],
			[-0.425, 0.005, 0.008, 0.011, 0.015, 0.0028, 0.0016, 1.12],
			[-0.475, 0.000, 0.001, 0.002, 0.003, 0.0014, 0.0010, 1.14],
		]
		return ToonSculpt.ridged_knife_blade(sections, 0.72)
	)
	_add_wpart(root, bevel_mesh, bevel_mat, "SharpBevel", mesh_bucket)

	# Luminous teal energy edge highlight along the razor tip and cutting curve.
	var edge_mesh := ToonSculpt.cached("windy_knife_edge_glow", func() -> ArrayMesh:
		var sections: Array = [
			[-0.040, 0.027, 0.032, 0.036, 0.041, 0.0048, 0.0028, 1.0],
			[-0.115, 0.041, 0.047, 0.052, 0.057, 0.0052, 0.0028, 1.0],
			[-0.230, 0.037, 0.042, 0.047, 0.051, 0.0045, 0.0024, 1.0],
			[-0.355, 0.021, 0.025, 0.028, 0.031, 0.0030, 0.0018, 1.0],
			[-0.475, 0.000, 0.001, 0.002, 0.0035, 0.0014, 0.0010, 1.0],
		]
		return ToonSculpt.ridged_knife_blade(sections, 0.45)
	)
	_add_wpart(root, edge_mesh, edge_mat, "TealEdge", mesh_bucket)

	# Dark recessed fuller backing channel along the blade ridge (cleanly framed, zero guard overlap).
	var fuller_back_mesh := ToonSculpt.cached("windy_knife_fuller_back", func() -> ArrayMesh:
		var sections: Array = [
			[-0.068, -0.020, -0.010, 0.000, 0.007, 0.0166, 0.0154, 0.70],
			[-0.145, -0.024, -0.012, 0.000, 0.007, 0.0172, 0.0160, 0.74],
			[-0.265, -0.017, -0.008, 0.000, 0.005, 0.0142, 0.0130, 0.76],
			[-0.345, -0.008, -0.004, 0.000, 0.002, 0.0094, 0.0084, 0.78],
		]
		return ToonSculpt.ridged_knife_blade(sections, 0.30)
	)
	_add_wpart(root, fuller_back_mesh, fuller_dark_mat, "FullerBacking", mesh_bucket)

	# Glowing teal wind-rune inlay nested cleanly inside the dark fuller channel.
	var inlay_mesh := ToonSculpt.cached("windy_knife_inlay", func() -> ArrayMesh:
		var sections: Array = [
			[-0.078, -0.014, -0.009, -0.004, 0.000, 0.0182, 0.0174, 1.0],
			[-0.148, -0.017, -0.010, -0.004, 0.001, 0.0188, 0.0180, 1.0],
			[-0.255, -0.012, -0.007, -0.002, 0.001, 0.0156, 0.0148, 1.0],
			[-0.320, -0.006, -0.003,  0.000, 0.001, 0.0106, 0.0098, 1.0],
		]
		return ToonSculpt.ridged_knife_blade(sections, 0.24)
	)
	_add_wpart(root, inlay_mesh, edge_mat, "TealInlay", mesh_bucket)

	# Dark iron bolster collar seated cleanly behind the gold guard.
	var bolster_mesh := ToonSculpt.cached("windy_knife_bolster", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.044, 0.032, 0.024), 0.006, 0.94, 0.88, 0.86, 0.42)
	)
	_add_wpart(root, bolster_mesh, fuller_dark_mat, "Bolster", mesh_bucket, Vector3(0.0, 0.0, 0.030))

	# Swept layered golden wind-wing guard.
	var guard_mesh := ToonSculpt.cached("windy_knife_guard", func() -> ArrayMesh:
		var sections: Array = [
			[ 0.026, -0.040, -0.012, 0.012, 0.044, 0.0170, 0.0140, 0.88],
			[ 0.002, -0.062, -0.016, 0.018, 0.068, 0.0182, 0.0146, 1.02],
			[-0.026, -0.054, -0.014, 0.016, 0.060, 0.0152, 0.0115, 1.06],
			[-0.064, -0.022, -0.005, 0.006, 0.026, 0.0094, 0.0070, 1.00],
		]
		return ToonSculpt.ridged_knife_blade(sections, 0.72)
	)
	_add_wpart(root, guard_mesh, gold_mat, "GuardFin", mesh_bucket)

	# Glowing diamond wind-gem proud on both faces of the guard.
	var gem_mesh := ToonSculpt.cached("windy_knife_guard_gem", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.024, 0.042, 0.026), 0.006, 0.72, 0.72, 1.0, 0.26)
	)
	_add_wpart(root, gem_mesh, edge_mat, "GuardGem", mesh_bucket, Vector3(0.0, 0.0, -0.006))

	# Ergonomic contoured grip core (+Z behind guard).
	var grip_mesh := ToonSculpt.cached("windy_knife_grip", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.013, 0.016, 0.000, 0.0, 0.84],
			[0.015, 0.019, 0.032, 0.0, 0.96],
			[0.016, 0.020, 0.078, 0.0, 1.02],
			[0.014, 0.017, 0.122, 0.0, 0.96],
			[0.011, 0.013, 0.148, 0.0, 0.86],
		], 12, true, true, 0.04, 4.0, 0.0, 0.75)
	)
	_add_wpart(root, grip_mesh, grip_mat, "Grip", mesh_bucket, Vector3(0.0, 0.0, 0.012), Vector3(90.0, 0.0, 0.0))

	# Helical wrapped teal grip cord turns around the handle.
	var grip_wrap_mesh := ToonSculpt.cached("windy_knife_grip_wrap", func() -> ArrayMesh:
		return ToonSculpt.helical_wrap(0.020, 0.124, 0.0162, 0.0155, 5.5, 0.0026, 12, 5, Vector2(0.86, 1.12), 0.42)
	)
	_add_wpart(root, grip_wrap_mesh, wrap_mat, "GripCord", mesh_bucket, Vector3(0.0, 0.0, 0.012), Vector3(90.0, 0.0, 0.0))

	# Front and rear golden ferrules framing the wrapped handle.
	var ferrule_mesh := ToonSculpt.cached("windy_knife_ferrule", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.015, 0.019, -0.010, 0.0, 0.86],
			[0.018, 0.022,  0.000, 0.0, 1.08],
			[0.015, 0.019,  0.010, 0.0, 0.88],
		], 12, true, true, 0.0, 2.0, 0.0, 0.50)
	)
	_add_wpart(root, ferrule_mesh, gold_mat, "FrontFerrule", mesh_bucket, Vector3(0.0, 0.0, 0.030), Vector3(90.0, 0.0, 0.0))
	_add_wpart(root, ferrule_mesh, gold_mat, "RearFerrule", mesh_bucket, Vector3(0.0, 0.0, 0.142), Vector3(90.0, 0.0, 0.0))

	# Outer beveled metallic pommel ring frame + glowing inner wind-core ring!
	var outer_ring_mesh := ToonSculpt.cached("windy_knife_outer_ring", func() -> ArrayMesh:
		var pts := PackedVector3Array()
		var rads := PackedFloat32Array()
		var shs := PackedFloat32Array()
		var segs := 16
		var ring_r := 0.028
		for i in segs + 1:
			var a := TAU * float(i) / float(segs)
			pts.append(Vector3(cos(a) * ring_r, 0.0, sin(a) * ring_r))
			rads.append(0.0068 + 0.0014 * absf(cos(a)))
			shs.append(0.92 + 0.14 * sin(a * 2.0))
		return ToonSculpt.curved_tube_shaded(pts, rads, shs, 8, Vector2(0.85, 1.15), false, false, 0.65)
	)
	_add_wpart(root, outer_ring_mesh, gold_mat, "PommelRingFrame", mesh_bucket, Vector3(0.0, 0.0, 0.178))

	var inner_ring_mesh := ToonSculpt.cached("windy_knife_inner_ring", func() -> ArrayMesh:
		var pts := PackedVector3Array()
		var rads := PackedFloat32Array()
		var shs := PackedFloat32Array()
		var segs := 14
		var ring_r := 0.0185
		for i in segs + 1:
			var a := TAU * float(i) / float(segs)
			pts.append(Vector3(cos(a) * ring_r, 0.0, sin(a) * ring_r))
			rads.append(0.0042)
			shs.append(1.0)
		return ToonSculpt.curved_tube_shaded(pts, rads, shs, 6, Vector2.ONE, false, false, 0.35)
	)
	_add_wpart(root, inner_ring_mesh, edge_mat, "WindRingCore", mesh_bucket, Vector3(0.0, 0.0, 0.178))

	return root


static func build_bulli_axe_hammer(
	material_bucket: Array[ShaderMaterial],
	mesh_bucket: Array[MeshInstance3D],
	outline_scale := 1.0,
	distance_scale := 0.0022
) -> Node3D:
	var root := Node3D.new()
	root.name = "BulliAxeHammer"

	var wood_mat := ToonMaterial.create_wood(
		Color(0.58, 0.35, 0.19), Color(0.26, 0.13, 0.06), 0.012 * outline_scale, distance_scale
	)
	ToonMaterial.with_gradient(wood_mat, 0.24, -0.45, 0.95, Color(0.76, 0.70, 0.78), Color(1.06, 1.03, 0.98))

	var wrap_mat := ToonMaterial.create(
		Color(0.68, 0.26, 0.17), 0.009 * outline_scale, 0.02, 0.18, Color.BLACK, 0.0, distance_scale
	)
	ToonMaterial.with_shadow_tint(wrap_mat, Color(0.46, 0.28, 0.44), 0.12)
	ToonMaterial.with_detail_outline(wrap_mat, 0.50)
	ToonMaterial.dress(wrap_mat, ToonMaterial.Kind.HIDE)

	var iron_mat := ToonMaterial.create_metal(
		Color(0.35, 0.40, 0.49), 0.012 * outline_scale, distance_scale
	)
	ToonMaterial.with_gradient(iron_mat, 0.22, -0.25, 0.30, Color(0.74, 0.74, 0.88), Color(1.08, 1.06, 1.04))

	var inset_mat := ToonMaterial.create_metal(
		Color(0.24, 0.28, 0.37), 0.007 * outline_scale, distance_scale
	)
	inset_mat.set_shader_parameter("pattern_strength", 0.26)
	ToonMaterial.with_shadow_tint(inset_mat, Color(0.38, 0.40, 0.64), 0.13)
	ToonMaterial.with_detail_outline(inset_mat, 0.38)

	var edge_mat := ToonMaterial.create_metal(
		Color(0.90, 0.94, 0.98), 0.011 * outline_scale, distance_scale
	)
	edge_mat.set_shader_parameter("metal_sheen", 0.85)
	edge_mat.set_shader_parameter("specular_strength", 1.25)
	edge_mat.set_shader_parameter("pattern_strength", 0.08)

	var brass_mat := ToonMaterial.create_metal(
		Color(0.96, 0.73, 0.19), 0.010 * outline_scale, distance_scale
	)
	ToonMaterial.with_shadow_tint(brass_mat, Color(0.56, 0.36, 0.48), 0.11)
	ToonMaterial.with_detail_outline(brass_mat, 0.56)

	var emblem_mat := ToonMaterial.create_metal(
		Color(1.00, 0.78, 0.22), 0.006 * outline_scale, distance_scale
	)
	emblem_mat.set_shader_parameter("metal_sheen", 0.78)
	ToonMaterial.with_shadow_tint(emblem_mat, Color(0.58, 0.36, 0.46), 0.12)
	ToonMaterial.with_detail_outline(emblem_mat, 0.34)

	var rivet_mat := ToonMaterial.create_metal(
		Color(0.92, 0.70, 0.24), 0.005 * outline_scale, distance_scale
	)
	ToonMaterial.with_detail_outline(rivet_mat, 0.28)

	material_bucket.append_array([
		wood_mat, wrap_mat, iron_mat, inset_mat, edge_mat, brass_mat, emblem_mat, rivet_mat
	])

	# Ergonomic hand-hewn wooden shaft along +Y (-0.45 to 1.00) with wood-grain shader + end AO.
	var shaft_mesh := ToonSculpt.cached("bulli_axe_shaft", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.044, 0.048, -0.45, 0.0, 0.72],
			[0.036, 0.041, -0.32, 0.0, 0.88],
			[0.034, 0.039, -0.02, 0.0, 0.96],
			[0.035, 0.041,  0.12, 0.0, 0.98],
			[0.037, 0.043,  0.39, 0.0, 0.96],
			[0.041, 0.047,  0.54, 0.0, 0.86],
			[0.047, 0.052,  0.72, 0.0, 0.76],
			[0.046, 0.050,  0.86, 0.0, 0.84],
			[0.039, 0.042,  1.00, 0.0, 0.92],
		], 16, true, true, 0.032, 8.0, 0.0, 1.0)
	)
	_add_wpart(root, shaft_mesh, wood_mat, "Shaft", mesh_bucket)

	# Heavy fluted iron pommel + brass collar ring + bottom finial spike (-0.58 to -0.37).
	var pommel_mesh := ToonSculpt.cached("bulli_axe_pommel", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.012, 0.012, -0.575, 0.0, 0.86],
			[0.034, 0.034, -0.535, 0.0, 0.94],
			[0.066, 0.068, -0.485, 0.0, 1.06],
			[0.064, 0.066, -0.440, 0.0, 1.02],
			[0.050, 0.053, -0.405, 0.0, 0.88],
			[0.043, 0.046, -0.375, 0.0, 0.78],
		], 12, true, true, 0.065, 6.0, 0.0, 0.92)
	)
	_add_wpart(root, pommel_mesh, iron_mat, "Pommel", mesh_bucket)

	var pommel_ring_mesh := ToonSculpt.cached("bulli_axe_pommel_ring", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.054, 0.056, -0.422, 0.0, 0.84],
			[0.062, 0.064, -0.405, 0.0, 1.08],
			[0.054, 0.056, -0.388, 0.0, 0.84],
		], 12, true, true, 0.0, 2.0, 0.0, 0.55)
	)
	_add_wpart(root, pommel_ring_mesh, brass_mat, "PommelRing", mesh_bucket)

	# Real 3D helical wrapped leather grips (lower grip and upper grip visible around both fists in FPS!).
	var lower_wrap_mesh := ToonSculpt.cached("bulli_axe_wrap_low", func() -> ArrayMesh:
		return ToonSculpt.helical_wrap(-0.305, -0.025, 0.040, 0.039, 6.5, 0.0058, 16, 6, Vector2(0.95, 1.08), 0.55)
	)
	_add_wpart(root, lower_wrap_mesh, wrap_mat, "LowerGripWrap", mesh_bucket)

	var upper_wrap_mesh := ToonSculpt.cached("bulli_axe_wrap_high", func() -> ArrayMesh:
		return ToonSculpt.helical_wrap(0.145, 0.370, 0.041, 0.043, 5.0, 0.0058, 16, 6, Vector2(0.95, 1.08), 0.55)
	)
	_add_wpart(root, upper_wrap_mesh, wrap_mat, "UpperGripWrap", mesh_bucket)

	# Forged metal shaft bands with real beveled thickness + dome rivet rings!
	var band_mesh := ToonSculpt.cached("bulli_axe_band", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.043, 0.047, -0.030, 0.0, 0.74],
			[0.051, 0.056, -0.020, 0.0, 0.96],
			[0.055, 0.060,  0.000, 0.0, 1.08],
			[0.051, 0.056,  0.020, 0.0, 0.96],
			[0.043, 0.047,  0.030, 0.0, 0.74],
		], 14, true, true, 0.0, 2.0, 0.0, 0.65)
	)
	var band_rivets_mesh := ToonSculpt.cached("bulli_axe_band_rivets", func() -> ArrayMesh:
		return ToonSculpt.rivet_ring(6, 0.054, 0.059, 0.0, 0.0095, 0.0075, 0.26, 0.28)
	)
	for band_spec in [
		[-0.325, false, 0.96],
		[-0.005, false, 0.96],
		[ 0.125, false, 0.98],
		[ 0.390, true,  1.02],
		[ 0.530, true,  1.06],
	]:
		var by: float = float(band_spec[0])
		var is_brass: bool = bool(band_spec[1])
		var bscale: float = float(band_spec[2])
		var b_node := _add_wpart(
			root, band_mesh, brass_mat if is_brass else iron_mat,
			"MetalBand", mesh_bucket, Vector3(0.0, by, 0.0)
		)
		b_node.scale = Vector3(bscale, 1.0, bscale)
		var r_node := _add_wpart(
			root, band_rivets_mesh, iron_mat if is_brass else rivet_mat,
			"BandRivets", mesh_bucket, Vector3(0.0, by, 0.0)
		)
		r_node.scale = Vector3(bscale, 1.0, bscale)

	# Massive central forged socket head centered at y = 0.72.
	var head_center := Vector3(0.0, 0.72, 0.0)
	var socket_mesh := ToonSculpt.cached("bulli_axe_socket", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.185, 0.285, 0.245), 0.030, 0.98, 0.98, 0.88, 1.0)
	)
	_add_wpart(root, socket_mesh, iron_mat, "Socket", mesh_bucket, head_center)

	# Forged iron cheek langets extending down the shaft from the socket with brass rivets.
	var langet_mesh := ToonSculpt.cached("bulli_axe_langet", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.022, 0.18, 0.064), 0.006, 0.92, 0.92, 0.86, 0.45)
	)
	for side_x in [-1.0, 1.0]:
		_add_wpart(root, langet_mesh, iron_mat, "SocketLanget", mesh_bucket,
			Vector3(side_x * 0.056, 0.56, 0.0))

	# Layered brass reinforcing collar around socket with corner rivets.
	var collar_mesh := ToonSculpt.cached("bulli_axe_collar", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.205, 0.105, 0.262), 0.018, 1.0, 1.0, 0.92, 0.62)
	)
	_add_wpart(root, collar_mesh, brass_mat, "SocketCollar", mesh_bucket, head_center)

	var socket_rivets_mesh := ToonSculpt.cached("bulli_axe_socket_rivets", func() -> ArrayMesh:
		var pos := PackedVector3Array()
		var nrm := PackedVector3Array()
		for sx in [-1.0, 1.0]:
			for sy in [-0.095, 0.095]:
				for sz in [-0.068, 0.068]:
					pos.append(Vector3(sx * 0.092, sy, sz))
					nrm.append(Vector3(sx, 0.0, 0.0))
			pos.append(Vector3(sx * 0.066, -0.18, 0.0))
			nrm.append(Vector3(sx, 0.0, 0.0))
		return ToonSculpt.rivet_set(pos, nrm, 0.0125, 0.009, 0.28)
	)
	_add_wpart(root, socket_rivets_mesh, rivet_mat, "SocketRivets", mesh_bucket, head_center)

	# Top forged 4-ridged crown spike + brass ferrule collar (y = 0.85..1.14).
	var spike_collar_mesh := ToonSculpt.cached("bulli_axe_spike_collar", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.080, 0.088, 0.848, 0.0, 0.82],
			[0.084, 0.092, 0.875, 0.0, 1.06],
			[0.072, 0.078, 0.896, 0.0, 0.88],
		], 8, true, true, 0.0, 4.0, 0.0, 0.55)
	)
	_add_wpart(root, spike_collar_mesh, brass_mat, "SpikeCollar", mesh_bucket)

	var spike_mesh := ToonSculpt.cached("bulli_axe_spike", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.070, 0.076, 0.880, 0.0, 0.84],
			[0.056, 0.062, 0.945, 0.0, 0.96],
			[0.032, 0.036, 1.035, 0.0, 1.04],
			[0.006, 0.006, 1.135, 0.0, 1.12],
		], 8, true, true, 0.14, 4.0, 0.0, 0.90)
	)
	_add_wpart(root, spike_mesh, iron_mat, "TopSpike", mesh_bucket)

	# --- LAYERED CURVED AXE BLADE (-Z side, centered at y = 0.72) ---
	# 1. Forged iron blade body with graceful curved beard silhouette.
	var axe_body_mesh := ToonSculpt.cached("bulli_axe_blade_body", func() -> ArrayMesh:
		var rows_n := 13
		var stations: Array = []
		for r in rows_n:
			var t := float(r) / float(rows_n - 1) # 0 = bottom beard, 1 = top horn
			var u := (t - 0.5) * 2.0 # -1..+1
			var curve_z := (1.0 - u * u) * 0.055
			var y_back := lerpf(-0.115, 0.115, t)
			var y_mid := lerpf(-0.205, 0.215, t)
			var y_front := lerpf(-0.275, 0.290, t)
			var row_shade := 0.90 + 0.14 * (1.0 - absf(u))
			stations.append([
				[y_back,  -0.095,               0.064, 0.76 * row_shade],
				[lerpf(y_back, y_mid, 0.55), -0.175 - curve_z * 0.35, 0.048, 0.94 * row_shade],
				[y_mid,   -0.270 - curve_z * 0.75, 0.034, 1.00 * row_shade],
				[y_front, -0.352 - curve_z,     0.023, 0.92 * row_shade],
			])
		return ToonSculpt.blade_sheet(stations, 1.0)
	)
	_add_wpart(root, axe_body_mesh, iron_mat, "AxeBody", mesh_bucket, head_center)

	# 2. Recessed darker gunmetal inset panel framed inside both cheeks of the axe blade.
	var axe_inset_mesh := ToonSculpt.cached("bulli_axe_blade_inset", func() -> ArrayMesh:
		var rows_n := 9
		var stations: Array = []
		for r in rows_n:
			var t := float(r) / float(rows_n - 1)
			var u := (t - 0.5) * 2.0
			var curve_z := (1.0 - u * u) * 0.040
			var y0 := lerpf(-0.088, 0.092, t)
			var y1 := lerpf(-0.150, 0.158, t)
			var y2 := lerpf(-0.195, 0.205, t)
			var edge_rim := 0.74 if (r == 0 or r == rows_n - 1) else 0.98
			stations.append([
				[y0, -0.132,                    0.056, 0.72 * edge_rim],
				[y1, -0.215 - curve_z * 0.55,   0.047, 0.96 * edge_rim],
				[y2, -0.308 - curve_z,          0.035, 0.78 * edge_rim],
			])
		return ToonSculpt.blade_sheet(stations, 0.38)
	)
	_add_wpart(root, axe_inset_mesh, inset_mat, "AxeInsetPanel", mesh_bucket, head_center)

	# Rivets framing the inset panel on both cheeks of the axe blade.
	var blade_rivets_mesh := ToonSculpt.cached("bulli_axe_blade_rivets", func() -> ArrayMesh:
		var pos := PackedVector3Array()
		var nrm := PackedVector3Array()
		var pts_yz: Array[Vector3] = [
			Vector3(0.053,  0.100, -0.155),
			Vector3(0.053, -0.095, -0.155),
			Vector3(0.040,  0.175, -0.275),
			Vector3(0.040, -0.168, -0.275),
			Vector3(0.033,  0.220, -0.335),
			Vector3(0.033, -0.210, -0.335),
		]
		for sx in [-1.0, 1.0]:
			for p in pts_yz:
				pos.append(Vector3(sx * p.x, p.y, p.z))
				nrm.append(Vector3(sx, 0.0, -0.12))
		return ToonSculpt.rivet_set(pos, nrm, 0.0105, 0.008, 0.26)
	)
	_add_wpart(root, blade_rivets_mesh, rivet_mat, "AxePanelRivets", mesh_bucket, head_center)

	# 3. Raised brass bull-head & sweeping horns emblem on BOTH faces of the axe blade!
	var emblem_pos_mesh := ToonSculpt.cached("bulli_axe_emblem_pos", func() -> ArrayMesh:
		return ToonSculpt.bull_emblem(1.0, 1.15, 0.34)
	)
	var emblem_neg_mesh := ToonSculpt.cached("bulli_axe_emblem_neg", func() -> ArrayMesh:
		return ToonSculpt.bull_emblem(-1.0, 1.15, 0.34)
	)
	# Match slight blade cheek slope cleanly so emblem & horn tips sit proud with zero clipping!
	_add_wpart(root, emblem_pos_mesh, emblem_mat, "BullEmblemR", mesh_bucket,
		head_center + Vector3(0.048, 0.002, -0.228), Vector3(0.0, 6.5, 0.0))
	_add_wpart(root, emblem_neg_mesh, emblem_mat, "BullEmblemL", mesh_bucket,
		head_center + Vector3(-0.048, 0.002, -0.228), Vector3(0.0, -6.5, 0.0))

	# 4. Separate bright sharpened steel bevel arc WITH 3 SHARP V-SHAPED BATTLE NICKS!
	var axe_edge_mesh := ToonSculpt.cached("bulli_axe_blade_edge", func() -> ArrayMesh:
		# Non-uniform t stations cluster tightly around 3 realistic small V-notches (at t=0.25, 0.56, 0.79).
		var t_specs: Array = [
			[0.00, 0.000], [0.10, 0.000], [0.22, 0.000], [0.25, 0.025], [0.28, 0.000],
			[0.40, 0.000], [0.53, 0.000], [0.56, 0.030], [0.59, 0.000],
			[0.70, 0.000], [0.76, 0.000], [0.79, 0.022], [0.82, 0.000],
			[0.91, 0.000], [1.00, 0.000],
		]
		var stations: Array = []
		for spec_raw in t_specs:
			var spec: Array = spec_raw
			var t: float = float(spec[0])
			var nick: float = float(spec[1])
			var u := (t - 0.5) * 2.0
			var arc_z := (1.0 - u * u) * 0.072
			var y_root := lerpf(-0.268, 0.282, t)
			var y_mid := lerpf(-0.278, 0.295, t)
			var y_tip := lerpf(-0.258, 0.278, t)
			var z_root := -0.342 - arc_z * 0.78
			var z_mid := -0.408 - arc_z * 0.92 + nick * 0.30
			var z_tip := -0.456 - arc_z + nick
			var nick_shade := 0.58 if nick > 0.001 else 1.12
			stations.append([
				[y_root, z_root, 0.027, 0.86],
				[y_mid,  z_mid,  0.014, 1.05 if nick < 0.001 else 0.76],
				[y_tip,  z_tip,  0.0032, nick_shade],
			])
		return ToonSculpt.blade_sheet(stations, 0.92)
	)
	_add_wpart(root, axe_edge_mesh, edge_mat, "AxeEdge", mesh_bucket, head_center)

	# --- FORGED HAMMER HEAD (+Z side, centered at y = 0.72) ---
	var hammer_neck_mesh := ToonSculpt.cached("bulli_hammer_neck", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.165, 0.205, 0.145), 0.022, 1.0, 0.94, 0.84, 0.88)
	)
	_add_wpart(root, hammer_neck_mesh, iron_mat, "HammerNeck", mesh_bucket,
		head_center + Vector3(0.0, 0.0, 0.140))

	var hammer_block_mesh := ToonSculpt.cached("bulli_hammer_block", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.245, 0.305, 0.225), 0.036, 0.96, 1.02, 0.90, 1.0)
	)
	_add_wpart(root, hammer_block_mesh, iron_mat, "HammerBlock", mesh_bucket,
		head_center + Vector3(0.0, 0.0, 0.280))

	# Recessed side inset panels on the hammer block cheeks for extra forged depth.
	var hammer_side_mesh := ToonSculpt.cached("bulli_hammer_side_inset", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.254, 0.190, 0.115), 0.012, 0.96, 0.96, 0.78, 0.35)
	)
	_add_wpart(root, hammer_side_mesh, inset_mat, "HammerSidePanel", mesh_bucket,
		head_center + Vector3(0.0, 0.0, 0.305))

	# Brass hammer reinforcing rim band + side rivets.
	var hammer_rim_mesh := ToonSculpt.cached("bulli_hammer_rim", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.262, 0.322, 0.068), 0.016, 1.0, 1.0, 0.94, 0.62)
	)
	_add_wpart(root, hammer_rim_mesh, brass_mat, "HammerRim", mesh_bucket,
		head_center + Vector3(0.0, 0.0, 0.225))

	var hammer_rivets_mesh := ToonSculpt.cached("bulli_hammer_rivets", func() -> ArrayMesh:
		var pos := PackedVector3Array()
		var nrm := PackedVector3Array()
		for sx in [-1.0, 1.0]:
			for sy in [-0.095, 0.095]:
				pos.append(Vector3(sx * 0.129, sy, 0.225))
				nrm.append(Vector3(sx, 0.0, 0.0))
			for sy in [-0.065, 0.065]:
				pos.append(Vector3(sx * 0.126, sy, 0.305))
				nrm.append(Vector3(sx, 0.0, 0.0))
		return ToonSculpt.rivet_set(pos, nrm, 0.011, 0.008, 0.28)
	)
	_add_wpart(root, hammer_rivets_mesh, rivet_mat, "HammerRivets", mesh_bucket, head_center)

	# Forged multi-beveled bright steel striking face + cross grooves + 4 pyramid studs!
	var strike_base_mesh := ToonSculpt.cached("bulli_hammer_strike_base", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.226, 0.282, 0.040), 0.018, 1.04, 0.90, 0.88, 0.85)
	)
	_add_wpart(root, strike_base_mesh, iron_mat, "StrikeBevel", mesh_bucket,
		head_center + Vector3(0.0, 0.0, 0.388))

	var strike_face_mesh := ToonSculpt.cached("bulli_hammer_strike_face", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.200, 0.252, 0.032), 0.014, 1.04, 0.88, 0.96, 0.72)
	)
	_add_wpart(root, strike_face_mesh, edge_mat, "StrikePlate", mesh_bucket,
		head_center + Vector3(0.0, 0.0, 0.405))

	# Recessed cross-bar lines on hammer face framing the 4 impact studs.
	var cross_h_mesh := ToonSculpt.cached("bulli_hammer_cross_h", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.175, 0.022, 0.014), 0.004, 1.0, 0.90, 0.74, 0.28)
	)
	var cross_v_mesh := ToonSculpt.cached("bulli_hammer_cross_v", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.022, 0.225, 0.014), 0.004, 1.0, 0.90, 0.74, 0.28)
	)
	_add_wpart(root, cross_h_mesh, inset_mat, "StrikeGrooveH", mesh_bucket, head_center + Vector3(0.0, 0.0, 0.418))
	_add_wpart(root, cross_v_mesh, inset_mat, "StrikeGrooveV", mesh_bucket, head_center + Vector3(0.0, 0.0, 0.418))

	# 4 forged tapered pyramid studs on the hammer face.
	var stud_mesh := ToonSculpt.cached("bulli_hammer_stud", func() -> ArrayMesh:
		return ToonSculpt.chamfered_block(Vector3(0.058, 0.064, 0.034), 0.011, 1.08, 0.62, 0.94, 0.42)
	)
	for sx in [-0.052, 0.052]:
		for sy in [-0.068, 0.068]:
			_add_wpart(root, stud_mesh, brass_mat, "HammerStud", mesh_bucket,
				head_center + Vector3(sx, sy, 0.422))

	return root


static func _add_wpart(
	parent: Node3D,
	mesh: Mesh,
	material: Material,
	node_name: String,
	mesh_bucket: Array[MeshInstance3D],
	pos := Vector3.ZERO,
	rot_deg := Vector3.ZERO
) -> MeshInstance3D:
	var mi := ToonMesh.make_instance(mesh, material, node_name, pos, rot_deg)
	parent.add_child(mi)
	mesh_bucket.append(mi)
	return mi
