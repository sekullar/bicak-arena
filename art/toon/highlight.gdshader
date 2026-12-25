shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_back, shadows_disabled, ambient_light_disabled;

uniform vec4 highlight_color : source_color = vec4(1.0, 0.1, 0.14, 1.0);

void fragment() {
	ALBEDO = highlight_color.rgb;
}
