shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
// Glowing line that a blade or fast feet leave on the ground. UV.y across, COLOR.r the age from 0 to 1.

uniform vec4 tint : source_color = vec4(1.0, 0.5, 0.2, 1.0);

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
	float grain = noise(UV * vec2(9.0, 2.0)) * 0.6 + noise(UV * vec2(31.0, 5.0)) * 0.4;
	float across = abs(UV.y * 2.0 - 1.0) + (grain - 0.5) * 0.5;
	float line = smoothstep(0.55, 0.0, across);
	float age = COLOR.r;
	float lit = smoothstep(0.0, 0.25, grain + 0.55 - age * 1.35);
	vec3 hue = tint.rgb / max(max(tint.r, tint.g), max(tint.b, 0.01));
	vec3 color = mix(pow(hue, vec3(2.4)), mix(hue, vec3(1.0), line * 0.7), pow(1.0 - age, 2.0));
	ALBEDO = color * mix(4.5, 0.8, age);
	ALPHA = line * lit * (1.0 - age) * COLOR.a;
}
