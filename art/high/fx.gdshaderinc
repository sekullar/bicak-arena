// Shared by the ability effects in high quality.
uniform sampler2D fx_depth : hint_depth_texture, repeat_disable, filter_nearest;

// Soft where the effect enters the ground or a wall.
float fx_soft(vec2 screen, mat4 inv_projection, float own_depth, float reach) {
	vec4 behind = inv_projection * vec4(screen * 2.0 - 1.0, texture(fx_depth, screen).r, 1.0);
	return clamp((own_depth - behind.z / behind.w) / reach, 0.0, 1.0);
}

float fx_hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float fx_noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(fx_hash(cell), fx_hash(cell + vec3(1, 0, 0)), f.x), mix(fx_hash(cell + vec3(0, 1, 0)), fx_hash(cell + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(fx_hash(cell + vec3(0, 0, 1)), fx_hash(cell + vec3(1, 0, 1)), f.x), mix(fx_hash(cell + vec3(0, 1, 1)), fx_hash(cell + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fx_cloud(vec3 p) {
	return fx_noise(p) * 0.55 + fx_noise(p * 2.1 + 3.7) * 0.29 + fx_noise(p * 4.3 + 9.1) * 0.16;
}

// Bright parts shine, dark drawn borders fade away.
vec4 fx_shine(vec3 color, float alpha, float glow, float keep_dark) {
	float bright = max(color.r, max(color.g, color.b));
	// Deeper colours than the flat drawing; only the hottest parts stay white.
	color = pow(color, vec3(1.6));
	alpha *= mix(keep_dark, 1.0, smoothstep(0.14, 0.5, bright));
	return vec4(color * (1.0 + glow * smoothstep(0.35, 1.0, bright)), alpha);
}
