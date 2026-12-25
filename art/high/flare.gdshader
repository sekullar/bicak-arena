shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
// Short flash of light in the air.

uniform vec4 color : source_color = vec4(1.0, 0.7, 0.3, 1.0);
uniform float power = 1.0;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= size;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float rays = pow(0.5 + 0.5 * sin(a * 7.0 + sin(a * 3.0) * 2.0), 6.0) * smoothstep(1.0, 0.0, r);
	float shine = pow(max(0.0, 1.0 - r), 3.0) * 2.2 + rays * 0.35 * (1.0 - r);
	ALBEDO = mix(color.rgb, vec3(1.0), pow(max(0.0, 1.0 - r), 4.0)) * 4.0 * power;
	ALPHA = clamp(shine * power, 0.0, 1.0) * smoothstep(1.0, 0.8, r);
}
