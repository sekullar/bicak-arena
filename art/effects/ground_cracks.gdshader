shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform float spread : hint_range(0.0, 1.0) = 1.0;
uniform float alpha_mul : hint_range(0.0, 1.0) = 1.0;
uniform float glow_strength : hint_range(0.0, 2.0) = 1.1;
uniform float seed = 0.0;
// 1: broken plates with round edges; 0: only the cracks, which run out unevenly.
uniform float rings : hint_range(0.0, 1.0) = 1.0;
uniform vec4 crack_color : source_color = vec4(0.09, 0.07, 0.13, 1.0);
uniform vec4 lava_color : source_color = vec4(1.0, 0.48, 0.12, 1.0);
uniform vec4 scorch_color : source_color = vec4(0.26, 0.18, 0.16, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float r = length(p);
	if (r > spread || r > 1.0) {
		discard;
	}

	float a = atan(p.y, p.x);
	// Uneven spacing, so that it does not look like a star.
	a += 0.24 * sin(a * 2.0 + seed) + 0.15 * sin(a * 3.0 + seed * 1.7) + 0.10 * sin(r * 7.0 + seed);

	// 9 jagged primary radial cracks + 9 secondary branches.
	float jag1 = sin(r * 22.0 + sin(a * 5.0) * 2.0) * 0.075;
	float ray1 = abs(sin((a + jag1) * 4.5));
	float ray2 = abs(sin((a * 9.0 + 0.65 - jag1 * 1.4)));

	float w1 = mix(0.28, 0.085, r);
	float w2 = mix(0.18, 0.055, r) * smoothstep(0.16, 0.38, r);
	float crack1 = 1.0 - smoothstep(w1 * 0.52, w1, ray1);
	float crack2 = (1.0 - smoothstep(w2 * 0.48, w2, ray2)) * smoothstep(0.14, 0.32, r);

	// Concentric shatter ring at ~0.55 and outer rim at ~0.92.
	float ring_jag = sin(a * 11.0) * 0.035 + cos(a * 7.0) * 0.025;
	float ring_mid = 1.0 - smoothstep(0.032, 0.068, abs(r - (0.54 + ring_jag)));
	float ring_out = 1.0 - smoothstep(0.026, 0.060, abs(r - (0.93 + ring_jag * 0.6)));

	float crack_mask = clamp(max(max(crack1, crack2 * 0.85), max(ring_mid * 0.8, ring_out * 0.9) * rings), 0.0, 1.0);
	// Without the rings every crack ends where it likes, and the middle is torn.
	float reach = 0.66 + 0.20 * sin(a * 4.5 + seed * 2.0) + 0.13 * sin(a * 9.0 - seed);
	crack_mask *= mix(1.0 - smoothstep(reach - 0.16, reach, r), 1.0, rings);
	float torn = r * mix(1.0 + 0.45 * sin(a * 9.0 + seed) + 0.25 * sin(a * 5.0 - seed * 3.0), 1.0, rings);
	float center_crater = 1.0 - smoothstep(0.14, 0.28, torn);
	float scorch = (1.0 - smoothstep(0.25, 0.95, r)) * 0.45;
	float edge_fade = 1.0 - smoothstep(max(spread - 0.08, 0.0), spread, r);

	// Bright orange fissure glow inside the deepest crack centers.
	float inner_glow = clamp((1.0 - smoothstep(w1 * 0.16, w1 * 0.42, ray1)) * (1.0 - r * 0.65) + center_crater * 0.65, 0.0, 1.0);

	vec3 col = mix(scorch_color.rgb, crack_color.rgb, clamp(crack_mask + center_crater * 0.8, 0.0, 1.0));
	col = mix(col, lava_color.rgb * glow_strength, inner_glow * 0.85);

	float alpha = max(scorch, max(crack_mask * 0.96, center_crater * 0.92)) * edge_fade * alpha_mul;
	if (alpha < 0.02) {
		discard;
	}
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
