shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, shadows_disabled;
// Energy that opens like a flower where a heavy blow meets the ground. UV.x across a petal, UV.y from root to tip,
// COLOR.r the petal's own number, COLOR.g its ring (0 outside, 1 inside).
#include "res://art/effects/blow_shapes.gdshaderinc"

uniform int shape = 0;
uniform vec4 tint : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform float open : hint_range(0.0, 1.0) = 0.0;
uniform float left : hint_range(0.0, 1.0) = 1.0;
uniform float broad = 0.2;
uniform float twist = 0.0;
uniform float glow = 1.0;

varying float v_id;
varying float v_ring;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	v_id = COLOR.r;
	v_ring = COLOR.g;
	float own = fract(v_id * 7.31);
	float y = UV.y;
	// Closed petals stand; open ones lie down and curl at the tip. The inner ring stays steeper.
	float lean = mix(0.12, mix(1.18, 0.72, v_ring), open) + y * mix(0.05, 0.42, open) + (own - 0.5) * 0.2;
	float tall = mix(0.25, 1.0, open) * mix(1.0, 0.68, v_ring) * mix(0.82, 1.15, own);
	float around = v_id * 6.2832 + v_ring * 0.4 + twist * y * open + (own - 0.5) * 0.25;
	vec3 outward = vec3(cos(around), 0.0, sin(around));
	vec3 side = vec3(-outward.z, 0.0, outward.x);
	float across = (UV.x * 2.0 - 1.0) * broad * mix(0.6, 1.0, open) * mix(1.0, 0.8, v_ring);
	VERTEX = outward * (0.06 + tall * y * sin(lean)) + vec3(0.0, tall * y * cos(lean) + across * across * 0.8, 0.0) + side * across;
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float inside = blow_shape(shape, x, UV.y);
	float mask = smoothstep(0.0, 0.10, inside);
	float grain = noise(vec2(x * 3.0 + v_id * 31.0, UV.y * 5.0)) * 0.6 + noise(vec2(x * 9.0, UV.y * 15.0 + v_id * 17.0)) * 0.4;
	// It burns off from the tips.
	float alive = smoothstep(0.0, 0.18, grain + 0.75 * (1.0 - UV.y) - (1.0 - left) * 1.75 + 0.05);
	float rim = smoothstep(0.26, 0.02, inside);
	float vein = smoothstep(0.10, 0.0, abs(x)) * (1.0 - UV.y);
	float heat = clamp((1.0 - UV.y) * 0.65 + rim * 0.45 + vein * 0.4, 0.0, 1.0) * mix(0.45, 1.0, left);
	vec3 hue = tint.rgb / max(max(tint.r, tint.g), max(tint.b, 0.01));
	vec3 color = mix(pow(hue, vec3(2.2)) * 0.7, hue, smoothstep(0.1, 0.6, heat));
	color = mix(color, mix(hue, vec3(1.0), 0.75), smoothstep(0.75, 1.0, heat));
	float cover = mask * alive * mix(0.42, 0.95, max(rim, 1.0 - UV.y));
	ALBEDO = color * mix(0.7, 2.8, heat * heat) * glow * cover;
	ALPHA = clamp(cover * 0.55, 0.0, 1.0);
}
