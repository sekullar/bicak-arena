shader_type canvas_item;
// Blood on the eye: each splash bends what is behind it, shines at its rim and runs down.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D splash_a : filter_linear;
uniform sampler2D splash_b : filter_linear;
uniform sampler2D normal_a : filter_linear;
uniform sampler2D normal_b : filter_linear;
uniform vec4 spots[12];
uniform float ages[12];
uniform float aspect = 1.78;

void fragment() {
	vec2 at = vec2(UV.x * aspect, UV.y);
	float cover = 0.0;
	vec2 bend = vec2(0.0);
	for (int i = 0; i < 12; i++) {
		float age = ages[i];
		if (age >= 1.0) {
			continue;
		}
		vec4 spot = spots[i];
		vec2 d = at - spot.xy - vec2(0.0, age * age * 0.16);
		// The upper part is drawn out as it runs.
		d.y /= d.y < 0.0 ? 1.0 + age * 1.4 : 1.0;
		d /= spot.z;
		float c = cos(spot.w), s = sin(spot.w);
		vec2 uv = mat2(vec2(c, s), vec2(-s, c)) * d + 0.5;
		if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
			continue;
		}
		float a = i % 2 == 0 ? textureLod(splash_a, uv, 0.0).a : textureLod(splash_b, uv, 0.0).a;
		vec2 n = (i % 2 == 0 ? textureLod(normal_a, uv, 0.0).rg : textureLod(normal_b, uv, 0.0).rg) * 2.0 - 1.0;
		a *= 1.0 - smoothstep(0.45, 1.0, age);
		if (a > cover) {
			cover = a;
			bend = mat2(vec2(c, -s), vec2(s, c)) * n;
		}
	}
	vec3 behind = textureLod(screen, SCREEN_UV + bend * 0.035, 0.0).rgb;
	float shine = pow(max(dot(normalize(vec3(bend, 0.55)), normalize(vec3(-0.5, -0.65, 0.55))), 0.0), 14.0);
	COLOR = vec4(behind * vec3(0.55, 0.05, 0.04) + vec3(0.075, 0.002, 0.002) + vec3(0.30, 0.16, 0.15) * shine, cover * 0.93);
}
