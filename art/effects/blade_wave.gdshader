shader_type spatial;
// Flying cut of Hanz. UV.x runs along the edge, UV.y from the leading edge (0) to the torn end (1).
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float age = 0.0;
uniform float open = 1.0;
uniform float fade = 1.0;
uniform float glow = 1.0;
/// 1 draws hard bands like the cartoon.
uniform float drawn = 0.0;
uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	// At the borders of a triangle the values can lie outside, which exp would blow up.
	vec2 at = clamp(UV, vec2(0.0), vec2(1.0));
	float side = abs(at.x * 2.0 - 1.0);
	float back = at.y;
	// Streaks torn backwards by the flight.
	float streak = noise(vec2(at.x * 26.0 + seed, back * 2.2 - age * 9.0)) * 0.65 + noise(vec2(at.x * 61.0 - seed, back * 5.0 - age * 15.0)) * 0.35;
	float body = 1.0 - back;
	float left = body * 1.25 - (1.0 - streak) * smoothstep(0.03, 0.55, back) * 1.05;
	left *= (1.0 - smoothstep(0.80, 1.0, side)) * smoothstep(side - 0.08, side + 0.02, open);
	float edge = exp(-back * 34.0);
	float inner = exp(-back * 7.0);
	float bands = noise(vec2(back * 9.0 - age * 6.0, at.x * 5.0 + seed));
	vec3 deep = vec3(0.015, 0.10, 0.62);
	vec3 blue = vec3(0.05, 0.42, 1.0);
	vec3 pale = vec3(0.62, 0.90, 1.0);
	float soft = clamp(left * 1.4, 0.0, 1.0);
	if (drawn > 0.5) {
		soft = step(0.16, left);
		inner = step(0.42, inner + (streak - 0.5) * 0.25);
		edge = step(0.35, edge);
		bands = step(0.55, bands);
	}
	vec3 color = mix(deep, blue, clamp(body * 0.9 + bands * 0.35, 0.0, 1.0));
	color = mix(color, pale, inner * 0.45);
	color = mix(color, vec3(1.0), edge);
	ALBEDO = color * mix(1.0, 0.85 + inner * 0.55 + edge * 1.3, glow);
	// Seen flat from behind the sheets would add up to white.
	ALPHA = soft * fade * mix(0.62, 0.95, max(inner * 0.7, edge));
	// Clears right in front of the eyes.
	ALPHA *= smoothstep(1.0, 3.2, -VERTEX.z);
}
