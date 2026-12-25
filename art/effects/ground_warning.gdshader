shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_mul : hint_range(0.0, 1.0) = 1.0;
uniform float pulse_time = 0.0;
uniform vec4 danger_color : source_color = vec4(1.0, 0.24, 0.18, 1.0);
uniform vec4 fill_hot_color : source_color = vec4(1.0, 0.72, 0.16, 1.0);
uniform vec4 ink_color : source_color = vec4(0.07, 0.06, 0.12, 1.0);

void fragment() {
	// UV in [0, 1] -> centered in [-1, 1], exact outer radius = 1.0.
	vec2 p = UV * 2.0 - vec2(1.0);
	float r = length(p);
	if (r > 1.0) {
		discard;
	}

	float angle = atan(p.y, p.x);

	// High-contrast sandwich border (dark ink -> crisp white -> danger red -> dark ink)
	// so the exact radius boundary reads clearly on any floor color.
	float outer_ink = smoothstep(0.935, 0.950, r);
	float white_ring = smoothstep(0.895, 0.910, r) * (1.0 - smoothstep(0.935, 0.948, r));
	float danger_ring = smoothstep(0.835, 0.850, r) * (1.0 - smoothstep(0.895, 0.908, r));
	float inner_ink = smoothstep(0.810, 0.822, r) * (1.0 - smoothstep(0.835, 0.848, r));

	// Rotating caution tick notches inside the danger ring.
	float ticks = step(0.15, sin(angle * 16.0 - pulse_time * 3.2));

	// Expanding inner fill from center (0.0) to inner edge (0.815) as progress goes 0 -> 1.
	float fill_edge = progress * 0.815;
	float in_fill = 1.0 - smoothstep(fill_edge - 0.015, fill_edge + 0.010, r);
	float lead_white = smoothstep(fill_edge - 0.045, fill_edge - 0.025, r) * in_fill;
	float lead_ink = smoothstep(fill_edge - 0.062, fill_edge - 0.048, r) * (1.0 - smoothstep(fill_edge - 0.045, fill_edge - 0.035, r));

	// Subtle dark backdrop inside unfilled zone so fill pops on bright floors too.
	float inside_area = 1.0 - smoothstep(0.805, 0.820, r);

	// Urgency pulse near completion.
	float urgency = smoothstep(0.75, 1.0, progress);
	float flash = 0.5 + 0.5 * sin(pulse_time * 24.0);

	// Compose layers.
	vec3 col = ink_color.rgb;
	float alpha = inside_area * 0.24;

	// Subtle diagonal hazard stripes inside the filled region.
	float stripe = step(0.0, sin((p.x + p.y) * 26.0 - pulse_time * 4.5));
	vec3 fill_col = mix(danger_color.rgb, fill_hot_color.rgb, clamp(progress * 0.55 + stripe * 0.16 + urgency * flash * 0.35, 0.0, 1.0));
	col = mix(col, fill_col, in_fill);
	alpha = max(alpha, in_fill * (0.48 + 0.24 * progress));

	// Crisp leading edge of the expanding fill.
	col = mix(col, ink_color.rgb, lead_ink);
	alpha = max(alpha, lead_ink * 0.90);
	col = mix(col, vec3(1.0, 0.98, 0.92), lead_white);
	alpha = max(alpha, lead_white * 0.95);

	// Center crosshair dot for spatial anchor.
	float center_dot = (1.0 - smoothstep(0.055, 0.070, r));
	float center_ink = (1.0 - smoothstep(0.078, 0.092, r)) * (1.0 - center_dot);
	col = mix(col, ink_color.rgb, center_ink);
	col = mix(col, vec3(1.0, 0.95, 0.85), center_dot);
	alpha = max(alpha, max(center_dot, center_ink) * 0.88);

	// Perimeter contrast rings.
	col = mix(col, ink_color.rgb, inner_ink);
	alpha = max(alpha, inner_ink * 0.95);

	vec3 ring_col = mix(danger_color.rgb, fill_hot_color.rgb, ticks * 0.55 + urgency * flash * 0.4);
	col = mix(col, ring_col, danger_ring);
	alpha = max(alpha, danger_ring * 0.96);

	col = mix(col, vec3(1.0, 0.99, 0.96), white_ring);
	alpha = max(alpha, white_ring * 0.98);

	col = mix(col, ink_color.rgb, outer_ink);
	alpha = max(alpha, outer_ink * 0.98);

	ALBEDO = col;
	ALPHA = clamp(alpha * alpha_mul, 0.0, 1.0);
}
