shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
// Glowing streak along the flight of the particle, turned towards the camera.

// Distance at which a streak begins to show.
uniform float near_from = 0.6;
// How white the middle is.
uniform float white = 0.6;
varying float v_near;

void vertex() {
	vec3 along = MODEL_MATRIX[1].xyz;
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec3 side = cross(normalize(along + vec3(0.0001)), normalize(CAMERA_POSITION_WORLD - centre));
	vec3 world = centre + along * VERTEX.y + normalize(side + vec3(0.0001)) * VERTEX.x * length(along);
	v_near = smoothstep(near_from, near_from * 3.0, distance(CAMERA_POSITION_WORLD, centre));
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = world;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float shape = max(0.0, 1.0 - abs(p.x)) * smoothstep(1.0, 0.1, abs(p.y));
	ALBEDO = mix(COLOR.rgb, vec3(1.0), shape * shape * white) * 7.0;
	ALPHA = shape * COLOR.a * v_near;
}
