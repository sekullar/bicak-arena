class_name FoxiWeapon
extends RefCounted
## Merged, statically cached kusarigama weapon meshes, chain updater, and fox mask prop for Foxi.

static var _merged_cache: Dictionary = {}


## Merges an array of [Mesh, Transform3D] entries into a single cached ArrayMesh.
## All input meshes should use uniform positive scale and carry vertex colors.
static func merge_cached(key: String, parts_builder: Callable) -> ArrayMesh:
	if _merged_cache.has(key):
		return _merged_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parts: Array = parts_builder.call()
	for entry_raw in parts:
		var entry: Array = entry_raw
		var mesh := entry[0] as Mesh
		var xform_val: Transform3D = entry[1] if entry.size() > 1 and entry[1] is Transform3D else Transform3D.IDENTITY
		st.append_from(mesh, 0, xform_val)
	var merged := st.commit()
	_merged_cache[key] = merged
	return merged


## Helper to build a Transform3D from position, Euler degrees, and positive scale.
static func xform(pos := Vector3.ZERO, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> Transform3D:
	var basis := Basis.from_euler(Vector3(
		deg_to_rad(rot_deg.x),
		deg_to_rad(rot_deg.y),
		deg_to_rad(rot_deg.z)
	))
	return Transform3D(basis.scaled(scl), pos)


## Builds a custom curved crescent sickle blade along YZ with mirrored X thickness and vertex shading.
## Each station is [spine_y, spine_z, edge_y, edge_z, ridge_x, bevel_x, shade].
static func curved_blade_mesh(stations: Array, outline_weight := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var rings: Array[PackedVector3Array] = []
	var r_cols: Array[PackedColorArray] = []

	for s_raw in stations:
		var s: Array = s_raw
		var sy: float = float(s[0])
		var sz: float = float(s[1])
		var ey: float = float(s[2])
		var ez: float = float(s[3])
		var rx: float = maxf(float(s[4]), 0.0012)
		var bx: float = maxf(float(s[5]), 0.0008)
		var sh: float = float(s[6]) if s.size() > 6 else 1.0

		var my := lerpf(sy, ey, 0.36)
		var mz := lerpf(sz, ez, 0.36)
		var by := lerpf(sy, ey, 0.72)
		var bz := lerpf(sz, ez, 0.72)

		# 6-point diamond-bevel cross-section: spine, +ridge, +bevel, edge, -bevel, -ridge.
		rings.append(PackedVector3Array([
			Vector3(0.0, sy, sz),
			Vector3(rx, my, mz),
			Vector3(bx, by, bz),
			Vector3(0.0, ey, ez),
			Vector3(-bx, by, bz),
			Vector3(-rx, my, mz),
		]))
		r_cols.append(PackedColorArray([
			Color(sh * 0.78, sh * 0.78, sh * 0.84, outline_weight),
			Color(sh * 1.06, sh * 1.06, sh * 1.08, outline_weight),
			Color(sh * 0.96, sh * 0.96, sh * 1.02, outline_weight),
			Color(sh * 1.12, sh * 1.12, sh * 1.12, outline_weight),
			Color(sh * 0.96, sh * 0.96, sh * 1.02, outline_weight),
			Color(sh * 1.06, sh * 1.06, sh * 1.08, outline_weight),
		]))

	var increasing_z := stations.size() >= 2 and float(stations[stations.size() - 1][1]) > float(stations[0][1])
	for i in rings.size() - 1:
		var a := rings[i]
		var b := rings[i + 1]
		var ca := r_cols[i]
		var cb := r_cols[i + 1]
		for k in 6:
			var nk := (k + 1) % 6
			if increasing_z:
				_quad_c(st, a[k], ca[k], a[nk], ca[nk], b[nk], cb[nk], b[k], cb[k])
			else:
				_quad_c(st, a[k], ca[k], b[k], cb[k], b[nk], cb[nk], a[nk], ca[nk])

	var first := rings[0]
	var cf := r_cols[0]
	var c_base := (first[0] + first[3]) * 0.5
	var col_b := Color(0.80, 0.80, 0.86, outline_weight)
	for k in 6:
		var nk := (k + 1) % 6
		if increasing_z:
			_tri_c(st, c_base, col_b, first[nk], cf[nk], first[k], cf[k])
		else:
			_tri_c(st, c_base, col_b, first[k], cf[k], first[nk], cf[nk])

	var last := rings[rings.size() - 1]
	var cl := r_cols[rings.size() - 1]
	var c_tip := (last[0] + last[3]) * 0.5
	var col_t := Color(1.10, 1.10, 1.10, outline_weight)
	for k in 6:
		var nk := (k + 1) % 6
		if increasing_z:
			_tri_c(st, c_tip, col_t, last[k], cl[k], last[nk], cl[nk])
		else:
			_tri_c(st, c_tip, col_t, last[nk], cl[nk], last[k], cl[k])

	st.index()
	st.generate_normals()
	return st.commit()


## Builds a lightweight vertex-colored oval chain link centered at origin along Z (64 tris).
static func get_chain_link_mesh() -> ArrayMesh:
	return ToonSculpt.cached("foxi_chain_link_v2", func() -> ArrayMesh:
		var pts := PackedVector3Array()
		var rads := PackedFloat32Array()
		var shs := PackedFloat32Array()
		var segs := 8
		var half_len := 0.030
		var half_w := 0.015
		for i in segs + 1:
			var a := TAU * float(i) / float(segs)
			pts.append(Vector3(cos(a) * half_w, 0.0, sin(a) * half_len))
			rads.append(0.0058)
			shs.append(0.88 + 0.16 * absf(cos(a)))
		return ToonSculpt.curved_tube_shaded(pts, rads, shs, 4, Vector2.ONE, false, false, 0.52)
	)


## Creates a MultiMeshInstance3D configured for kusarigama chain links.
static func create_chain(
	parent: Node3D,
	link_count: int,
	material: Material,
	node_name := "ChainLinks",
	cast_shadow := true
) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = get_chain_link_mesh()
	mm.instance_count = link_count
	var hidden := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
	for i in link_count:
		mm.set_instance_transform(i, hidden)

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = material
	mmi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	mmi.custom_aabb = AABB(Vector3(-8.0, -4.0, -8.0), Vector3(16.0, 8.0, 16.0))
	parent.add_child(mmi)
	return mmi


## Places interlocking chain links seamlessly along a quadratic curve between `start_pos` and `end_pos`.
static func update_chain(
	mmi: MultiMeshInstance3D,
	start_pos: Vector3,
	end_pos: Vector3,
	sag_vec: Vector3,
	link_scale := 1.0,
	link_step := 0.044
) -> void:
	if mmi == null or mmi.multimesh == null:
		return
	var mm := mmi.multimesh
	var max_links := mm.instance_count
	var chord := start_pos.distance_to(end_pos)
	if chord < 0.01:
		var zero_xf := Transform3D(Basis.from_scale(Vector3.ZERO), start_pos)
		for i in max_links:
			mm.set_instance_transform(i, zero_xf)
		return

	var mid := (start_pos + end_pos) * 0.5 + sag_vec
	var approx_len := start_pos.distance_to(mid) + mid.distance_to(end_pos)
	var arc_len := lerpf(chord, approx_len, 0.55)
	var step := maxf(link_step * link_scale, 0.012)
	var needed := clampi(int(ceilf(arc_len / step)), 2, max_links)
	# Ensure consecutive links always physically overlap even at maximum 5.5m fling reach.
	var span_per_link := arc_len / float(needed)
	var base_link_span := 0.048 * link_scale
	var z_stretch := maxf(1.0, (span_per_link / maxf(base_link_span, 0.005)) * 1.18)
	var hidden := Transform3D(Basis.from_scale(Vector3.ZERO), start_pos)

	for i in max_links:
		if i >= needed:
			mm.set_instance_transform(i, hidden)
			continue
		var t := (float(i) + 0.5) / float(needed)
		var inv := 1.0 - t
		var p := inv * inv * start_pos + 2.0 * inv * t * mid + t * t * end_pos
		var tangent := (2.0 * inv * (mid - start_pos) + 2.0 * t * (end_pos - mid)).normalized()
		if tangent.length_squared() < 0.0001:
			tangent = Vector3.FORWARD
		var up_ref := Vector3.UP if absf(tangent.y) < 0.96 else Vector3.RIGHT
		var basis := Basis.looking_at(tangent, up_ref)
		if i % 2 == 1:
			basis = basis * Basis(Vector3.FORWARD, PI * 0.5)
		basis = basis.scaled(Vector3(link_scale, link_scale, link_scale * z_stretch))
		mm.set_instance_transform(i, Transform3D(basis, p))


## Builds the kusarigama sickle (kama) with 6 merged MeshInstance3Ds.
## Origin is grip center; handle runs along +Y (-0.17..+0.25); curved blade hooks forward along -Z.
static func build_sickle(
	material_bucket: Array[ShaderMaterial],
	mesh_bucket: Array[MeshInstance3D],
	outline_scale := 1.0,
	distance_scale := 0.0022
) -> Node3D:
	var root := Node3D.new()
	root.name = "FoxiSickle"

	var handle_mat := ToonMaterial.create_wood(
		Color(0.24, 0.16, 0.28), Color(0.12, 0.07, 0.16), 0.011 * outline_scale, distance_scale
	)
	ToonMaterial.with_detail_outline(handle_mat, 0.72)

	var wrap_mat := ToonMaterial.create(
		Color(0.93, 0.88, 0.80), 0.008 * outline_scale, 0.0, 0.18, Color.BLACK, 0.0, distance_scale
	)
	ToonMaterial.with_shadow_tint(wrap_mat, Color(0.52, 0.44, 0.62), 0.09)
	ToonMaterial.with_detail_outline(wrap_mat, 0.44)
	ToonMaterial.dress(wrap_mat, ToonMaterial.Kind.LINEN)

	var steel_mat := ToonMaterial.create_metal(
		Color(0.42, 0.44, 0.56), 0.012 * outline_scale, distance_scale
	)
	ToonMaterial.with_gradient(steel_mat, 0.24, 0.06, 0.34, Color(0.72, 0.70, 0.88), Color(1.12, 1.10, 1.16))

	var bevel_mat := ToonMaterial.create_metal(
		Color(0.90, 0.90, 0.98), 0.009 * outline_scale, distance_scale
	)
	bevel_mat.set_shader_parameter("metal_sheen", 0.88)
	bevel_mat.set_shader_parameter("specular_strength", 1.30)
	ToonMaterial.with_detail_outline(bevel_mat, 0.62)

	var gold_mat := ToonMaterial.create_metal(
		Color(1.00, 0.78, 0.20), 0.009 * outline_scale, distance_scale
	)
	ToonMaterial.with_shadow_tint(gold_mat, Color(0.56, 0.36, 0.48), 0.10)
	ToonMaterial.with_detail_outline(gold_mat, 0.58)

	var glow_mat := ToonMaterial.create_emissive(
		Color(0.82, 0.44, 1.00), Color(0.74, 0.26, 1.00), 1.65, 0.007 * outline_scale, distance_scale
	)
	ToonMaterial.with_detail_outline(glow_mat, 0.38)

	material_bucket.append_array([handle_mat, wrap_mat, steel_mat, bevel_mat, gold_mat, glow_mat])

	# 1. Dark lacquered wooden shaft (slightly slimmer inside wrap zone so zero poke-through).
	var shaft_mesh := ToonSculpt.cached("foxi_sickle_shaft_v2", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.014, 0.016, -0.175, 0.0, 0.78],
			[0.015, 0.018, -0.115, 0.0, 0.94],
			[0.015, 0.018,  0.125, 0.0, 1.00],
			[0.021, 0.026,  0.235, 0.0, 0.88],
			[0.018, 0.022,  0.268, 0.0, 0.80],
		], 10, true, true, 0.02, 4.0, 0.0, 0.90)
	)
	_add_wpart(root, shaft_mesh, handle_mat, "SickleShaft", mesh_bucket)

	# 2. Helical wrapped linen grip bandage (proud of shaft so grooves stay clean).
	var wrap_mesh := ToonSculpt.cached("foxi_sickle_wrap_v2", func() -> ArrayMesh:
		return ToonSculpt.helical_wrap(-0.125, 0.135, 0.0208, 0.0224, 5.5, 0.0032, 8, 3, Vector2(0.92, 1.12), 0.45)
	)
	_add_wpart(root, wrap_mesh, wrap_mat, "SickleWrap", mesh_bucket)

	# 3. Merged forged steel: socket collar + rear spur + upper spine of curved crescent blade.
	var steel_mesh := merge_cached("foxi_sickle_steel_v2", func() -> Array:
		var socket := ToonSculpt.chamfered_block(Vector3(0.052, 0.088, 0.082), 0.010, 0.94, 0.96, 0.88, 0.88)
		var rear_spur := curved_blade_mesh([
			[0.246, 0.020, 0.194, 0.020, 0.016, 0.009, 0.88],
			[0.252, 0.078, 0.214, 0.070, 0.011, 0.006, 1.00],
			[0.246, 0.126, 0.236, 0.124, 0.003, 0.002, 1.10],
		], 0.82)
		var main_blade := curved_blade_mesh([
			[0.264, -0.020, 0.210, -0.020, 0.018, 0.012, 0.86],
			[0.302, -0.105, 0.242, -0.095, 0.017, 0.011, 0.98],
			[0.322, -0.205, 0.258, -0.184, 0.016, 0.010, 1.06],
			[0.306, -0.305, 0.246, -0.272, 0.013, 0.008, 1.08],
			[0.254, -0.390, 0.204, -0.346, 0.010, 0.006, 1.10],
			[0.174, -0.444, 0.142, -0.404, 0.006, 0.004, 1.12],
			[0.102, -0.452, 0.096, -0.446, 0.0025, 0.0015, 1.14],
		], 1.0)
		return [
			[socket, xform(Vector3(0.0, 0.222, -0.004))],
			[rear_spur, Transform3D.IDENTITY],
			[main_blade, Transform3D.IDENTITY],
		]
	)
	_add_wpart(root, steel_mesh, steel_mat, "SickleSteel", mesh_bucket)

	# 4. Prominent bright silver metallic bevel sweeping below the dark steel spine!
	var bevel_mesh := ToonSculpt.cached("foxi_sickle_bevel_v2", func() -> ArrayMesh:
		return curved_blade_mesh([
			[0.224, -0.036, 0.184, -0.038, 0.0135, 0.0072, 0.98],
			[0.254, -0.110, 0.206, -0.100, 0.0130, 0.0068, 1.06],
			[0.268, -0.198, 0.214, -0.178, 0.0120, 0.0062, 1.10],
			[0.256, -0.288, 0.200, -0.258, 0.0100, 0.0052, 1.12],
			[0.214, -0.362, 0.164, -0.330, 0.0074, 0.0038, 1.14],
			[0.150, -0.418, 0.114, -0.394, 0.0046, 0.0024, 1.15],
			[0.098, -0.452, 0.088, -0.446, 0.0020, 0.0012, 1.16],
		], 0.68)
	)
	_add_wpart(root, bevel_mesh, bevel_mat, "SickleBevel", mesh_bucket)

	# 5. Bold glowing violet razor edge + proud cheek rune arc + socket gem!
	var glow_mesh := merge_cached("foxi_sickle_glow_v2", func() -> Array:
		var edge_glow := curved_blade_mesh([
			[0.194, -0.048, 0.166, -0.048, 0.0085, 0.0042, 1.0],
			[0.216, -0.118, 0.184, -0.108, 0.0086, 0.0042, 1.0],
			[0.224, -0.198, 0.190, -0.178, 0.0082, 0.0040, 1.0],
			[0.208, -0.280, 0.174, -0.256, 0.0072, 0.0034, 1.0],
			[0.172, -0.350, 0.140, -0.326, 0.0056, 0.0026, 1.0],
			[0.122, -0.408, 0.096, -0.392, 0.0038, 0.0018, 1.0],
			[0.088, -0.454, 0.074, -0.448, 0.0020, 0.0010, 1.0],
		], 0.36)
		var cheek_rune := curved_blade_mesh([
			[0.278, -0.072, 0.258, -0.068, 0.0208, 0.0190, 1.0],
			[0.300, -0.175, 0.278, -0.164, 0.0198, 0.0180, 1.0],
			[0.284, -0.278, 0.264, -0.264, 0.0162, 0.0148, 1.0],
			[0.240, -0.348, 0.226, -0.336, 0.0118, 0.0105, 1.0],
		], 0.24)
		var socket_gem := ToonSculpt.chamfered_block(Vector3(0.064, 0.028, 0.028), 0.005, 0.85, 0.85, 1.0, 0.22)
		return [
			[edge_glow, Transform3D.IDENTITY],
			[cheek_rune, Transform3D.IDENTITY],
			[socket_gem, xform(Vector3(0.0, 0.222, -0.006))],
		]
	)
	_add_wpart(root, glow_mesh, glow_mat, "SickleVioletGlow", mesh_bucket)

	# 6. Merged gold ferrules, collar trim, and pommel chain ring.
	var gold_mesh := merge_cached("foxi_sickle_gold_v3", func() -> Array:
		var ferrule := ToonSculpt.sculpted_lathe([
			[0.022, 0.026, -0.014, 0.0, 0.84],
			[0.026, 0.031,  0.000, 0.0, 1.08],
			[0.022, 0.026,  0.014, 0.0, 0.86],
		], 8, true, true, 0.0, 2.0, 0.0, 0.52)
		var socket_band := ToonSculpt.chamfered_block(Vector3(0.058, 0.032, 0.088), 0.006, 1.0, 1.0, 0.96, 0.45)
		var pommel_cap := ToonSculpt.sculpted_lathe([
			[0.012, 0.014, -0.026, 0.0, 0.82],
			[0.025, 0.028, -0.004, 0.0, 1.06],
			[0.022, 0.025,  0.016, 0.0, 0.90],
		], 8, true, true, 0.0, 2.0, 0.0, 0.58)
		var ring_pts := PackedVector3Array()
		var ring_rads := PackedFloat32Array()
		var ring_shs := PackedFloat32Array()
		for i in 11:
			var a := TAU * float(i) / 10.0
			# In the plane of the blade: the sickle turns around a finger in it.
			ring_pts.append(Vector3(0.0, sin(a) * 0.022, cos(a) * 0.022))
			ring_rads.append(0.0058)
			ring_shs.append(0.92 + 0.14 * sin(a))
		var pommel_ring := ToonSculpt.curved_tube_shaded(ring_pts, ring_rads, ring_shs, 5, Vector2.ONE, false, false, 0.48)
		return [
			[ferrule, xform(Vector3(0.0, 0.150, 0.0))],
			[ferrule, xform(Vector3(0.0, -0.140, 0.0))],
			[socket_band, xform(Vector3(0.0, 0.222, -0.004))],
			[pommel_cap, xform(Vector3(0.0, -0.175, 0.0))],
			[pommel_ring, xform(Vector3(0.0, -0.214, 0.0))],
		]
	)
	_add_wpart(root, gold_mesh, gold_mat, "SickleGold", mesh_bucket)

	return root


## Builds the kusarigama counterweight (fundo) held/dangling from the left hand (3 MeshInstance3Ds).
static func build_weight(
	material_bucket: Array[ShaderMaterial],
	mesh_bucket: Array[MeshInstance3D],
	outline_scale := 1.0,
	distance_scale := 0.0022
) -> Node3D:
	var root := Node3D.new()
	root.name = "FoxiWeight"

	var steel_mat := ToonMaterial.create_metal(
		Color(0.36, 0.38, 0.50), 0.011 * outline_scale, distance_scale
	)
	ToonMaterial.with_detail_outline(steel_mat, 0.72)

	var gold_mat := ToonMaterial.create_metal(
		Color(1.00, 0.78, 0.20), 0.009 * outline_scale, distance_scale
	)
	ToonMaterial.with_shadow_tint(gold_mat, Color(0.56, 0.36, 0.48), 0.10)
	ToonMaterial.with_detail_outline(gold_mat, 0.56)

	var glow_mat := ToonMaterial.create_emissive(
		Color(0.82, 0.44, 1.00), Color(0.74, 0.26, 1.00), 1.55, 0.007 * outline_scale, distance_scale
	)
	ToonMaterial.with_detail_outline(glow_mat, 0.38)

	material_bucket.append_array([steel_mat, gold_mat, glow_mat])

	var body_mesh := ToonSculpt.cached("foxi_weight_body_v2", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.012, 0.012, -0.155, 0.0, 0.78],
			[0.044, 0.044, -0.118, 0.0, 0.96],
			[0.052, 0.052, -0.082, 0.0, 1.06],
			[0.036, 0.036, -0.042, 0.0, 0.94],
			[0.020, 0.020, -0.022, 0.0, 0.82],
		], 8, true, true, 0.08, 4.0, 0.0, 0.92)
	)
	_add_wpart(root, body_mesh, steel_mat, "WeightSteel", mesh_bucket)

	var gold_mesh := merge_cached("foxi_weight_gold_v2", func() -> Array:
		var loop_pts := PackedVector3Array()
		var loop_rads := PackedFloat32Array()
		var loop_shs := PackedFloat32Array()
		for i in 9:
			var a := TAU * float(i) / 8.0
			loop_pts.append(Vector3(cos(a) * 0.018, sin(a) * 0.018, 0.0))
			loop_rads.append(0.0052)
			loop_shs.append(0.92 + 0.14 * sin(a))
		var top_loop := ToonSculpt.curved_tube_shaded(loop_pts, loop_rads, loop_shs, 4, Vector2.ONE, false, false, 0.45)
		var collar := ToonSculpt.sculpted_lathe([
			[0.022, 0.022, -0.036, 0.0, 0.84],
			[0.028, 0.028, -0.024, 0.0, 1.08],
			[0.020, 0.020, -0.012, 0.0, 0.86],
		], 8, true, true, 0.0, 2.0, 0.0, 0.48)
		var band := ToonSculpt.sculpted_lathe([
			[0.050, 0.050, -0.094, 0.0, 0.86],
			[0.057, 0.057, -0.084, 0.0, 1.10],
			[0.050, 0.050, -0.074, 0.0, 0.86],
		], 8, true, true, 0.06, 4.0, 0.0, 0.50)
		var finial := ToonSculpt.sculpted_lathe([
			[0.004, 0.004, -0.182, 0.0, 1.12],
			[0.020, 0.020, -0.152, 0.0, 0.94],
			[0.016, 0.016, -0.144, 0.0, 0.82],
		], 8, true, true, 0.0, 2.0, 0.0, 0.55)
		return [
			[top_loop, Transform3D.IDENTITY],
			[collar, Transform3D.IDENTITY],
			[band, Transform3D.IDENTITY],
			[finial, Transform3D.IDENTITY],
		]
	)
	_add_wpart(root, gold_mesh, gold_mat, "WeightGold", mesh_bucket)

	var glow_mesh := merge_cached("foxi_weight_glow_v2", func() -> Array:
		var stud := ToonSculpt.chamfered_block(Vector3(0.018, 0.026, 0.018), 0.004, 0.85, 0.85, 1.0, 0.25)
		return [
			[stud, xform(Vector3( 0.050, -0.104, 0.0))],
			[stud, xform(Vector3(-0.050, -0.104, 0.0))],
			[stud, xform(Vector3(0.0, -0.104,  0.050))],
			[stud, xform(Vector3(0.0, -0.104, -0.050))],
		]
	)
	_add_wpart(root, glow_mesh, glow_mat, "WeightGlow", mesh_bucket)

	return root


## Builds a kitsune/trickster fox half-mask prop facing +Z (toward the eye in FPS `vanish` sweep).
static func build_half_mask(
	dark_mat: Material,
	gold_mat: Material,
	glow_mat: Material,
	mesh_bucket: Array[MeshInstance3D]
) -> Node3D:
	var root := Node3D.new()
	root.name = "FoxHalfMask"

	var mask_body := merge_cached("foxi_fp_mask_body_v2", func() -> Array:
		var bridge := ToonSculpt.chamfered_block(Vector3(0.056, 0.078, 0.036), 0.010, 0.92, 0.80, 0.94, 0.72)
		var cheek := ToonSculpt.chamfered_block(Vector3(0.118, 0.072, 0.028), 0.012, 0.95, 0.82, 0.98, 0.78)
		var ear_tip := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(0.0, 0.00, 0.00),
				Vector3(0.0, 0.055, 0.004),
				Vector3(0.0, 0.105, 0.008),
			]),
			PackedFloat32Array([0.032, 0.020, 0.004]),
			PackedFloat32Array([0.88, 1.00, 1.06]),
			7, Vector2(1.2, 0.45), true, true, 0.78
		)
		return [
			[bridge, xform(Vector3(0.0, -0.006, 0.014), Vector3(-12.0, 0.0, 0.0))],
			[cheek, xform(Vector3(-0.064, 0.006, -0.004), Vector3(0.0, -22.0, -14.0))],
			[cheek, xform(Vector3( 0.064, 0.006, -0.004), Vector3(0.0,  22.0,  14.0))],
			[ear_tip, xform(Vector3(-0.088, 0.038, -0.014), Vector3(0.0, -24.0, 22.0))],
			[ear_tip, xform(Vector3( 0.088, 0.038, -0.014), Vector3(0.0,  24.0, -22.0))],
		]
	)
	var mask_gold := merge_cached("foxi_fp_mask_gold_v2", func() -> Array:
		var brow := ToonSculpt.chamfered_block(Vector3(0.098, 0.016, 0.020), 0.004, 1.0, 0.85, 1.04, 0.35)
		var crest := ToonSculpt.chamfered_block(Vector3(0.026, 0.062, 0.022), 0.005, 1.0, 0.75, 1.06, 0.35)
		return [
			[brow, xform(Vector3(-0.062, 0.038, 0.008), Vector3(0.0, -22.0, -16.0))],
			[brow, xform(Vector3( 0.062, 0.038, 0.008), Vector3(0.0,  22.0,  16.0))],
			[crest, xform(Vector3(0.0, 0.022, 0.026), Vector3(-14.0, 0.0, 0.0))],
		]
	)
	var mask_glow := merge_cached("foxi_fp_mask_glow_v2", func() -> Array:
		var slit := ToonSculpt.chamfered_block(Vector3(0.062, 0.022, 0.018), 0.005, 1.0, 0.82, 1.0, 0.22)
		var rune := ToonSculpt.chamfered_block(Vector3(0.044, 0.012, 0.014), 0.003, 1.0, 0.85, 1.0, 0.20)
		return [
			[slit, xform(Vector3(-0.060, 0.008, 0.014), Vector3(0.0, -22.0, -14.0))],
			[slit, xform(Vector3( 0.060, 0.008, 0.014), Vector3(0.0,  22.0,  14.0))],
			[rune, xform(Vector3(-0.092, -0.014, -0.002), Vector3(0.0, -26.0, -20.0))],
			[rune, xform(Vector3( 0.092, -0.014, -0.002), Vector3(0.0,  26.0,  20.0))],
		]
	)

	_add_wpart(root, mask_body, dark_mat, "MaskBody", mesh_bucket)
	_add_wpart(root, mask_gold, gold_mat, "MaskGold", mesh_bucket)
	_add_wpart(root, mask_glow, glow_mat, "MaskGlow", mesh_bucket)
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


static func _tri_c(
	st: SurfaceTool,
	a: Vector3, ca: Color,
	b: Vector3, cb: Color,
	c: Vector3, cc: Color
) -> void:
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cc)
	st.add_vertex(c)


static func _quad_c(
	st: SurfaceTool,
	a: Vector3, ca: Color,
	b: Vector3, cb: Color,
	c: Vector3, cc: Color,
	d: Vector3, cd: Color
) -> void:
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cc)
	st.add_vertex(c)
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cc)
	st.add_vertex(c)
	st.set_color(cd)
	st.add_vertex(d)
