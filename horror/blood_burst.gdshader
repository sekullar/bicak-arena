shader_type spatial;
render_mode world_vertex_coords, cull_disabled, shadows_disabled;
// A sheet of liquid torn apart, 4 x 4 pictures long. It stands towards the eye and opens along `axis`.

uniform sampler2D sheet : filter_linear, repeat_disable;
uniform vec3 axis = vec3(0.0, 1.0, 0.0);
uniform float size = 1.0;
uniform float age : hint_range(0.0, 1.0) = 0.0;
varying vec3 to_right;
varying vec3 to_up;
varying vec3 to_eye;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	to_eye = normalize(CAMERA_POSITION_WORLD - centre);
	vec3 up = axis - to_eye * dot(axis, to_eye) * 0.85;
	to_right = normalize(cross(up, to_eye));
	to_up = normalize(cross(to_eye, to_right));
	// The pictures open from a point near their lower edge.
	VERTEX = centre + (to_right * (UV.x - 0.5) + to_up * (0.82 - UV.y)) * size;
	NORMAL = to_eye;
}

void fragment() {
	float at = min(age, 0.999) * 16.0;
	float frame = floor(at);
	vec2 cell = vec2(mod(frame, 4.0), floor(frame / 4.0));
	vec4 seen = texture(sheet, (cell + clamp(UV, 0.004, 0.996)) / 4.0);
	vec2 n = seen.rg * 2.0 - 1.0;
	vec3 world = normalize(to_right * n.x + to_up * n.y + to_eye * sqrt(max(1.0 - dot(n, n), 0.05)));
	NORMAL = normalize((VIEW_MATRIX * vec4(world, 0.0)).xyz);
	// Thin blood lets light through, thick blood is almost black.
	ALBEDO = mix(vec3(0.21, 0.005, 0.004), vec3(0.045, 0.001, 0.001), seen.b);
	ROUGHNESS = 0.06;
	SPECULAR = 0.8;
	ALPHA = seen.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
}
