shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// Streaming shadow / light shell for Morvi: feather-like strands flowing along V, glowing rim.
// UV.x runs around (or across a ribbon), UV.y runs from bottom (0) to top (1).

uniform vec4 body_color : source_color = vec4(0.10, 0.03, 0.18, 1.0);
uniform vec4 glow_color : source_color = vec4(0.86, 0.34, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.90, 1.0, 1.0);
uniform float strands = 7.0;
uniform float flow_speed = 1.6;
uniform float flow_dir = 1.0;
uniform float opacity : hint_range(0.0, 1.0) = 0.7;
uniform float rim_power = 1.8;
uniform float rim_gain : hint_range(0.0, 2.0) = 0.9;
uniform float bottom_fade : hint_range(0.0, 1.0) = 0.12;
uniform float top_fade : hint_range(0.0, 1.0) = 0.3;
uniform float side_fade : hint_range(0.0, 0.5) = 0.0;
uniform float alpha_mul : hint_range(0.0, 1.0) = 1.0;
uniform float cam_fade_near = 0.0;
uniform float cam_fade_far = 0.0;
uniform float cam_fade_min : hint_range(0.0, 1.0) = 0.1;

varying vec3 v_view_pos;

void vertex() {
	v_view_pos = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float u = UV.x;
	float v = clamp(UV.y, 0.0, 1.0);

	float wave = sin(v * 6.0 - TIME * flow_speed * 3.0 * flow_dir + u * 6.2831) * 0.9;
	float strand = smoothstep(0.35, 0.92, sin(u * 6.2831 * strands + wave + v * 3.0));
	float fine = step(0.72, sin(u * 6.2831 * strands * 2.0 - v * 11.0 + TIME * flow_speed * flow_dir * 2.0));

	float fres = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float rim = pow(clamp(fres, 0.0, 1.0), rim_power) * rim_gain;

	vec3 col = mix(body_color.rgb, glow_color.rgb, clamp(strand * 0.55 + rim, 0.0, 1.0));
	col = mix(col, core_color.rgb, clamp(fine * strand * 0.5 + rim * rim * 0.5, 0.0, 1.0));

	float env = smoothstep(0.0, max(bottom_fade, 0.001), v) * (1.0 - smoothstep(1.0 - top_fade, 1.0, v));
	if (side_fade > 0.001) {
		env *= smoothstep(0.0, side_fade, u) * (1.0 - smoothstep(1.0 - side_fade, 1.0, u));
	}
	float a = opacity * (0.55 + 0.45 * strand + rim * 0.6) * env * alpha_mul;

	if (cam_fade_far > cam_fade_near + 0.01) {
		a *= mix(cam_fade_min, 1.0, smoothstep(cam_fade_near, cam_fade_far, length(v_view_pos)));
	}
	if (a < 0.015) {
		discard;
	}
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}
