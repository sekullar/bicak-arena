shader_type spatial;
render_mode cull_disabled, specular_disabled;
// One of several shells around a body with fur. Every shell shows the hairs that are still that long.

global uniform sampler2DArray surface_details : filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec4 albedo_color : source_color = vec4(1.0);
// 0 at the skin, 1 at the tips.
uniform float shell = 0.5;
uniform float fur_length = 0.02;
// Hairs per metre.
uniform float density = 260.0;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float gradient_strength = 0.18;
uniform float gradient_min_y = -0.45;
uniform float gradient_max_y = 0.55;
uniform vec4 gradient_bottom_tint : source_color = vec4(0.76, 0.74, 0.86, 1.0);
uniform vec4 gradient_top_tint : source_color = vec4(1.08, 1.05, 1.00, 1.0);

varying vec3 v_pos;
varying vec3 v_local_pos;

// Light that runs over the body while it uses its power.
uniform vec4 aura_color : source_color = vec4(1.0);
uniform float aura : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	v_pos = VERTEX;
	v_local_pos = CUSTOM0.w > 0.5 ? CUSTOM0.xyz : VERTEX;
	float away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	// Far away nobody sees single hairs: the shell folds up.
	float near = 1.0 - smoothstep(22.0, 26.0, away);
	VERTEX = near <= 0.0 ? vec3(0.0) : VERTEX + (NORMAL + vec3(0.0, -0.9, 0.0) * shell) * fur_length * shell * near;
}

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	// Tufts: hairs lean together, and their length changes in patches.
	float tuft = texture(surface_details, vec3(v_pos.xy * 2.6 + v_pos.z * 1.7, 14.0)).r;
	vec3 at = v_pos * density * vec3(1.0, 0.55, 1.0);
	vec3 cell = floor(at);
	float length_here = mix(0.35, 1.0, hash(cell)) * mix(0.65, 1.25, tuft);
	float around = length((fract(at) - 0.5) * vec3(1.0, 0.7, 1.0));
	if (length_here < shell || around > mix(0.75, 0.28, shell)) {
		discard;
	}
	float height = clamp((v_local_pos.y - gradient_min_y) / max(gradient_max_y - gradient_min_y, 0.01), 0.0, 1.0);
	vec3 base = albedo_color.rgb * mix(vec3(1.0), COLOR.rgb, 0.8);
	base *= mix(vec3(1.0), mix(gradient_bottom_tint.rgb, gradient_top_tint.rgb, smoothstep(0.0, 1.0, height)), gradient_strength);
	float grey = dot(base, vec3(0.299, 0.587, 0.114));
	base = mix(vec3(grey), base, 0.86) * mix(0.72, 1.22, hash(cell + 7.0));
	// Dark at the roots, light at the tips.
	ALBEDO = mix(base * mix(0.30, 0.95, shell), vec3(1.0), flash_amount);
	ROUGHNESS = 0.9;
	BACKLIGHT = base * 0.35 * shell;
	EMISSION = vec3(flash_amount * 1.6) + aura_color.rgb * aura * shell * 0.55;
}
