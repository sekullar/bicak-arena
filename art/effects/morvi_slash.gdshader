shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// Morvi dagger cut: sharp feathered crescent with a white-hot upper edge and a dark ink border.
// UV x runs along the blade, `sweep` draws it on and `tail` trims the start away.

uniform vec4 main_color : source_color = vec4(0.52, 0.16, 0.92, 1.0);
uniform vec4 edge_color : source_color = vec4(0.96, 0.34, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.90, 1.0, 1.0);
uniform vec4 ink_color : source_color = vec4(0.07, 0.02, 0.13, 1.0);
uniform float sweep : hint_range(0.0, 1.6) = 1.2;
uniform float tail : hint_range(0.0, 1.6) = 0.0;
uniform float arch : hint_range(0.1, 0.9) = 0.5;
uniform float thickness : hint_range(0.1, 0.8) = 0.34;
uniform float alpha_mul : hint_range(0.0, 1.0) = 1.0;
uniform float cam_fade_near = 0.0;
uniform float cam_fade_far = 0.0;

varying vec3 v_view_pos;

void vertex() {
	v_view_pos = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float s = max(1.0 - p.x * p.x, 0.0);
	float y = p.y + arch * 0.55;

	float y_top = arch * pow(s, 0.9);
	float width = thickness * pow(s, 0.8);
	// Feather-like notches along the lower edge.
	float notch = (abs(fract(p.x * 6.5 + 0.2) - 0.5) * 2.0 - 0.5) * 0.045 * smoothstep(0.1, 0.5, s);
	float y_bot = y_top - width + notch;

	float d_top = y_top - y;
	float d_bot = y - y_bot;
	float d = min(d_top, d_bot);
	float mask = smoothstep(0.0, 0.02, d);
	if (mask < 0.02) {
		discard;
	}

	float u = p.x * 0.5 + 0.5;
	float head = 1.0 - smoothstep(sweep - 0.10, sweep, u);
	float trim = smoothstep(tail, tail + 0.16, u);
	float vis = head * trim;
	if (vis < 0.02) {
		discard;
	}

	float body = smoothstep(0.03, 0.055, d);
	float edge = (1.0 - smoothstep(0.03, 0.10, d_top)) * body;
	float hot = exp(-max(sweep - u, 0.0) * 7.0);
	float rows = step(0.86, sin(y * 46.0 + p.x * 9.0)) * 0.22;

	vec3 col = mix(ink_color.rgb, main_color.rgb, body);
	col = mix(col, edge_color.rgb, clamp((1.0 - d_top / max(width, 0.02)) * 0.8, 0.0, 1.0) * body);
	col -= vec3(rows) * body;
	col = mix(col, core_color.rgb, clamp(edge * 0.95 + hot * 0.35 * body, 0.0, 1.0));

	float cam_mul = 1.0;
	if (cam_fade_far > cam_fade_near + 0.01) {
		cam_mul = smoothstep(cam_fade_near, cam_fade_far, length(v_view_pos));
	}
	ALBEDO = col;
	ALPHA = clamp(mask * vis * 0.97 * alpha_mul * cam_mul, 0.0, 1.0);
}
