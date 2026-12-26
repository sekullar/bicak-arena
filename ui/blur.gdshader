shader_type canvas_item;
// Blurred, darkened picture of the match behind a menu; darker on the left, where the text stands.
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float amount : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec3 sum = vec3(0.0);
	float level = 3.2 * amount;
	vec2 reach = SCREEN_PIXEL_SIZE * exp2(level) * 0.8;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			sum += textureLod(screen, SCREEN_UV + vec2(float(x), float(y)) * reach, level).rgb;
		}
	}
	sum /= 9.0;
	float grey = dot(sum, vec3(0.3, 0.59, 0.11));
	float dark = mix(0.62, 0.34, smoothstep(0.0, 0.9, UV.x));
	COLOR = vec4(mix(sum, mix(vec3(grey), sum, 0.55) * (1.0 - dark), amount), 1.0);
}
