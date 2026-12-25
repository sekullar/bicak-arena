shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// One billboard of rolling smoke. COLOR comes from the particle, INSTANCE_CUSTOM.y is its age.
#include "res://art/high/fx.gdshaderinc"

uniform vec4 heat : source_color = vec4(0.0, 0.0, 0.0, 1.0);
varying float v_age;
varying float v_seed;

void vertex() {
	v_age = INSTANCE_CUSTOM.y;
	v_seed = float(INSTANCE_ID) * 7.31;
	float size = length(MODEL_MATRIX[0].xyz);
	float turn = v_seed + v_age * 0.7;
	mat4 to_camera = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	vec2 corner = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy * size;
	MODELVIEW_MATRIX = VIEW_MATRIX * to_camera;
	VERTEX = vec3(corner, 0.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float cloud = fx_cloud(vec3(UV * 3.4 + v_seed, v_age * 1.6 + v_seed));
	float edge = 1.0 - smoothstep(0.25, 1.0, length(p) + (0.5 - cloud) * 0.9);
	float alpha = COLOR.a * edge;
	alpha *= fx_soft(SCREEN_UV, INV_PROJECTION_MATRIX, VERTEX.z, 0.9) * smoothstep(0.7, 2.6, -VERTEX.z);
	// Lit from above, glowing inside while it is young.
	float light = mix(0.55, 1.2, clamp((-p.y) * 0.45 + 0.5 + (cloud - 0.5), 0.0, 1.0));
	ALBEDO = COLOR.rgb * light + heat.rgb * 5.0 * pow(1.0 - v_age, 5.0) * smoothstep(0.45, 0.75, cloud);
	ALPHA = clamp(alpha, 0.0, 1.0);
}
