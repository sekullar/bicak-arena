shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

// Almost invisible body: only a rippling rim, and only from close by.
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float wave = 0.5 + 0.5 * sin(VERTEX.y * 22.0 + TIME * 9.0 + sin(VERTEX.x * 14.0));
	float near = 1.0 - smoothstep(4.0, 13.0, length(VERTEX));
	ALBEDO = mix(vec3(0.72, 0.42, 1.0), vec3(1.0), wave * 0.4);
	ALPHA = rim * mix(0.06, 0.5, near) * (0.4 + 0.6 * wave);
}
