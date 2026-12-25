shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 main_color : source_color = vec4(0.24, 0.94, 0.88, 1.0);
uniform vec4 core_color : source_color = vec4(0.96, 1.0, 0.99, 1.0);
uniform vec4 ink_color : source_color = vec4(0.08, 0.07, 0.14, 1.0);
uniform float ring_thickness : hint_range(0.03, 0.45) = 0.18;
uniform float ring_radius : hint_range(0.05, 0.95) = 0.78;
uniform float ink_width : hint_range(0.0, 0.08) = 0.035;
uniform float streak_count = 10.0;
uniform float streak_amp : hint_range(0.0, 0.35) = 0.08;
uniform float spin_speed = 2.0;
uniform float alpha_mul : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float r = length(p);
	if (r > 1.0) {
		discard;
	}

	float a = atan(p.y, p.x);
	float ripple = sin(a * streak_count + TIME * spin_speed) * streak_amp * ring_thickness;
	float dist = abs(r - (ring_radius + ripple));
	float half_w = ring_thickness * 0.5;

	float outer = 1.0 - smoothstep(half_w - 0.015, half_w + 0.015, dist);
	if (outer < 0.02) {
		discard;
	}
	float inner = 1.0 - smoothstep(max(half_w - ink_width, 0.005) - 0.01, max(half_w - ink_width, 0.005) + 0.01, dist);
	float core = 1.0 - smoothstep(half_w * 0.35 - 0.01, half_w * 0.35 + 0.01, dist);

	vec3 col = mix(ink_color.rgb, main_color.rgb, inner);
	col = mix(col, core_color.rgb, core * 0.75);

	ALBEDO = col;
	ALPHA = clamp(outer * alpha_mul, 0.0, 1.0);
}
