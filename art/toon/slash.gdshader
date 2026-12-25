shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;
// Light left behind by a blade. UV.x: 0 where the cut began, 1 at the blade. UV.y: 0 at the point, 1 near the hand.

uniform vec4 tint : source_color = vec4(0.6, 0.9, 1.0, 1.0);
// 1 while the blade flies, then the arc breaks up until nothing is left at 0.
uniform float left = 1.0;
// 1 on the cartoon look, more than the screen can show with high quality.
uniform float glow = 1.0;
uniform float seed = 0.0;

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
	vec2 p = clamp(UV, 0.0, 1.0);
	// Fine lines along the cut.
	float streak = noise(vec2(p.x * 2.4 + seed, p.y * 34.0 + seed)) * 0.6 + noise(vec2(p.x * 5.0 - seed, p.y * 90.0)) * 0.4;
	// The arc is a crescent: narrow where it began, full at the blade.
	float width = mix(0.12, 1.0, smoothstep(0.0, 0.7, p.x));
	float across = p.y / width;
	float body = pow(clamp(1.0 - across, 0.0, 1.0), 0.75) * smoothstep(0.0, 0.03, p.y + 0.012);
	float core = smoothstep(0.16, 0.02, across);
	float along = smoothstep(0.0, 0.45, p.x);
	float torn = smoothstep(0.0, 0.28, streak + left * 1.35 - 1.0 + p.x * 0.12);
	float light = body * mix(0.45, 1.0, streak) + core * 0.9;
	ALBEDO = mix(tint.rgb, vec3(1.0), clamp(core * 0.85 + pow(streak, 4.0) * 0.5, 0.0, 1.0)) * mix(1.0, glow, clamp(light, 0.0, 1.0));
	ALPHA = clamp(light * along * torn * tint.a, 0.0, 0.96);
}
