shader_type spatial;
// The inside of a sleeve or cape shows when an arm goes up.
render_mode cull_disabled;
// Sculpted bodies of the high quality, see SkinnedBody. Same light effects as surface.gdshader.

uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
// Red: what glows, and about a quarter for thin cloth; green: roughness; blue: metal.
uniform sampler2D kind_map : filter_linear_mipmap;
uniform vec4 glow_color : source_color = vec4(0.45, 0.80, 1.0, 1.0);
uniform float glow_energy = 5.0;
// 1: what glows does it in its own colour.
uniform float glow_own : hint_range(0.0, 1.0) = 0.0;
uniform float brightness = 1.0;
uniform vec4 rim_color : source_color = vec4(0.8, 0.9, 1.0, 1.0);
uniform float rim_strength = 0.10;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 aura_color : source_color = vec4(1.0);
uniform float aura : hint_range(0.0, 1.0) = 0.0;
// Thin cloth wins against what lies less than this under it, in metres: an elbow or a plate does not show through.
uniform float over = 0.07;

varying vec3 v_local_pos;

void vertex() {
	v_local_pos = VERTEX;
	float cloth = textureLod(kind_map, UV, 0.0).r;
	if (over > 0.0 && !IN_SHADOW_PASS && cloth > 0.12 && cloth < 0.40) {
		// Only its outside. A step straight towards the eye changes the depth and not the picture.
		float outside = smoothstep(0.0, 0.35, dot(normalize(VERTEX.xz + vec2(0.0, 0.0001)), NORMAL.xz));
		vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
		vec3 there = normalize(eye - VERTEX);
		VERTEX += there * over * outside * smoothstep(0.05, 0.45, dot(there, NORMAL));
	}
}

void fragment() {
	vec3 base = texture(color_map, UV).rgb * brightness;
	vec3 kind = texture(kind_map, UV).rgb;
	NORMAL_MAP = texture(normal_map, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
	// Thin cloth would throw dots of shadow on itself.
	LIGHT_VERTEX = VERTEX + normalize(NORMAL) * 0.025;
	// Folded skin in an armpit may look away from the camera: that is no edge.
	float facing = dot(NORMAL, VIEW);
	facing = facing < 0.0 ? min(-facing * 8.0, 1.0) : min(facing, 1.0);
	float edge = pow(1.0 - facing, 4.0);
	ALBEDO = mix(base, vec3(1.0), flash_amount);
	ROUGHNESS = clamp(kind.g, 0.16, 1.0);
	METALLIC = kind.b * 0.9;
	if (!FRONT_FACING) {
		if (kind.r > 0.12) {
			discard;
		}
		ALBEDO *= 0.85;
		ROUGHNESS = 1.0;
		METALLIC = 0.0;
		kind.r = 0.0;
		facing = 1.0;
		edge = 0.0;
	}
	EMISSION = mix(glow_color.rgb, base, glow_own) * smoothstep(0.45, 0.85, kind.r) * glow_energy + rim_color.rgb * edge * rim_strength + vec3(flash_amount * 1.1);
	if (aura > 0.0) {
		EMISSION += aura_color.rgb * aura * (0.10 + 3.2 * pow(1.0 - facing, 1.8));
	}
}
