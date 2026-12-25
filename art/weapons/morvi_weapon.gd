class_name MorviWeapon
extends RefCounted
## Morvi's curved feather twin daggers, reusable sculpted crow feathers, mesh cache, and dark violet shimmer shader.

const PLUM_DARK := Color(0.11, 0.07, 0.16)
const PLUM_MID := Color(0.20, 0.11, 0.30)
const PURPLE_DEEP := Color(0.42, 0.16, 0.78)
const GLOW_ALBEDO := Color(0.96, 0.34, 1.00)
const GLOW_EMISSION := Color(0.90, 0.16, 1.00)
const BONE_WHITE := Color(0.94, 0.91, 0.84)
const DULL_GOLD := Color(0.76, 0.62, 0.30)

const FADE_SHIMMER_CODE := """shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded, shadows_disabled, ambient_light_disabled;

uniform vec4 core_color : source_color = vec4(0.16, 0.05, 0.34, 1.0);
uniform vec4 rim_color : source_color = vec4(0.86, 0.28, 1.00, 1.0);

varying vec3 v_local_pos;

void vertex() {
	v_local_pos = VERTEX;
}

void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 2.2);
	float wave_a = sin(v_local_pos.y * 32.0 - TIME * 8.0 + v_local_pos.x * 16.0) * 0.5 + 0.5;
	float wave_b = sin((v_local_pos.z - v_local_pos.y) * 22.0 + TIME * 5.2) * 0.5 + 0.5;
	float shimmer = smoothstep(0.58, 0.96, wave_a * 0.62 + wave_b * 0.38);
	vec3 col = mix(core_color.rgb, rim_color.rgb, clamp(fresnel * 1.25 + shimmer * 0.48, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = clamp(0.08 + fresnel * 0.54 + shimmer * 0.18, 0.06, 0.72);
}
"""

static var _merged_cache: Dictionary = {}
static var _fade_shader: Shader


## Merges an array of [Mesh, Transform3D] entries into a single cached ArrayMesh.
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
	st.index()
	var merged := st.commit()
	_merged_cache[key] = merged
	return merged


## Builds a Transform3D from position, Euler degrees, and positive scale.
static func xf(pos := Vector3.ZERO, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> Transform3D:
	var basis := Basis.from_euler(Vector3(
		deg_to_rad(rot_deg.x),
		deg_to_rad(rot_deg.y),
		deg_to_rad(rot_deg.z)
	))
	return Transform3D(basis.scaled(scl), pos)


## Returns the dark violet shimmer ShaderMaterial used by viewmodel `set_faded`.
static func create_fade_material() -> ShaderMaterial:
	if _fade_shader == null:
		_fade_shader = Shader.new()
		_fade_shader.code = FADE_SHIMMER_CODE
	var mat := ShaderMaterial.new()
	mat.shader = _fade_shader
	return mat


## Configures near-black plum toon material with violet shadow lift and crisp rim (matte cloth/feathers, no plastic glare).
static func create_plum_material(outline_width := 0.014, distance_scale := 0.0022) -> ShaderMaterial:
	var mat := ToonMaterial.create(PLUM_DARK, outline_width, 0.0, 0.34, Color.BLACK, 0.0, distance_scale)
	mat.set_shader_parameter("rim_color", Color(0.76, 0.54, 1.00, 1.0))
	ToonMaterial.with_shadow_tint(mat, Color(0.30, 0.16, 0.56), 0.24)
	ToonMaterial.with_gradient(mat, 0.26, -0.40, 0.50, Color(0.66, 0.60, 0.88), Color(1.18, 1.10, 1.26))
	return ToonMaterial.dress(mat, ToonMaterial.Kind.VELVET)


## Configures rich deep purple accent material matching Morvi's signature color (0.42, 0.16, 0.78).
static func create_purple_material(outline_width := 0.013, distance_scale := 0.0022) -> ShaderMaterial:
	var mat := ToonMaterial.create(PURPLE_DEEP, outline_width, 0.0, 0.28, Color.BLACK, 0.0, distance_scale)
	mat.set_shader_parameter("rim_color", Color(0.92, 0.72, 1.00, 1.0))
	ToonMaterial.with_shadow_tint(mat, Color(0.24, 0.10, 0.46), 0.16)
	ToonMaterial.with_gradient(mat, 0.26, -0.40, 0.40, Color(0.66, 0.56, 0.88), Color(1.14, 1.06, 1.18))
	return ToonMaterial.dress(mat, ToonMaterial.Kind.LINEN)


## Configures dull antique gold metal with controlled toon specular.
static func create_gold_material(outline_width := 0.010, distance_scale := 0.0022) -> ShaderMaterial:
	var mat := ToonMaterial.create_metal(DULL_GOLD, outline_width, distance_scale)
	mat.set_shader_parameter("specular_size", 0.026)
	mat.set_shader_parameter("specular_strength", 0.65)
	mat.set_shader_parameter("metal_sheen", 0.48)
	ToonMaterial.with_shadow_tint(mat, Color(0.46, 0.34, 0.48), 0.14)
	ToonMaterial.with_detail_outline(mat, 0.56)
	return mat


## Configures bone-white material for Morvi's crow beak mask and sharp claw accents.
static func create_bone_material(outline_width := 0.012, distance_scale := 0.0022) -> ShaderMaterial:
	var mat := ToonMaterial.create(BONE_WHITE, outline_width, 0.0, 0.22, Color.BLACK, 0.0, distance_scale)
	ToonMaterial.with_shadow_tint(mat, Color(0.50, 0.44, 0.68), 0.10)
	ToonMaterial.with_gradient(mat, 0.18, -0.15, 0.25, Color(0.84, 0.80, 0.90), Color(1.06, 1.04, 1.00))
	return ToonMaterial.dress(mat, ToonMaterial.Kind.BONE)


## Configures glowing magenta-violet emissive material for eyes and dagger edges.
static func create_glow_material(energy := 1.75, outline_width := 0.007, distance_scale := 0.0020) -> ShaderMaterial:
	var mat := ToonMaterial.create_emissive(GLOW_ALBEDO, GLOW_EMISSION, energy, outline_width, distance_scale)
	ToonMaterial.with_detail_outline(mat, 0.34)
	return mat


## Builds a sculpted stylized crow feather extending along +Z (0..length) with raised central quill,
## asymmetric vane curvature, optional barb notch, and smooth diamond cross-section.
static func build_feather(
	length: float,
	width: float,
	thickness := 0.014,
	curve_y := -0.04,
	curve_x := 0.02,
	notch_t := 0.62,
	notch_depth := 0.26,
	outline_weight := 0.88
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var stations := 7
	var rings: Array[PackedVector3Array] = []
	var cols: Array[PackedColorArray] = []

	for i in stations:
		var t := float(i) / float(stations - 1)
		var z := t * length
		# Sleek lanceolate feather silhouette: narrow quill root, full belly, needle tip.
		var w_env := sin(pow(t, 0.68) * PI)
		w_env = maxf(w_env, 0.04 if i == 0 else 0.012)
		var hw_l := width * 0.46 * w_env
		var hw_r := width * 0.54 * w_env
		# Signature crow feather barb notch on the wider trailing vane.
		if notch_depth > 0.001 and absf(t - notch_t) < 0.12:
			var n_fac := 1.0 - absf(t - notch_t) / 0.12
			hw_r *= (1.0 - notch_depth * n_fac)
		var ht := thickness * 0.5 * lerpf(1.0, 0.22, t)
		var cy := curve_y * t * t
		var cx := curve_x * t * t
		var cup := -thickness * 0.42 * w_env

		var ring := PackedVector3Array([
			Vector3(cx - hw_l, cy + cup, z),
			Vector3(cx, cy + ht, z),
			Vector3(cx + hw_r, cy + cup, z),
			Vector3(cx, cy - ht * 0.72, z),
		])
		var sh := lerpf(0.76, 1.12, t)
		var c_arr := PackedColorArray([
			Color(sh * 0.90, sh * 0.90, sh * 0.94, outline_weight),
			Color(sh * 1.10, sh * 1.08, sh * 1.12, outline_weight),
			Color(sh * 0.94, sh * 0.92, sh * 0.98, outline_weight),
			Color(sh * 0.78, sh * 0.78, sh * 0.84, outline_weight),
		])
		rings.append(ring)
		cols.append(c_arr)

	for i in stations - 1:
		var a := rings[i]
		var b := rings[i + 1]
		var ca := cols[i]
		var cb := cols[i + 1]
		for k in 4:
			var nk := (k + 1) % 4
			_quad_c(st, a[k], ca[k], a[nk], ca[nk], b[nk], cb[nk], b[k], cb[k])

	var tip := Vector3(curve_x, curve_y, length + 0.008)
	var c_tip := Color(1.12, 1.10, 1.14, outline_weight)
	var last := rings[stations - 1]
	var cl := cols[stations - 1]
	for k in 4:
		var nk := (k + 1) % 4
		_tri_c(st, tip, c_tip, last[k], cl[k], last[nk], cl[nk])

	var root_pt := Vector3.ZERO
	var c_root := Color(0.72, 0.72, 0.78, outline_weight)
	var first := rings[0]
	var cf := cols[0]
	for k in 4:
		var nk := (k + 1) % 4
		_tri_c(st, root_pt, c_root, first[nk], cf[nk], first[k], cf[k])

	st.index()
	st.generate_normals()
	return st.commit()


## Builds a custom curved feather-dagger blade strip in YZ with mirrored X bevel thickness.
## Each station is [spine_y, spine_z, edge_y, edge_z, ridge_x, bevel_x, shade].
static func curved_feather_strip(stations: Array, outline_weight := 1.0) -> ArrayMesh:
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
		var rx: float = maxf(float(s[4]), 0.0010)
		var bx: float = maxf(float(s[5]), 0.0006)
		var sh: float = float(s[6]) if s.size() > 6 else 1.0

		var my := lerpf(sy, ey, 0.40)
		var mz := lerpf(sz, ez, 0.40)
		var by := lerpf(sy, ey, 0.74)
		var bz := lerpf(sz, ez, 0.74)

		rings.append(PackedVector3Array([
			Vector3(0.0, sy, sz),
			Vector3(rx, my, mz),
			Vector3(bx, by, bz),
			Vector3(0.0, ey, ez),
			Vector3(-bx, by, bz),
			Vector3(-rx, my, mz),
		]))
		r_cols.append(PackedColorArray([
			Color(sh * 0.76, sh * 0.76, sh * 0.84, outline_weight),
			Color(sh * 1.10, sh * 1.08, sh * 1.14, outline_weight),
			Color(sh * 0.96, sh * 0.96, sh * 1.02, outline_weight),
			Color(sh * 1.14, sh * 1.12, sh * 1.16, outline_weight),
			Color(sh * 0.96, sh * 0.96, sh * 1.02, outline_weight),
			Color(sh * 1.10, sh * 1.08, sh * 1.14, outline_weight),
		]))

	# Stations advance upward along +Y while cutting edge faces -Z:
	# outward normals match counter-clockwise around the cross-section when progressing +Y.
	for i in rings.size() - 1:
		var a := rings[i]
		var b := rings[i + 1]
		var ca := r_cols[i]
		var cb := r_cols[i + 1]
		for k in 6:
			var nk := (k + 1) % 6
			_quad_c(st, a[k], ca[k], b[k], cb[k], b[nk], cb[nk], a[nk], ca[nk])

	var first := rings[0]
	var cf := r_cols[0]
	var c_base := (first[0] + first[3]) * 0.5
	var col_b := Color(0.78, 0.78, 0.86, outline_weight)
	for k in 6:
		var nk := (k + 1) % 6
		_tri_c(st, c_base, col_b, first[k], cf[k], first[nk], cf[nk])

	var last := rings[rings.size() - 1]
	var cl := r_cols[rings.size() - 1]
	var c_tip := (last[0] + last[3]) * 0.5
	var col_t := Color(1.12, 1.10, 1.14, outline_weight)
	for k in 6:
		var nk := (k + 1) % 6
		_tri_c(st, c_tip, col_t, last[nk], cl[nk], last[k], cl[k])

	st.index()
	st.generate_normals()
	return st.commit()


## Returns the 4 cached ArrayMeshes of Morvi's curved feather dagger: [dark, purple, glow, gold].
static func get_dagger_meshes() -> Array[ArrayMesh]:
	# 1. Curved obsidian-black feather blade body with serrated feather-barb notches on the back spine (+Z) + core handle.
	var dark_mesh := merge_cached("morvi_dagger_dark_v1", func() -> Array:
		var grip_core := ToonSculpt.sculpted_lathe([
			[0.014, 0.018, -0.095, 0.0, 0.76],
			[0.016, 0.020,  0.000, 0.0, 0.96],
			[0.015, 0.021,  0.078, 0.0, 0.88],
		], 10, true, true, 0.0, 2.0, 0.0, 0.82)
		# Feather blade curves forward toward -Z with barb notches along the trailing (+Z) spine.
		var blade_body := curved_feather_strip([
			[0.072,  0.020, 0.072, -0.022, 0.015, 0.009, 0.86],
			[0.145,  0.034, 0.140, -0.036, 0.015, 0.009, 0.98],
			[0.200,  0.022, 0.202, -0.046, 0.014, 0.008, 1.02],
			[0.235,  0.038, 0.242, -0.056, 0.013, 0.008, 1.06],
			[0.310,  0.016, 0.318, -0.074, 0.011, 0.006, 1.08],
			[0.345,  0.020, 0.356, -0.088, 0.008, 0.005, 1.10],
			[0.420, -0.034, 0.428, -0.106, 0.005, 0.003, 1.12],
			[0.470, -0.086, 0.474, -0.102, 0.0022, 0.0014, 1.15],
		], 1.0)
		return [
			[grip_core, Transform3D.IDENTITY],
			[blade_body, Transform3D.IDENTITY],
		]
	)

	# 2. Deep purple helical grip wrap + layered purple feather vane accent hugging the spine.
	var purple_mesh := merge_cached("morvi_dagger_purple_v1", func() -> Array:
		var wrap := ToonSculpt.helical_wrap(-0.078, 0.064, 0.0185, 0.0205, 4.5, 0.0028, 10, 3, Vector2(0.88, 1.14), 0.46)
		var vane := curved_feather_strip([
			[0.095, 0.028, 0.095, -0.002, 0.0165, 0.0125, 0.92],
			[0.165, 0.044, 0.162, -0.008, 0.0160, 0.0115, 1.04],
			[0.248, 0.046, 0.250, -0.020, 0.0135, 0.0095, 1.08],
			[0.325, 0.024, 0.330, -0.038, 0.0095, 0.0065, 1.10],
			[0.388, -0.008, 0.394, -0.056, 0.0052, 0.0036, 1.12],
		], 0.64)
		return [
			[wrap, Transform3D.IDENTITY],
			[vane, Transform3D.IDENTITY],
		]
	)

	# 3. Blazing glowing magenta-violet razor edge along the concave -Z cutting arc + central quill vein + guard gem.
	var glow_mesh := merge_cached("morvi_dagger_glow_v1", func() -> Array:
		var edge := curved_feather_strip([
			[0.076, -0.018, 0.074, -0.036, 0.0080, 0.0042, 1.0],
			[0.142, -0.028, 0.138, -0.052, 0.0082, 0.0042, 1.0],
			[0.212, -0.040, 0.208, -0.068, 0.0078, 0.0040, 1.0],
			[0.290, -0.058, 0.288, -0.088, 0.0068, 0.0035, 1.0],
			[0.368, -0.078, 0.368, -0.108, 0.0054, 0.0028, 1.0],
			[0.434, -0.094, 0.436, -0.120, 0.0036, 0.0018, 1.0],
			[0.480, -0.096, 0.486, -0.108, 0.0020, 0.0010, 1.0],
		], 0.38)
		var quill := curved_feather_strip([
			[0.098,  0.005, 0.098, -0.005, 0.0175, 0.0160, 1.0],
			[0.195,  0.000, 0.195, -0.010, 0.0162, 0.0148, 1.0],
			[0.295, -0.016, 0.295, -0.026, 0.0132, 0.0118, 1.0],
			[0.385, -0.046, 0.385, -0.054, 0.0086, 0.0074, 1.0],
		], 0.24)
		var gem := ToonSculpt.chamfered_block(Vector3(0.042, 0.022, 0.022), 0.004, 0.85, 0.85, 1.0, 0.22)
		return [
			[edge, Transform3D.IDENTITY],
			[quill, Transform3D.IDENTITY],
			[gem, xf(Vector3(0.0, 0.080, -0.004))],
		]
	)

	# 4. Dull gold winged crow-claw crossguard, grip rings, and ring pommel.
	var gold_mesh := merge_cached("morvi_dagger_gold_v1", func() -> Array:
		var guard_hub := ToonSculpt.chamfered_block(Vector3(0.038, 0.030, 0.068), 0.007, 0.94, 0.94, 0.96, 0.62)
		var guard_wing_f := curved_feather_strip([
			[0.092, -0.024, 0.064, -0.024, 0.013, 0.008, 0.92],
			[0.104, -0.062, 0.074, -0.068, 0.009, 0.005, 1.06],
			[0.120, -0.090, 0.112, -0.096, 0.003, 0.002, 1.12],
		], 0.66)
		var guard_wing_b := curved_feather_strip([
			[0.064, 0.024, 0.092, 0.024, 0.012, 0.007, 0.92],
			[0.058, 0.062, 0.084, 0.058, 0.008, 0.004, 1.04],
			[0.072, 0.088, 0.080, 0.084, 0.003, 0.002, 1.10],
		], 0.62)
		var ferrule := ToonSculpt.sculpted_lathe([
			[0.020, 0.024, -0.009, 0.0, 0.84],
			[0.024, 0.029,  0.000, 0.0, 1.08],
			[0.020, 0.024,  0.009, 0.0, 0.84],
		], 10, true, true, 0.0, 2.0, 0.0, 0.48)
		var pommel_cap := ToonSculpt.sculpted_lathe([
			[0.011, 0.014, -0.114, 0.0, 0.84],
			[0.023, 0.027, -0.094, 0.0, 1.08],
			[0.020, 0.024, -0.078, 0.0, 0.88],
		], 10, true, true, 0.0, 2.0, 0.0, 0.56)
		var ring_pts := PackedVector3Array()
		var ring_r := PackedFloat32Array()
		var ring_sh := PackedFloat32Array()
		for i in 11:
			var a := TAU * float(i) / 10.0
			ring_pts.append(Vector3(0.0, sin(a) * 0.024, cos(a) * 0.024))
			ring_r.append(0.0055)
			ring_sh.append(0.90 + 0.16 * sin(a))
		var pommel_ring := ToonSculpt.curved_tube_shaded(ring_pts, ring_r, ring_sh, 5, Vector2.ONE, false, false, 0.46)
		return [
			[guard_hub, xf(Vector3(0.0, 0.078, -0.002))],
			[guard_wing_f, Transform3D.IDENTITY],
			[guard_wing_b, Transform3D.IDENTITY],
			[ferrule, xf(Vector3(0.0, 0.056, 0.0))],
			[ferrule, xf(Vector3(0.0, -0.074, 0.0))],
			[pommel_cap, Transform3D.IDENTITY],
			[pommel_ring, xf(Vector3(0.0, -0.134, 0.0))],
		]
	)
	return [dark_mesh, purple_mesh, glow_mesh, gold_mesh]


## Builds one of Morvi's curved black-feather daggers with glowing magenta-violet edge (4 MeshInstance3D).
## Origin is grip center; handle runs along Y (-0.09..+0.07); curved feather blade rises along +Y curving toward -Z.
static func build_dagger(
	material_bucket: Array[ShaderMaterial],
	mesh_bucket: Array[MeshInstance3D],
	outline_scale := 1.0,
	distance_scale := 0.0022
) -> Node3D:
	var root := Node3D.new()
	root.name = "MorviDagger"

	var dark_blade := ToonMaterial.create_metal(Color(0.12, 0.08, 0.19), 0.011 * outline_scale, distance_scale)
	dark_blade.set_shader_parameter("specular_size", 0.026)
	dark_blade.set_shader_parameter("specular_strength", 0.72)
	dark_blade.set_shader_parameter("metal_sheen", 0.58)
	dark_blade.set_shader_parameter("rim_color", Color(0.84, 0.54, 1.00, 1.0))
	dark_blade.set_shader_parameter("rim_strength", 0.36)
	ToonMaterial.with_shadow_tint(dark_blade, Color(0.28, 0.14, 0.54), 0.22)
	ToonMaterial.with_gradient(dark_blade, 0.24, 0.04, 0.44, Color(0.74, 0.66, 0.92), Color(1.18, 1.10, 1.28))

	var purple_vane := create_purple_material(0.009 * outline_scale, distance_scale)
	var gold_mat := create_gold_material(0.008 * outline_scale, distance_scale)
	var glow_mat := create_glow_material(1.85, 0.006 * outline_scale, distance_scale)

	material_bucket.append_array([dark_blade, purple_vane, gold_mat, glow_mat])

	var meshes := get_dagger_meshes()
	_add_wpart(root, meshes[0], dark_blade, "DaggerDark", mesh_bucket)
	_add_wpart(root, meshes[1], purple_vane, "DaggerPurple", mesh_bucket)
	_add_wpart(root, meshes[2], glow_mat, "DaggerGlow", mesh_bucket)
	_add_wpart(root, meshes[3], gold_mat, "DaggerGold", mesh_bucket)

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
