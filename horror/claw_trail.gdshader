shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
// Streak of one claw. COLOR.r is the age from 0 to 1, UV.y runs across.

// Before the own eyes they are fainter and dark from the start.
uniform float near_eye = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float across = abs(UV.y * 2.0 - 1.0);
	float rag = noise(vec2(UV.x * 5.0, UV.y * 4.0));
	float line = smoothstep(1.0, 0.25, across + (rag - 0.5) * 0.7);
	float alive = smoothstep(0.0, 0.2, rag + 0.7 - COLOR.r * 1.6);
	ALBEDO = mix(mix(vec3(0.62, 0.50, 0.46), vec3(0.20, 0.03, 0.022), near_eye), vec3(0.20, 0.015, 0.01), smoothstep(0.05, 0.5, COLOR.r));
	ALPHA = line * alive * (1.0 - COLOR.r) * mix(0.55, 0.4, near_eye);
}
