shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
// Lightning: a thin white channel in a wide glow. UV.x runs across the ribbon.

void fragment() {
	float off = abs(UV.x * 2.0 - 1.0);
	float glow = pow(max(0.0, 1.0 - off), 3.0) * 0.16;
	float arc = smoothstep(0.20, 0.04, off);
	float core = smoothstep(0.075, 0.02, off);
	ALBEDO = COLOR.rgb * (glow * 2.0 + arc * 1.6) + vec3(1.0, 0.97, 0.88) * core * 6.0;
	ALPHA = clamp(glow * 2.0 + arc * 0.7 + core, 0.0, 1.0) * COLOR.a;
}
