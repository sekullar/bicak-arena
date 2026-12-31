shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;
// The witch and the mimic. Their own textures only know the large forms; threads, pores and wrinkles are laid
// over them from photographs, projected from three sides in the pose the model was made in (CUSTOM0, CUSTOM1), so
// that they stick to the body however it bends.

uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D cloth_colour : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cloth_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hide_colour : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hide_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stains : filter_linear_mipmap_anisotropic, repeat_enable;
// Repeats per unit of the model (about two metres).
uniform float cloth_tiles = 9.0;
uniform float hide_tiles = 9.0;
uniform float cloth_depth = 1.0;
uniform float hide_depth = 1.0;
uniform float hide_wet = 0.0;
uniform float metres = 2.0;
// 0 for somebody who is dressed from head to foot.
uniform float bare = 1.0;

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = CUSTOM0.xyz;
	facing = CUSTOM1.xyz;
}

vec3 around(sampler2D map, vec3 at, vec3 w) {
	return texture(map, at.zy).rgb * w.x + texture(map, at.xz).rgb * w.y + texture(map, at.xy).rgb * w.z;
}

// How the surface rises along each axis of the model.
vec3 slope(sampler2D map, vec3 at, vec3 w) {
	vec2 a = texture(map, at.zy).rg * 2.0 - 1.0;
	vec2 b = texture(map, at.xz).rg * 2.0 - 1.0;
	vec2 c = texture(map, at.xy).rg * 2.0 - 1.0;
	return -(vec3(0.0, a.y, a.x) * w.x + vec3(b.x, 0.0, -b.y) * w.y + vec3(c.x, c.y, 0.0) * w.z);
}

void fragment() {
	vec3 w = pow(abs(normalize(facing)), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 base = texture(colour, UV).rgb;
	// What the baked texture still has of edges, brought out.
	base = max(base + (base - texture(colour, UV, 2.0).rgb) * 0.7, base * 0.45);
	// Flesh is warm or pale, cloth neither.
	float flesh = max(smoothstep(0.16, 0.42, (base.r - base.b) / max(base.r, 0.01)) * smoothstep(0.012, 0.05, base.r),
			smoothstep(0.05, 0.11, base.r) * smoothstep(0.02, 0.12, (base.r - base.b) / max(base.r, 0.01)));
	// Of the dressed only what is plainly skin: the hands.
	flesh = mix(smoothstep(0.5, 0.65, (base.r - base.b) / max(base.r, 0.01)) * smoothstep(0.08, 0.16, base.r), flesh, bare);

	vec3 thread = around(cloth_colour, place * cloth_tiles, w);
	vec3 pores = around(hide_colour, place * hide_tiles, w);
	float t = dot(thread, vec3(0.333)) / max(dot(textureLod(cloth_colour, vec2(0.5), 9.0).rgb, vec3(0.333)), 0.02);
	float p = dot(pores, vec3(0.333)) / max(dot(textureLod(hide_colour, vec2(0.5), 9.0).rgb, vec3(0.333)), 0.004);
	float old = around(stains, place * 2.3, w).r;
	float fine = around(stains, place * 9.7, w).r;

	vec3 cloth = base * mix(1.0, clamp(t, 0.15, 2.2), 0.85) * mix(0.62, 1.25, smoothstep(0.2, 0.75, old * 0.65 + fine * 0.35));
	vec3 skin = base * mix(1.0, clamp(p, 0.3, 1.8), 0.6);
	// The bare hands of the dressed came out as orange as rubber: down to the colour of skin.
	skin = mix(skin, dot(skin, vec3(0.4, 0.45, 0.15)) * vec3(1.32, 0.94, 0.74), 0.72 * (1.0 - bare));
	// Blotched: dead blood under it here, bloodless there.
	skin = mix(skin, skin * vec3(0.72, 0.42, 0.44), smoothstep(0.45, 0.8, old) * 0.75);
	skin = mix(skin, skin * vec3(0.7, 0.78, 0.74), smoothstep(0.55, 0.25, fine) * 0.45);
	ALBEDO = mix(cloth, skin, flesh);

	vec3 rise = mix(slope(cloth_normal, place * cloth_tiles, w) * cloth_depth, slope(hide_normal, place * hide_tiles, w) * hide_depth, flesh);
	// From the model's axes into the view: by how both run across the screen.
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	float hx = dot(rise, dFdx(place)) * metres;
	float hy = dot(rise, dFdy(place)) * metres;
	vec3 n = normalize(NORMAL);
	vec3 r1 = cross(dy, n);
	vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	NORMAL = normalize(abs(det) * n - sign(det) * (hx * r1 + hy * r2) + n * 1e-9);
	NORMAL_MAP = texture(detail, UV).rgb;
	ROUGHNESS = mix(0.94, mix(0.56, 0.3, hide_wet) + 0.2 * (1.0 - clamp(p, 0.0, 1.0)), flesh);
	SPECULAR = mix(0.2, 0.5, flesh);
}
