shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 main_color : source_color = vec4(0.72, 0.42, 0.98, 1.0);
uniform vec4 core_color : source_color = vec4(0.98, 0.88, 1.0, 1.0);
uniform vec4 accent_color : source_color = vec4(1.0, 0.55, 0.14, 1.0);
uniform vec4 ink_color : source_color = vec4(0.08, 0.06, 0.14, 1.0);
uniform float spin_angle = 0.0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_mul : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float r = length(p);
	if (r > 1.0) {
		discard;
	}

	float c = cos(spin_angle);
	float s = sin(spin_angle);
	vec2 rp = vec2(p.x * c - p.y * s, p.x * s + p.y * c);
	float a = atan(rp.y, rp.x);

	// Counter-rotated inner coordinates.
	float c2 = cos(-spin_angle * 1.45);
	float s2 = sin(-spin_angle * 1.45);
	vec2 ip = vec2(p.x * c2 - p.y * s2, p.x * s2 + p.y * c2);
	float ia = atan(ip.y, ip.x);

	// Outer bold ink-sandwiched violet sigil ring.
	float d_out = abs(r - 0.88);
	float ring_out_ink = 1.0 - smoothstep(0.068, 0.082, d_out);
	float ring_out_fill = 1.0 - smoothstep(0.034, 0.048, d_out);

	// Inner counter-spinning segmented arcane ring.
	float d_mid = abs(r - 0.58);
	float dash = step(-0.22, sin(ia * 6.0));
	float ring_mid_ink = (1.0 - smoothstep(0.052, 0.066, d_mid)) * dash;
	float ring_mid_fill = (1.0 - smoothstep(0.024, 0.036, d_mid)) * dash;

	// 4-pointed geometric diamond star with sharp fox-ear points.
	float star_d = abs(rp.x) + abs(rp.y);
	float star_outer = (1.0 - smoothstep(0.76, 0.80, star_d)) * smoothstep(0.54, 0.58, star_d);
	float star_inner = (1.0 - smoothstep(0.71, 0.75, star_d)) * smoothstep(0.60, 0.64, star_d);

	// Stylized fox-mask ears / twin chevrons inside the center.
	vec2 fp = rp;
	float ear_l = (1.0 - smoothstep(0.035, 0.055, abs(fp.x + 0.16 + fp.y * 0.42))) * step(-0.26, fp.y) * step(fp.y, 0.24);
	float ear_r = (1.0 - smoothstep(0.035, 0.055, abs(fp.x - 0.16 - fp.y * 0.42))) * step(-0.26, fp.y) * step(fp.y, 0.24);
	float crest = clamp(ear_l + ear_r, 0.0, 1.0) * (1.0 - smoothstep(0.32, 0.36, r));

	// 6 orange fox-fire accent rune pips around the outer ring.
	float pip_angle = mod(a + 0.5235987, 1.0471975) - 0.5235987;
	vec2 pip_local = vec2(r - 0.74, pip_angle * 0.74);
	float pip_d = length(pip_local);
	float pip_ink = 1.0 - smoothstep(0.062, 0.075, pip_d);
	float pip_fill = 1.0 - smoothstep(0.034, 0.046, pip_d);

	float ink_mask = max(max(ring_out_ink, ring_mid_ink), max(star_outer, max(crest, pip_ink)));
	float violet_mask = max(max(ring_out_fill, ring_mid_fill), max(star_inner, crest * 0.85));

	// Soft tinted interior floor disc so the sigil stays legible on bright or dark tiles.
	float disc = (1.0 - smoothstep(0.84, 0.90, r)) * 0.20;
	float urgency = smoothstep(0.68, 1.0, progress);
	float pulse = 0.5 + 0.5 * sin(TIME * 20.0);

	vec3 col = ink_color.rgb;
	vec3 body_col = mix(main_color.rgb, core_color.rgb, 0.25 + urgency * pulse * 0.38);
	col = mix(col, body_col, violet_mask);
	col = mix(col, mix(accent_color.rgb, core_color.rgb, urgency * 0.4), pip_fill);

	float alpha = max(disc, max(ink_mask * 0.95, violet_mask * 0.98)) * alpha_mul;
	if (alpha < 0.02) {
		discard;
	}
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
