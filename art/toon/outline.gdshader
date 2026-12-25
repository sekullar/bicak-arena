shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, ambient_light_disabled;

uniform vec4 outline_color : source_color = vec4(0.09, 0.07, 0.13, 1.0);
uniform float outline_width : hint_range(0.0, 0.15) = 0.015;
uniform float distance_scale : hint_range(0.0, 0.02) = 0.0020;
uniform float max_outline_width : hint_range(0.0, 0.35) = 0.085;
uniform float detail_scale : hint_range(0.0, 1.5) = 1.0;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	float cam_dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float weight = detail_scale * COLOR.a;
	float base_w = outline_width * weight;
	float width;
	if (distance_scale > 0.0001) {
		float near_taper = smoothstep(0.12, 1.35, cam_dist);
		width = clamp(
			base_w * mix(0.48, 1.0, near_taper) + cam_dist * distance_scale * weight,
			base_w * 0.38,
			max_outline_width
		);
	} else {
		width = clamp(base_w * clamp(cam_dist * 1.15, 0.25, 0.95), 0.0, max_outline_width);
	}
	vec3 scale_vec = vec3(
		length(MODEL_MATRIX[0].xyz),
		length(MODEL_MATRIX[1].xyz),
		length(MODEL_MATRIX[2].xyz)
	);
	VERTEX += NORMAL * (width / max(scale_vec, vec3(0.001)));
}

void fragment() {
	ALBEDO = mix(outline_color.rgb, vec3(1.0), flash_amount * 0.75);
}
