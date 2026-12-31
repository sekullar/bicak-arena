shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// The floor gives way: a black wet hole with fingers that feel outwards. `open` runs from 0 to 1.

uniform float open : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D blot : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float turn = atan(p.y, p.x);
	float arms = texture(blot, vec2(turn / 6.2832 * 3.0, 0.3 + TIME * 0.03)).r;
	float rag = texture(blot, UV * 1.7 + TIME * 0.02).r;
	float reach = open * (0.38 + 0.62 * pow(arms, 1.6)) + (rag - 0.5) * 0.18 * open;
	float edge = reach - r;
	float hole = smoothstep(0.0, 0.03, edge);
	ALBEDO = vec3(0.004, 0.003, 0.004);
	EMISSION = vec3(0.32, 0.015, 0.01) * smoothstep(0.0, 0.02, edge) * smoothstep(0.10, 0.02, edge);
	NORMAL_MAP = vec3(texture(blot, UV * 3.0 + TIME * 0.05).r, texture(blot, UV * 3.0 - TIME * 0.04).r, 1.0);
	ROUGHNESS = 0.08;
	ALPHA = hole * 0.98;
}
