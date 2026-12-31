shader_type canvas_item;
render_mode unshaded;
// Over the whole picture, below the HUD.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
// How hard something hit just now.
uniform float jolt : hint_range(0.0, 1.0) = 0.0;
uniform float pain : hint_range(0.0, 1.0) = 0.0;
uniform float triumph : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = SCREEN_UV - 0.5;
	float r = dot(p, p);
	vec2 split = p * (0.0025 + jolt * 0.022) * r * 4.0;
	vec3 color = vec3(textureLod(screen, SCREEN_UV - split, 0.0).r, textureLod(screen, SCREEN_UV, 0.0).g,
			textureLod(screen, SCREEN_UV + split, 0.0).b);
	if (jolt > 0.05) {
		vec3 blur = color;
		for (int i = 1; i < 6; i++) {
			blur += textureLod(screen, SCREEN_UV - p * float(i) * 0.014 * jolt, 0.0).rgb;
		}
		color = mix(color, blur / 6.0, smoothstep(0.02, 0.3, r));
	}
	color *= 1.0 - smoothstep(0.14, 0.62, r) * 0.42;
	color = mix(color, vec3(0.55, 0.0, 0.02), smoothstep(0.08, 0.5, r) * pain * 0.6);
	color += vec3(1.0, 0.72, 0.36) * smoothstep(0.10, 0.5, r) * triumph * 0.55;
	COLOR = vec4(color, 1.0);
}
