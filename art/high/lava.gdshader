shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// High quality of art/effects/lava_pool.gdshader with the same parameters: molten rock under a breaking crust.
#include "res://art/high/fx.gdshaderinc"

uniform vec4 yellow_color : source_color = vec4(1.0, 0.92, 0.24, 1.0);
uniform vec4 orange_color : source_color = vec4(1.0, 0.48, 0.07, 1.0);
uniform vec4 red_color : source_color = vec4(0.86, 0.14, 0.05, 1.0);
uniform vec4 crust_color : source_color = vec4(0.16, 0.13, 0.15, 1.0);
uniform vec4 ink_color : source_color = vec4(0.06, 0.05, 0.09, 1.0);
uniform float seed = 0.0;
uniform float cool_progress : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_mul : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float t = TIME * 0.22;
	vec3 at = vec3(p * 3.2 + seed, t);
	// The rock drifts and is pulled along by the flow below.
	vec2 pull = vec2(fx_cloud(at + 3.1), fx_cloud(at + 8.7)) - 0.5;
	float plates = fx_cloud(vec3(p * 5.0 + pull * 2.6 + seed, t * 0.6));
	float fine = fx_cloud(vec3(p * 17.0 + pull * 4.0, t));
	// Cracks where the plates meet.
	float crack = 1.0 - smoothstep(0.0, 0.16, abs(plates - 0.5) - fine * 0.05);
	float middle = 1.0 - smoothstep(0.1, 0.95, r + (plates - 0.5) * 0.5);
	float heat = clamp(crack * 0.72 + middle * 0.42 * smoothstep(0.40, 0.70, plates + 0.05) + (fine - 0.5) * 0.35 - cool_progress * 0.8, 0.0, 1.0);
	vec3 rock = mix(vec3(0.020, 0.016, 0.015), vec3(0.085, 0.065, 0.055), fine);
	vec3 glow = mix(vec3(0.42, 0.030, 0.004), vec3(2.0, 0.42, 0.03), smoothstep(0.28, 0.66, heat));
	glow = mix(glow, vec3(4.2, 1.9, 0.30), smoothstep(0.72, 1.0, heat));
	ALBEDO = mix(rock, glow, smoothstep(0.16, 0.42, heat));
	float rim = mix(0.95, 0.40, cool_progress) + (plates - 0.5) * 0.35;
	ALPHA = clamp(1.0 - smoothstep(rim - 0.16, rim, r), 0.0, 1.0) * alpha_mul;
}
