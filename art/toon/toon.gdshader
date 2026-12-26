shader_type spatial;
render_mode cull_back;

uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 shadow_tint : source_color = vec4(0.42, 0.37, 0.62, 1.0);
uniform float shadow_strength : hint_range(0.0, 1.0) = 0.54;
uniform float shadow_lift : hint_range(0.0, 0.8) = 0.24;
uniform float mid_threshold : hint_range(-1.0, 1.0) = 0.04;
uniform float high_threshold : hint_range(-1.0, 1.0) = 0.56;
uniform float band_smoothness : hint_range(0.001, 0.2) = 0.022;
uniform float specular_size : hint_range(0.0, 0.5) = 0.0;
uniform float specular_strength : hint_range(0.0, 2.0) = 0.85;
uniform float metal_sheen : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rim_color : source_color = vec4(1.0, 0.98, 0.94, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.24;
uniform float rim_threshold : hint_range(0.0, 1.0) = 0.64;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy : hint_range(0.0, 8.0) = 0.0;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

uniform float gradient_strength : hint_range(0.0, 0.8) = 0.18;
uniform float gradient_min_y = -0.45;
uniform float gradient_max_y = 0.55;
uniform vec4 gradient_bottom_tint : source_color = vec4(0.76, 0.74, 0.86, 1.0);
uniform vec4 gradient_top_tint : source_color = vec4(1.08, 1.05, 1.00, 1.0);
uniform float cavity_strength : hint_range(0.0, 1.0) = 1.0;

uniform int pattern_mode : hint_range(0, 2) = 0;
uniform float pattern_strength : hint_range(0.0, 0.7) = 0.0;
uniform float pattern_scale : hint_range(1.0, 60.0) = 18.0;
uniform vec4 pattern_color : source_color = vec4(0.28, 0.14, 0.07, 1.0);

varying vec3 v_local_pos;
varying vec3 v_world_normal;
varying float v_cavity;

// Edge of the slabs on floors and walls in metres, 0 for none; see surface.gdshader.
uniform float slab_size = 0.0;
varying vec3 v_slab_pos;
varying vec3 v_slab_normal;

void vertex() {
	v_slab_pos = VERTEX;
	v_slab_normal = NORMAL;
	// Merged meshes keep the position within the original part, see MeshMerger.
	v_local_pos = CUSTOM0.w > 0.5 ? CUSTOM0.xyz : VERTEX;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_cavity = clamp(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114)), 0.2, 1.2);
}

void fragment() {
	vec3 base_col = albedo_color.rgb;

	// Vertex color tint and baked cavity AO (defaults to white when absent).
	base_col *= mix(vec3(1.0), COLOR.rgb, cavity_strength);

	// Soft vertical gradient in object space so large surfaces never look flat.
	float grad_span = max(gradient_max_y - gradient_min_y, 0.01);
	float grad_t = clamp((v_local_pos.y - gradient_min_y) / grad_span, 0.0, 1.0);
	vec3 grad_mul = mix(gradient_bottom_tint.rgb, gradient_top_tint.rgb, smoothstep(0.0, 1.0, grad_t));
	base_col *= mix(vec3(1.0), grad_mul, gradient_strength);

	// Procedural wood grain (mode 1) or hammered forged metal patina (mode 2).
	if (pattern_mode == 1 && pattern_strength > 0.001) {
		vec3 p = v_local_pos;
		float warp = sin(p.y * 4.5 + p.x * 16.0) * 0.016 + cos(p.y * 9.5 - p.z * 18.0) * 0.009;
		float rings = sin(length(vec2(p.x + warp, p.z - warp * 0.7)) * pattern_scale * 6.28318 + sin(p.y * 3.2 + p.x * 10.0) * 2.4);
		float fibers = sin(p.x * 58.0 + p.z * 54.0 + sin(p.y * 5.5) * 2.0);
		float grain_raw = smoothstep(-0.25, 0.50, rings * 0.60 + fibers * 0.40);
		float grain = mix(grain_raw, step(0.46, grain_raw), 0.52);
		base_col = mix(base_col, mix(base_col, pattern_color.rgb, 0.78), grain * pattern_strength);
	} else if (pattern_mode == 2 && pattern_strength > 0.001) {
		vec3 p = v_local_pos * pattern_scale;
		float f1 = sin(p.x * 3.1 + sin(p.y * 2.7)) * cos(p.z * 3.3 + cos(p.x * 2.4));
		float f2 = sin(p.y * 5.7 - p.z * 4.1) * cos(p.x * 4.9 + p.y * 3.2);
		float dapple = smoothstep(-0.25, 0.65, f1 * 0.6 + f2 * 0.4);
		base_col *= mix(1.0 - pattern_strength * 0.28, 1.0 + pattern_strength * 0.18, dapple);
	}

	// Drawn joints between the slabs: without them nobody could tell speed and distance on the plain floors.
	if (slab_size > 0.0) {
		vec3 side = abs(v_slab_normal);
		vec2 plane = side.y > 0.6 ? v_slab_pos.xz : (side.x > side.z ? v_slab_pos.zy : v_slab_pos.xy);
		vec2 cell = plane / slab_size;
		cell.x += 0.5 * step(1.0, mod(cell.y, 2.0));
		vec2 inside = min(fract(cell), 1.0 - fract(cell)) * slab_size;
		float gap = min(inside.x, inside.y);
		vec2 wide = fwidth(plane);
		float soft = max(wide.x, wide.y);
		float joint = (1.0 - smoothstep(0.014, 0.014 + soft, gap)) * (1.0 - smoothstep(0.05, 0.30, soft));
		float chance = fract(sin(dot(floor(cell), vec2(12.9898, 78.233))) * 43758.5453);
		base_col *= mix(0.93, 1.03, chance) * (1.0 - joint * 0.30);
	}

	ALBEDO = mix(base_col, vec3(1.0), flash_amount);
	EMISSION = emission_color.rgb * emission_energy + vec3(flash_amount * 1.15);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}

void light() {
	// Cavity bias makes recessed creases drop into shadow slightly earlier.
	float cavity_bias = (v_cavity - 0.92) * 0.28;
	float ndl = dot(NORMAL, LIGHT) * ATTENUATION + cavity_bias;
	float mid_band = smoothstep(mid_threshold - band_smoothness, mid_threshold + band_smoothness, ndl);
	float high_band = smoothstep(high_threshold - band_smoothness, high_threshold + band_smoothness, ndl);

	// Keep shadows coloured and readable even on dark leather/iron.
	float lum = dot(ALBEDO, vec3(0.299, 0.587, 0.114));
	vec3 cool_shadow = ALBEDO * shadow_tint.rgb;
	vec3 hue_lift = mix(shadow_tint.rgb, normalize(ALBEDO + vec3(0.05)) * 0.45 + shadow_tint.rgb * 0.55, 0.45);
	vec3 shadow_floor = hue_lift * (shadow_lift * smoothstep(0.36, 0.0, lum));
	float sky_hemi = clamp(v_world_normal.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 hemi_bounce = mix(vec3(0.14, 0.09, 0.16), vec3(0.10, 0.15, 0.22), sky_hemi) * (0.42 + lum * 0.45);

	vec3 shadow_col = mix(ALBEDO, cool_shadow, shadow_strength) + shadow_floor + hemi_bounce * 0.52;
	vec3 mid_col = ALBEDO * 0.99 + shadow_floor * 0.35 + hemi_bounce * 0.16;
	vec3 high_col = ALBEDO * vec3(1.16, 1.14, 1.09) + vec3(0.035, 0.032, 0.025);

	vec3 lit = mix(shadow_col, mid_col, mid_band);
	lit = mix(lit, high_col, high_band);

	// Crisp directional rim light biased upward/lit so silhouettes pop cleanly.
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float up_bias = mix(0.55, 1.0, sky_hemi);
	float rim_factor = (1.0 - ndv) * mix(0.38, 1.0, mid_band) * up_bias;
	float rim = smoothstep(rim_threshold, rim_threshold + 0.055, rim_factor) * rim_strength;

	DIFFUSE_LIGHT += (lit + rim_color.rgb * rim) * LIGHT_COLOR / PI;

	// Crisp stylized metal specular + horizon reflection sheen band.
	if (specular_size > 0.001) {
		vec3 half_vec = normalize(VIEW + LIGHT);
		float ndh = max(dot(NORMAL, half_vec), 0.0);
		float tight_size = mix(specular_size, specular_size * 0.44, metal_sheen);
		float spec = smoothstep(1.0 - tight_size, 1.0 - tight_size + 0.010, ndh) * mid_band;
		vec3 spec_tint = mix(vec3(1.0, 0.99, 0.95), ALBEDO * 1.45 + vec3(0.38), metal_sheen * 0.45);

		float sheen_band = 0.0;
		if (metal_sheen > 0.01) {
			vec3 refl = reflect(-VIEW, NORMAL);
			float horizon = smoothstep(0.16, 0.20, refl.y) * (1.0 - smoothstep(0.38, 0.43, refl.y));
			float fresnel_m = smoothstep(0.25, 0.85, 1.0 - ndv);
			sheen_band = horizon * (0.34 + 0.38 * fresnel_m) * mix(0.48, 1.0, mid_band) * metal_sheen;
		}
		SPECULAR_LIGHT += spec_tint * (spec * specular_strength + sheen_band * 0.62) * LIGHT_COLOR / PI;
	}
}
