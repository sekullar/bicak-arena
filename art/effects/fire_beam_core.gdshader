shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 core_color : source_color = vec4(1.0, 0.98, 0.82, 1.0);
uniform vec4 yellow_color : source_color = vec4(1.0, 0.88, 0.24, 1.0);
uniform vec4 orange_color : source_color = vec4(1.0, 0.45, 0.06, 1.0);
uniform vec4 red_color : source_color = vec4(0.84, 0.12, 0.05, 1.0);
uniform vec4 ink_color : source_color = vec4(0.08, 0.05, 0.10, 1.0);

uniform float beam_length = 12.0;
uniform float near_clear_dist = 2.5;
uniform float near_radius_min : hint_range(0.08, 1.0) = 0.18;
uniform float near_alpha_min : hint_range(0.01, 1.0) = 0.06;
uniform float cam_fade_min : hint_range(0.0, 1.0) = 0.22;
uniform float is_outer_spiral : hint_range(0.0, 1.0) = 0.0;
uniform float band_count = 3.0;
uniform float spiral_density = 0.42;
uniform float scroll_speed = 9.5;
uniform float pulse_amp = 0.07;
uniform float alpha_mul : hint_range(0.0, 1.0) = 1.0;

varying float v_dist;
varying float v_cam_dist;

void vertex() {
	float dist = UV.y * beam_length;
	float near_t = smoothstep(0.0, max(near_clear_dist, 0.01), dist);
	float r_taper = mix(near_radius_min, 1.0, near_t);

	// Roaring anime energy surge ripples rushing away from the hands.
	float surge = 1.0 + sin(dist * 2.6 - TIME * 26.0 + UV.x * 6.2831853 * is_outer_spiral) * pulse_amp * near_t;
	VERTEX.xy *= r_taper * surge;
	v_dist = dist;
	v_cam_dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	float near_t = smoothstep(0.0, max(near_clear_dist, 0.01), v_dist);
	float near_alpha = mix(near_alpha_min, 1.0, pow(near_t, 1.5));
	// Extra near-camera thinning so the shooter looking 0.4m above the start has unobstructed aim!
	float cam_fade = mix(cam_fade_min, 1.0, smoothstep(0.5, 3.0, v_cam_dist));
	float end_fade = smoothstep(0.0, 0.03, UV.y) * smoothstep(1.0, 0.97, UV.y);

	float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));

	vec3 col;
	float alpha;

	if (is_outer_spiral < 0.5) {
		// Hide inside backface of core tube so looking straight down the beam never shows dark interior walls.
		if (!FRONT_FACING) {
			discard;
		}
		// Thick roaring anime core: white-yellow center -> orange rim -> crisp dark ink silhouette.
		float streak = sin(UV.x * 25.1327 + sin(v_dist * 1.4 - TIME * 24.0) * 1.8) * 0.5 + 0.5;
		float hot = clamp(ndv + streak * 0.16, 0.0, 1.0);
		col = ink_color.rgb;
		col = mix(col, orange_color.rgb, smoothstep(0.16, 0.24, ndv));
		col = mix(col, yellow_color.rgb, smoothstep(0.32, 0.42, hot));
		col = mix(col, core_color.rgb, smoothstep(0.58, 0.68, hot));
		alpha = near_alpha * cam_fade * end_fade * 0.94 * alpha_mul;
	} else {
		// Spiralling cel-shaded orange-red flame helix wrapping around the beam.
		float phase = UV.x * band_count - v_dist * spiral_density + TIME * scroll_speed;
		float wave1 = sin(phase * 6.2831853);
		float wave2 = sin((UV.x * (band_count + 2.0) + v_dist * spiral_density * 0.55 + TIME * scroll_speed * 0.7) * 6.2831853);
		float w = wave1 * 0.74 + wave2 * 0.26;

		float mask = smoothstep(0.08, 0.18, w);
		if (mask < 0.02) {
			discard;
		}
		float red_step = smoothstep(0.20, 0.28, w);
		float org_step = smoothstep(0.40, 0.48, w);
		float yel_step = smoothstep(0.68, 0.76, w);

		col = ink_color.rgb;
		col = mix(col, red_color.rgb, red_step);
		col = mix(col, orange_color.rgb, org_step);
		col = mix(col, yellow_color.rgb, yel_step);

		float outer_near = mix(near_alpha_min * 0.45, 1.0, pow(near_t, 1.6));
		alpha = mask * outer_near * cam_fade * end_fade * 0.88 * alpha_mul;
	}

	if (alpha < 0.02) {
		discard;
	}
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
