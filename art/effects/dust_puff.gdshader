shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix;

uniform float cam_fade_near = 2.6;
uniform float cam_fade_far = 7.2;
uniform float cam_fade_min : hint_range(0.0, 1.0) = 0.06;
uniform vec4 rim_tint : source_color = vec4(0.35, 0.50, 0.62, 1.0);

varying float v_cam_dist;
varying vec3 v_world_normal;

void vertex() {
	v_cam_dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float shade = clamp(v_world_normal.y * 0.32 + 0.78, 0.55, 1.08);
	vec3 col = mix(COLOR.rgb * rim_tint.rgb, COLOR.rgb * 1.06, shade);

	float cam_mul = 1.0;
	if (cam_fade_far > cam_fade_near + 0.01) {
		cam_mul = mix(cam_fade_min, 1.0, smoothstep(cam_fade_near, cam_fade_far, v_cam_dist));
	}

	float a = COLOR.a * cam_mul;
	if (a < 0.02) {
		discard;
	}
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}
