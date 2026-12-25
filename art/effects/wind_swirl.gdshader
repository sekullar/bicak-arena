shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 bottom_color : source_color = vec4(0.18, 0.90, 0.84, 1.0);
uniform vec4 mid_color : source_color = vec4(0.12, 0.66, 0.76, 1.0);
uniform vec4 top_color : source_color = vec4(0.12, 0.22, 0.36, 1.0);
uniform vec4 highlight_color : source_color = vec4(0.90, 1.00, 0.99, 1.0);
uniform vec4 ink_color : source_color = vec4(0.08, 0.07, 0.14, 1.0);

uniform float scroll_speed = 2.6;
uniform float spin_speed = 1.4;
uniform float swirl_turns = 3.5;
uniform float band_count = 5.0;
uniform float band_fill : hint_range(0.05, 0.95) = 0.56;
uniform float ink_edge : hint_range(0.0, 0.22) = 0.08;
uniform float fresnel_ink : hint_range(0.0, 1.0) = 0.55;
uniform float wobble_amp = 0.06;
uniform float wobble_freq = 4.0;
uniform float opacity : hint_range(0.0, 1.0) = 0.84;
uniform float alpha_mul : hint_range(0.0, 1.0) = 1.0;

uniform float cam_fade_near = 0.0;
uniform float cam_fade_far = 0.0;
uniform float cam_fade_min : hint_range(0.0, 1.0) = 0.12;

varying float v_cam_dist;

void vertex() {
	float h = UV.y;
	float w = sin(h * wobble_freq + TIME * 4.5) * wobble_amp * smoothstep(0.0, 0.35, h);
	float w2 = cos(h * wobble_freq * 0.7 - TIME * 3.7) * wobble_amp * 0.7 * smoothstep(0.0, 0.35, h);
	VERTEX.x += w;
	VERTEX.z += w2;
	v_cam_dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	float v = clamp(UV.y, 0.0, 1.0);
	float u = UV.x;

	// Helical cartoon swirl bands rising and spinning around the funnel.
	float phase = u * band_count + v * swirl_turns * band_count - TIME * scroll_speed;
	float wave = sin(phase * 6.2831853);
	float wave2 = sin((u * (band_count + 2.0) - v * swirl_turns * 2.1 - TIME * (scroll_speed * 0.65 + spin_speed)) * 6.2831853);
	float combined = wave * 0.68 + wave2 * 0.32;

	// Crisp cel-stepped mask with dark ink border along band edges.
	float thresh = mix(0.65, -0.55, band_fill);
	float mask = smoothstep(thresh - 0.06, thresh + 0.06, combined);
	float inner_mask = smoothstep(thresh + ink_edge, thresh + ink_edge + 0.06, combined);
	float highlight_band = smoothstep(thresh + 0.42, thresh + 0.50, combined);

	// Soft vertical fade at bottom and top lips.
	float v_fade = smoothstep(0.0, 0.09, v) * smoothstep(1.0, 0.86, v);

	// 3-stop vertical gradient (base -> mid -> dark crown).
	vec3 grad = mix(bottom_color.rgb, mid_color.rgb, smoothstep(0.05, 0.52, v));
	grad = mix(grad, top_color.rgb, smoothstep(0.48, 0.96, v));
	vec3 col = mix(grad, highlight_color.rgb, highlight_band * 0.58);

	// Stylized ink rim on silhouettes and band borders.
	float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float rim = smoothstep(0.34, 0.14, ndv) * fresnel_ink;
	float ink_factor = clamp((1.0 - inner_mask) * 0.85 + rim, 0.0, 1.0);
	col = mix(col, ink_color.rgb, ink_factor * 0.78);

	// Near-camera thinning so players inside the big tornado can still see clearly.
	float cam_mul = 1.0;
	if (cam_fade_far > cam_fade_near + 0.01) {
		cam_mul = mix(cam_fade_min, 1.0, smoothstep(cam_fade_near, cam_fade_far, v_cam_dist));
	}

	float final_alpha = mask * v_fade * opacity * alpha_mul * cam_mul;
	if (final_alpha < 0.02) {
		discard;
	}
	ALBEDO = col;
	ALPHA = clamp(final_alpha, 0.0, 1.0);
}
