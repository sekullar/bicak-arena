shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix;
// Smoke instead of the drawn ball of dust_puff.gdshader.
#include "res://art/high/fx.gdshaderinc"

uniform float cam_fade_near = 2.6;
uniform float cam_fade_far = 7.2;
uniform float cam_fade_min : hint_range(0.0, 1.0) = 0.06;
uniform vec4 rim_tint : source_color = vec4(0.35, 0.50, 0.62, 1.0);

varying vec3 v_world;
varying float v_up;

void vertex() {
	VERTEX *= 1.45;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}

void fragment() {
	float cloud = fx_cloud(v_world * 2.6 + vec3(0.0, -TIME * 0.7, 0.0));
	float body = smoothstep(0.15, 0.95, dot(normalize(NORMAL), normalize(VIEW)));
	float alpha = COLOR.a * body * smoothstep(0.22, 0.72, cloud) * 0.8;
	alpha *= mix(cam_fade_min, 1.0, smoothstep(cam_fade_near, max(cam_fade_far, cam_fade_near + 0.01), length(VERTEX)));
	alpha *= fx_soft(SCREEN_UV, INV_PROJECTION_MATRIX, VERTEX.z, 0.6);
	ALBEDO = COLOR.rgb * mix(rim_tint.rgb, vec3(1.15), clamp(v_up * 0.4 + 0.25 + cloud * 0.5, 0.0, 1.0));
	ALPHA = alpha;
}
