class_name MapKit
extends RefCounted
## Shared procedural cartoon map building utilities reusing ToonMaterial, ToonMesh, and ToonSculpt.

## Batches static meshes by (material, cast_shadow) into single ArrayMeshes to keep draw calls low.
class MeshBatcher extends RefCounted:
	var _tools: Dictionary = {}
	var _mats: Dictionary = {}
	var _shadows: Dictionary = {}

	func add_mesh(
		mesh: Mesh,
		mat: Material,
		xform: Transform3D,
		cast_shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	) -> void:
		var key := "%d_%d" % [mat.get_instance_id(), cast_shadow]
		var st: SurfaceTool
		if _tools.has(key):
			st = _tools[key] as SurfaceTool
		else:
			st = SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			_tools[key] = st
			_mats[key] = mat
			_shadows[key] = cast_shadow
		st.append_from(mesh, 0, xform)

	func add_box(
		center: Vector3,
		size: Vector3,
		mat: Material,
		bevel := 0.08,
		rot := Basis.IDENTITY,
		cast_shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	) -> void:
		add_mesh(MapKit.beveled_box_mesh(size, bevel), mat, Transform3D(rot, center), cast_shadow)

	func flush(parent: Node3D) -> void:
		for key: String in _tools.keys():
			var st := _tools[key] as SurfaceTool
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = _mats[key] as Material
			mi.cast_shadow = int(_shadows[key]) as GeometryInstance3D.ShadowCastingSetting
			parent.add_child(mi)
		_tools.clear()
		_mats.clear()
		_shadows.clear()


## Layers of art/surfaces, used in high quality.
enum Surface { LEATHER, PLASTER, MARBLE, SAND, WOOD, METAL, CONCRETE, SANDSTONE, ROCK }

static var _mesh_cache: Dictionary = {}
static var _banner_shader: Shader = null
static var _active_batcher: MeshBatcher = null


static func begin_batch() -> void:
	_active_batcher = MeshBatcher.new()


static func end_batch(parent: Node3D) -> void:
	if _active_batcher != null:
		_active_batcher.flush(parent)
		_active_batcher = null


## Creates a solid oriented box using world-space position and basis (batched when active).
static func solid_box_oriented(
	parent: Node3D,
	world_pos: Vector3,
	size: Vector3,
	mat: Material,
	rot: Basis,
	bevel := 0.08
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var xform := Transform3D(rot, world_pos)
	body.transform = xform
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)

	var mesh := beveled_box_mesh(size, bevel)
	if _active_batcher != null:
		_active_batcher.add_mesh(mesh, mat, xform, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	else:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		body.add_child(mi)
	return body


## Creates a collision-only oriented StaticBody3D box using world-space position and basis.
static func collider_box_oriented(
	parent: Node3D,
	world_pos: Vector3,
	size: Vector3,
	rot: Basis
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.transform = Transform3D(rot, world_pos)
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)
	return body


## Creates a decoration-only oriented box using world-space position and basis (batched when active).
static func decor_box_oriented(
	parent: Node3D,
	world_pos: Vector3,
	size: Vector3,
	mat: Material,
	rot: Basis,
	bevel := 0.08,
	cast_shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
) -> void:
	var xform := Transform3D(rot, world_pos)
	var mesh := beveled_box_mesh(size, bevel)
	if _active_batcher != null:
		_active_batcher.add_mesh(mesh, mat, xform, cast_shadow)
	else:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.cast_shadow = cast_shadow
		mi.transform = xform
		parent.add_child(mi)


## `scale`: repeats per metre, `slab`: size of the slabs in metres.
static func with_surface(mat: ShaderMaterial, surface: Surface, scale := 0.4, slab := 0.0, relief := 1.0, wetness := 0.0) -> ShaderMaterial:
	mat.set_shader_parameter("surface", surface)
	mat.set_shader_parameter("surface_scale", scale)
	mat.set_shader_parameter("slab_size", slab)
	mat.set_shader_parameter("relief", relief)
	mat.set_shader_parameter("wetness", wetness)
	return mat


## Creates a toon-shaded architectural material with clean outlines and subtle gradient.
static func mat_arch(
	color: Color,
	shadow_tint := Color(0.44, 0.39, 0.64, 1.0),
	outline_w := 0.026,
	grad_strength := 0.08,
	rim_strength := 0.18
) -> ShaderMaterial:
	var mat := ToonMaterial.create(color, outline_w, 0.0, rim_strength, Color.BLACK, 0.0, 0.0022)
	ToonMaterial.with_shadow_tint(mat, shadow_tint, 0.22)
	mat.set_shader_parameter("gradient_strength", grad_strength)
	var outline := Graphics.outline_of(mat)
	if outline != null:
		outline.set_shader_parameter("max_outline_width", 0.105)
	return with_surface(mat, Surface.PLASTER, 0.4)


## Creates an un-outlined toon material for distant silhouettes, clouds, or flush markings.
static func mat_soft(
	color: Color,
	shadow_tint := Color(0.48, 0.46, 0.68, 1.0),
	rim_strength := 0.12
) -> ShaderMaterial:
	var mat := ToonMaterial.create(color, 0.0, 0.0, rim_strength, Color.BLACK, 0.0, 0.0)
	ToonMaterial.with_shadow_tint(mat, shadow_tint, 0.26)
	mat.set_shader_parameter("gradient_strength", 0.06)
	return with_surface(mat, Surface.PLASTER, 0.5)


## Creates a bright emissive cartoon material for neon signs, glows, and trims.
static func mat_neon(
	color: Color,
	energy := 2.0,
	outline_w := 0.018
) -> ShaderMaterial:
	var mat := ToonMaterial.create_emissive(color, color, energy, outline_w, 0.0020)
	var outline := Graphics.outline_of(mat)
	if outline != null:
		outline.set_shader_parameter("max_outline_width", 0.085)
	return with_surface(mat, Surface.PLASTER, 0.5)


## Creates a toon wood material suitable for barricades, ramps, and water towers.
static func mat_wood(color: Color, grain: Color, outline_w := 0.022) -> ShaderMaterial:
	var mat := ToonMaterial.create_wood(color, grain, outline_w, 0.0022)
	mat.set_shader_parameter("pattern_scale", 3.5)
	mat.set_shader_parameter("gradient_strength", 0.08)
	var outline := Graphics.outline_of(mat)
	if outline != null:
		outline.set_shader_parameter("max_outline_width", 0.095)
	return with_surface(mat, Surface.WOOD, 0.5)


## Creates a toon metal material suitable for trusses, iron gates, and catwalks.
static func mat_metal(color: Color, outline_w := 0.022) -> ShaderMaterial:
	var mat := ToonMaterial.create_metal(color, outline_w, 0.0022)
	mat.set_shader_parameter("pattern_scale", 4.0)
	mat.set_shader_parameter("gradient_strength", 0.08)
	var outline := Graphics.outline_of(mat)
	if outline != null:
		outline.set_shader_parameter("max_outline_width", 0.095)
	return with_surface(mat, Surface.METAL, 0.7)


## Creates a double-sided cartoon banner material animated in the wind by vertex shader.
static func mat_banner(
	color: Color,
	accent_color: Color,
	shadow_tint := Color(0.42, 0.40, 0.62, 1.0),
	wave_speed := 3.4,
	wave_amp := 0.24
) -> ShaderMaterial:
	if _banner_shader == null:
		_banner_shader = Shader.new()
		_banner_shader.code = """
shader_type spatial;
render_mode cull_disabled;

uniform vec4 albedo_color : source_color = vec4(0.2, 0.8, 0.85, 1.0);
uniform vec4 accent_color : source_color = vec4(1.0, 0.82, 0.22, 1.0);
uniform vec4 shadow_tint : source_color = vec4(0.42, 0.40, 0.62, 1.0);
uniform float wave_speed = 3.4;
uniform float wave_amp = 0.24;

varying float v_hang;
varying float v_u;

void vertex() {
	v_hang = clamp(-VERTEX.y, 0.0, 1.0);
	v_u = UV.x;
	float phase = TIME * wave_speed + MODEL_MATRIX[3].x * 0.27 + MODEL_MATRIX[3].z * 0.21;
	float sway = sin(phase + v_hang * 4.2 + VERTEX.x * 1.4) * wave_amp * v_hang * v_hang;
	float ripple = cos(phase * 1.6 + v_hang * 6.5) * wave_amp * 0.35 * v_hang;
	VERTEX.z += sway + ripple;
	VERTEX.x += sin(phase * 0.8 + v_hang * 2.5) * wave_amp * 0.18 * v_hang;
}

void fragment() {
	float edge_stripe = step(0.84, abs(v_u * 2.0 - 1.0));
	float band = step(0.68, v_hang) * (1.0 - step(0.79, v_hang));
	vec3 col = mix(albedo_color.rgb, accent_color.rgb, clamp(edge_stripe + band, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) * ATTENUATION;
	float band = smoothstep(-0.08, 0.08, ndl);
	vec3 lit = mix(ALBEDO * shadow_tint.rgb * 1.15, ALBEDO * 1.08, band);
	DIFFUSE_LIGHT += lit * LIGHT_COLOR / PI;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = _banner_shader
	mat.set_shader_parameter("albedo_color", color)
	mat.set_shader_parameter("accent_color", accent_color)
	mat.set_shader_parameter("shadow_tint", shadow_tint)
	mat.set_shader_parameter("wave_speed", wave_speed)
	mat.set_shader_parameter("wave_amp", wave_amp)
	return mat


## Returns a cached smooth-normal beveled box mesh for crisp crack-free toon outlines.
static func beveled_box_mesh(size: Vector3, bevel := 0.08) -> ArrayMesh:
	var key := "bbox_%.2f_%.2f_%.2f_%.3f" % [size.x, size.y, size.z, bevel]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var mesh := ToonMesh.beveled_box(size, bevel)
	_mesh_cache[key] = mesh
	return mesh


## Returns a cached solid box collider + toon beveled visual StaticBody3D on layer 1.
static func solid_box(
	parent: Node3D,
	center: Vector3,
	size: Vector3,
	mat: Material,
	bevel := 0.08,
	turn := Basis.IDENTITY,
	tilt := Basis.IDENTITY
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var xform := Transform3D(turn * tilt, turn * center)
	body.transform = xform

	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)

	var mesh := beveled_box_mesh(size, bevel)
	if _active_batcher != null:
		_active_batcher.add_mesh(mesh, mat, xform, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	else:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		body.add_child(mi)
	return body


## Creates a collision-only StaticBody3D box (for blocking MultiMesh props like columns).
static func collider_box(
	parent: Node3D,
	center: Vector3,
	size: Vector3,
	turn := Basis.IDENTITY,
	tilt := Basis.IDENTITY
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.transform = Transform3D(turn * tilt, turn * center)
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)
	return body


## Creates a decoration-only beveled box visual (batched when inside begin_batch/end_batch).
static func decor_box(
	parent: Node3D,
	center: Vector3,
	size: Vector3,
	mat: Material,
	bevel := 0.06,
	turn := Basis.IDENTITY,
	tilt := Basis.IDENTITY,
	cast_shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
) -> MeshInstance3D:
	var xform := Transform3D(turn * tilt, turn * center)
	var mesh := beveled_box_mesh(size, bevel)
	if _active_batcher != null:
		_active_batcher.add_mesh(mesh, mat, xform, cast_shadow)
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = cast_shadow
	mi.transform = xform
	parent.add_child(mi)
	return mi


## Creates a walkable ramp rising from `low` to `high` in any horizontal direction, with optional solid fill underneath.
static func solid_ramp(
	parent: Node3D,
	low: Vector3,
	high: Vector3,
	width: float,
	mat: Material,
	under_mat: Material = null,
	turn := Basis.IDENTITY,
	thickness := 0.5
) -> void:
	var slope := high - low
	var horiz := Vector3(slope.x, 0.0, slope.z)
	var horiz_len := maxf(horiz.length(), 0.01)
	var rise := slope.y
	var yaw := atan2(horiz.x, horiz.z)
	var run_basis := Basis(Vector3.UP, yaw)
	var tilt := Basis(Vector3.RIGHT, -atan2(rise, horiz_len))
	var full_basis := turn * run_basis * tilt
	var world_mid := turn * ((low + high) * 0.5)
	var center := world_mid - full_basis.y * (thickness * 0.5)

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var ramp_xform := Transform3D(full_basis, center)
	body.transform = ramp_xform
	var box_size := Vector3(width, thickness, slope.length())
	var shape := BoxShape3D.new()
	shape.size = box_size
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)

	var ramp_mesh := beveled_box_mesh(box_size, 0.06)
	if _active_batcher != null:
		_active_batcher.add_mesh(ramp_mesh, mat, ramp_xform, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	else:
		var mi := MeshInstance3D.new()
		mi.mesh = ramp_mesh
		mi.material_override = mat
		body.add_child(mi)

	# Fill underneath so players can never wedge themselves under the low slope.
	if under_mat != null and rise > 0.4 and horiz_len > 0.5:
		var wedge_basis := turn * run_basis
		var wedge_origin := turn * low
		var wedge_xform := Transform3D(wedge_basis, wedge_origin)
		var wedge_mesh := ramp_wedge_mesh(width - 0.14, horiz_len, rise, thickness)
		if _active_batcher != null:
			_active_batcher.add_mesh(wedge_mesh, under_mat, wedge_xform, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		else:
			var wedge_mi := MeshInstance3D.new()
			wedge_mi.mesh = wedge_mesh
			wedge_mi.material_override = under_mat
			wedge_mi.transform = wedge_xform
			parent.add_child(wedge_mi)

		# Simple solid box colliders tucked cleanly below the ramp surface.
		var steps := 3
		for i in steps:
			var frac0 := 0.24 + 0.26 * float(i)
			var h := maxf(rise * frac0 - 0.36, 0.32)
			var z_start := horiz_len * frac0
			var box_len := horiz_len - z_start
			var local_pos := Vector3(0.0, h * 0.5, z_start + box_len * 0.5)
			var c_body := StaticBody3D.new()
			c_body.collision_layer = 1
			c_body.collision_mask = 0
			c_body.transform = Transform3D(wedge_basis, wedge_origin + wedge_basis * local_pos)
			var c_shape := BoxShape3D.new()
			c_shape.size = Vector3(width - 0.18, h, box_len)
			var c_col := CollisionShape3D.new()
			c_col.shape = c_shape
			c_body.add_child(c_col)
			parent.add_child(c_body)


## Builds a cached watertight right-triangle wedge tucked strictly below the ramp slab.
static func ramp_wedge_mesh(width: float, run: float, rise: float, thickness := 0.5) -> ArrayMesh:
	var key := "wedge_%.2f_%.2f_%.2f_%.2f" % [width, run, rise, thickness]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.5
	# Tuck the top of the wedge cleanly underneath the ramp slab bottom so it never pokes through.
	var drop := thickness + 0.12
	var start_z := clampf(run * (drop / maxf(rise, 0.1)), 0.4, run * 0.4)
	var top_y := maxf(rise - drop, 0.15)
	var p0l := Vector3(-hw, 0.0, start_z)
	var p0r := Vector3(hw, 0.0, start_z)
	var p1l := Vector3(-hw, 0.0, run)
	var p1r := Vector3(hw, 0.0, run)
	var p2l := Vector3(-hw, top_y, run)
	var p2r := Vector3(hw, top_y, run)

	# Outward-facing flat-shaded faces (Godot front face is CW when viewed from outside).
	# Left side (-X normal): p0l -> p2l -> p1l
	_tri(st, p0l, p2l, p1l)
	# Right side (+X normal): p0r -> p1r -> p2r
	_tri(st, p0r, p1r, p2r)
	# Back vertical face (+Z normal): p1l -> p2l -> p2r -> p1r
	_quad(st, p1l, p2l, p2r, p1r)
	# Top sloped face (+Y/-Z normal): p0l -> p0r -> p2r -> p2l
	_quad(st, p0l, p0r, p2r, p2l)
	# Bottom face (-Y normal): p0l -> p1l -> p1r -> p0r
	_quad(st, p0l, p1l, p1r, p0r)

	st.index()
	st.generate_normals()
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh


## Adds a MultiMeshInstance3D from an array of transforms and optional per-instance colors.
static func add_multimesh(
	parent: Node3D,
	mesh: Mesh,
	mat: Material,
	transforms: Array[Transform3D],
	colors: PackedColorArray = PackedColorArray(),
	cast_shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors.size() == transforms.size() and colors.size() > 0
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		if mm.use_colors:
			mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = cast_shadow
	parent.add_child(mmi)
	return mmi


## Adds a lightweight non-shadow OmniLight3D (keep total <= 6 per map).
static func add_omni_light(
	parent: Node3D,
	pos: Vector3,
	color: Color,
	energy := 1.4,
	light_range := 26.0
) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.omni_attenuation = 1.15
	light.shadow_enabled = false
	parent.add_child(light)
	return light


## Returns a cached fluted cartoon column mesh sitting with base at y = 0 and top at y = height.
static func column_mesh(radius: float, height: float) -> ArrayMesh:
	var key := "col_%.2f_%.2f" % [radius, height]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var r := radius
	var h := height
	var rings: Array = [
		[r * 1.32, r * 1.32, 0.0, 0.0, 0.88],
		[r * 1.32, r * 1.32, 0.42, 0.0, 0.96],
		[r * 1.16, r * 1.16, 0.56, 0.0, 0.92],
		[r * 1.00, r * 1.00, 0.72, 0.0, 1.00],
		[r * 0.92, r * 0.92, h - 0.82, 0.0, 1.04],
		[r * 1.12, r * 1.12, h - 0.52, 0.0, 0.96],
		[r * 1.36, r * 1.36, h - 0.32, 0.0, 1.06],
		[r * 1.36, r * 1.36, h, 0.0, 1.08],
	]
	var mesh := ToonSculpt.sculpted_lathe(rings, 14, true, true, 0.06, 7.0, 0.0, 0.85)
	_mesh_cache[key] = mesh
	return mesh


## Returns a cached puffy multi-lobe stylized cartoon cloud mesh centered around origin.
static func cloud_mesh() -> ArrayMesh:
	const KEY := "cartoon_cloud_v1"
	if _mesh_cache.has(KEY):
		return _mesh_cache[KEY] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var puffs: Array = [
		[Vector3(0.0, 0.35, 0.0), Vector3(3.2, 1.55, 2.3)],
		[Vector3(-2.4, 0.0, 0.3), Vector3(2.3, 1.25, 1.9)],
		[Vector3(2.5, 0.05, -0.2), Vector3(2.4, 1.30, 1.95)],
		[Vector3(-1.1, 0.75, -0.6), Vector3(1.9, 1.20, 1.65)],
		[Vector3(1.2, 0.65, 0.7), Vector3(1.85, 1.15, 1.60)],
	]
	for p in puffs:
		_add_ellipsoid(st, p[0] as Vector3, p[1] as Vector3, 10, 6)
	st.index()
	st.generate_normals()
	var mesh := st.commit()
	_mesh_cache[KEY] = mesh
	return mesh


## Returns a cached hanging banner mesh (y from 0 at top bar to -1.0 at notched tip).
static func banner_mesh(width: float, length: float, notch := 0.24) -> ArrayMesh:
	var key := "banner_%.2f_%.2f_%.2f" % [width, length, notch]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var hw := width * 0.5
	var rows := 8
	var cols := 4
	var grid: Array[PackedVector3Array] = []
	var uvs: Array[PackedVector2Array] = []
	for r in rows + 1:
		var v := float(r) / float(rows)
		var row_pts := PackedVector3Array()
		var row_uvs := PackedVector2Array()
		for c in cols + 1:
			var u := float(c) / float(cols)
			var xn := u * 2.0 - 1.0
			var taper := lerpf(1.0, 0.86, v)
			var tip_cut := (1.0 - absf(xn)) * notch * maxf((v - 0.65) / 0.35, 0.0)
			var y := -(v * length - tip_cut * length) / maxf(length, 0.01)
			# Keep local Y in [-1, 0] for banner shader, then scale mesh or store exact length:
			# Wait: shader uses clamp(-VERTEX.y, 0.0, 1.0), so we store unit Y in [-1, 0] and scale Y by length!
			row_pts.append(Vector3(xn * hw * taper, y, 0.0))
			row_uvs.append(Vector2(u, v))
		grid.append(row_pts)
		uvs.append(row_uvs)
	for r in rows:
		for c in cols:
			_quad_uv(st,
				grid[r][c], uvs[r][c],
				grid[r][c + 1], uvs[r][c + 1],
				grid[r + 1][c + 1], uvs[r + 1][c + 1],
				grid[r + 1][c], uvs[r + 1][c])
	st.index()
	st.generate_normals()
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh


## Returns a cached simple chunky cartoon spectator torso mesh for colosseum MultiMesh crowd.
static func crowd_body_mesh() -> ArrayMesh:
	const KEY := "crowd_body_v1"
	if _mesh_cache.has(KEY):
		return _mesh_cache[KEY] as ArrayMesh
	var rings: Array = [
		[0.34, 0.28, 0.0, 0.0, 0.80],
		[0.40, 0.32, 0.45, 0.0, 0.98],
		[0.36, 0.28, 0.88, 0.0, 1.06],
		[0.18, 0.16, 1.02, 0.0, 0.92],
	]
	var mesh := ToonSculpt.sculpted_lathe(rings, 8, true, true, 0.0, 0.0, 0.0, 0.75)
	_mesh_cache[KEY] = mesh
	return mesh


## Returns a cached round cartoon spectator head mesh sitting atop crowd_body_mesh.
static func crowd_head_mesh() -> ArrayMesh:
	const KEY := "crowd_head_v1"
	if _mesh_cache.has(KEY):
		return _mesh_cache[KEY] as ArrayMesh
	var rings: Array = [
		[0.14, 0.14, 1.00, 0.0, 0.88],
		[0.27, 0.26, 1.18, 0.0, 1.00],
		[0.26, 0.25, 1.38, 0.0, 1.06],
		[0.14, 0.14, 1.54, 0.0, 1.08],
	]
	var mesh := ToonSculpt.sculpted_lathe(rings, 8, true, true, 0.0, 0.0, 0.0, 0.70)
	_mesh_cache[KEY] = mesh
	return mesh


## Returns a cached triangular pennant flag mesh extending along +X from pole at x = 0.
static func pennant_mesh(length := 2.4, height := 0.95) -> ArrayMesh:
	var key := "pennant_%.2f_%.2f" % [length, height]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var hh := height * 0.5
	var t := 0.04
	var p0 := Vector3(0.0, hh, t)
	var p1 := Vector3(0.0, -hh, t)
	var p2 := Vector3(length, 0.0, t * 0.4)
	var b0 := Vector3(0.0, hh, -t)
	var b1 := Vector3(0.0, -hh, -t)
	var b2 := Vector3(length, 0.0, -t * 0.4)
	_tri(st, p0, p1, p2)
	_tri(st, b0, b2, b1)
	_quad(st, p0, p2, b2, b0)
	_quad(st, p1, b1, b2, p2)
	_quad(st, p0, b0, b1, p1)
	st.index()
	st.generate_normals()
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh


static func _add_ellipsoid(
	st: SurfaceTool,
	center: Vector3,
	radii: Vector3,
	lon_segs: int,
	lat_segs: int
) -> void:
	var rings: Array[PackedVector3Array] = []
	for iy in lat_segs + 1:
		var v := float(iy) / float(lat_segs)
		var phi := -PI * 0.5 + PI * v
		var cp := cos(phi)
		var sp := sin(phi)
		var row := PackedVector3Array()
		row.resize(lon_segs)
		for ix in lon_segs:
			var theta := TAU * float(ix) / float(lon_segs)
			row[ix] = center + Vector3(cos(theta) * cp * radii.x, sp * radii.y, sin(theta) * cp * radii.z)
		rings.append(row)
	for iy in lat_segs:
		var r0 := rings[iy]
		var r1 := rings[iy + 1]
		for ix in lon_segs:
			var nx := (ix + 1) % lon_segs
			_quad(st, r0[ix], r0[nx], r1[nx], r1[ix])


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(d)


static func _quad_uv(
	st: SurfaceTool,
	a: Vector3, uva: Vector2,
	b: Vector3, uvb: Vector2,
	c: Vector3, uvc: Vector2,
	d: Vector3, uvd: Vector2
) -> void:
	st.set_uv(uva)
	st.add_vertex(a)
	st.set_uv(uvb)
	st.add_vertex(b)
	st.set_uv(uvc)
	st.add_vertex(c)
	st.set_uv(uva)
	st.add_vertex(a)
	st.set_uv(uvc)
	st.add_vertex(c)
	st.set_uv(uvd)
	st.add_vertex(d)
