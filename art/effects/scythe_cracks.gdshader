shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform float spread : hint_range(0.0, 1.0) = 1.0;
uniform float alpha_mul : hint_range(0.0, 1.0) = 1.0;
uniform float heat_mul : hint_range(0.0, 1.5) = 1.0;
uniform float half_angle = 1.2217305;
uniform float seed = 0.0;
uniform vec4 yellow_color : source_color = vec4(1.0, 0.94, 0.28, 1.0);
uniform vec4 orange_color : source_color = vec4(1.0, 0.48, 0.08, 1.0);
uniform vec4 red_color : source_color = vec4(0.86, 0.14, 0.05, 1.0);
uniform vec4 soot_color : source_color = vec4(0.08, 0.06, 0.10, 1.0);

void fragment() {
	// Floor quad maps (-1,-1) -> (-R, -Z_R), so forward -Z is p = (0, -1).
	vec2 p = UV * 2.0 - vec2(1.0);
	float r = length(p);
	if (r > spread || r > 1.0 || r < 0.04) {
		discard;
	}

	float ang = atan(p.x, -p.y);
	if (abs(ang) > half_angle) {
		discard;
	}

	// Clean angular fade right at the +/-70 degree fan borders.
	float ang_fade = 1.0 - smoothstep(half_angle - 0.10, half_angle, abs(ang));

	// 5 primary jagged burning fissure rays fanning across +/-70 deg.
	float jag = sin(r * 26.0 + seed) * 0.055 + cos(r * 44.0 - ang * 4.0) * 0.028;
	float ray_spacing = half_angle * 0.45;
	float nearest_ray = abs(mod(ang + jag + ray_spacing * 0.5, ray_spacing) - ray_spacing * 0.5);

	// Secondary branching fissures angling off the main rays.
	float branch_ang = ang - jag * 1.6 + sin(r * 12.0 + seed) * 0.12;
	float sub_spacing = half_angle * 0.225;
	float sub_ray = abs(mod(branch_ang + sub_spacing * 0.5, sub_spacing) - sub_spacing * 0.5);

	float w_main = mix(0.11, 0.032, r);
	float w_sub = mix(0.065, 0.020, r) * smoothstep(0.18, 0.42, r);

	float main_soot = 1.0 - smoothstep(w_main * 0.95, w_main * 1.45, nearest_ray);
	float main_red = 1.0 - smoothstep(w_main * 0.58, w_main * 0.82, nearest_ray);
	float main_org = 1.0 - smoothstep(w_main * 0.30, w_main * 0.50, nearest_ray);
	float main_yel = 1.0 - smoothstep(w_main * 0.10, w_main * 0.24, nearest_ray);

	float sub_soot = (1.0 - smoothstep(w_sub * 0.90, w_sub * 1.40, sub_ray)) * smoothstep(0.18, 0.36, r);
	float sub_red = (1.0 - smoothstep(w_sub * 0.45, w_sub * 0.72, sub_ray)) * smoothstep(0.18, 0.36, r);
	float sub_org = (1.0 - smoothstep(w_sub * 0.18, w_sub * 0.36, sub_ray)) * smoothstep(0.18, 0.36, r);

	// Leading shock arc racing at the front of the 140-deg fan to exact radius.
	float front_band = (1.0 - smoothstep(0.03, 0.085, abs(r - (spread - 0.03)))) * step(0.08, spread);
	float scorch_fan = (1.0 - smoothstep(0.15, 0.98, r)) * 0.34;

	float soot_mask = clamp(max(max(main_soot, sub_soot), front_band * 0.85), 0.0, 1.0);
	float red_mask = clamp(max(max(main_red, sub_red), front_band * 0.75), 0.0, 1.0);
	float org_mask = clamp(max(max(main_org, sub_org), front_band * 0.55) * heat_mul, 0.0, 1.0);
	float yel_mask = clamp((main_yel + front_band * 0.45) * heat_mul, 0.0, 1.0);

	vec3 col = soot_color.rgb;
	col = mix(col, red_color.rgb, smoothstep(0.25, 0.45, red_mask));
	col = mix(col, orange_color.rgb, smoothstep(0.32, 0.52, org_mask));
	col = mix(col, yellow_color.rgb, smoothstep(0.38, 0.58, yel_mask));

	float tip_fade = 1.0 - smoothstep(max(spread - 0.05, 0.0), spread, r);
	float alpha = max(scorch_fan, soot_mask * 0.96) * ang_fade * tip_fade * alpha_mul;
	if (alpha < 0.02) {
		discard;
	}
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
