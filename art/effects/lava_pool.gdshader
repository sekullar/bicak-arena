shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 yellow_color : source_color = vec4(1.0, 0.92, 0.24, 1.0);
uniform vec4 orange_color : source_color = vec4(1.0, 0.48, 0.07, 1.0);
uniform vec4 red_color : source_color = vec4(0.86, 0.14, 0.05, 1.0);
uniform vec4 crust_color : source_color = vec4(0.16, 0.13, 0.15, 1.0);
uniform vec4 ink_color : source_color = vec4(0.06, 0.05, 0.09, 1.0);
uniform float seed = 0.0;
uniform float cool_progress : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_mul : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float r = length(p);
	float a = atan(p.y, p.x);

	// Organic irregular puddle edge filling radius <= 1.0.
	float lobe = 0.85
		+ 0.08 * sin(a * 3.0 + seed)
		+ 0.048 * cos(a * 5.0 - seed * 1.37)
		+ 0.022 * sin(a * 7.0 + seed * 2.13);
	// Shrink puddle smoothly as it cools at the end.
	float max_r = lobe * mix(1.0, 0.28, cool_progress);
	if (r > max_r) {
		discard;
	}

	float nr = r / max(max_r, 0.001);

	// Animated toon lava convection waves and bubbling heat cells.
	float t = TIME * 1.4;
	float w1 = sin(p.x * 6.5 + cos(p.y * 5.2 + t + seed) * 1.4 + t * 0.8);
	float w2 = cos(p.y * 7.0 - sin(p.x * 6.0 - t * 1.1 + seed * 0.7) * 1.3);
	float swirl = (w1 * 0.55 + w2 * 0.45) * 0.5 + 0.5;

	// Bubbling hotspots popping rhythmically across the molten core.
	float bub = sin(r * 13.0 - t * 3.2 + sin(a * 4.0 + seed) * 2.2) * 0.5 + 0.5;
	float heat = clamp((1.0 - nr * 0.62) * 0.68 + swirl * 0.42 + bub * 0.16 - cool_progress * 0.78, 0.0, 1.0);

	// Dark cooling crust rim encroaches inward as cool_progress rises.
	float crust_edge = mix(0.80, 0.22, cool_progress) + 0.05 * sin(a * 9.0 + seed * 1.5);
	float is_ink = smoothstep(0.93, 0.96, nr);
	float is_crust = smoothstep(crust_edge - 0.03, crust_edge + 0.03, nr);

	// Crisp 3-step cartoon lava palette (red -> orange -> hot yellow).
	vec3 lava = red_color.rgb;
	lava = mix(lava, orange_color.rgb, smoothstep(0.40, 0.44, heat));
	lava = mix(lava, yellow_color.rgb, smoothstep(0.70, 0.74, heat));

	// Thin glowing crack veins inside the cooling crust rim.
	float crust_vein = smoothstep(0.76, 0.84, swirl) * (1.0 - cool_progress * 0.85) * (1.0 - is_ink);
	vec3 crust_col = mix(crust_color.rgb, red_color.rgb * 1.1, crust_vein * 0.65);

	vec3 col = mix(lava, crust_col, is_crust);
	col = mix(col, ink_color.rgb, is_ink);

	float edge_alpha = 1.0 - smoothstep(0.97, 1.0, nr);
	float final_alpha = edge_alpha * alpha_mul;
	if (final_alpha < 0.02) {
		discard;
	}
	ALBEDO = col;
	ALPHA = clamp(final_alpha, 0.0, 1.0);
}
