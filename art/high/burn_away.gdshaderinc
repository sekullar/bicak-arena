// Added to the surface shader while a dead body burns away, see BodyFx.
uniform float burnt : hint_range(0.0, 1.0) = 0.0;
uniform vec4 ember : source_color = vec4(1.0, 0.5, 0.1, 1.0);

float burn_hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float burn_noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(burn_hash(cell), burn_hash(cell + vec3(1, 0, 0)), f.x), mix(burn_hash(cell + vec3(0, 1, 0)), burn_hash(cell + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(burn_hash(cell + vec3(0, 0, 1)), burn_hash(cell + vec3(1, 0, 1)), f.x), mix(burn_hash(cell + vec3(0, 1, 1)), burn_hash(cell + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// Cuts away what is gone and returns the glow of the border.
vec3 burn(vec3 at) {
	float left = smoothstep(0.18, 0.82, burn_noise(at * 9.0) * 0.6 + burn_noise(at * 23.0) * 0.4) - burnt * 1.12 + 0.02;
	if (left < 0.0) {
		discard;
	}
	float border = smoothstep(0.09, 0.0, left) * smoothstep(0.0, 0.06, burnt);
	return mix(ember.rgb, vec3(1.0, 0.95, 0.85), smoothstep(0.7, 1.0, border)) * border * 6.0;
}
