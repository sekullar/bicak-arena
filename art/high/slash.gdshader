shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, fog_disabled;
// High quality of the light behind a blade: a white-hot edge that cools through the colour of the
// character to dark red-hot shreds. Same parameters and UV as art/toon/slash.gdshader.

uniform vec4 tint : source_color = vec4(0.6, 0.9, 1.0, 1.0);
uniform float left = 1.0;
uniform float glow = 1.0;
uniform float seed = 0.0;
// Into how many strands the light tears; 0 keeps it whole.
uniform float strands = 0.0;
// 1 in the moment in which the blade meets a body.
uniform float white : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = clamp(UV, 0.0, 1.0);
	// COLOR.r is what is left of this part alone.
	float gone = 1.0 - clamp(left, 0.0, 1.0) * COLOR.r;
	// The older part tears into ragged strands that drift apart.
	float drift = (noise(vec2(p.x * 4.0 + seed, 3.0)) - 0.5) * 0.16 * (1.0 - p.x);
	float rag = noise(vec2(p.x * 1.6 + seed, (p.y + drift) * strands)) * 0.75 + noise(vec2(p.x * 5.0 - seed, (p.y + drift) * strands * 2.3)) * 0.25;
	float loose = smoothstep(0.96, 0.30, p.x) * 0.52 + gone * 0.34;
	float shred = mix(1.0, smoothstep(loose - 0.10, loose + 0.06, rag + 0.04), step(0.5, strands));
	// The flames are drawn back along the cut while it fades.
	float flow = noise(vec2(p.x * 3.0 - gone * 1.6 + seed, p.y * 9.0 + seed)) * 0.55
			+ noise(vec2(p.x * 7.0 - gone * 3.0 - seed, p.y * 26.0)) * 0.30 + noise(vec2(p.x * 16.0, p.y * 70.0 + seed)) * 0.15;
	float width = mix(0.12, 1.25, smoothstep(0.0, 0.7, p.x));
	float across = p.y / width + (flow - 0.5) * 0.35 * smoothstep(0.05, 0.5, p.y);
	float edge = smoothstep(0.0, 0.025, p.y + 0.008);
	float core = smoothstep(0.10, 0.01, across) * edge;
	float body = pow(clamp(1.0 - across, 0.0, 1.0), 1.6) * edge;
	// Heat: young and outside is hot.
	float heat = clamp(core * 1.1 + body * (0.35 + flow * 0.65) * mix(0.25, 1.0, p.x) - gone * 0.55, 0.0, 1.0);
	// It breaks up from the old end.
	float torn = smoothstep(0.0, 0.16, flow + p.x * 0.45 + 0.25 - gone * 1.55);
	float alive = smoothstep(0.0, 0.35, p.x) * torn * shred;
	vec3 hue = tint.rgb / max(max(tint.r, tint.g), max(tint.b, 0.01));
	vec3 deep = pow(hue, vec3(2.4)) * 0.7;
	vec3 color = mix(deep, hue, smoothstep(0.08, 0.5, heat));
	color = mix(color, mix(hue, vec3(1.0), 0.72), smoothstep(0.70, 1.0, heat));
	// The outer end runs into a cooler, darker hue with soot behind it, so that it stands out from bright walls.
	float fringe = smoothstep(0.42, 0.10, heat) * (1.0 - core);
	color = mix(color, mix(deep, vec3(0.30, 0.06, 0.34), 0.45), fringe * 0.7);
	float power = mix(0.6, 3.8, heat * heat) * mix(0.5, 1.0, glow / 2.6);
	color = mix(color, vec3(1.0), white);
	power = mix(power, 4.2, white * 0.8);
	float shape = clamp(max(core, body * (0.35 + flow)), 0.0, 1.0) * alive * tint.a;
	// Adds light and hides only a little of what lies behind.
	ALBEDO = color * power * shape;
	ALPHA = clamp(shape * mix(0.45, 1.1, fringe), 0.0, 0.75);
}
