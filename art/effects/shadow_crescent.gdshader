shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 main_color : source_color = vec4(0.72, 0.42, 0.98, 1.0);
uniform vec4 core_color : source_color = vec4(0.99, 0.94, 1.0, 1.0);
uniform vec4 accent_color : source_color = vec4(1.0, 0.56, 0.16, 1.0);
uniform vec4 ink_color : source_color = vec4(0.08, 0.05, 0.14, 1.0);
uniform float sweep : hint_range(0.0, 1.6) = 0.85;
uniform float alpha_mul : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float r_outer = length(p);
	// Offset inner circle carves a bold anime crescent blade.
	float r_inner = length(p - vec2(0.0, -0.32));

	// Positive signed distance inside the crescent silhouette.
	float d_out = 0.95 - r_outer;
	float d_in = r_inner - 0.78;
	float d_shape = min(d_out, d_in);
	float arc_clip = smoothstep(-0.36, -0.02, p.y);

	float mask = smoothstep(-0.015, 0.015, d_shape) * arc_clip;
	if (mask < 0.02) {
		discard;
	}

	// Sweep along the crescent from left (-1) to right (+1).
	float u_arc = clamp(atan(p.x, p.y + 0.15) / 1.55 * 0.5 + 0.5, 0.0, 1.0);
	float head_mask = 1.0 - smoothstep(sweep - 0.14, sweep + 0.05, u_arc);
	float tail_mask = smoothstep(sweep - 1.05, sweep - 0.28, u_arc);
	float sweep_mask = head_mask * tail_mask;
	if (sweep_mask < 0.02) {
		discard;
	}

	// Crisp dark ink border -> vibrant violet body -> white-hot cutting ridge -> orange glint.
	float body_mask = smoothstep(0.032, 0.052, d_shape);
	float edge_core = (1.0 - smoothstep(0.06, 0.13, d_out)) * body_mask;
	float streak = step(0.18, sin(u_arc * 24.0 + r_outer * 16.0));

	vec3 col = mix(ink_color.rgb, main_color.rgb, body_mask);
	col = mix(col, accent_color.rgb, body_mask * streak * 0.30);
	col = mix(col, core_color.rgb, clamp(edge_core * 0.95, 0.0, 1.0));

	float alpha = mask * sweep_mask * 0.96 * alpha_mul;
	if (alpha < 0.02) {
		discard;
	}
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
