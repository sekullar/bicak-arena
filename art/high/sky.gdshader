shader_type sky;
render_mode use_half_res_pass;
// Clouds stand still: a moving sky would have to redo all reflections in every frame.

uniform vec4 top_color : source_color = vec4(0.1, 0.44, 0.9, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.68, 0.9, 0.99, 1.0);
uniform vec4 ground_color : source_color = vec4(0.42, 0.74, 0.94, 1.0);
uniform vec4 cloud_color : source_color = vec4(1.0);
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.5;
uniform float stars : hint_range(0.0, 1.0) = 0.0;
uniform float energy = 1.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float cloud(vec2 p) {
	float sum = 0.0;
	float part = 0.5;
	for (int i = 0; i < 6; i++) {
		sum += noise(p) * part;
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 5.3;
		part *= 0.5;
	}
	return sum;
}

void sky() {
	float up = EYEDIR.y;
	vec3 color = up > 0.0 ? mix(horizon_color.rgb, top_color.rgb, pow(clamp(up, 0.0, 1.0), 0.45))
			: mix(horizon_color.rgb, ground_color.rgb, pow(clamp(-up, 0.0, 1.0), 0.4));
	color = pow(color, vec3(1.15));
	vec3 sun_dir = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.0, 1.0, 0.0);
	vec3 sun_color = LIGHT0_ENABLED ? LIGHT0_COLOR * LIGHT0_ENERGY : vec3(0.0);
	float to_sun = clamp(dot(EYEDIR, sun_dir), 0.0, 1.0);
	color += sun_color * (pow(to_sun, 6.0) * 0.10 + pow(to_sun, 48.0) * 0.35);
	if (stars > 0.0 && up > 0.0) {
		vec2 grid = EYEDIR.xz / (up + 0.35) * 90.0;
		float star = hash(floor(grid));
		color += stars * step(0.985, star) * smoothstep(0.32, 0.0, length(fract(grid) - 0.5)) * hash(floor(grid) + 3.0) * 2.5 * smoothstep(0.02, 0.3, up);
	}
	if (!AT_CUBEMAP_PASS) {
		color += sun_color * smoothstep(0.9994, 0.9998, to_sun) * 24.0;
	}
	if (up > 0.01) {
		vec2 at = EYEDIR.xz / (up + 0.12) * 1.5;
		float shape = cloud(at);
		float thick = smoothstep(1.0 - cloud_cover, 1.25 - cloud_cover, shape + 0.12);
		// Thinner towards the sun means brighter.
		float toward = cloud(at + sun_dir.xz * 0.16);
		float lit = clamp(0.62 + (shape - toward) * 3.2, 0.25, 1.35);
		vec3 body = cloud_color.rgb * (mix(top_color.rgb, vec3(1.0), 0.55) * 0.42 + sun_color * 0.55 * lit);
		body += sun_color * pow(to_sun, 10.0) * (1.0 - thick) * 0.9;
		color = mix(color, body, thick * smoothstep(0.02, 0.24, up) * 0.94);
	}
	COLOR = color * energy;
}
