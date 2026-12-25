shader_type spatial;
// Faint shell around Hanz while he holds his guard: wave scales, a bright rim and rings where a blade was met.
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float strength = 1.0;
uniform float hit_age = 9.0;
uniform vec3 hit_way = vec3(0.0, 0.0, -1.0);
uniform float drawn = 0.0;
/// 1 when seen from the inside.
uniform float inside = 0.0;

varying vec3 local;

void vertex() {
	local = normalize(VERTEX);
}

// Overlapping arcs.
float scales(vec2 p) {
	float line = 0.0;
	float found = 0.0;
	for (int i = 0; i < 3; i++) {
		float row = floor(p.y * 2.0) - float(i);
		vec2 center = vec2(floor(p.x + 0.5 * mod(row, 2.0)) + 0.5 - 0.5 * mod(row, 2.0), row * 0.5);
		float d = distance(p, center);
		float in_arc = step(d, 0.56) * (1.0 - found);
		line += in_arc * max(smoothstep(0.46, 0.53, d), 0.55 * smoothstep(0.05, 0.0, abs(d - 0.32)));
		found = max(found, step(d, 0.56));
	}
	return line;
}

void fragment() {
	float rim = pow(clamp(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 2.6);
	float around = atan(local.x, -local.z) / TAU;
	float lines = scales(vec2(around * 22.0, local.y * 4.2 + TIME * 0.10)) * smoothstep(0.92, 0.65, abs(local.y));
	float sweep = pow(0.5 + 0.5 * sin(TIME * 2.4 + around * TAU * 2.0 + local.y * 3.0), 3.0);
	float way = acos(clamp(dot(local, normalize(hit_way)), -1.0, 1.0));
	float ring = exp(-pow((way - hit_age * 5.0) * 5.0, 2.0)) * exp(-hit_age * 4.5);
	float flash = exp(-way * 2.2) * exp(-hit_age * 8.0);
	if (drawn > 0.5) {
		rim = step(0.45, rim) * 0.55;
		lines = step(0.5, lines);
		ring = step(0.18, ring) * exp(-hit_age * 3.0);
	}
	float seen = rim * 0.42 + lines * (0.035 + 0.075 * sweep) + lines * (ring + flash) * 1.4 + ring * 0.8 + flash * 0.45;
	if (inside > 0.5) {
		// Only at the borders of the own view.
		seen = (seen - rim * 0.42) * mix(0.10, 0.60, smoothstep(0.55, 1.1, length(SCREEN_UV * 2.0 - 1.0)));
	}
	vec3 color = mix(vec3(0.10, 0.45, 1.0), vec3(0.70, 0.93, 1.0), clamp(rim * 0.5 + ring + flash, 0.0, 1.0));
	ALBEDO = color * seen * strength;
}
