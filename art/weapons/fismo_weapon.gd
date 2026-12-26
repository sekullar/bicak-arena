class_name FismoWeapon
extends RefCounted
## Fismo's two-handed fire scythe, custom fire/lava/ember toon shaders, and static mesh-merging helpers.

static var _shader_cache: Dictionary = {}


## Merges an array of [Mesh, Transform3D] entries sharing one material into a single cached ArrayMesh.
static func merge_cached(key: String, builder: Callable) -> ArrayMesh:
	return ToonSculpt.cached(key, func() -> ArrayMesh:
		var entries: Array = builder.call()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for entry_raw in entries:
			var entry: Array = entry_raw
			var mesh := entry[0] as Mesh
			var xform := entry[1] as Transform3D
			st.append_from(mesh, 0, xform)
		st.index()
		return st.commit()
	)


## Helper to build a Transform3D from position, rotation in degrees, and optional scale.
static func xf(pos := Vector3.ZERO, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> Transform3D:
	var basis := Basis.from_euler(Vector3(
		deg_to_rad(rot_deg.x),
		deg_to_rad(rot_deg.y),
		deg_to_rad(rot_deg.z)
	)).scaled(scl)
	return Transform3D(basis, pos)


## Cached animated toon flame shader (rich gold -> fiery orange -> crimson stepped bands, anchored at root COLOR.r = 0).
static func _flame_shader() -> Shader:
	if _shader_cache.has("flame"):
		return _shader_cache["flame"] as Shader
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled, shadows_disabled;

uniform vec4 hot_core : source_color = vec4(1.0, 0.93, 0.45, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.72, 0.12, 1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.34, 0.04, 1.0);
uniform vec4 tip_color : source_color = vec4(0.76, 0.08, 0.05, 1.0);
uniform float speed = 7.4;
uniform float sway_amp = 0.048;
uniform float stretch_amp = 0.042;
uniform float emission_energy = 1.55;
uniform float burn_amount = 1.0;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

varying float v_height;
varying float v_phase;
varying vec3 v_local;

void vertex() {
	v_height = clamp(COLOR.r, 0.0, 1.0);
	v_phase = COLOR.g * 6.28318;
	float h2 = v_height * v_height;
	float t = TIME * speed + v_phase;
	float wave_x = sin(t * 1.15 + VERTEX.y * 9.5) * 0.65 + cos(t * 1.90 - VERTEX.z * 7.5) * 0.35;
	float wave_z = cos(t * 0.95 + VERTEX.x * 8.5) * 0.60 + sin(t * 1.65 + VERTEX.y * 10.5) * 0.40;
	float lift = (sin(t * 1.45 + VERTEX.x * 6.0) * 0.5 + 0.5) * stretch_amp;
	VERTEX.x += wave_x * sway_amp * h2;
	VERTEX.z += wave_z * sway_amp * h2;
	VERTEX.y += lift * v_height;
	v_local = VERTEX;
}

void fragment() {
	float t = TIME * speed * 0.9 + v_phase;
	float lick = sin(v_local.y * 18.0 - t * 2.4 + sin(v_local.x * 16.0 + v_local.z * 16.0)) * 0.16;
	float h = clamp(v_height + lick * smoothstep(0.06, 0.88, v_height), 0.0, 1.0);
	float band0 = smoothstep(0.10, 0.16, h);
	float band1 = smoothstep(0.32, 0.38, h);
	float band2 = smoothstep(0.68, 0.75, h);
	vec3 col = mix(hot_core.rgb, core_color.rgb, band0);
	col = mix(col, mid_color.rgb, band1);
	col = mix(col, tip_color.rgb, band2);
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.4);
	col = mix(col, hot_core.rgb, rim * 0.22 * (1.0 - band2));
	col = mix(col, vec3(1.0), flash_amount);
	ALBEDO = col;
	EMISSION = col * (emission_energy * mix(1.30, 0.68, band2) * burn_amount) + vec3(flash_amount * 1.15);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
"""
	_shader_cache["flame"] = sh
	return sh


## Matching animated outline shader for living flames so outlines stay locked to flickering geometry.
static func _flame_outline_shader() -> Shader:
	if _shader_cache.has("flame_outline"):
		return _shader_cache["flame_outline"] as Shader
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, ambient_light_disabled;

uniform vec4 outline_color : source_color = vec4(0.18, 0.04, 0.05, 1.0);
uniform float outline_width : hint_range(0.0, 0.15) = 0.011;
uniform float distance_scale : hint_range(0.0, 0.02) = 0.0018;
uniform float max_outline_width : hint_range(0.0, 0.35) = 0.075;
uniform float speed = 7.4;
uniform float sway_amp = 0.048;
uniform float stretch_amp = 0.042;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	float h = clamp(COLOR.r, 0.0, 1.0);
	float phase = COLOR.g * 6.28318;
	float h2 = h * h;
	float t = TIME * speed + phase;
	float wave_x = sin(t * 1.15 + VERTEX.y * 9.5) * 0.65 + cos(t * 1.90 - VERTEX.z * 7.5) * 0.35;
	float wave_z = cos(t * 0.95 + VERTEX.x * 8.5) * 0.60 + sin(t * 1.65 + VERTEX.y * 10.5) * 0.40;
	float lift = (sin(t * 1.45 + VERTEX.x * 6.0) * 0.5 + 0.5) * stretch_amp;
	VERTEX.x += wave_x * sway_amp * h2;
	VERTEX.z += wave_z * sway_amp * h2;
	VERTEX.y += lift * h;

	float cam_dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float weight = COLOR.a;
	float base_w = outline_width * weight;
	float width;
	if (distance_scale > 0.0001) {
		float near_taper = smoothstep(0.12, 1.35, cam_dist);
		width = clamp(base_w * mix(0.48, 1.0, near_taper) + cam_dist * distance_scale * weight, base_w * 0.38, max_outline_width);
	} else {
		width = clamp(base_w * clamp(cam_dist * 1.15, 0.25, 0.95), 0.0, max_outline_width);
	}
	vec3 scale_vec = vec3(
		length(MODEL_MATRIX[0].xyz),
		length(MODEL_MATRIX[1].xyz),
		length(MODEL_MATRIX[2].xyz)
	);
	VERTEX += NORMAL * (width / max(scale_vec, vec3(0.001)));
}

void fragment() {
	ALBEDO = mix(outline_color.rgb, vec3(1.0), flash_amount * 0.75);
}
"""
	_shader_cache["flame_outline"] = sh
	return sh


## Charcoal-dark warrior skin with procedural glowing orange lava cracks and toon shading.
static func _lava_skin_shader() -> Shader:
	if _shader_cache.has("lava_skin"):
		return _shader_cache["lava_skin"] as Shader
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_back;

uniform vec4 albedo_color : source_color = vec4(0.19, 0.16, 0.18, 1.0);
uniform vec4 shadow_tint : source_color = vec4(0.34, 0.22, 0.36, 1.0);
uniform vec4 crack_color : source_color = vec4(1.0, 0.42, 0.05, 1.0);
uniform vec4 crack_hot : source_color = vec4(1.0, 0.88, 0.30, 1.0);
uniform float crack_scale = 17.5;
uniform float crack_width : hint_range(0.02, 0.30) = 0.095;
uniform float crack_strength : hint_range(0.0, 2.0) = 1.0;
uniform float crack_energy = 2.0;
uniform float face_clean_mask : hint_range(0.0, 1.0) = 0.0;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.30;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_local;
varying vec3 v_world_normal;
varying float v_cavity;

float ridge_field(vec3 p) {
	vec3 w = p + vec3(
		sin(p.y * 1.7 + p.z * 1.3) * 0.55,
		cos(p.z * 1.5 - p.x * 1.4) * 0.55,
		sin(p.x * 1.6 + p.y * 1.2) * 0.55
	);
	float f1 = abs(sin(w.x * 1.35 + cos(w.y * 1.65) * 1.2) + cos(w.z * 1.25 - sin(w.x * 1.1)));
	float f2 = abs(cos(w.y * 1.85 + sin(w.z * 1.55) * 1.1) - sin(w.x * 1.45 + w.y * 0.7));
	return min(f1, f2);
}

void vertex() {
	v_local = VERTEX;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_cavity = clamp(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114)), 0.2, 1.2);
}

void fragment() {
	vec3 base_col = albedo_color.rgb * COLOR.rgb;
	vec3 p = v_local * crack_scale;
	float r = ridge_field(p);
	float pulse = 0.88 + 0.12 * sin(TIME * 3.6 + v_local.y * 6.0);
	float local_str = clamp(crack_strength, 0.0, 1.0);
	// Keep eyes and smirk area cleaner on the face so facial expression reads crisply.
	if (face_clean_mask > 0.01 && v_local.z < -0.06) {
		float d_center = length(vec2(v_local.x * 1.2, (v_local.y - 0.115) * 1.4));
		local_str *= mix(1.0, smoothstep(0.055, 0.125, d_center), face_clean_mask);
	}
	float mask = smoothstep(crack_width, crack_width * 0.20, r) * local_str;
	float core = smoothstep(crack_width * 0.42, crack_width * 0.05, r) * local_str;
	vec3 lava = mix(crack_color.rgb, crack_hot.rgb, core);
	vec3 final_albedo = mix(base_col, lava, mask * 0.88);
	ALBEDO = mix(final_albedo, vec3(1.0), flash_amount);
	EMISSION = lava * (mask * crack_energy * pulse) + vec3(flash_amount * 1.15);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}

void light() {
	float cavity_bias = (v_cavity - 0.92) * 0.26;
	float ndl = dot(NORMAL, LIGHT) * ATTENUATION + cavity_bias;
	float mid_band = smoothstep(0.02, 0.06, ndl);
	float high_band = smoothstep(0.54, 0.58, ndl);
	float sky_hemi = clamp(v_world_normal.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 hemi_bounce = mix(vec3(0.20, 0.09, 0.12), vec3(0.14, 0.16, 0.22), sky_hemi) * 0.34;
	vec3 shadow_col = mix(ALBEDO, ALBEDO * shadow_tint.rgb, 0.48) + shadow_tint.rgb * 0.16 + hemi_bounce * 0.62;
	vec3 mid_col = ALBEDO * 1.04 + shadow_tint.rgb * 0.06 + hemi_bounce * 0.22;
	vec3 high_col = ALBEDO * vec3(1.24, 1.18, 1.12) + vec3(0.045, 0.035, 0.030);
	vec3 lit = mix(mix(shadow_col, mid_col, mid_band), high_col, high_band);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(0.60, 0.66, (1.0 - ndv) * mix(0.45, 1.0, mid_band)) * rim_strength;
	DIFFUSE_LIGHT += (lit + vec3(1.0, 0.66, 0.38) * rim) * LIGHT_COLOR / PI;
}
"""
	_shader_cache["lava_skin"] = sh
	return sh


## Torn dark red coat shader with charred border and glowing smoldering ember edges (driven by UV.y).
static func _ember_coat_shader() -> Shader:
	if _shader_cache.has("ember_coat"):
		return _shader_cache["ember_coat"] as Shader
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_back;

uniform vec4 albedo_color : source_color = vec4(0.62, 0.11, 0.12, 1.0);
uniform vec4 char_color : source_color = vec4(0.12, 0.07, 0.08, 1.0);
uniform vec4 ember_color : source_color = vec4(1.0, 0.42, 0.06, 1.0);
uniform vec4 ember_hot : source_color = vec4(1.0, 0.84, 0.22, 1.0);
uniform vec4 shadow_tint : source_color = vec4(0.42, 0.18, 0.32, 1.0);
uniform float ember_energy = 2.0;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

varying vec2 v_uv;
varying vec3 v_local;
varying vec3 v_world_normal;
varying float v_cavity;

void vertex() {
	v_uv = UV;
	v_local = VERTEX;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_cavity = clamp(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114)), 0.2, 1.2);
}

void fragment() {
	float wave = sin(v_local.x * 26.0 + v_local.z * 22.0) * 0.055 + cos(v_local.x * 43.0 - v_local.z * 31.0) * 0.03;
	float edge_t = clamp(v_uv.y + wave, 0.0, 1.0);
	float char_band = smoothstep(0.68, 0.80, edge_t);
	float ember_band = smoothstep(0.84, 0.93, edge_t);
	float hot_band = smoothstep(0.93, 0.99, edge_t);
	float pulse = 0.78 + 0.22 * sin(TIME * 5.2 + v_local.x * 16.0 + v_local.z * 14.0);

	vec3 cloth = albedo_color.rgb * COLOR.rgb;
	vec3 col = mix(cloth, char_color.rgb, char_band * 0.84);
	vec3 ember = mix(ember_color.rgb, ember_hot.rgb, hot_band);
	col = mix(col, ember, ember_band);

	ALBEDO = mix(col, vec3(1.0), flash_amount);
	EMISSION = ember * (ember_band * ember_energy * pulse) + vec3(flash_amount * 1.15);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}

void light() {
	float cavity_bias = (v_cavity - 0.92) * 0.26;
	float ndl = dot(NORMAL, LIGHT) * ATTENUATION + cavity_bias;
	float mid_band = smoothstep(0.02, 0.06, ndl);
	float high_band = smoothstep(0.54, 0.58, ndl);
	float sky_hemi = clamp(v_world_normal.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 hemi_bounce = mix(vec3(0.20, 0.08, 0.11), vec3(0.12, 0.14, 0.20), sky_hemi) * 0.36;
	vec3 shadow_col = mix(ALBEDO, ALBEDO * shadow_tint.rgb, 0.48) + shadow_tint.rgb * 0.12 + hemi_bounce * 0.55;
	vec3 mid_col = ALBEDO * 1.04 + hemi_bounce * 0.18;
	vec3 high_col = ALBEDO * vec3(1.20, 1.14, 1.08) + vec3(0.035, 0.022, 0.022);
	vec3 lit = mix(mix(shadow_col, mid_col, mid_band), high_col, high_band);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(0.62, 0.68, (1.0 - ndv) * mix(0.4, 1.0, mid_band)) * 0.26;
	DIFFUSE_LIGHT += (lit + vec3(1.0, 0.72, 0.54) * rim) * LIGHT_COLOR / PI;
}
"""
	_shader_cache["ember_coat"] = sh
	return sh


## Molten glowing scythe edge shader with heat veins and boostable intensity when burning.
static func _molten_edge_shader() -> Shader:
	if _shader_cache.has("molten_edge"):
		return _shader_cache["molten_edge"] as Shader
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_back;

uniform vec4 cool_color : source_color = vec4(0.95, 0.24, 0.04, 1.0);
uniform vec4 hot_color : source_color = vec4(1.0, 0.86, 0.24, 1.0);
uniform float emission_energy = 1.65;
uniform float burn_boost = 0.0;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	float pulse = 0.88 + 0.12 * sin(TIME * 6.5 - v_uv.x * 14.0);
	float heat = clamp(v_uv.y + sin(v_uv.x * 20.0 + TIME * 3.0) * 0.08 + burn_boost * 0.25, 0.0, 1.0);
	float step_h = mix(heat, smoothstep(0.35, 0.75, heat), 0.65);
	vec3 col = mix(cool_color.rgb, hot_color.rgb, step_h);
	ALBEDO = mix(col, vec3(1.0), flash_amount);
	EMISSION = col * (emission_energy + burn_boost * 1.1) * pulse + vec3(flash_amount * 1.15);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
"""
	_shader_cache["molten_edge"] = sh
	return sh


static func create_flame_material(
	outline_width := 0.011,
	distance_scale := 0.0018,
	speed := 7.4,
	sway_amp := 0.048,
	stretch_amp := 0.042,
	energy := 1.55
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _flame_shader()
	mat.set_shader_parameter("speed", speed)
	mat.set_shader_parameter("sway_amp", sway_amp)
	mat.set_shader_parameter("stretch_amp", stretch_amp)
	mat.set_shader_parameter("emission_energy", energy)
	if outline_width > 0.0:
		var outline := ShaderMaterial.new()
		outline.shader = _flame_outline_shader()
		outline.set_shader_parameter("outline_width", outline_width)
		outline.set_shader_parameter("distance_scale", distance_scale)
		outline.set_shader_parameter("speed", speed)
		outline.set_shader_parameter("sway_amp", sway_amp)
		outline.set_shader_parameter("stretch_amp", stretch_amp)
		mat.next_pass = outline
		Graphics.register_outline(mat, outline)
	return mat


static func create_lava_skin_material(
	outline_width := 0.014,
	distance_scale := 0.0022,
	crack_scale := 17.5,
	crack_strength := 1.0,
	face_clean_mask := 0.0
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _lava_skin_shader()
	mat.set_shader_parameter("crack_scale", crack_scale)
	mat.set_shader_parameter("crack_strength", crack_strength)
	mat.set_shader_parameter("face_clean_mask", face_clean_mask)
	if outline_width > 0.0:
		var outline := ShaderMaterial.new()
		outline.shader = ToonMaterial.OUTLINE_SHADER
		outline.set_shader_parameter("outline_color", Color(0.06, 0.04, 0.07, 1.0))
		outline.set_shader_parameter("outline_width", outline_width)
		outline.set_shader_parameter("distance_scale", distance_scale)
		mat.next_pass = outline
		Graphics.register_outline(mat, outline)
	return mat


static func create_ember_coat_material(
	albedo := Color(0.62, 0.11, 0.12),
	outline_width := 0.014,
	distance_scale := 0.0022
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _ember_coat_shader()
	mat.set_shader_parameter("albedo_color", albedo)
	if outline_width > 0.0:
		var outline := ShaderMaterial.new()
		outline.shader = ToonMaterial.OUTLINE_SHADER
		outline.set_shader_parameter("outline_color", Color(0.10, 0.04, 0.06, 1.0))
		outline.set_shader_parameter("outline_width", outline_width)
		outline.set_shader_parameter("distance_scale", distance_scale)
		mat.next_pass = outline
		Graphics.register_outline(mat, outline)
	return mat


static func create_molten_edge_material(
	outline_width := 0.008,
	distance_scale := 0.0020
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _molten_edge_shader()
	if outline_width > 0.0:
		var outline := ShaderMaterial.new()
		outline.shader = ToonMaterial.OUTLINE_SHADER
		outline.set_shader_parameter("outline_color", Color(0.18, 0.05, 0.04, 1.0))
		outline.set_shader_parameter("outline_width", outline_width)
		outline.set_shader_parameter("distance_scale", distance_scale)
		mat.next_pass = outline
		Graphics.register_outline(mat, outline)
	return mat


## Helper for crisp forged bronze metal with controlled specular (avoids oversized round glare spots).
static func create_bronze_material(outline_width := 0.011, distance_scale := 0.0022) -> ShaderMaterial:
	var mat := ToonMaterial.create_metal(Color(0.84, 0.54, 0.22), outline_width, distance_scale)
	mat.set_shader_parameter("specular_size", 0.032)
	mat.set_shader_parameter("specular_strength", 0.82)
	mat.set_shader_parameter("metal_sheen", 0.62)
	ToonMaterial.with_shadow_tint(mat, Color(0.48, 0.26, 0.38), 0.13)
	ToonMaterial.with_detail_outline(mat, 0.62)
	return mat


## Builds a jagged torn cloth panel with UV.y = 0 at root and UV.y = 1 along the torn ember edge.
static func build_torn_panel(
	width_top: float,
	width_bot: float,
	length: float,
	thickness := 0.024,
	jag_count := 3,
	jag_depth := 0.085,
	arch_y := 0.018,
	outline_weight := 0.85
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var z_segs := 5
	var x_segs := maxi(jag_count * 4, 8)
	var top_grid: Array[PackedVector3Array] = []
	var bot_grid: Array[PackedVector3Array] = []
	var col_grid: Array[PackedColorArray] = []
	var uv_grid: Array[PackedVector2Array] = []

	for iz in z_segs + 1:
		var v := float(iz) / float(z_segs)
		var w := lerpf(width_top, width_bot, v)
		var ht := thickness * 0.5 * lerpf(1.0, 0.65, v)
		var arch := sin(v * PI) * arch_y
		var vt := PackedVector3Array()
		var vb := PackedVector3Array()
		var vc := PackedColorArray()
		var vu := PackedVector2Array()
		vt.resize(x_segs + 1)
		vb.resize(x_segs + 1)
		vc.resize(x_segs + 1)
		vu.resize(x_segs + 1)
		for ix in x_segs + 1:
			var u := float(ix) / float(x_segs)
			var xn := (u - 0.5) * 2.0
			var x := xn * w * 0.5
			var tri_wave := absf(fposmod(u * float(jag_count), 1.0) * 2.0 - 1.0)
			var asym := sin(u * PI * 3.0 + 0.5) * 0.25 + 0.75
			var jag := (1.0 - tri_wave) * jag_depth * asym * smoothstep(0.45, 1.0, v)
			var z := v * length - jag
			var pleat := cos(xn * 2.0 * PI) * 0.011 * (1.0 - xn * xn * 0.55) * (0.4 + 0.6 * v)
			var edge_ht := ht * (0.35 + 0.65 * sqrt(maxf(1.0 - xn * xn, 0.0)))
			vt[ix] = Vector3(x, arch + pleat + edge_ht, z)
			vb[ix] = Vector3(x, arch + pleat - edge_ht, z)
			var sh := clampf(0.84 + 0.18 * cos(xn * 2.0 * PI) + 0.05 * v, 0.68, 1.08)
			vc[ix] = Color(sh, sh, sh, outline_weight)
			vu[ix] = Vector2(u, v)
		top_grid.append(vt)
		bot_grid.append(vb)
		col_grid.append(vc)
		uv_grid.append(vu)

	for iz in z_segs:
		for ix in x_segs:
			_quad_uv(st, top_grid[iz][ix], col_grid[iz][ix], uv_grid[iz][ix],
				top_grid[iz][ix + 1], col_grid[iz][ix + 1], uv_grid[iz][ix + 1],
				top_grid[iz + 1][ix + 1], col_grid[iz + 1][ix + 1], uv_grid[iz + 1][ix + 1],
				top_grid[iz + 1][ix], col_grid[iz + 1][ix], uv_grid[iz + 1][ix])
			_quad_uv(st, bot_grid[iz][ix], col_grid[iz][ix], uv_grid[iz][ix],
				bot_grid[iz + 1][ix], col_grid[iz + 1][ix], uv_grid[iz + 1][ix],
				bot_grid[iz + 1][ix + 1], col_grid[iz + 1][ix + 1], uv_grid[iz + 1][ix + 1],
				bot_grid[iz][ix + 1], col_grid[iz][ix + 1], uv_grid[iz][ix + 1])

	for iz in z_segs:
		_quad_uv(st, top_grid[iz][0], col_grid[iz][0], uv_grid[iz][0],
			top_grid[iz + 1][0], col_grid[iz + 1][0], uv_grid[iz + 1][0],
			bot_grid[iz + 1][0], col_grid[iz + 1][0], uv_grid[iz + 1][0],
			bot_grid[iz][0], col_grid[iz][0], uv_grid[iz][0])
		_quad_uv(st, top_grid[iz][x_segs], col_grid[iz][x_segs], uv_grid[iz][x_segs],
			bot_grid[iz][x_segs], col_grid[iz][x_segs], uv_grid[iz][x_segs],
			bot_grid[iz + 1][x_segs], col_grid[iz + 1][x_segs], uv_grid[iz + 1][x_segs],
			top_grid[iz + 1][x_segs], col_grid[iz + 1][x_segs], uv_grid[iz + 1][x_segs])
	for ix in x_segs:
		_quad_uv(st, top_grid[0][ix], col_grid[0][ix], uv_grid[0][ix],
			bot_grid[0][ix], col_grid[0][ix], uv_grid[0][ix],
			bot_grid[0][ix + 1], col_grid[0][ix + 1], uv_grid[0][ix + 1],
			top_grid[0][ix + 1], col_grid[0][ix + 1], uv_grid[0][ix + 1])
		_quad_uv(st, top_grid[z_segs][ix], col_grid[z_segs][ix], uv_grid[z_segs][ix],
			top_grid[z_segs][ix + 1], col_grid[z_segs][ix + 1], uv_grid[z_segs][ix + 1],
			bot_grid[z_segs][ix + 1], col_grid[z_segs][ix + 1], uv_grid[z_segs][ix + 1],
			bot_grid[z_segs][ix], col_grid[z_segs][ix], uv_grid[z_segs][ix])

	st.index()
	st.generate_normals()
	return st.commit()


## Builds a tapered sculpted flame tongue along a 3D curve; encodes height in COLOR.r and phase in COLOR.g.
static func add_flame_tongue(
	st: SurfaceTool,
	points: PackedVector3Array,
	radii: PackedFloat32Array,
	phase: float,
	segments := 6,
	aspect := Vector2(1.0, 0.72),
	outline_weight := 0.82,
	root_h := 0.0
) -> void:
	var count := points.size()
	var rings: Array[PackedVector3Array] = []
	var cols: Array[Color] = []
	var prev_up := Vector3.FORWARD

	for i in count:
		var t := lerpf(root_h, 1.0, float(i) / maxf(float(count - 1), 1.0))
		var tangent: Vector3
		if i == 0:
			tangent = (points[1] - points[0]).normalized()
		elif i == count - 1:
			tangent = (points[count - 1] - points[count - 2]).normalized()
		else:
			tangent = (points[i + 1] - points[i - 1]).normalized()
		if tangent.length_squared() < 0.0001:
			tangent = Vector3.UP
		var right := tangent.cross(prev_up)
		if right.length_squared() < 0.0001:
			right = tangent.cross(Vector3.RIGHT)
		right = right.normalized()
		var up := right.cross(tangent).normalized()
		prev_up = up

		var rad := maxf(radii[i], 0.0015)
		var ring := PackedVector3Array()
		ring.resize(segments)
		for s in segments:
			var a := TAU * float(s) / float(segments)
			ring[s] = points[i] + right * (cos(a) * rad * aspect.x) + up * (sin(a) * rad * aspect.y)
		rings.append(ring)
		cols.append(Color(t, phase, 1.0, outline_weight))

	for i in count - 1:
		for s in segments:
			var ns := (s + 1) % segments
			_quad_c(st, rings[i][s], cols[i], rings[i][ns], cols[i],
				rings[i + 1][ns], cols[i + 1], rings[i + 1][s], cols[i + 1])

	var tip := points[count - 1] + (points[count - 1] - points[count - 2]).normalized() * 0.015
	var c_tip := Color(1.0, phase, 1.0, outline_weight)
	for s in segments:
		var ns := (s + 1) % segments
		_tri_c(st, tip, c_tip, rings[count - 1][s], cols[count - 1], rings[count - 1][ns], cols[count - 1])
	var base := points[0]
	for s in segments:
		var ns := (s + 1) % segments
		_tri_c(st, base, cols[0], rings[0][ns], cols[0], rings[0][s], cols[0])


## Builds Fismo's huge two-handed fire scythe (6 MeshInstance3D total, merged by material and statically cached).
static func build_scythe(
	material_bucket: Array[ShaderMaterial],
	mesh_bucket: Array[MeshInstance3D],
	outline_scale := 1.0,
	distance_scale := 0.0022,
	include_embers := true
) -> Node3D:
	var root := Node3D.new()
	root.name = "FismoScythe"

	var charred_mat := ToonMaterial.create_wood(
		Color(0.18, 0.14, 0.16), Color(0.08, 0.05, 0.07), 0.011 * outline_scale, distance_scale
	)
	ToonMaterial.with_shadow_tint(charred_mat, Color(0.32, 0.22, 0.36), 0.16)
	ToonMaterial.with_gradient(charred_mat, 0.20, -0.75, 0.95, Color(0.78, 0.72, 0.80), Color(1.08, 1.02, 0.96))

	var wrap_mat := ToonMaterial.create(
		Color(0.56, 0.11, 0.12), 0.008 * outline_scale, 0.02, 0.20, Color.BLACK, 0.0, distance_scale
	)
	ToonMaterial.with_shadow_tint(wrap_mat, Color(0.38, 0.18, 0.30), 0.14)
	ToonMaterial.with_detail_outline(wrap_mat, 0.48)
	ToonMaterial.dress(wrap_mat, ToonMaterial.Kind.HIDE)

	var bronze_mat := create_bronze_material(0.010 * outline_scale, distance_scale)

	var obsidian_mat := ToonMaterial.create_metal(
		Color(0.20, 0.20, 0.26), 0.011 * outline_scale, distance_scale
	)
	obsidian_mat.set_shader_parameter("specular_size", 0.036)
	obsidian_mat.set_shader_parameter("metal_sheen", 0.65)
	obsidian_mat.set_shader_parameter("pattern_strength", 0.26)
	ToonMaterial.with_shadow_tint(obsidian_mat, Color(0.36, 0.28, 0.48), 0.16)

	var molten_mat := create_molten_edge_material(0.008 * outline_scale, distance_scale)
	var flame_mat := create_flame_material(
		0.007 * outline_scale, distance_scale, 8.8, 0.032, 0.038, 1.75
	)

	material_bucket.append_array([
		charred_mat, wrap_mat, bronze_mat, obsidian_mat, molten_mat, flame_mat
	])

	# 1. Charred contoured scythe shaft with wicked upper crook (-0.64..+0.88 along Y).
	var shaft_mesh := ToonSculpt.cached("fismo_scythe_shaft", func() -> ArrayMesh:
		var pts := PackedVector3Array([
			Vector3(0.0, -0.64,  0.000),
			Vector3(0.0, -0.44,  0.000),
			Vector3(0.0, -0.18,  0.000),
			Vector3(0.0,  0.14,  0.000),
			Vector3(0.0,  0.42,  0.004),
			Vector3(0.0,  0.62,  0.022),
			Vector3(0.0,  0.78,  0.028),
			Vector3(0.0,  0.90, -0.012),
		])
		var rads := PackedFloat32Array([0.030, 0.027, 0.026, 0.027, 0.029, 0.032, 0.035, 0.033])
		var shs := PackedFloat32Array([0.74, 0.90, 0.98, 1.00, 0.98, 0.92, 0.86, 0.78])
		return ToonSculpt.curved_tube_shaded(pts, rads, shs, 12, Vector2(0.92, 1.08), true, true, 1.0)
	)
	_add_wpart(root, shaft_mesh, charred_mat, "ScytheShaft", mesh_bucket)

	# 2. Merged helical crimson cloth grips (lower + upper grips in 1 draw call).
	var wraps_mesh := merge_cached("fismo_scythe_wraps", func() -> Array:
		var low := ToonSculpt.helical_wrap(-0.37, -0.09, 0.030, 0.029, 5.5, 0.0046, 12, 5, Vector2(0.94, 1.08), 0.50)
		var high := ToonSculpt.helical_wrap(0.09, 0.35, 0.030, 0.031, 5.0, 0.0046, 12, 5, Vector2(0.94, 1.08), 0.50)
		return [
			[low, Transform3D.IDENTITY],
			[high, Transform3D.IDENTITY],
		]
	)
	_add_wpart(root, wraps_mesh, wrap_mat, "ScytheWraps", mesh_bucket)

	# 3. Merged bronze fittings: pommel spike, shaft bands + rivets, flame-wing socket head, chunky counterweight fin.
	var bronze_mesh := merge_cached("fismo_scythe_bronze_v2", func() -> Array:
		var pommel := ToonSculpt.sculpted_lathe([
			[0.005, 0.005, -0.80, 0.0, 1.12],
			[0.024, 0.024, -0.73, 0.0, 1.02],
			[0.044, 0.046, -0.66, 0.0, 1.08],
			[0.038, 0.040, -0.61, 0.0, 0.90],
			[0.031, 0.033, -0.57, 0.0, 0.78],
		], 10, true, true, 0.08, 4.0, 0.0, 0.88)

		var band := ToonSculpt.sculpted_lathe([
			[0.031, 0.034, -0.020, 0.0, 0.78],
			[0.038, 0.041,  0.000, 0.0, 1.08],
			[0.031, 0.034,  0.020, 0.0, 0.78],
		], 10, true, true, 0.0, 2.0, 0.0, 0.52)

		var band_rivets := ToonSculpt.rivet_ring(5, 0.037, 0.040, 0.0, 0.0065, 0.005, 0.0, 0.25)

		var socket := ToonSculpt.chamfered_block(Vector3(0.095, 0.145, 0.165), 0.018, 0.96, 0.92, 0.90, 0.92)
		var collar := ToonSculpt.chamfered_block(Vector3(0.112, 0.072, 0.125), 0.014, 1.0, 0.94, 0.98, 0.62)

		var wing := ToonSculpt.ridged_knife_blade([
			[ 0.06, -0.045, -0.010, 0.012, 0.048, 0.056, 0.048, 0.86],
			[-0.06, -0.078, -0.016, 0.018, 0.080, 0.052, 0.042, 1.04],
			[-0.22, -0.058, -0.012, 0.014, 0.062, 0.038, 0.028, 1.06],
			[-0.35, -0.018, -0.004, 0.006, 0.022, 0.018, 0.012, 0.98],
		], 0.70)

		# Compact broad forged counterweight blade-fin (+Z side; sections decrease along -Z then rotated 180 Y for outward normals).
		var spur := ToonSculpt.ridged_knife_blade([
			[ 0.02, -0.056, -0.010, 0.012, 0.056, 0.042, 0.028, 0.88],
			[-0.08, -0.044, -0.008, 0.010, 0.068, 0.034, 0.022, 1.04],
			[-0.17, -0.012, -0.002, 0.004, 0.024, 0.012, 0.007, 1.12],
		], 0.80)

		# Top crown flame crest above the crook.
		var crest := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(0.0, 0.94, -0.01),
				Vector3(0.0, 1.02, -0.05),
				Vector3(0.0, 1.07, -0.14),
			]),
			PackedFloat32Array([0.030, 0.022, 0.006]),
			PackedFloat32Array([0.88, 1.04, 1.12]),
			7, Vector2(0.50, 1.15), true, true, 0.72
		)

		var socket_rivets := ToonSculpt.rivet_set(
			PackedVector3Array([
				Vector3( 0.048, 0.89, -0.05), Vector3(-0.048, 0.89, -0.05),
				Vector3( 0.048, 0.83,  0.03), Vector3(-0.048, 0.83,  0.03),
				Vector3( 0.044, 0.91, -0.14), Vector3(-0.044, 0.91, -0.14),
			]),
			PackedVector3Array([
				Vector3.RIGHT, Vector3.LEFT,
				Vector3.RIGHT, Vector3.LEFT,
				Vector3.RIGHT, Vector3.LEFT,
			]),
			0.009, 0.007, 0.26
		)

		var entries: Array = [
			[pommel, Transform3D.IDENTITY],
			[socket, xf(Vector3(0.0, 0.88, -0.01), Vector3(-10.0, 0.0, 0.0))],
			[collar, xf(Vector3(0.0, 0.77,  0.026), Vector3(-14.0, 0.0, 0.0))],
			[wing, xf(Vector3(0.0, 0.91, -0.02), Vector3(12.0, 0.0, 90.0))],
			[spur, xf(Vector3(0.0, 0.90, 0.05), Vector3(-16.0, 180.0, 90.0))],
			[crest, Transform3D.IDENTITY],
			[socket_rivets, Transform3D.IDENTITY],
		]
		for spec in [[-0.385, 0.0], [-0.075, 0.0], [0.075, 0.0], [0.365, 0.003], [0.56, 0.017]]:
			var by: float = float(spec[0])
			var bz: float = float(spec[1])
			entries.append([band, xf(Vector3(0.0, by, bz))])
			entries.append([band_rivets, xf(Vector3(0.0, by, bz))])
		return entries
	)
	_add_wpart(root, bronze_mesh, bronze_mat, "ScytheBronze", mesh_bucket)

	# 4. Long curved crescent obsidian-steel blade body.
	var blade_body := ToonSculpt.cached("fismo_scythe_blade_body", func() -> ArrayMesh:
		return _build_scythe_blade_body()
	)
	_add_wpart(root, blade_body, obsidian_mat, "ScytheBladeBody", mesh_bucket)

	# 5. Glowing molten cutting edge hugging the entire inner concave curve and razor hook tip.
	var molten_edge := ToonSculpt.cached("fismo_scythe_molten_edge", func() -> ArrayMesh:
		return _build_scythe_molten_edge()
	)
	_add_wpart(root, molten_edge, molten_mat, "MoltenEdge", mesh_bucket)

	# 6. Continuous undulating animated toon flame ribbon + swept licks along the scythe blade!
	var blade_flames_mesh := ToonSculpt.cached("fismo_scythe_blade_flames_v2", func() -> ArrayMesh:
		return _build_scythe_blade_flames()
	)
	var flames_node := _add_wpart(root, blade_flames_mesh, flame_mat, "BladeFlames", mesh_bucket)
	flames_node.visible = false
	flames_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if include_embers:
		var embers := _build_blade_embers()
		embers.visible = false
		embers.emitting = false
		root.add_child(embers)

	return root


## Toggles animated flames + ember sparks + molten edge heat boost on a scythe built by build_scythe.
static func set_weapon_burning(weapon_root: Node3D, on: bool, intensity := 1.0) -> void:
	if weapon_root == null:
		return
	var flames := weapon_root.get_node_or_null("BladeFlames") as MeshInstance3D
	if flames != null:
		flames.visible = on
		var fmat := flames.material_override as ShaderMaterial
		if fmat != null:
			fmat.set_shader_parameter("burn_amount", intensity if on else 0.0)
	var molten := weapon_root.get_node_or_null("MoltenEdge") as MeshInstance3D
	if molten != null:
		var mmat := molten.material_override as ShaderMaterial
		if mmat != null:
			mmat.set_shader_parameter("burn_boost", intensity if on else 0.0)
	var embers := weapon_root.get_node_or_null("BladeEmbers") as CPUParticles3D
	if embers != null:
		embers.visible = on
		if embers.is_inside_tree():
			embers.emitting = on


## Parametric spine & inner-edge curve of the crescent scythe blade in YZ (x = thickness).
static func _blade_profile_point(t: float) -> Array:
	var outer_y := 0.91 + 0.11 * sin(t * PI * 0.92) - 0.62 * pow(t, 2.05)
	var outer_z := -0.05 - 0.89 * sin(t * PI * 0.56)
	var width := lerpf(0.145, 0.205, sin(t * PI * 0.72)) * pow(1.0 - t, 0.42)
	width = maxf(width, 0.008)
	var in_y := lerpf(-0.92, -0.35, t)
	var in_z := lerpf(0.18, 0.82, t)
	var in_dir := Vector2(in_y, in_z).normalized()
	var inner_y := outer_y + in_dir.x * width
	var inner_z := outer_z + in_dir.y * width
	var spine_hx := lerpf(0.025, 0.0035, pow(t, 0.78))
	return [outer_y, outer_z, inner_y, inner_z, spine_hx, width]


static func _build_scythe_blade_body() -> ArrayMesh:
	var rows := 13
	var stations: Array = []
	for r in rows:
		var t := float(r) / float(rows - 1)
		var p := _blade_profile_point(t)
		var oy: float = float(p[0])
		var oz: float = float(p[1])
		var iy: float = float(p[2])
		var iz: float = float(p[3])
		var hx: float = float(p[4])
		var y1 := lerpf(oy, iy, 0.24)
		var z1 := lerpf(oz, iz, 0.24)
		var y2 := lerpf(oy, iy, 0.54)
		var z2 := lerpf(oz, iz, 0.54)
		var y3 := lerpf(oy, iy, 0.74)
		var z3 := lerpf(oz, iz, 0.74)
		var row_sh := lerpf(0.86, 1.08, t)
		stations.append([
			[oy, oz, hx * 0.78, 0.76 * row_sh],
			[y1, z1, hx * 1.10, 1.06 * row_sh],
			[y2, z2, hx * 0.80, 0.88 * row_sh],
			[y3, z3, hx * 0.44, 0.96 * row_sh],
		])
	return ToonSculpt.blade_sheet(stations, 1.0)


static func _build_scythe_molten_edge() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var rows := 13
	var cols_n := 3
	var pos_p: Array[PackedVector3Array] = []
	var pos_n: Array[PackedVector3Array] = []
	var uv_grid: Array[PackedVector2Array] = []
	var col_grid: Array[PackedColorArray] = []

	for r in rows:
		var t := float(r) / float(rows - 1)
		var p := _blade_profile_point(t)
		var oy: float = float(p[0])
		var oz: float = float(p[1])
		var iy: float = float(p[2])
		var iz: float = float(p[3])
		var hx: float = float(p[4])

		var fracs := [0.64, 0.84, 1.02]
		var thks := [hx * 0.54, hx * 0.30, 0.0022]
		var vp := PackedVector3Array()
		var vn := PackedVector3Array()
		var vu := PackedVector2Array()
		var vc := PackedColorArray()
		vp.resize(cols_n)
		vn.resize(cols_n)
		vu.resize(cols_n)
		vc.resize(cols_n)
		for c in cols_n:
			var f: float = float(fracs[c])
			var y := lerpf(oy, iy, f)
			var z := lerpf(oz, iz, f)
			var w: float = maxf(float(thks[c]), 0.0016)
			vp[c] = Vector3(w, y, z)
			vn[c] = Vector3(-w, y, z)
			vu[c] = Vector2(t, float(c) / float(cols_n - 1))
			vc[c] = Color(1.0, 1.0, 1.0, 0.62)
		pos_p.append(vp)
		pos_n.append(vn)
		uv_grid.append(vu)
		col_grid.append(vc)

	for r in rows - 1:
		for c in cols_n - 1:
			_quad_uv(st, pos_p[r][c], col_grid[r][c], uv_grid[r][c],
				pos_p[r + 1][c], col_grid[r + 1][c], uv_grid[r + 1][c],
				pos_p[r + 1][c + 1], col_grid[r + 1][c + 1], uv_grid[r + 1][c + 1],
				pos_p[r][c + 1], col_grid[r][c + 1], uv_grid[r][c + 1])
			_quad_uv(st, pos_n[r][c], col_grid[r][c], uv_grid[r][c],
				pos_n[r][c + 1], col_grid[r][c + 1], uv_grid[r][c + 1],
				pos_n[r + 1][c + 1], col_grid[r + 1][c + 1], uv_grid[r + 1][c + 1],
				pos_n[r + 1][c], col_grid[r + 1][c], uv_grid[r + 1][c])

	for r in rows - 1:
		_quad_uv(st, pos_p[r][0], col_grid[r][0], uv_grid[r][0],
			pos_n[r][0], col_grid[r][0], uv_grid[r][0],
			pos_n[r + 1][0], col_grid[r + 1][0], uv_grid[r + 1][0],
			pos_p[r + 1][0], col_grid[r + 1][0], uv_grid[r + 1][0])
		var lc := cols_n - 1
		_quad_uv(st, pos_p[r][lc], col_grid[r][lc], uv_grid[r][lc],
			pos_p[r + 1][lc], col_grid[r + 1][lc], uv_grid[r + 1][lc],
			pos_n[r + 1][lc], col_grid[r + 1][lc], uv_grid[r + 1][lc],
			pos_n[r][lc], col_grid[r][lc], uv_grid[r][lc])

	st.index()
	st.generate_normals()
	return st.commit()


## Continuous undulating fire-sheet wrapping the curved blade + swept flame licks (cohesive fire, no isolated spikes).
static func _build_scythe_blade_flames() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	# 1. Continuous jagged flame curtain sweeping along the upper blade spine & molten edge!
	var steps := 22
	var base_p := PackedVector3Array()
	var mid_p := PackedVector3Array()
	var tip_p := PackedVector3Array()
	var base_n := PackedVector3Array()
	var mid_n := PackedVector3Array()
	var tip_n := PackedVector3Array()
	var c_base: Array[Color] = []
	var c_mid: Array[Color] = []
	var c_tip: Array[Color] = []

	for i in steps + 1:
		var u := float(i) / float(steps)
		var t := lerpf(0.05, 0.98, u)
		var p := _blade_profile_point(t)
		var oy: float = float(p[0])
		var oz: float = float(p[1])
		var iy: float = float(p[2])
		var iz: float = float(p[3])
		var hx: float = float(p[4])

		# Flame curtain starts inside the blade cheek and leaps upward/outward in jagged roaring waves.
		var wave := 0.55 + 0.45 * absf(sin(u * PI * 5.5 + 0.4))
		var taper := sin(u * PI) * 0.65 + 0.35
		var fh := lerpf(0.18, 0.11, u) * wave * taper
		var sweep_z := lerpf(0.05, 0.12, u) * wave
		var ry := lerpf(oy, iy, 0.30)
		var rz := lerpf(oz, iz, 0.30)
		var w0 := hx + 0.008
		var w1 := hx * 0.72 + 0.005

		base_p.append(Vector3( w0, ry, rz))
		base_n.append(Vector3(-w0, ry, rz))
		mid_p.append(Vector3( w1, ry + fh * 0.48, rz + sweep_z * 0.35))
		mid_n.append(Vector3(-w1, ry + fh * 0.48, rz + sweep_z * 0.35))
		tip_p.append(Vector3( 0.002, ry + fh, rz + sweep_z))
		tip_n.append(Vector3(-0.002, ry + fh, rz + sweep_z))

		var ph := fmod(u * 1.7, 1.0)
		c_base.append(Color(0.02, ph, 1.0, 0.65))
		c_mid.append(Color(0.45, ph, 1.0, 0.72))
		c_tip.append(Color(1.00, ph, 1.0, 0.78))

	for i in steps:
		_quad_c(st, base_p[i], c_base[i], base_p[i + 1], c_base[i + 1], mid_p[i + 1], c_mid[i + 1], mid_p[i], c_mid[i])
		_quad_c(st, mid_p[i], c_mid[i], mid_p[i + 1], c_mid[i + 1], tip_p[i + 1], c_tip[i + 1], tip_p[i], c_tip[i])
		_quad_c(st, base_n[i], c_base[i], mid_n[i], c_mid[i], mid_n[i + 1], c_mid[i + 1], base_n[i + 1], c_base[i + 1])
		_quad_c(st, mid_n[i], c_mid[i], tip_n[i], c_tip[i], tip_n[i + 1], c_tip[i + 1], mid_n[i + 1], c_mid[i + 1])

	# 2. Inner molten-edge licking flame shroud (5 swept overlapping flames hugging the cutting curve).
	for k in 5:
		var t := lerpf(0.14, 0.88, float(k) / 4.0)
		var p := _blade_profile_point(t)
		var iy: float = float(p[2])
		var iz: float = float(p[3])
		var sx := 0.014 if (k % 2 == 0) else -0.014
		var fh := lerpf(0.15, 0.09, float(k) / 4.0)
		var pts := PackedVector3Array([
			Vector3(sx * 0.4, iy, iz),
			Vector3(sx, iy + fh * 0.40, iz + 0.04),
			Vector3(sx * 0.5, iy + fh * 0.85, iz + 0.09),
			Vector3(0.0, iy + fh * 1.15, iz + 0.13),
		])
		var rads := PackedFloat32Array([0.028, 0.026, 0.016, 0.004])
		add_flame_tongue(st, pts, rads, float(k) * 0.21, 5, Vector2(0.55, 1.20), 0.72, 0.05)

	st.index()
	st.generate_normals()
	return st.commit()


## Tiny 3D diamond spark particles (no flat billboard squares or black sorting boxes!).
static func _build_blade_embers() -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.name = "BladeEmbers"
	particles.position = Vector3(0.0, 0.74, -0.48)
	particles.amount = 14
	particles.lifetime = 0.48
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(0.04, 0.18, 0.34)
	particles.direction = Vector3(0.0, 1.0, 0.2)
	particles.spread = 32.0
	particles.initial_velocity_min = 0.45
	particles.initial_velocity_max = 1.15
	particles.gravity = Vector3(0.0, 1.1, 0.0)
	particles.scale_amount_min = 0.45
	particles.scale_amount_max = 0.95
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var spark_mesh := ToonSculpt.cached("fismo_ember_diamond", func() -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var top := Vector3(0.0, 0.015, 0.0)
		var bot := Vector3(0.0, -0.015, 0.0)
		var r := 0.0075
		var ring := [Vector3(r, 0, 0), Vector3(0, 0, r), Vector3(-r, 0, 0), Vector3(0, 0, -r)]
		for i in 4:
			var ni := (i + 1) % 4
			st.add_vertex(top); st.add_vertex(ring[i]); st.add_vertex(ring[ni])
			st.add_vertex(bot); st.add_vertex(ring[ni]); st.add_vertex(ring[i])
		st.index()
		st.generate_normals()
		return st.commit()
	)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.vertex_color_use_as_albedo = true
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	spark_mesh.surface_set_material(0, pmat)
	particles.mesh = spark_mesh

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.50, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.94, 0.42, 1.0),
		Color(1.0, 0.46, 0.08, 1.0),
		Color(0.85, 0.14, 0.04, 1.0),
	])
	particles.color_ramp = grad
	return particles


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


static func _tri_c(st: SurfaceTool, a: Vector3, ca: Color, b: Vector3, cb: Color, c: Vector3, cc: Color) -> void:
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cc)
	st.add_vertex(c)


static func _quad_c(
	st: SurfaceTool,
	a: Vector3, ca: Color, b: Vector3, cb: Color,
	c: Vector3, cc: Color, d: Vector3, cd: Color
) -> void:
	_tri_c(st, a, ca, b, cb, c, cc)
	_tri_c(st, a, ca, c, cc, d, cd)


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
