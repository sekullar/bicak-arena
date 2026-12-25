shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
// Image of a body that a very fast movement leaves behind.

uniform vec4 tint : source_color = vec4(0.5, 0.8, 1.0, 1.0);
uniform float left = 1.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	ALBEDO = tint.rgb * (0.18 + rim * 1.9) * left;
	ALPHA = clamp((0.12 + rim) * left, 0.0, 1.0);
}
