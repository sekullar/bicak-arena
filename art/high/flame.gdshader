shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha;
// High quality of art/effects/toon_flame_plate.gdshader with the same parameters: a burning tongue of flame.
#include "res://art/high/fx.gdshaderinc"

uniform vec4 yellow_color : source_color = vec4(1.0, 0.94, 0.28, 1.0);
uniform vec4 orange_color : source_color = vec4(1.0, 0.48, 0.06, 1.0);
uniform vec4 red_color : source_color = vec4(0.86, 0.14, 0.05, 1.0);
uniform vec4 soot_color : source_color = vec4(0.08, 0.06, 0.10, 1.0);
uniform float flicker_speed = 9.0;
uniform float sway_amp = 0.055;
uniform float phase_offset = 0.0;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_mul : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	float tip = clamp(UV.y, 0.0, 1.0);
	float sway = sin(tip * 5.2 - TIME * flicker_speed + phase_offset) * sway_amp * tip;
	VERTEX.x += sway;
	VERTEX.z += cos(tip * 4.4 - TIME * flicker_speed * 0.85 + phase_offset) * sway_amp * 0.55 * tip;
}

void fragment() {
	float v = clamp(UV.y, 0.0, 1.0);
	float across = abs(UV.x - 0.5) * 2.0;
	vec3 at = vec3(UV.x * 2.4 + phase_offset, v * 2.0 - TIME * flicker_speed * 0.28, phase_offset);
	float gas = fx_cloud(at) * 0.6 + fx_cloud(at * 2.7 + 5.0) * 0.4;
	// Full below, pulled into points above.
	float body = 1.0 - across / mix(1.0, 0.45, v) - v * 0.55;
	float flame = body + (gas - 0.5) * mix(0.9, 2.1, v) + 0.22;
	float shape = smoothstep(0.0, 0.35, flame) * smoothstep(0.0, 0.10, v) * smoothstep(1.0, 0.82, v);
	float heat = clamp(flame * 0.85 - v * 0.25, 0.0, 1.0);
	vec3 color = mix(vec3(0.40, 0.03, 0.004), vec3(2.0, 0.46, 0.04), smoothstep(0.08, 0.42, heat));
	color = mix(color, vec3(3.8, 1.75, 0.32), smoothstep(0.45, 0.85, heat));
	color = mix(color, vec3(5.0, 4.6, 3.2), flash_amount);
	shape *= alpha_mul * fx_soft(SCREEN_UV, INV_PROJECTION_MATRIX, VERTEX.z, 0.25);
	ALBEDO = color * shape;
	ALPHA = clamp(shape * 0.55, 0.0, 1.0);
}
