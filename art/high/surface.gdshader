shader_type spatial;
render_mode cull_back;
// High quality version of toon.gdshader with the same parameters: real light, scanned surface detail.
// Graphics puts this code into the toon shader, so every material of the game follows at once.

global uniform sampler2DArray surface_details : filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float specular_size : hint_range(0.0, 0.5) = 0.0;
uniform float metal_sheen : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rim_color : source_color = vec4(1.0, 0.98, 0.94, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.24;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy : hint_range(0.0, 8.0) = 0.0;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float gradient_strength : hint_range(0.0, 0.8) = 0.18;
uniform float gradient_min_y = -0.45;
uniform float gradient_max_y = 0.55;
uniform vec4 gradient_bottom_tint : source_color = vec4(0.76, 0.74, 0.86, 1.0);
uniform vec4 gradient_top_tint : source_color = vec4(1.08, 1.05, 1.00, 1.0);
uniform float cavity_strength : hint_range(0.0, 1.0) = 1.0;

// Layer of surface_details; -1 chooses leather or metal for characters and weapons.
uniform int surface = -1;
// Layer for clothes, hair and skin of characters; -1 is leather. Set by ToonMaterial.dress.
uniform int weave = -1;
uniform float weave_scale = 3.0;
// 1 for cloth: no shine, but a soft bright edge.
uniform float cloth : hint_range(0.0, 1.0) = 0.0;
// Light that comes through from behind.
uniform float thin : hint_range(0.0, 1.0) = 0.0;
// Repeats per metre.
uniform float surface_scale = 2.2;
uniform float relief : hint_range(0.0, 3.0) = 1.0;
// Edge of the slabs on floors and walls in metres, 0 for none.
uniform float slab_size = 0.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_pos;
varying vec3 v_normal;
varying vec3 v_local_pos;
// Where the surface lies on its material; skin that bends takes the material along.
varying vec3 v_cloth_pos;

// Light that runs over the body while it uses its power.
uniform vec4 aura_color : source_color = vec4(1.0);
uniform float aura : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	v_pos = VERTEX;
	v_normal = NORMAL;
	v_local_pos = CUSTOM0.w > 0.5 ? CUSTOM0.xyz : VERTEX;
	v_cloth_pos = CUSTOM0.w > 1.5 ? CUSTOM0.xyz : VERTEX;
}

// Distance to the nearest joint and a random value for the slab.
vec2 slab(vec2 at) {
	vec2 cell = at / slab_size;
	cell.x += 0.5 * step(1.0, mod(cell.y, 2.0));
	vec2 id = floor(cell);
	vec2 inside = min(fract(cell), 1.0 - fract(cell)) * slab_size;
	return vec2(min(inside.x, inside.y), fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453));
}

// Dents of a small hammer: the way to the middle of the nearest one, and its random value.
vec4 dent(vec3 at) {
	vec3 cell = floor(at - 0.5);
	vec4 best = vec4(0.0, 0.0, 0.0, 9.0);
	float chance = 0.5;
	for (int i = 0; i < 8; i++) {
		vec3 id = cell + vec3(float(i & 1), float((i >> 1) & 1), float(i >> 2));
		vec3 random = fract(sin(vec3(dot(id, vec3(127.1, 311.7, 74.7)), dot(id, vec3(269.5, 183.3, 246.1)), dot(id, vec3(113.5, 271.9, 124.6)))) * 43758.5453);
		vec3 way = id + 0.25 + random * 0.5 - at;
		float far = dot(way, way);
		if (far < best.w) {
			best = vec4(way, far);
			chance = random.x;
		}
	}
	return vec4(best.xyz, chance);
}

void fragment() {
	bool own = surface < 0;
	float metal = smoothstep(0.1, 0.6, metal_sheen);
	float layer = own ? (metal > 0.5 ? 13.0 : max(float(weave), 0.0)) : float(surface);

	vec3 normal = normalize(v_normal);
	vec3 weight = pow(abs(normal), vec3(6.0));
	weight /= weight.x + weight.y + weight.z;
	vec3 at = v_cloth_pos * (own && metal < 0.5 ? weave_scale : surface_scale);
	vec4 on_x = texture(surface_details, vec3(at.zy, layer));
	vec4 on_y = texture(surface_details, vec3(at.xz, layer));
	vec4 on_z = texture(surface_details, vec3(at.xy, layer));
	vec4 detail = on_x * weight.x + on_y * weight.y + on_z * weight.z;
	// A second, much larger reading hides the repetition.
	float large = own ? texture(surface_details, vec3(v_local_pos.xy * vec2(0.9, 0.7) + v_local_pos.z * 0.6, 13.0)).r : texture(surface_details, vec3((weight.y > 0.5 ? at.xz : vec2(at.x + at.z, at.y)) * 0.137, layer)).r;

	vec3 base = albedo_color.rgb * mix(vec3(1.0), COLOR.rgb, cavity_strength);
	float height = clamp((v_local_pos.y - gradient_min_y) / max(gradient_max_y - gradient_min_y, 0.01), 0.0, 1.0);
	base *= mix(vec3(1.0), mix(gradient_bottom_tint.rgb, gradient_top_tint.rgb, smoothstep(0.0, 1.0, height)), gradient_strength);
	// The colours were chosen for flat light. Real light needs calmer ones.
	float grey = dot(base, vec3(0.299, 0.587, 0.114));
	base = mix(vec3(grey), base, own ? mix(0.80, 0.90, metal) : 0.66) * (own ? 0.66 : 0.56);
	float tone = dot(COLOR.rgb, vec3(0.333));
	float worn = 0.0;
	float polish = 1.0;
	if (own && emission_energy < 0.01) {
		// Dirt gathers in the hollows and in patches, edges are rubbed bare.
		float dirt = smoothstep(0.52, 0.30, large) * 0.5 + smoothstep(0.95, 0.70, tone) * 0.45;
		base = mix(base, vec3(0.055, 0.046, 0.038), clamp(dirt, 0.0, 0.62) * mix(0.8, 1.0, metal));
		worn = smoothstep(1.0, 1.10, tone + (large - 0.5) * 0.22);
		base = mix(base, base * 1.35 + 0.035, worn * mix(0.35, 0.8, metal));
	}
	vec3 forged = vec3(0.0);
	if (own && metal > 0.5 && emission_energy < 0.01) {
		// Gold, bronze and dark iron are hammered, bright blades show the folds of their steel.
		float warm = max(smoothstep(0.12, 0.30, albedo_color.r - albedo_color.b), smoothstep(0.62, 0.42, albedo_color.g));
		// Dents smaller than a few pixels, far away or on a surface that turns away, would only flicker.
		vec3 step_ = fwidth(v_cloth_pos) * 64.0;
		float near = 1.0 - smoothstep(0.12, 0.35, max(step_.x, max(step_.y, step_.z)));
		near *= smoothstep(0.15, 0.45, abs(dot(normalize(NORMAL), VIEW)));
		vec4 hollow = dent(v_cloth_pos * 64.0);
		forged = (hollow.xyz - normal * dot(hollow.xyz, normal)) * 0.30 * warm * near;
		vec3 along = v_cloth_pos * 5.0;
		float folds = texture(surface_details, vec3(along.zy, 14.0)).r * weight.x + texture(surface_details, vec3(along.xz, 14.0)).r * weight.y + texture(surface_details, vec3(along.xy, 14.0)).r * weight.z;
		folds = smoothstep(0.36, 0.64, folds) - 0.5;
		base *= 1.0 + (folds * 0.34 * (1.0 - warm) + (hollow.w - 0.5) * 0.16 * warm) * near;
		polish = mix(0.58 - folds * 0.30, 0.85 + (hollow.w - 0.5) * 0.3, warm);
	}
	base *= mix(1.0, detail.r * 2.0, own ? mix(0.95, 0.75, metal) : 1.0) * mix(0.72, 1.28, large);

	float rough = mix(clamp(detail.g + (own ? 0.02 : 0.12), 0.08, 1.0), clamp(detail.g * 0.62, 0.12, 0.7), metal);
	if (own && metal < 0.5 && specular_size > 0.02) {
		rough *= 0.62;
	}
	rough = mix(rough, mix(0.74, 1.0, detail.g), own ? cloth : 0.0);
	rough = mix(rough, rough * 0.6, worn * metal) * polish;
	// The tread of the scanned plate would be far too coarse on a blade.
	float strength = relief * (own && metal > 0.5 ? 0.25 : 1.0) * (1.0 - smoothstep(18.0, 60.0, length(VERTEX)) * 0.6);

	float joint = 0.0;
	if (slab_size > 0.0) {
		vec2 plane = weight.y > 0.5 ? v_pos.xz : (weight.x > weight.z ? v_pos.zy : v_pos.xy);
		vec2 found = slab(plane);
		float soft = fwidth(found.x) + 0.004;
		joint = 1.0 - smoothstep(0.012, 0.012 + soft, found.x);
		base *= mix(0.84, 1.10, found.y) * (1.0 - joint * 0.62);
		rough = mix(rough * mix(0.8, 1.1, found.y), 0.95, joint);
	}

	float wet = 0.0;
	if (wetness > 0.0) {
		float low_place = texture(surface_details, vec3(v_pos.xz * 0.043, 8.0)).r;
		wet = smoothstep(0.40, 0.56, low_place) * smoothstep(0.8, 0.98, normal.y) * wetness;
		rough = mix(rough * mix(1.0, 0.7, wetness), 0.03, wet);
		base *= mix(1.0, 0.45, wet);
		strength *= 1.0 - wet * 0.95;
	}

	vec3 bump = vec3(0.0);
	vec2 slope = vec2(on_x.b - 0.5, 0.5 - on_x.a) * 2.0;
	bump += vec3(0.0, slope.y, slope.x) * weight.x;
	slope = vec2(on_y.b - 0.5, 0.5 - on_y.a) * 2.0;
	bump += vec3(slope.x, 0.0, slope.y) * weight.y;
	slope = vec2(on_z.b - 0.5, 0.5 - on_z.a) * 2.0;
	bump += vec3(slope.x, slope.y, 0.0) * weight.z;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(normal + bump * strength + forged), 0.0)).xyz);

	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// A fine edge of light keeps fighters readable without the drawn outline.
	vec3 edge = own ? rim_color.rgb * mix(vec3(1.0), base * 2.0, 0.6) * pow(1.0 - facing, 4.0) * rim_strength * 0.32 : vec3(0.0);

	base *= 1.0 + (own ? cloth * 0.7 * pow(1.0 - facing, 2.5) : 0.0);
	ALBEDO = mix(base, vec3(1.0), flash_amount);
	METALLIC = metal * 0.9;
	ROUGHNESS = rough;
	SPECULAR = own ? mix(0.5, 0.18, cloth) : 0.5;
	BACKLIGHT = base * thin;
	AO = clamp(dot(COLOR.rgb, vec3(0.333)) * mix(0.7, 1.15, detail.r * 1.6) * (1.0 - joint * 0.5), 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.25;
	EMISSION = emission_color.rgb * emission_energy * (own ? 1.5 : 1.0) + edge + vec3(flash_amount * 1.6);
	if (aura > 0.0) {
		EMISSION += aura_color.rgb * aura * (0.10 + 3.2 * pow(1.0 - facing, 1.8)) * mix(0.5, 1.5, large);
	}
}
