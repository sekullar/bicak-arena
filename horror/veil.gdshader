shader_type spatial;
// The mist that shines in the own torch, for low quality: one see-through sheet before the eye instead of real volumes.
// Tuned so that whatever stands in the beam is as hard to make out as in the higher settings (art/preview/horror_sight.tscn).
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_mix;

uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 mist : source_color = vec3(0.39, 0.4, 0.38);
// Share of the picture it takes at most, and after how many metres it is two thirds of the way there.
uniform float most = 0.42;
uniform float reach = 4.0;
uniform float shine = 1.0;
uniform float wide = 0.5;

void fragment() {
	vec4 spot = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_texture, SCREEN_UV).r, 1.0);
	float far = length(spot.xyz / spot.w);
	// The torch is held a little below and beside the eye. Bright in the middle, gone before the rim of the light.
	float beam = 1.0 - smoothstep(0.0, wide, acos(clamp(dot(normalize(VERTEX), normalize(vec3(0.2, -0.2, -6.0))), -1.0, 1.0)));
	ALBEDO = mist;
	ALPHA = most * (1.0 - exp(-far / reach)) * beam * shine;
}
