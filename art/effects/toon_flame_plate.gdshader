shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 yellow_color : source_color = vec4(1.0, 0.94, 0.28, 1.0);
uniform vec4 orange_color : source_color = vec4(1.0, 0.48, 0.06, 1.0);
uniform vec4 red_color : source_color = vec4(0.86, 0.14, 0.05, 1.0);
uniform vec4 soot_color : source_color = vec4(0.08, 0.06, 0.10, 1.0);
uniform float flicker_speed = 9.0;
uniform float sway_amp = 0.055;
uniform float phase_offset = 0.0;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_mul : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	float tip = clamp(UV.y, 0.0, 1.0);
	float sway = sin(tip * 5.2 - TIME * flicker_speed + phase_offset) * sway_amp * tip;
	VERTEX.x += sway;
	VERTEX.z += cos(tip * 4.4 - TIME * flicker_speed * 0.85 + phase_offset) * sway_amp * 0.55 * tip;
}

void fragment() {
	float u = UV.x;
	float v = clamp(UV.y, 0.0, 1.0);
	float cx = abs(u - 0.5) * 2.0;

	// Curved armored flame-plate silhouette: broad rounded shield body topped with 3 flickering flame tongues.
	float body_w = mix(0.90, 0.78, smoothstep(0.0, 0.55, v));
	body_w = mix(body_w, 0.22, smoothstep(0.55, 0.96, v));
	float crest_licks = 0.16 * pow(0.5 + 0.5 * cos((u - 0.5) * 18.8495), 1.4)
		* (0.75 + 0.25 * sin(TIME * flicker_speed + phase_offset + u * 8.0));
	float top_limit = 0.78 + crest_licks * (1.0 - cx * 0.45);
	float bot_limit = 0.06 + cx * cx * 0.08;

	float d_side = body_w - cx;
	float d_top = top_limit - v;
	float d_bot = v - bot_limit;
	float d_plate = min(min(d_side, d_top), d_bot);

	float outer = smoothstep(-0.02, 0.02, d_plate);
	if (outer < 0.02) {
		discard;
	}

	// Crisp dark ink border + stepped yellow -> orange -> red -> black soot tips.
	float inner_ink = smoothstep(0.055, 0.085, d_plate);
	float wave = sin(v * 8.0 - TIME * flicker_speed * 1.15 + u * 6.0 + phase_offset) * 0.11;
	float heat = clamp(1.0 - v * 0.88 - cx * 0.28 + wave, 0.0, 1.0);

	vec3 col = soot_color.rgb;
	col = mix(col, red_color.rgb, inner_ink * smoothstep(0.08, 0.15, heat));
	col = mix(col, orange_color.rgb, inner_ink * smoothstep(0.34, 0.42, heat));
	col = mix(col, yellow_color.rgb, inner_ink * smoothstep(0.64, 0.72, heat));

	// Flash bright white-gold during fire_shield stop() pop.
	col = mix(col, vec3(1.0, 0.98, 0.85), flash_amount);

	float alpha = outer * 0.90 * alpha_mul;
	if (alpha < 0.02) {
		discard;
	}
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
