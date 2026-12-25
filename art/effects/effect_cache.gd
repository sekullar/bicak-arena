class_name EffectCache
extends RefCounted
## Shared mesh and material cache for ability effects so 12 players reuse geometry and shaders.

const WIND_SWIRL_SHADER: Shader = preload("res://art/effects/wind_swirl.gdshader")
const GROUND_WARNING_SHADER: Shader = preload("res://art/effects/ground_warning.gdshader")
const SHOCKWAVE_RING_SHADER: Shader = preload("res://art/effects/shockwave_ring.gdshader")
const GROUND_CRACKS_SHADER: Shader = preload("res://art/effects/ground_cracks.gdshader")
const DUST_PUFF_SHADER: Shader = preload("res://art/effects/dust_puff.gdshader")
const FOX_SIGIL_SHADER: Shader = preload("res://art/effects/fox_sigil.gdshader")
const SHADOW_CRESCENT_SHADER: Shader = preload("res://art/effects/shadow_crescent.gdshader")
const LAVA_POOL_SHADER: Shader = preload("res://art/effects/lava_pool.gdshader")
const SCYTHE_CRACKS_SHADER: Shader = preload("res://art/effects/scythe_cracks.gdshader")
const FIRE_BEAM_CORE_SHADER: Shader = preload("res://art/effects/fire_beam_core.gdshader")
const TOON_FLAME_PLATE_SHADER: Shader = preload("res://art/effects/toon_flame_plate.gdshader")

static var _meshes: Dictionary = {}
static var _materials: Dictionary = {}


static func mesh(key: String, builder: Callable) -> Mesh:
	if _meshes.has(key):
		return _meshes[key] as Mesh
	var m := builder.call() as Mesh
	_meshes[key] = m
	return m


static func material(key: String, builder: Callable) -> Material:
	if _materials.has(key):
		return _materials[key] as Material
	var mat := builder.call() as Material
	_materials[key] = mat
	if Graphics.high:
		Graphics.light_up(key, mat)
	return mat


## Builds an open-ended UV-mapped funnel (surface of revolution around Y) for wind swirl shaders.
## Profile entries are Vector2(radius, y_height).
static func build_funnel_mesh(profile: PackedVector2Array, segments := 28) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var ring_count := profile.size()
	var y_min := profile[0].y
	var y_span := maxf(profile[ring_count - 1].y - y_min, 0.001)

	for r in ring_count - 1:
		var r0 := maxf(profile[r].x, 0.01)
		var y0 := profile[r].y
		var v0 := (y0 - y_min) / y_span
		var r1 := maxf(profile[r + 1].x, 0.01)
		var y1 := profile[r + 1].y
		var v1 := (y1 - y_min) / y_span

		for s in segments:
			var u0 := float(s) / float(segments)
			var u1 := float(s + 1) / float(segments)
			var a0 := TAU * u0
			var a1 := TAU * u1

			var p00 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var p10 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var p11 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			var p01 := Vector3(cos(a0) * r1, y1, sin(a0) * r1)

			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_uv(Vector2(u1, v0))
			st.add_vertex(p10)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)

			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(p01)

	st.index()
	st.generate_normals()
	return st.commit()


## Builds a 3D helical cartoon wind ribbon around Y using ToonSculpt.curved_tube_shaded.
static func build_spiral_ribbon(
	r_bottom: float,
	r_top: float,
	y_bottom: float,
	y_top: float,
	turns: float,
	angle_offset: float,
	tube_radius: float,
	steps := 28,
	outline_weight := 0.85
) -> ArrayMesh:
	var pts := PackedVector3Array()
	var rads := PackedFloat32Array()
	var shades := PackedFloat32Array()
	pts.resize(steps)
	rads.resize(steps)
	shades.resize(steps)

	for i in steps:
		var t := float(i) / float(steps - 1)
		var a := angle_offset + t * turns * TAU
		var flare := pow(t, 0.85)
		var r := lerpf(r_bottom, r_top, flare)
		var y := lerpf(y_bottom, y_top, t)
		pts[i] = Vector3(cos(a) * r, y, sin(a) * r)
		var taper := sin(t * PI)
		rads[i] = maxf(tube_radius * (0.22 + 0.78 * pow(taper, 0.6)), 0.006)
		shades[i] = lerpf(0.84, 1.08, taper)

	return ToonSculpt.curved_tube_shaded(
		pts, rads, shades, 7, Vector2(1.45, 0.42), true, true, outline_weight
	)


## Builds a flat UV-mapped floor quad spanning [-1, 1] in XZ (exact radius = 1.0, scale by radius).
static func get_unit_floor_quad() -> ArrayMesh:
	return mesh("unit_floor_quad", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(Vector3(-1.0, 0.0, -1.0))
		st.set_uv(Vector2(1.0, 0.0))
		st.add_vertex(Vector3(1.0, 0.0, -1.0))
		st.set_uv(Vector2(1.0, 1.0))
		st.add_vertex(Vector3(1.0, 0.0, 1.0))

		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(Vector3(-1.0, 0.0, -1.0))
		st.set_uv(Vector2(1.0, 1.0))
		st.add_vertex(Vector3(1.0, 0.0, 1.0))
		st.set_uv(Vector2(0.0, 1.0))
		st.add_vertex(Vector3(-1.0, 0.0, 1.0))
		return st.commit()
	) as ArrayMesh


## Builds a flat UV-mapped vertical quad spanning [-1, 1] in XY facing -Z.
static func get_unit_xy_quad() -> ArrayMesh:
	return mesh("unit_xy_quad", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3(0.0, 0.0, -1.0))
		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(Vector3(-1.0, -1.0, 0.0))
		st.set_uv(Vector2(1.0, 0.0))
		st.add_vertex(Vector3(1.0, -1.0, 0.0))
		st.set_uv(Vector2(1.0, 1.0))
		st.add_vertex(Vector3(1.0, 1.0, 0.0))

		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(Vector3(-1.0, -1.0, 0.0))
		st.set_uv(Vector2(1.0, 1.0))
		st.add_vertex(Vector3(1.0, 1.0, 0.0))
		st.set_uv(Vector2(0.0, 1.0))
		st.add_vertex(Vector3(-1.0, 1.0, 0.0))
		return st.commit()
	) as ArrayMesh


## Stylized chunky cartoon cloud puff sphere with smooth normals and vertex AO.
static func get_puff_mesh() -> ArrayMesh:
	return mesh("cartoon_puff", func() -> Mesh:
		return ToonSculpt.sculpted_lathe([
			[0.01, 0.01, -0.42, 0.0, 0.72],
			[0.32, 0.30, -0.30, 0.02, 0.84],
			[0.50, 0.46, -0.05, 0.0, 0.98],
			[0.44, 0.42, 0.22, -0.02, 1.06],
			[0.24, 0.22, 0.38, 0.0, 1.10],
			[0.01, 0.01, 0.44, 0.0, 1.12],
		], 10, true, true, 0.11, 3.0, 0.4, 0.85)
	) as ArrayMesh


## Stylized curved leaf mesh for tornado orbiting foliage.
static func get_leaf_mesh() -> ArrayMesh:
	return mesh("cartoon_leaf", func() -> Mesh:
		var sections: Array[Vector4] = [
			Vector4(-0.16, -0.008, 0.008, 0.012),
			Vector4(-0.06, -0.085, 0.085, 0.018),
			Vector4(0.04, -0.095, 0.095, 0.016),
			Vector4(0.14, -0.040, 0.040, 0.011),
			Vector4(0.20, -0.004, 0.004, 0.006),
		]
		return ToonMesh.blade(sections)
	) as ArrayMesh


## Stylized tapered speed-line streak along +Z.
static func get_streak_mesh() -> ArrayMesh:
	return mesh("wind_streak", func() -> Mesh:
		var sections: Array[Vector4] = [
			Vector4(0.0, -0.004, 0.004, 0.004),
			Vector4(0.18, -0.068, 0.068, 0.014),
			Vector4(0.62, -0.036, 0.036, 0.009),
			Vector4(1.0, -0.003, 0.003, 0.003),
		]
		return ToonMesh.blade(sections)
	) as ArrayMesh


## Open cylindrical energy band around Y (radius 1.0, height 1.0 centered at Y=0) for rising 3D aura rings.
static func get_unit_cylinder_band() -> ArrayMesh:
	return mesh("unit_cylinder_band", func() -> Mesh:
		return build_funnel_mesh(PackedVector2Array([
			Vector2(0.96, -0.5),
			Vector2(1.02, 0.0),
			Vector2(0.96, 0.5),
		]), 28)
	) as ArrayMesh


## Stylized glowing ember diamond shard along +Y.
static func get_ember_mesh() -> ArrayMesh:
	return mesh("ember_diamond", func() -> Mesh:
		return ToonSculpt.sculpted_lathe([
			[0.004, 0.004, -0.09, 0.0, 0.88],
			[0.055, 0.055, -0.01, 0.0, 1.05],
			[0.035, 0.035, 0.06, 0.0, 1.12],
			[0.004, 0.004, 0.14, 0.0, 1.15],
		], 6, true, true, 0.0, 2.0, 0.0, 0.6)
	) as ArrayMesh


## Sculpted chunky faceted cartoon boulder (~0.9m diameter, centered at origin).
static func get_boulder_mesh() -> ArrayMesh:
	return mesh("bulli_boulder", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)

		var lat_steps := 7
		var lon_steps := 10
		var rings: Array[PackedVector3Array] = []
		var cols: Array[PackedColorArray] = []

		for iy in lat_steps + 1:
			var v := float(iy) / float(lat_steps)
			var phi := v * PI
			var sin_p := sin(phi)
			var cos_p := cos(phi)
			var pts := PackedVector3Array()
			var c_arr := PackedColorArray()
			pts.resize(lon_steps)
			c_arr.resize(lon_steps)
			for ix in lon_steps:
				var u := float(ix) / float(lon_steps)
				var theta := u * TAU
				var dir := Vector3(cos(theta) * sin_p, cos_p, sin(theta) * sin_p)
				# Deterministic chunky craggy rock displacement.
				var n1 := sin(dir.x * 3.8 + 0.6) * cos(dir.y * 4.2 - 0.4) * sin(dir.z * 3.5 + 1.1)
				var n2 := cos(dir.x * 6.5 - dir.z * 5.2) * sin(dir.y * 5.8 + 0.8)
				var r := 0.44 * (1.0 + n1 * 0.20 + n2 * 0.09)
				var pos := Vector3(dir.x * r * 1.06, dir.y * r * 0.94, dir.z * r * 1.02)
				pts[ix] = pos
				var shade := clampf(0.86 + n1 * 0.24 + n2 * 0.14, 0.60, 1.14)
				c_arr[ix] = Color(shade, shade, shade, 1.0)
			rings.append(pts)
			cols.append(c_arr)

		for iy in lat_steps:
			var a_r := rings[iy]
			var b_r := rings[iy + 1]
			var a_c := cols[iy]
			var b_c := cols[iy + 1]
			for ix in lon_steps:
				var nix := (ix + 1) % lon_steps
				_quad_c(st, a_r[ix], a_c[ix], b_r[ix], b_c[ix], b_r[nix], b_c[nix], a_r[nix], a_c[nix])

		st.index()
		st.generate_normals()
		return st.commit()
	) as ArrayMesh


## Chunky jagged rock shard for shatter / debris (variant 0..2).
static func get_rock_shard_mesh(variant: int) -> ArrayMesh:
	return mesh("rock_shard_%d" % variant, func() -> Mesh:
		var sx := 0.22 if variant == 0 else (0.18 if variant == 1 else 0.15)
		var sy := 0.16 if variant == 0 else (0.24 if variant == 1 else 0.14)
		var sz := 0.19 if variant == 0 else (0.14 if variant == 1 else 0.22)
		var freq := 3.0 if variant == 0 else (4.0 if variant == 1 else 5.0)
		return ToonSculpt.sculpted_lathe([
			[0.01, 0.01, -sy, 0.0, 0.68],
			[sx * 0.85, sz * 0.92, -sy * 0.35, 0.02, 0.88],
			[sx, sz * 0.84, sy * 0.22, -0.02, 1.06],
			[sx * 0.42, sz * 0.38, sy * 0.78, 0.01, 1.02],
			[0.01, 0.01, sy, 0.0, 1.12],
		], 7, true, true, 0.22, freq, float(variant) * 1.1, 0.90)
	) as ArrayMesh


## Jagged upward-pointing cartoon rock spike for ground slam (base at y = 0, height = 1.0).
static func get_rock_spike_mesh(variant: int) -> ArrayMesh:
	return mesh("rock_spike_%d" % variant, func() -> Mesh:
		var skew := 0.08 if variant == 0 else -0.09
		var base_r := 0.34 if variant == 0 else 0.28
		return ToonSculpt.sculpted_lathe([
			[base_r * 1.05, base_r * 0.95, -0.10, 0.0, 0.62],
			[base_r * 0.95, base_r * 0.88, 0.18, skew * 0.2, 0.84],
			[base_r * 0.68, base_r * 0.60, 0.52, skew * 0.55, 0.98],
			[base_r * 0.34, base_r * 0.30, 0.82, skew * 0.85, 1.08],
			[0.025, 0.022, 1.0, skew, 1.14],
		], 6, true, true, 0.18, 3.0, float(variant) * 0.9, 1.0)
	) as ArrayMesh


## Shared particle mesh (simple unshaded billboard or low-poly puff/chip that uses vertex color).
static func get_particle_puff_mesh() -> Mesh:
	return mesh("particle_puff_mesh", func() -> Mesh:
		var m := SphereMesh.new()
		m.radius = 0.24
		m.height = 0.44
		m.radial_segments = 8
		m.rings = 5
		m.material = get_particle_puff_mat()
		return m
	)


static func get_particle_puff_bright_mesh() -> Mesh:
	return mesh("particle_puff_bright_mesh", func() -> Mesh:
		var m := SphereMesh.new()
		m.radius = 0.24
		m.height = 0.44
		m.radial_segments = 8
		m.rings = 5
		m.material = get_particle_emissive_mat()
		return m
	)


static func get_tornado_dust_mesh() -> Mesh:
	return mesh("tornado_dust_mesh", func() -> Mesh:
		var m := SphereMesh.new()
		m.radius = 0.24
		m.height = 0.42
		m.radial_segments = 8
		m.rings = 5
		m.material = get_tornado_dust_mat()
		return m
	)


static func get_tornado_dust_mat() -> ShaderMaterial:
	return material("tornado_dust_mat", func() -> Material:
		var mat := ShaderMaterial.new()
		mat.shader = DUST_PUFF_SHADER
		mat.set_shader_parameter("cam_fade_near", 2.8)
		mat.set_shader_parameter("cam_fade_far", 7.8)
		mat.set_shader_parameter("cam_fade_min", 0.04)
		return mat
	) as ShaderMaterial


static func get_particle_chip_mesh() -> Mesh:
	return mesh("particle_chip_mesh", func() -> Mesh:
		var m := PrismMesh.new()
		m.size = Vector3(0.14, 0.18, 0.12)
		m.material = get_particle_toon_mat()
		return m
	)


static func get_particle_streak_mesh() -> Mesh:
	return mesh("particle_streak_mesh", func() -> Mesh:
		var m := PrismMesh.new()
		m.size = Vector3(0.08, 0.42, 0.06)
		m.material = get_particle_emissive_mat()
		return m
	)


static func get_particle_ember_mesh() -> Mesh:
	return mesh("particle_ember_mesh", func() -> Mesh:
		var m := PrismMesh.new()
		m.size = Vector3(0.11, 0.20, 0.08)
		m.material = get_particle_emissive_mat()
		return m
	)


## Drawn balls in low quality, soft smoke in high.
static func get_particle_puff_mat() -> Material:
	return get_tornado_dust_mat() if Graphics.high else get_particle_toon_mat()


static func get_particle_toon_mat() -> StandardMaterial3D:
	return material("particle_toon_mat", func() -> Material:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 1.0
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		return mat
	) as StandardMaterial3D


static func get_particle_emissive_mat() -> StandardMaterial3D:
	return material("particle_emissive_mat", func() -> Material:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		return mat
	) as StandardMaterial3D


## Cached shared ToonMaterials for common effect elements (no per-instance flash needed).
static func get_rock_material() -> ShaderMaterial:
	return material("effect_rock_toon", func() -> Material:
		var mat := ToonMaterial.create(Color(0.72, 0.58, 0.45), 0.022, 0.0, 0.24)
		ToonMaterial.with_shadow_tint(mat, Color(0.44, 0.34, 0.48), 0.14)
		ToonMaterial.with_gradient(mat, 0.28, -0.45, 0.45, Color(0.72, 0.64, 0.72), Color(1.14, 1.08, 0.98))
		return mat
	) as ShaderMaterial


static func get_rock_spike_material() -> ShaderMaterial:
	return material("effect_rock_spike_toon", func() -> Material:
		var mat := ToonMaterial.create(Color(0.70, 0.55, 0.42), 0.024, 0.0, 0.28)
		ToonMaterial.with_shadow_tint(mat, Color(0.44, 0.32, 0.46), 0.14)
		ToonMaterial.with_gradient(mat, 0.36, 0.0, 1.0, Color(0.64, 0.50, 0.52), Color(1.20, 1.08, 0.92))
		return mat
	) as ShaderMaterial


static func get_leaf_material() -> ShaderMaterial:
	return material("effect_leaf_toon", func() -> Material:
		var mat := ToonMaterial.create(Color(0.24, 0.86, 0.56), 0.010, 0.0, 0.25)
		ToonMaterial.with_shadow_tint(mat, Color(0.18, 0.42, 0.54), 0.12)
		return mat
	) as ShaderMaterial


static func get_wind_ribbon_material() -> ShaderMaterial:
	return material("effect_wind_ribbon_toon", func() -> Material:
		return ToonMaterial.create_emissive(
			Color(0.76, 0.99, 0.97), Color(0.22, 0.94, 0.88), 0.55, 0.016
		)
	) as ShaderMaterial


static func get_puff_white_material() -> ShaderMaterial:
	return material("effect_puff_white_toon", func() -> Material:
		var mat := ToonMaterial.create(Color(0.92, 0.98, 0.99), 0.018, 0.0, 0.22)
		ToonMaterial.with_shadow_tint(mat, Color(0.48, 0.64, 0.80), 0.10)
		return mat
	) as ShaderMaterial


static func get_puff_dust_material() -> ShaderMaterial:
	return material("effect_puff_dust_toon", func() -> Material:
		var mat := ToonMaterial.create(Color(0.95, 0.87, 0.72), 0.016, 0.0, 0.20)
		ToonMaterial.with_shadow_tint(mat, Color(0.58, 0.48, 0.56), 0.12)
		return mat
	) as ShaderMaterial


static func get_fire_horn_material() -> ShaderMaterial:
	return material("effect_fire_horn_toon", func() -> Material:
		return ToonMaterial.create_emissive(
			Color(1.0, 0.62, 0.18), Color(1.0, 0.36, 0.10), 1.35, 0.018
		)
	) as ShaderMaterial


static func get_fire_streak_material() -> ShaderMaterial:
	return material("effect_fire_streak_toon", func() -> Material:
		var mat := ToonMaterial.create_emissive(
			Color(1.0, 0.48, 0.16), Color(1.0, 0.32, 0.08), 1.45, 0.004, 0.0006
		)
		return mat
	) as ShaderMaterial


static func get_wind_streak_material() -> ShaderMaterial:
	return material("effect_wind_streak_toon", func() -> Material:
		var mat := ToonMaterial.create_emissive(
			Color(0.88, 1.0, 0.99), Color(0.24, 0.96, 0.90), 1.15, 0.004, 0.0006
		)
		return mat
	) as ShaderMaterial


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


#region Foxi & Fismo Meshes

## Stylized laughing kitsune fox mask facing +Z (centered at origin, ~0.42m tall).
static func get_fox_mask_mesh() -> ArrayMesh:
	return mesh("foxi_mask_mesh", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)

		# Sculpted face plate: pointed fox chin, wide flared cheeks, curved brow dome.
		var face_pts: Array[Vector2] = [
			Vector2(0.0, 0.14),     # brow crown
			Vector2(0.11, 0.13),    # upper temple R
			Vector2(0.20, 0.03),    # wide fox cheek R
			Vector2(0.13, -0.09),   # jaw R
			Vector2(0.0, -0.20),    # pointed snout/chin
			Vector2(-0.13, -0.09),  # jaw L
			Vector2(-0.20, 0.03),   # wide fox cheek L
			Vector2(-0.11, 0.13),   # upper temple L
		]
		var n := face_pts.size()
		var front_c := Vector3(0.0, -0.01, 0.095)
		var back_c := Vector3(0.0, 0.0, -0.035)
		var col_f := Color(1.06, 1.04, 1.08, 1.0)
		var col_e := Color(0.86, 0.84, 0.92, 1.0)
		var col_b := Color(0.68, 0.64, 0.78, 1.0)

		for i in n:
			var ni := (i + 1) % n
			var p0 := face_pts[i]
			var p1 := face_pts[ni]
			var f0 := Vector3(p0.x, p0.y, 0.032)
			var f1 := Vector3(p1.x, p1.y, 0.032)
			var b0 := Vector3(p0.x * 0.90, p0.y * 0.92, -0.032)
			var b1 := Vector3(p1.x * 0.90, p1.y * 0.92, -0.032)
			# Front beveled dome triangle (+Z outward winding).
			st.set_color(col_f)
			st.add_vertex(front_c)
			st.set_color(col_e)
			st.add_vertex(f0)
			st.set_color(col_e)
			st.add_vertex(f1)
			# Side thickness wall.
			_quad_c(st, f0, col_e, b0, col_b, b1, col_b, f1, col_e)
			# Back cap (-Z outward winding).
			st.set_color(col_b)
			st.add_vertex(back_c)
			st.set_color(col_b)
			st.add_vertex(b1)
			st.set_color(col_b)
			st.add_vertex(b0)

		# Twin tall pointed fox ears rising at top-left and top-right.
		for side in [-1.0, 1.0]:
			var ear_base := [
				Vector3(side * 0.055, 0.10, 0.025),
				Vector3(side * 0.165, 0.05, 0.020),
				Vector3(side * 0.145, 0.05, -0.035),
				Vector3(side * 0.055, 0.10, -0.035),
			]
			var ear_tip := Vector3(side * 0.175, 0.285, 0.015)
			var c_tip := Color(1.08, 1.04, 1.12, 1.0)
			var c_base := Color(0.84, 0.80, 0.92, 1.0)
			for k in 4:
				var nk := (k + 1) % 4
				var a: Vector3 = ear_base[k]
				var b: Vector3 = ear_base[nk]
				if side > 0.0:
					st.set_color(c_tip)
					st.add_vertex(ear_tip)
					st.set_color(c_base)
					st.add_vertex(b)
					st.set_color(c_base)
					st.add_vertex(a)
				else:
					st.set_color(c_tip)
					st.add_vertex(ear_tip)
					st.set_color(c_base)
					st.add_vertex(a)
					st.set_color(c_base)
					st.add_vertex(b)

		st.index()
		st.generate_normals()
		return st.commit()
	) as ArrayMesh


## Glowing laughing fox-eye slits & mischievous grin accent plate for fox mask (+Z side).
static func get_fox_mask_accents_mesh() -> ArrayMesh:
	return mesh("foxi_mask_accents_mesh", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)

		var col := Color(1.0, 1.0, 1.0, 0.35)
		# Curved laughing crescent eye slits (^  ^) + sneaky grin triangles.
		for side in [-1.0, 1.0]:
			var p_in := Vector3(side * 0.025, 0.022, 0.088)
			var p_top := Vector3(side * 0.085, 0.068, 0.072)
			var p_out := Vector3(side * 0.140, 0.028, 0.056)
			var p_mid := Vector3(side * 0.082, 0.042, 0.076)
			_quad_c(st, p_in, col, p_top, col, p_out, col, p_mid, col)
			_quad_c(st, p_in, col, p_mid, col, p_out, col, p_top, col)
			# Cheek whisker slash.
			var w0 := Vector3(side * 0.09, -0.035, 0.076)
			var w1 := Vector3(side * 0.165, -0.015, 0.052)
			var w2 := Vector3(side * 0.155, -0.042, 0.054)
			var w3 := Vector3(side * 0.085, -0.052, 0.078)
			_quad_c(st, w0, col, w1, col, w2, col, w3, col)
			_quad_c(st, w0, col, w3, col, w2, col, w1, col)

		# Mischievous fox grin crescent across snout.
		var g0 := Vector3(-0.078, -0.082, 0.076)
		var g1 := Vector3(0.0, -0.118, 0.082)
		var g2 := Vector3(0.078, -0.082, 0.076)
		var g3 := Vector3(0.0, -0.088, 0.084)
		_quad_c(st, g0, col, g3, col, g2, col, g1, col)
		_quad_c(st, g0, col, g1, col, g2, col, g3, col)

		st.index()
		st.generate_normals()
		return st.commit()
	) as ArrayMesh


## Forged cartoon chain link aligned along Z (constant size: ~0.29m long, ~0.14m wide).
static func get_chain_link_mesh() -> ArrayMesh:
	return mesh("foxi_chain_link", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)

		var loop_pts := PackedVector3Array()
		var half_len := 0.088
		var bend_r := 0.056
		var arc_steps := 5
		# Front semicircle (-Z).
		for i in arc_steps + 1:
			var a := -PI * 0.5 + PI * float(i) / float(arc_steps)
			loop_pts.append(Vector3(sin(a) * bend_r, 0.0, -half_len - cos(a) * bend_r))
		# Back semicircle (+Z).
		for i in arc_steps + 1:
			var a := PI * 0.5 + PI * float(i) / float(arc_steps)
			loop_pts.append(Vector3(sin(a) * bend_r, 0.0, half_len - cos(a) * bend_r))

		var n := loop_pts.size()
		var tube_r := 0.025
		var segs := 6
		var rings: Array[PackedVector3Array] = []
		for i in n:
			var prev_p := loop_pts[(i - 1 + n) % n]
			var next_p := loop_pts[(i + 1) % n]
			var tang := (next_p - prev_p).normalized()
			var up := Vector3.UP
			var out := tang.cross(up).normalized()
			var ring := PackedVector3Array()
			ring.resize(segs)
			for s in segs:
				var a := TAU * float(s) / float(segs)
				ring[s] = loop_pts[i] + out * (cos(a) * tube_r) + up * (sin(a) * tube_r * 1.08)
			rings.append(ring)

		var col := Color(0.95, 0.94, 1.0, 0.95)
		for i in n:
			var a_r := rings[i]
			var b_r := rings[(i + 1) % n]
			for s in segs:
				var ns := (s + 1) % segs
				_quad_c(st, a_r[s], col, a_r[ns], col, b_r[ns], col, b_r[s], col)

		st.index()
		st.generate_normals()
		return st.commit()
	) as ArrayMesh


## Menacing curved kusarigama sickle head at chain tip (collar at origin, blade pointing along -Z).
static func get_sickle_head_mesh() -> ArrayMesh:
	return mesh("foxi_sickle_head", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)

		# Heavy shaft spine along -Z from z=+0.12 to z=-0.42.
		var spine_pts := PackedVector3Array([
			Vector3(0.0, 0.0, 0.14),
			Vector3(0.0, 0.0, 0.0),
			Vector3(0.0, 0.0, -0.22),
			Vector3(0.02, 0.0, -0.42),
		])
		var spine_r := PackedFloat32Array([0.055, 0.048, 0.045, 0.042])
		_append_tube(st, spine_pts, spine_r, 7, Color(0.86, 0.84, 0.92, 1.0))

		# Sweeping curved sickle blade hooking out to +X and curving back slightly into a lethal hook!
		var blade_pts: Array = [
			[Vector3(0.0, 0.0, -0.28), Vector3(0.0, 0.0, -0.44), 0.036, 0.88],
			[Vector3(0.14, 0.0, -0.26), Vector3(0.18, 0.0, -0.46), 0.032, 0.98],
			[Vector3(0.28, 0.0, -0.18), Vector3(0.38, 0.0, -0.39), 0.026, 1.06],
			[Vector3(0.37, 0.0, -0.05), Vector3(0.51, 0.0, -0.22), 0.018, 1.10],
			[Vector3(0.38, 0.0, 0.11), Vector3(0.51, 0.0, 0.02), 0.011, 1.12],
			[Vector3(0.30, 0.0, 0.24), Vector3(0.34, 0.0, 0.22), 0.004, 1.15],
		]
		var rows := blade_pts.size()
		for r in rows - 1:
			var a: Array = blade_pts[r]
			var b: Array = blade_pts[r + 1]
			var ai: Vector3 = a[0]
			var ao: Vector3 = a[1]
			var ah: float = float(a[2])
			var am: Vector3 = ai.lerp(ao, 0.42)
			var bi: Vector3 = b[0]
			var bo: Vector3 = b[1]
			var bh: float = float(b[2])
			var bm: Vector3 = bi.lerp(bo, 0.42)
			var ca := Color(float(a[3]), float(a[3]), float(a[3]), 1.0)
			var cb := Color(float(b[3]), float(b[3]), float(b[3]), 1.0)

			var a_ring := [ai, am + Vector3(0.0, ah, 0.0), ao, am + Vector3(0.0, -ah, 0.0)]
			var b_ring := [bi, bm + Vector3(0.0, bh, 0.0), bo, bm + Vector3(0.0, -bh, 0.0)]
			for k in 4:
				var nk := (k + 1) % 4
				_quad_c(st, a_ring[k], ca, b_ring[k], cb, b_ring[nk], cb, a_ring[nk], ca)

		# Small forward spike tip at -Z end of collar.
		var spike_pts := PackedVector3Array([
			Vector3(0.0, 0.0, -0.38),
			Vector3(-0.02, 0.0, -0.58),
			Vector3(-0.04, 0.0, -0.74),
		])
		var spike_r := PackedFloat32Array([0.044, 0.026, 0.004])
		_append_tube(st, spike_pts, spike_r, 6, Color(1.06, 1.04, 1.12, 1.0))

		st.index()
		st.generate_normals()
		return st.commit()
	) as ArrayMesh


## Dynamic leaping shadow-fox silhouette rushing along -Z (head at -Z, bushy tail trailing +Z).
static func get_shadow_fox_mesh() -> ArrayMesh:
	return mesh("foxi_shadow_fox", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)

		# Sleek arching fox spine from pointed nose (-Z) through arched back to billowing bushy tail (+Z).
		var body_pts := PackedVector3Array([
			Vector3(0.0, 0.06, -0.92),   # pointed fox snout tip
			Vector3(0.0, 0.11, -0.72),   # muzzle
			Vector3(0.0, 0.16, -0.52),   # head / brow
			Vector3(0.0, 0.12, -0.34),   # sleek neck
			Vector3(0.0, 0.14, -0.10),   # chest / shoulders
			Vector3(0.0, 0.16, 0.18),    # arched waist
			Vector3(0.0, 0.10, 0.44),    # hips
			Vector3(0.0, 0.15, 0.72),    # tail base flare
			Vector3(0.0, 0.22, 1.02),    # thick bushy tail mid
			Vector3(0.0, 0.16, 1.32),    # flowing tail wisp
			Vector3(0.0, 0.10, 1.56),    # tail tip
		])
		var body_r := PackedFloat32Array([
			0.028, 0.095, 0.165, 0.125, 0.185, 0.150, 0.165, 0.195, 0.225, 0.120, 0.015
		])
		_append_tube(st, body_pts, body_r, 9, Color(0.95, 0.90, 1.0, 1.0))

		# Tall swept-back pointed fox ears on head.
		for side in [-1.0, 1.0]:
			var ear_pts := PackedVector3Array([
				Vector3(side * 0.085, 0.23, -0.54),
				Vector3(side * 0.135, 0.37, -0.42),
				Vector3(side * 0.165, 0.50, -0.26),
			])
			var ear_r := PackedFloat32Array([0.078, 0.048, 0.008])
			_append_tube(st, ear_pts, ear_r, 6, Color(1.06, 0.98, 1.12, 1.0))

			# Outstretched dashing front legs lunging forward along -Z.
			var fl_pts := PackedVector3Array([
				Vector3(side * 0.12, 0.06, -0.14),
				Vector3(side * 0.15, -0.10, -0.44),
				Vector3(side * 0.14, -0.20, -0.72),
			])
			var fl_r := PackedFloat32Array([0.068, 0.048, 0.018])
			_append_tube(st, fl_pts, fl_r, 6, Color(0.88, 0.82, 0.96, 1.0))

			# Swept-back bounding hind legs streaming toward +Z.
			var rl_pts := PackedVector3Array([
				Vector3(side * 0.12, 0.05, 0.36),
				Vector3(side * 0.16, -0.11, 0.62),
				Vector3(side * 0.15, -0.18, 0.92),
			])
			var rl_r := PackedFloat32Array([0.072, 0.048, 0.016])
			_append_tube(st, rl_pts, rl_r, 6, Color(0.84, 0.78, 0.94, 1.0))

		st.index()
		st.generate_normals()
		return st.commit()
	) as ArrayMesh


## Gently bowed UV quad in XY ([-1, 1]) for dramatic 3D crescent slashes.
static func get_curved_crescent_quad() -> ArrayMesh:
	return mesh("foxi_curved_crescent_quad", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)

		var segs_x := 10
		var segs_y := 6
		var grid: Array[PackedVector3Array] = []
		var uvs: Array[PackedVector2Array] = []
		for iy in segs_y + 1:
			var v := float(iy) / float(segs_y)
			var y := lerpf(-1.0, 1.0, v)
			var row := PackedVector3Array()
			var urow := PackedVector2Array()
			row.resize(segs_x + 1)
			urow.resize(segs_x + 1)
			for ix in segs_x + 1:
				var u := float(ix) / float(segs_x)
				var x := lerpf(-1.0, 1.0, u)
				var z_bow := -(1.0 - x * x) * 0.28
				row[ix] = Vector3(x, y, z_bow)
				urow[ix] = Vector2(u, v)
			grid.append(row)
			uvs.append(urow)

		for iy in segs_y:
			for ix in segs_x:
				st.set_uv(uvs[iy][ix])
				st.add_vertex(grid[iy][ix])
				st.set_uv(uvs[iy][ix + 1])
				st.add_vertex(grid[iy][ix + 1])
				st.set_uv(uvs[iy + 1][ix + 1])
				st.add_vertex(grid[iy + 1][ix + 1])

				st.set_uv(uvs[iy][ix])
				st.add_vertex(grid[iy][ix])
				st.set_uv(uvs[iy + 1][ix + 1])
				st.add_vertex(grid[iy + 1][ix + 1])
				st.set_uv(uvs[iy + 1][ix])
				st.add_vertex(grid[iy + 1][ix])

		st.index()
		st.generate_normals()
		return st.commit()
	) as ArrayMesh


## Smooth 3D torus ring in XZ plane (major radius 1.0, minor radius 0.044) with 4 inward lock notches.
static func get_closing_ring_mesh() -> ArrayMesh:
	return mesh("foxi_closing_ring", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)

		var major_segs := 32
		var minor_segs := 8
		var major_r := 1.0
		var minor_r := 0.044
		var rings: Array[PackedVector3Array] = []
		var cols: Array[Color] = []

		for i in major_segs:
			var a := TAU * float(i) / float(major_segs)
			var ca := cos(a)
			var sa := sin(a)
			# Subtle 4-quadrant ridge swell so the closing lock ring has crisp visual cadence.
			var swell := 1.0 + 0.32 * pow(maxf(cos(a * 4.0), 0.0), 3.0)
			var center := Vector3(ca * major_r, 0.0, sa * major_r)
			var radial := Vector3(ca, 0.0, sa)
			var ring := PackedVector3Array()
			ring.resize(minor_segs)
			for j in minor_segs:
				var b := TAU * float(j) / float(minor_segs)
				ring[j] = center + radial * (cos(b) * minor_r * swell) + Vector3.UP * (sin(b) * minor_r * swell)
			rings.append(ring)
			var sh := lerpf(0.92, 1.12, swell - 1.0)
			cols.append(Color(sh, sh, sh, 1.0))

		for i in major_segs:
			var ni := (i + 1) % major_segs
			var a_r := rings[i]
			var b_r := rings[ni]
			for j in minor_segs:
				var nj := (j + 1) % minor_segs
				_quad_c(st, a_r[j], cols[i], a_r[nj], cols[i], b_r[nj], cols[ni], b_r[j], cols[ni])

		st.index()
		st.generate_normals()
		return st.commit()
	) as ArrayMesh


## Sculpted molten lava gout droplet along +Y (rounded leading blob + trailing tail) for lava_burst.
static func get_lava_gout_mesh(variant: int) -> ArrayMesh:
	return mesh("fismo_lava_gout_%d" % variant, func() -> Mesh:
		var w := 0.22 if variant == 0 else 0.17
		var l := 0.42 if variant == 0 else 0.52
		return ToonSculpt.sculpted_lathe([
			[0.012, 0.012, -l * 0.65, 0.0, 0.72],
			[w * 0.36, w * 0.34, -l * 0.25, 0.02, 0.88],
			[w * 0.85, w * 0.78, l * 0.12, -0.01, 1.02],
			[w * 1.0, w * 0.94, l * 0.34, 0.0, 1.12],
			[w * 0.55, w * 0.52, l * 0.52, 0.0, 1.14],
			[0.012, 0.012, l * 0.58, 0.0, 1.15],
		], 8, true, true, 0.14, 3.0, float(variant) * 1.2, 0.95)
	) as ArrayMesh


## Smooth popping molten bubble dome (base y=0, radius=0.28) for lava_pool.
static func get_lava_bubble_mesh() -> ArrayMesh:
	return mesh("fismo_lava_bubble", func() -> Mesh:
		return ToonSculpt.sculpted_lathe([
			[0.28, 0.28, -0.02, 0.0, 0.78],
			[0.27, 0.27, 0.07, 0.0, 0.96],
			[0.21, 0.21, 0.17, 0.0, 1.08],
			[0.11, 0.11, 0.23, 0.0, 1.14],
			[0.01, 0.01, 0.25, 0.0, 1.15],
		], 10, false, true, 0.0, 2.0, 0.0, 0.85)
	) as ArrayMesh


## Sculpted 3D toon flame tongue (base at y=0, tip at y=1.0) for burning & scythe_quake spikes.
static func get_flame_tongue_mesh(variant: int) -> ArrayMesh:
	return mesh("fismo_flame_tongue_%d" % variant, func() -> Mesh:
		var bend := 0.14 if (variant % 2 == 0) else -0.14
		var pts := PackedVector3Array([
			Vector3(0.0, 0.0, 0.0),
			Vector3(bend * 0.35, 0.24, 0.03),
			Vector3(-bend * 0.40, 0.54, -0.03),
			Vector3(bend * 0.65, 0.80, 0.02),
			Vector3(bend * 0.25, 1.0, 0.0),
		])
		var rads := PackedFloat32Array([0.16, 0.20, 0.14, 0.075, 0.008])
		var shades := PackedFloat32Array([1.14, 1.06, 0.96, 0.84, 0.72])
		return ToonSculpt.curved_tube_shaded(pts, rads, shades, 7, Vector2(1.15, 0.62), true, true, 0.95)
	) as ArrayMesh


## Curved UV-mapped shield flame plate spanning a 52-degree arc at radius 1.0 (height 0..1) for fire_shield.
static func get_flame_plate_mesh() -> ArrayMesh:
	return mesh("fismo_flame_plate", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)

		var u_segs := 7
		var v_segs := 7
		var half_arc := deg_to_rad(26.0)
		var grid: Array[PackedVector3Array] = []
		var uvs: Array[PackedVector2Array] = []

		for iv in v_segs + 1:
			var v := float(iv) / float(v_segs)
			# Gently curve inward near bottom and top to form a crisp protective dome petal.
			var r := 1.0 - pow(absf(v - 0.38), 1.85) * 0.42
			var y := v
			var row := PackedVector3Array()
			var urow := PackedVector2Array()
			row.resize(u_segs + 1)
			urow.resize(u_segs + 1)
			for iu in u_segs + 1:
				var u := float(iu) / float(u_segs)
				var a := lerpf(-half_arc, half_arc, u)
				row[iu] = Vector3(sin(a) * r, y, cos(a) * r)
				urow[iu] = Vector2(u, v)
			grid.append(row)
			uvs.append(urow)

		for iv in v_segs:
			for iu in u_segs:
				st.set_uv(uvs[iv][iu])
				st.add_vertex(grid[iv][iu])
				st.set_uv(uvs[iv][iu + 1])
				st.add_vertex(grid[iv][iu + 1])
				st.set_uv(uvs[iv + 1][iu + 1])
				st.add_vertex(grid[iv + 1][iu + 1])

				st.set_uv(uvs[iv][iu])
				st.add_vertex(grid[iv][iu])
				st.set_uv(uvs[iv + 1][iu + 1])
				st.add_vertex(grid[iv + 1][iu + 1])
				st.set_uv(uvs[iv + 1][iu])
				st.add_vertex(grid[iv + 1][iu])

		st.index()
		st.generate_normals()
		return st.commit()
	) as ArrayMesh


## Open-ended UV cylinder along -Z (z=0.. -1, radius=1.0) with extra rings near z=0 for smooth near tapering.
static func get_beam_cylinder_mesh() -> ArrayMesh:
	return mesh("fismo_beam_cylinder", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)

		var radial := 20
		var z_rings := 28
		var v_stops := PackedFloat32Array()
		v_stops.resize(z_rings + 1)
		for iz in z_rings + 1:
			var t := float(iz) / float(z_rings)
			# Concentrate extra lengthwise rings near the hand start so 2.5m taper stays smooth up to 60m.
			v_stops[iz] = pow(t, 1.55)

		for iz in z_rings:
			var v0 := v_stops[iz]
			var v1 := v_stops[iz + 1]
			var z0 := -v0
			var z1 := -v1
			for s in radial:
				var u0 := float(s) / float(radial)
				var u1 := float(s + 1) / float(radial)
				var a0 := TAU * u0
				var a1 := TAU * u1
				var p00 := Vector3(cos(a0), sin(a0), z0)
				var p10 := Vector3(cos(a1), sin(a1), z0)
				var p11 := Vector3(cos(a1), sin(a1), z1)
				var p01 := Vector3(cos(a0), sin(a0), z1)

				st.set_uv(Vector2(u0, v0))
				st.add_vertex(p00)
				st.set_uv(Vector2(u1, v0))
				st.add_vertex(p10)
				st.set_uv(Vector2(u1, v1))
				st.add_vertex(p11)

				st.set_uv(Vector2(u0, v0))
				st.add_vertex(p00)
				st.set_uv(Vector2(u1, v1))
				st.add_vertex(p11)
				st.set_uv(Vector2(u0, v1))
				st.add_vertex(p01)

		st.index()
		st.generate_normals()
		return st.commit()
	) as ArrayMesh


## Flared anime hand-blast energy bell around z=0..-1 along -Z for fire_beam origin & impact splash.
static func get_beam_flare_mesh() -> ArrayMesh:
	return mesh("fismo_beam_flare", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)

		var radial := 18
		var prof := PackedVector2Array([
			Vector2(0.18, 0.0),
			Vector2(0.55, -0.18),
			Vector2(0.95, -0.52),
			Vector2(1.22, -1.0),
		])
		for r in prof.size() - 1:
			var r0 := prof[r].x
			var z0 := prof[r].y
			var v0 := float(r) / float(prof.size() - 1)
			var r1 := prof[r + 1].x
			var z1 := prof[r + 1].y
			var v1 := float(r + 1) / float(prof.size() - 1)
			for s in radial:
				var u0 := float(s) / float(radial)
				var u1 := float(s + 1) / float(radial)
				var a0 := TAU * u0
				var a1 := TAU * u1
				var p00 := Vector3(cos(a0) * r0, sin(a0) * r0, z0)
				var p10 := Vector3(cos(a1) * r0, sin(a1) * r0, z0)
				var p11 := Vector3(cos(a1) * r1, sin(a1) * r1, z1)
				var p01 := Vector3(cos(a0) * r1, sin(a0) * r1, z1)
				st.set_uv(Vector2(u0, v0))
				st.add_vertex(p00)
				st.set_uv(Vector2(u1, v0))
				st.add_vertex(p10)
				st.set_uv(Vector2(u1, v1))
				st.add_vertex(p11)

				st.set_uv(Vector2(u0, v0))
				st.add_vertex(p00)
				st.set_uv(Vector2(u1, v1))
				st.add_vertex(p11)
				st.set_uv(Vector2(u0, v1))
				st.add_vertex(p01)

		st.index()
		st.generate_normals()
		return st.commit()
	) as ArrayMesh


static func _append_tube(
	st: SurfaceTool,
	points: PackedVector3Array,
	radii: PackedFloat32Array,
	segments: int,
	col: Color
) -> void:
	var count := points.size()
	var rings: Array[PackedVector3Array] = []
	var prev_up := Vector3.UP
	for i in count:
		var tang: Vector3
		if i == 0:
			tang = (points[1] - points[0]).normalized()
		elif i == count - 1:
			tang = (points[count - 1] - points[count - 2]).normalized()
		else:
			tang = (points[i + 1] - points[i - 1]).normalized()
		if tang.length_squared() < 0.0001:
			tang = Vector3.FORWARD
		var right := tang.cross(prev_up)
		if right.length_squared() < 0.0001:
			right = tang.cross(Vector3.RIGHT)
		right = right.normalized()
		var up := right.cross(tang).normalized()
		prev_up = up
		var rad := maxf(radii[i], 0.001)
		var ring := PackedVector3Array()
		ring.resize(segments)
		for s in segments:
			var a := TAU * float(s) / float(segments)
			ring[s] = points[i] + right * (cos(a) * rad) + up * (sin(a) * rad)
		rings.append(ring)

	for i in count - 1:
		var a_r := rings[i]
		var b_r := rings[i + 1]
		for s in segments:
			var ns := (s + 1) % segments
			_quad_c(st, a_r[s], col, a_r[ns], col, b_r[ns], col, b_r[s], col)

	if count > 0:
		var c0 := points[0]
		var cn := points[count - 1]
		for s in segments:
			var ns := (s + 1) % segments
			st.set_color(col)
			st.add_vertex(c0)
			st.set_color(col)
			st.add_vertex(rings[0][ns])
			st.set_color(col)
			st.add_vertex(rings[0][s])

			st.set_color(col)
			st.add_vertex(cn)
			st.set_color(col)
			st.add_vertex(rings[count - 1][s])
			st.set_color(col)
			st.add_vertex(rings[count - 1][ns])

#endregion


#region Foxi & Fismo Materials

static func get_violet_smoke_material() -> ShaderMaterial:
	return material("foxi_violet_smoke_toon", func() -> Material:
		var mat := ToonMaterial.create(Color(0.70, 0.40, 0.96), 0.018, 0.0, 0.28)
		ToonMaterial.with_shadow_tint(mat, Color(0.26, 0.14, 0.46), 0.12)
		return mat
	) as ShaderMaterial


static func get_violet_dark_smoke_material() -> ShaderMaterial:
	return material("foxi_violet_dark_smoke_toon", func() -> Material:
		var mat := ToonMaterial.create(Color(0.38, 0.20, 0.64), 0.018, 0.0, 0.24)
		ToonMaterial.with_shadow_tint(mat, Color(0.16, 0.09, 0.30), 0.10)
		return mat
	) as ShaderMaterial


static func get_fox_mask_material() -> ShaderMaterial:
	return material("foxi_mask_toon", func() -> Material:
		var mat := ToonMaterial.create(Color(0.97, 0.93, 1.0), 0.014, 0.04, 0.25)
		ToonMaterial.with_shadow_tint(mat, Color(0.56, 0.38, 0.80), 0.18)
		return mat
	) as ShaderMaterial


static func get_fox_mask_glow_material() -> ShaderMaterial:
	return material("foxi_mask_glow_toon", func() -> Material:
		return ToonMaterial.create_emissive(
			Color(1.0, 0.56, 0.14), Color(1.0, 0.46, 0.10), 1.45, 0.004, 0.0005
		)
	) as ShaderMaterial


static func get_chain_metal_material() -> ShaderMaterial:
	return material("foxi_chain_metal_toon", func() -> Material:
		var mat := ToonMaterial.create_metal(Color(0.32, 0.28, 0.44), 0.011, 0.0016)
		ToonMaterial.with_shadow_tint(mat, Color(0.14, 0.10, 0.24), 0.14)
		return mat
	) as ShaderMaterial


static func get_sickle_blade_material() -> ShaderMaterial:
	return material("foxi_sickle_blade_toon", func() -> Material:
		var mat := ToonMaterial.create_metal(Color(0.68, 0.62, 0.86), 0.015, 0.0018)
		mat.set_shader_parameter("emission_color", Color(0.72, 0.34, 0.98))
		mat.set_shader_parameter("emission_energy", 0.45)
		return mat
	) as ShaderMaterial


static func get_shadow_fox_material() -> ShaderMaterial:
	return material("foxi_shadow_fox_toon", func() -> Material:
		var mat := ToonMaterial.create_emissive(
			Color(0.28, 0.12, 0.48), Color(0.72, 0.38, 0.98), 0.85, 0.018
		)
		mat.set_shader_parameter("rim_strength", 0.55)
		return mat
	) as ShaderMaterial


static func get_shadow_ring_material() -> ShaderMaterial:
	return material("foxi_shadow_ring_toon", func() -> Material:
		return ToonMaterial.create_emissive(
			Color(0.78, 0.46, 1.0), Color(0.72, 0.36, 0.98), 1.25, 0.012
		)
	) as ShaderMaterial


static func get_foxi_ribbon_material() -> ShaderMaterial:
	return material("foxi_ribbon_toon", func() -> Material:
		return ToonMaterial.create_emissive(
			Color(0.78, 0.46, 1.0), Color(0.66, 0.28, 0.96), 0.95, 0.010
		)
	) as ShaderMaterial


static func get_lava_hot_material() -> ShaderMaterial:
	return material("fismo_lava_hot_toon", func() -> Material:
		var mat := ToonMaterial.create_emissive(
			Color(1.0, 0.86, 0.22), Color(1.0, 0.50, 0.08), 1.35, 0.016
		)
		ToonMaterial.with_gradient(mat, 0.45, -0.25, 0.28, Color(0.86, 0.16, 0.06), Color(1.08, 1.0, 0.72))
		return mat
	) as ShaderMaterial


static func get_lava_orange_material() -> ShaderMaterial:
	return material("fismo_lava_orange_toon", func() -> Material:
		var mat := ToonMaterial.create_emissive(
			Color(1.0, 0.50, 0.08), Color(0.96, 0.28, 0.04), 1.10, 0.016
		)
		ToonMaterial.with_gradient(mat, 0.42, 0.0, 0.95, Color(1.12, 0.96, 0.40), Color(0.78, 0.14, 0.06))
		return mat
	) as ShaderMaterial


static func get_lava_crust_material() -> ShaderMaterial:
	return material("fismo_lava_crust_toon", func() -> Material:
		var mat := ToonMaterial.create(Color(0.18, 0.14, 0.16), 0.018, 0.0, 0.18)
		ToonMaterial.with_shadow_tint(mat, Color(0.08, 0.06, 0.10), 0.10)
		return mat
	) as ShaderMaterial


static func get_flame_yellow_material() -> ShaderMaterial:
	return material("fismo_flame_yellow_toon", func() -> Material:
		return ToonMaterial.create_emissive(
			Color(1.0, 0.94, 0.36), Color(1.0, 0.72, 0.14), 1.55, 0.012
		)
	) as ShaderMaterial


static func get_soot_material() -> ShaderMaterial:
	return material("fismo_soot_toon", func() -> Material:
		var mat := ToonMaterial.create(Color(0.14, 0.12, 0.16), 0.014, 0.0, 0.10)
		ToonMaterial.with_shadow_tint(mat, Color(0.06, 0.05, 0.08), 0.08)
		return mat
	) as ShaderMaterial


static func get_beam_ball_material() -> ShaderMaterial:
	return material("fismo_beam_ball_toon", func() -> Material:
		return ToonMaterial.create_emissive(
			Color(1.0, 0.98, 0.78), Color(1.0, 0.68, 0.16), 1.75, 0.014
		)
	) as ShaderMaterial

#endregion



#region Morvi

const MORVI_SLASH_SHADER: Shader = preload("res://art/effects/morvi_slash.gdshader")
const MORVI_STREAM_SHADER: Shader = preload("res://art/effects/morvi_stream.gdshader")
const MORVI_SIGIL_SHADER: Shader = preload("res://art/effects/morvi_sigil.gdshader")

const MORVI_PLUM := Color(0.15, 0.07, 0.23)
const MORVI_PURPLE := Color(0.42, 0.16, 0.78)
const MORVI_MAGENTA := Color(0.95, 0.34, 1.0)
const MORVI_BONE := Color(0.94, 0.90, 0.80)
const MORVI_GOLD := Color(0.82, 0.66, 0.30)


static func _tri_col(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	st.set_color(col)
	st.add_vertex(a)
	st.set_color(col)
	st.add_vertex(b)
	st.set_color(col)
	st.add_vertex(c)


## Width profile of a feather: thin quill, full vane, pointed tip (t = 0..1).
static func feather_width(t: float) -> float:
	var base := 0.38 + 0.62 * smoothstep(0.0, 0.3, t)
	return base * pow(clampf((1.0 - t) / 0.4, 0.0, 1.0), 0.6)


## Appends a closed diamond-section feather blade (outline friendly) to `st`.
## `dir` is the growth direction, `up` the rough face normal. Vertex color: rgb = shade, a = outline weight.
static func append_feather_blade(
	st: SurfaceTool,
	origin: Vector3,
	dir: Vector3,
	up: Vector3,
	length: float,
	width: float,
	thick: float,
	curl := 0.0,
	shade0 := 0.8,
	shade1 := 1.08,
	t0 := 0.0,
	t1 := 1.0,
	grow := 1.0
) -> void:
	var d := dir.normalized()
	var side := up.cross(d).normalized()
	var u := d.cross(side).normalized()
	var steps := 7
	var rings: Array[PackedVector3Array] = []
	var cols: Array[Color] = []
	for k in steps + 1:
		var t := lerpf(t0, t1, float(k) / float(steps))
		var c := origin + d * (t * length) + u * (curl * t * t * length)
		var w := maxf(width * grow * feather_width(t), 0.0008)
		var h := maxf(thick * grow * (1.0 - 0.5 * t), 0.001)
		rings.append(PackedVector3Array([c - side * w, c + u * h, c + side * w, c - u * h]))
		var sh := lerpf(shade0, shade1, t)
		cols.append(Color(sh, sh, sh, 1.0))
	for k in steps:
		for j in 4:
			var nj := (j + 1) % 4
			_quad_c(
				st,
				rings[k][j], cols[k],
				rings[k][nj], cols[k],
				rings[k + 1][nj], cols[k + 1],
				rings[k + 1][j], cols[k + 1]
			)
	var first := rings[0]
	var last := rings[steps]
	_tri_col(st, first[0], first[2], first[1], cols[0])
	_tri_col(st, first[0], first[3], first[2], cols[0])
	_tri_col(st, last[0], last[1], last[2], cols[steps])
	_tri_col(st, last[0], last[2], last[3], cols[steps])


## Finishes a SurfaceTool filled with append_feather_blade / tubes into a smooth mesh.
static func commit_smooth(st: SurfaceTool) -> ArrayMesh:
	st.index()
	st.generate_normals()
	return st.commit()


## Solid 3D feather (0.5 m long, centered, pointing -Z) with a clear diamond ridge and outline-ready normals.
static func get_morvi_blade_feather_mesh() -> ArrayMesh:
	return mesh("morvi_blade_feather", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		append_feather_blade(st, Vector3(0.0, 0.0, 0.25), Vector3.FORWARD, Vector3.UP, 0.5, 0.085, 0.014, 0.16, 0.78, 1.1)
		return commit_smooth(st)
	) as ArrayMesh


## Flat particle feather (0.5 m, centered on Y, tip at +Y) with a baked dark outline band and a bright midrib.
static func get_morvi_feather_mesh() -> ArrayMesh:
	return mesh("morvi_feather_flat", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var steps := 8
		var length := 0.5
		var half_w := 0.095
		var ink := Color(0.10, 0.10, 0.10, 1.0)
		var body := Color(0.62, 0.62, 0.62, 1.0)
		var rib := Color(1.0, 1.0, 1.0, 1.0)
		var outer_l := PackedVector3Array()
		var outer_r := PackedVector3Array()
		var inner_l := PackedVector3Array()
		var inner_r := PackedVector3Array()
		var mid := PackedVector3Array()
		for k in steps + 1:
			var t := float(k) / float(steps)
			var y := -length * 0.5 + t * length
			var w := half_w * feather_width(t)
			var fold := 0.55
			outer_l.append(Vector3(-w, y, fold * w))
			outer_r.append(Vector3(w, y, fold * w))
			inner_l.append(Vector3(-w * 0.58, y, fold * w * 0.58))
			inner_r.append(Vector3(w * 0.58, y, fold * w * 0.58))
			mid.append(Vector3(0.0, y, 0.004))
		for k in steps:
			_quad_c(st, outer_l[k], ink, outer_l[k + 1], ink, inner_l[k + 1], ink, inner_l[k], ink)
			_quad_c(st, inner_r[k], ink, inner_r[k + 1], ink, outer_r[k + 1], ink, outer_r[k], ink)
			_quad_c(st, inner_l[k], body, inner_l[k + 1], body, mid[k + 1], rib, mid[k], rib)
			_quad_c(st, mid[k], rib, mid[k + 1], rib, inner_r[k + 1], body, inner_r[k], body)
		var m := st.commit()
		m.surface_set_material(0, get_morvi_feather_particle_mat())
		return m
	) as ArrayMesh


static func get_morvi_feather_particle_mat() -> StandardMaterial3D:
	return material("morvi_feather_particle_mat", func() -> Material:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		# A feather right in front of the eye would fill the picture.
		mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		mat.distance_fade_min_distance = 0.9
		mat.distance_fade_max_distance = 2.2
		return mat
	) as StandardMaterial3D


## Tapered flowing strip along +Z (length 1, base width 1 at z = 0, point at z = 1). UV.x across, UV.y along.
static func get_morvi_streamer_mesh() -> ArrayMesh:
	return mesh("morvi_streamer", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var segs := 12
		var prev_l := Vector3.ZERO
		var prev_r := Vector3.ZERO
		for k in segs + 1:
			var t := float(k) / float(segs)
			var w := 0.5 * pow(1.0 - t, 0.75) * (0.7 + 0.3 * sin(t * PI))
			var y := sin(t * PI * 1.5) * 0.06 * t
			var l := Vector3(-w, y, t)
			var r := Vector3(w, y, t)
			if k > 0:
				var t0 := float(k - 1) / float(segs)
				st.set_uv(Vector2(0.0, t0))
				st.add_vertex(prev_l)
				st.set_uv(Vector2(1.0, t0))
				st.add_vertex(prev_r)
				st.set_uv(Vector2(1.0, t))
				st.add_vertex(r)
				st.set_uv(Vector2(0.0, t0))
				st.add_vertex(prev_l)
				st.set_uv(Vector2(1.0, t))
				st.add_vertex(r)
				st.set_uv(Vector2(0.0, t))
				st.add_vertex(l)
			prev_l = l
			prev_r = r
		return st.commit()
	) as ArrayMesh


## Dark toon crow-plum surface with violet rim light (feathers, body).
static func get_morvi_plum_material() -> ShaderMaterial:
	return material("morvi_plum_toon", func() -> Material:
		var mat := ToonMaterial.create(MORVI_PLUM, 0.02, 0.0, 0.75)
		ToonMaterial.with_shadow_tint(mat, Color(0.34, 0.16, 0.52), 0.26)
		ToonMaterial.with_gradient(mat, 0.2, -0.3, 0.6, Color(0.8, 0.7, 1.0), Color(1.2, 1.1, 1.3))
		mat.set_shader_parameter("rim_color", Color(0.88, 0.42, 1.0))
		mat.set_shader_parameter("rim_threshold", 0.5)
		return mat
	) as ShaderMaterial


static func get_morvi_purple_material() -> ShaderMaterial:
	return material("morvi_purple_toon", func() -> Material:
		var mat := ToonMaterial.create(MORVI_PURPLE, 0.02, 0.0, 0.7)
		ToonMaterial.with_shadow_tint(mat, Color(0.26, 0.12, 0.50), 0.2)
		mat.set_shader_parameter("rim_color", Color(1.0, 0.55, 1.0))
		mat.set_shader_parameter("rim_threshold", 0.5)
		return mat
	) as ShaderMaterial


static func get_morvi_glow_material() -> ShaderMaterial:
	return material("morvi_glow_toon", func() -> Material:
		return ToonMaterial.create_emissive(Color(0.96, 0.58, 1.0), Color(0.92, 0.34, 1.0), 1.7, 0.006, 0.001)
	) as ShaderMaterial


static func get_morvi_eye_material() -> ShaderMaterial:
	return material("morvi_eye_toon", func() -> Material:
		return ToonMaterial.create_emissive(Color(1.0, 0.82, 1.0), Color(1.0, 0.38, 0.95), 2.8, 0.008, 0.001)
	) as ShaderMaterial


static func get_morvi_bone_material() -> ShaderMaterial:
	return material("morvi_bone_toon", func() -> Material:
		var mat := ToonMaterial.create(MORVI_BONE, 0.016, 0.0, 0.3)
		ToonMaterial.with_shadow_tint(mat, Color(0.62, 0.48, 0.72), 0.2)
		return mat
	) as ShaderMaterial


static func get_morvi_gold_material() -> ShaderMaterial:
	return material("morvi_gold_toon", func() -> Material:
		var mat := ToonMaterial.create(MORVI_GOLD, 0.018, 0.05, 0.3)
		ToonMaterial.with_shadow_tint(mat, Color(0.46, 0.30, 0.42), 0.2)
		mat.set_shader_parameter("metal_sheen", 0.4)
		return mat
	) as ShaderMaterial


## New slash material per effect instance (sweep / alpha are animated per slash).
static func make_morvi_slash_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = MORVI_SLASH_SHADER
	return mat


## New streaming shadow / light material per effect instance.
static func make_morvi_stream_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = MORVI_STREAM_SHADER
	return mat

#endregion
