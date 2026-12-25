shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded, shadows_disabled, ambient_light_disabled;
// Dark smoke in the shape of a body with a glowing rim. Same look in both graphics qualities.

uniform vec4 body_color : source_color = vec4(0.015, 0.03, 0.03, 1.0);
uniform vec4 rim_color : source_color = vec4(0.25, 1.0, 0.55, 1.0);

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * (0.006 + 0.012 * sin(place.y * 19.0 + TIME * 7.0));
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.4);
	float smoke = sin(place.y * 13.0 - TIME * 5.0 + sin(place.x * 9.0 + TIME * 3.0)) * 0.5 + 0.5;
	ALBEDO = mix(body_color.rgb, rim_color.rgb, clamp(rim * (0.55 + 0.45 * smoke), 0.0, 1.0));
	ALPHA = clamp(0.80 + rim * 0.2 - 0.18 * smoke, 0.0, 0.95);
}
