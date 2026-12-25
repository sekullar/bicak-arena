shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Pressure wave that bends the picture behind it.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 tint : source_color = vec4(1.0);
uniform float age : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= size;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ring = smoothstep(0.22, 0.0, abs(r - mix(0.15, 0.78, sqrt(age)))) * (1.0 - age);
	vec2 push = p / max(r, 0.001) * ring * 0.045 * vec2(-1.0, 1.0);
	vec3 behind = textureLod(screen, clamp(SCREEN_UV + push, 0.001, 0.999), 0.0).rgb;
	ALBEDO = behind * (1.0 + ring * 0.25) + tint.rgb * ring * ring * 0.18;
	ALPHA = smoothstep(0.0, 0.15, ring) * smoothstep(1.0, 0.92, r);
}
