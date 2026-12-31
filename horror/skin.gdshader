shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
// Laid over a body: wet blood that spreads with every blow, eyes that burn, and the glow by which the wolf
// makes out its prey. Painted models carry the place of the eyes (red) and where blood gathers (green).

uniform bool painted = false;
uniform float blood : hint_range(0.0, 1.0) = 0.0;
uniform vec3 eye_colour : source_color = vec3(1.0, 0.2, 0.05);
uniform float eye_power = 0.0;
uniform vec4 glow : source_color = vec4(0.0);
uniform sampler2D blot : filter_linear_mipmap, repeat_enable;
uniform sampler2D blot_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float tiles = 5.0;

void fragment() {
	float gathers = painted ? COLOR.g : 0.5;
	float eye = painted ? COLOR.r * eye_power : 0.0;
	float n = texture(blot, UV * tiles).r * 0.7 + texture(blot, UV * tiles * 3.7).r * 0.3;
	float level = blood * (0.35 + 0.65 * gathers) + (painted ? gathers * 0.12 : 0.0);
	float cover = smoothstep(1.0 - level, 1.08 - level, n + 0.1) * step(0.01, level);
	float thick = smoothstep(1.02 - level, 1.3 - level, n + 0.1);
	NORMAL_MAP = texture(blot_normal, UV * tiles).rgb;
	NORMAL_MAP_DEPTH = 0.7;
	ALBEDO = mix(vec3(0.115, 0.003, 0.002), vec3(0.028, 0.001, 0.001), thick);
	ROUGHNESS = mix(0.22, 0.07, thick);
	SPECULAR = 0.7;
	EMISSION = eye_colour * eye * 4.0 + glow.rgb * glow.a * (1.0 - cover);
	ALPHA = max(max(cover * 0.94, min(eye, 1.0)), glow.a);
}
