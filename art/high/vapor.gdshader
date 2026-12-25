shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix;
// Smoke or fire for bodies that the cartoon look draws as solid balls and tongues.
#include "res://art/high/fx.gdshaderinc"

uniform vec4 albedo_color : source_color = vec4(1.0);
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
// 0 is smoke, more is fire.
uniform float fire = 0.0;

varying vec3 v_world;
varying float v_up;

void vertex() {
	VERTEX *= 1.5;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}

void fragment() {
	float cloud = fx_cloud(v_world * 2.4 + vec3(0.0, -TIME * (0.6 + fire * 0.8), 0.0));
	float body = smoothstep(0.1, 0.9, dot(normalize(NORMAL), normalize(VIEW)));
	float alpha = body * smoothstep(0.25, 0.70, cloud) * COLOR.a;
	alpha *= fx_soft(SCREEN_UV, INV_PROJECTION_MATRIX, VERTEX.z, 0.7) * smoothstep(0.5, 2.0, length(VERTEX));
	vec3 smoke = albedo_color.rgb * 0.62 * mix(0.55, 1.25, clamp(v_up * 0.4 + 0.2 + cloud * 0.5, 0.0, 1.0));
	vec3 flame = mix(albedo_color.rgb * vec3(1.0, 0.45, 0.25), albedo_color.rgb * vec3(1.3, 1.15, 0.9), cloud * body) * fire;
	ALBEDO = fire > 0.0 ? flame : smoke;
	ALPHA = clamp(alpha * (fire > 0.0 ? 1.0 : 0.8), 0.0, 1.0);
}
