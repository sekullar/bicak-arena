shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
// One tumbling bit that a blow threw up: petal, leaf, chip, feather and so on.
#include "res://art/effects/blow_shapes.gdshaderinc"

uniform int shape = 0;
uniform vec4 young : source_color = vec4(1.0);
uniform vec4 old : source_color = vec4(0.4, 0.4, 0.4, 1.0);
uniform float glow = 1.0;
uniform float near_from = 0.5;

varying float v_age;
varying float v_near;
varying float v_light;

float hash(float n) {
	return fract(sin(n * 78.233) * 43758.5453);
}

void vertex() {
	float id = float(INSTANCE_ID);
	v_age = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
	// Every bit turns around its own axis, fast at first.
	vec3 axis = normalize(vec3(hash(id) - 0.5, hash(id + 7.1) - 0.5, hash(id + 3.7) - 0.5) + vec3(0.01));
	float angle = hash(id + 1.3) * 6.2832 + sqrt(v_age) * mix(5.0, 13.0, hash(id + 5.9));
	float s = sin(angle);
	float c = cos(angle);
	vec3 v = VERTEX;
	// Bent across, so that it catches the light while turning.
	v.z += v.x * v.x * 1.4;
	v = v * c + cross(axis, v) * s + axis * dot(axis, v) * (1.0 - c);
	VERTEX = v;
	v_light = 0.72 + 0.28 * abs(c);
	v_near = smoothstep(near_from, near_from * 2.5, distance(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz));
}

void fragment() {
	float inside = blow_shape(shape, UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float mask = smoothstep(0.0, max(fwidth(inside), 0.02) * 1.5, inside);
	vec3 color = mix(young.rgb, old.rgb, smoothstep(0.05, 0.75, v_age));
	// A brighter rim keeps the outline readable.
	color *= mix(1.35, 0.9, smoothstep(0.0, 0.35, inside)) * v_light;
	ALBEDO = color * mix(glow, 0.8, smoothstep(0.0, 0.6, v_age));
	ALPHA = mask * smoothstep(1.0, 0.65, v_age) * v_near;
	if (ALPHA < 0.01) {
		discard;
	}
}
