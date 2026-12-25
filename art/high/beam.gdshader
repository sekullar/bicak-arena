shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha;
// High quality of art/effects/fire_beam_core.gdshader with the same parameters: a stream of burning gas.
#include "res://art/high/fx.gdshaderinc"

uniform vec4 core_color : source_color = vec4(1.0, 0.98, 0.82, 1.0);
uniform vec4 yellow_color : source_color = vec4(1.0, 0.88, 0.24, 1.0);
uniform vec4 orange_color : source_color = vec4(1.0, 0.45, 0.06, 1.0);
uniform vec4 red_color : source_color = vec4(0.84, 0.12, 0.05, 1.0);
uniform vec4 ink_color : source_color = vec4(0.08, 0.05, 0.10, 1.0);

uniform float beam_length = 12.0;
uniform float near_clear_dist = 2.5;
uniform float near_radius_min : hint_range(0.08, 1.0) = 0.18;
uniform float near_alpha_min : hint_range(0.01, 1.0) = 0.06;
uniform float cam_fade_min : hint_range(0.0, 1.0) = 0.22;
uniform float is_outer_spiral : hint_range(0.0, 1.0) = 0.0;
uniform float band_count = 3.0;
uniform float spiral_density = 0.42;
uniform float scroll_speed = 9.5;
uniform float pulse_amp = 0.07;
uniform float alpha_mul : hint_range(0.0, 1.0) = 1.0;

varying float v_dist;
varying float v_cam_dist;

void vertex() {
	float dist = UV.y * beam_length;
	float near_t = smoothstep(0.0, max(near_clear_dist, 0.01), dist);
	float r_taper = mix(near_radius_min, 1.0, near_t);

	// Roaring anime energy surge ripples rushing away from the hands.
	float surge = 1.0 + sin(dist * 2.6 - TIME * 26.0 + UV.x * 6.2831853 * is_outer_spiral) * pulse_amp * near_t;
	VERTEX.xy *= r_taper * surge;
	v_dist = dist;
	v_cam_dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	float near_t = smoothstep(0.0, max(near_clear_dist, 0.01), v_dist);
	float near_alpha = mix(near_alpha_min, 1.0, pow(near_t, 1.5));
	float cam_fade = mix(cam_fade_min, 1.0, smoothstep(0.6, 3.2, v_cam_dist));
	float end_fade = 1.0 - smoothstep(0.80, 1.0, UV.y);
	float a = UV.x * 6.2831853;
	float outside = step(0.5, is_outer_spiral);
	float turn = a + v_dist * mix(0.10, 0.45, outside) - TIME * mix(1.0, 4.0, outside);
	vec2 round = vec2(cos(turn), sin(turn));
	float gas = fx_cloud(vec3(round * mix(1.6, 2.2, outside), v_dist * 0.55 - TIME * 9.0));
	float fine = fx_cloud(vec3(round * 4.5, v_dist * 1.5 - TIME * 17.0));
	float flame = gas * 0.65 + fine * 0.35;
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float heat;
	float shape;
	if (outside < 0.5) {
		if (!FRONT_FACING) {
			discard;
		}
		heat = clamp(facing * 0.95 + (flame - 0.5) * 1.3 - 0.05, 0.0, 1.0);
		shape = smoothstep(0.05, 0.55, facing + (flame - 0.5) * 0.9);
	} else {
		// Torn tongues around the stream; soft where the tube turns away.
		shape = smoothstep(0.50, 0.72, flame) * smoothstep(0.0, 0.5, facing) * 0.8;
		heat = clamp((flame - 0.45) * 1.7, 0.0, 0.62);
	}
	vec3 color = mix(vec3(0.45, 0.035, 0.004), vec3(2.2, 0.52, 0.05), smoothstep(0.10, 0.50, heat));
	color = mix(color, vec3(4.5, 2.1, 0.45), smoothstep(0.50, 0.78, heat));
	color = mix(color, vec3(6.0, 4.6, 2.4), smoothstep(0.82, 1.0, heat));
	shape *= near_alpha * cam_fade * end_fade * alpha_mul * fx_soft(SCREEN_UV, INV_PROJECTION_MATRIX, VERTEX.z, 0.4);
	ALBEDO = color * shape;
	ALPHA = clamp(shape * mix(0.85, 0.35, outside), 0.0, 1.0);
}
