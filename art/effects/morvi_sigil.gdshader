shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// Morvi soul sigil on the ground: rotating crow with spread wings, dagger ticks and a ring
// that is consumed clockwise to show the remaining time. Quad UV spans the unit floor quad.

uniform vec4 main_color : source_color = vec4(0.58, 0.22, 0.98, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.88, 1.0, 1.0);
uniform vec4 glow_color : source_color = vec4(0.96, 0.36, 1.0, 1.0);
uniform vec4 gold_color : source_color = vec4(0.86, 0.70, 0.34, 1.0);
uniform vec4 ink_color : source_color = vec4(0.06, 0.02, 0.12, 1.0);
uniform float spin_angle = 0.0;
uniform float remaining : hint_range(0.0, 1.0) = 1.0;
uniform float alpha_mul : hint_range(0.0, 1.0) = 1.0;

// Distance to a segment.
float seg_d(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

// Signed distance to a convex-ish triangle (negative inside).
float tri_sd(vec2 p, vec2 a, vec2 b, vec2 c) {
	vec2 e0 = b - a;
	vec2 e1 = c - b;
	vec2 e2 = a - c;
	vec2 v0 = p - a;
	vec2 v1 = p - b;
	vec2 v2 = p - c;
	vec2 pq0 = v0 - e0 * clamp(dot(v0, e0) / dot(e0, e0), 0.0, 1.0);
	vec2 pq1 = v1 - e1 * clamp(dot(v1, e1) / dot(e1, e1), 0.0, 1.0);
	vec2 pq2 = v2 - e2 * clamp(dot(v2, e2) / dot(e2, e2), 0.0, 1.0);
	float s = sign(e0.x * e2.y - e0.y * e2.x);
	vec2 d = min(min(vec2(dot(pq0, pq0), s * (v0.x * e0.y - v0.y * e0.x)),
			vec2(dot(pq1, pq1), s * (v1.x * e1.y - v1.y * e1.x))),
			vec2(dot(pq2, pq2), s * (v2.x * e2.y - v2.y * e2.x)));
	return -sqrt(d.x) * sign(d.y);
}

// Crow seen from above, beak pointing to +y. q already mirrored (q.x >= 0).
float crow_sd(vec2 q) {
	// Body and head.
	float body = length((q - vec2(0.0, -0.02)) * vec2(1.0, 0.62)) - 0.13;
	float head = length(q - vec2(0.0, 0.17)) - 0.075;
	float beak = tri_sd(q, vec2(0.035, 0.20), vec2(0.0, 0.40), vec2(-0.035, 0.20));
	// Wing: leading edge sweeps out, trailing edge is cut into feather points.
	float w0 = tri_sd(q, vec2(0.05, 0.12), vec2(0.62, 0.08), vec2(0.10, -0.06));
	float w1 = tri_sd(q, vec2(0.10, 0.02), vec2(0.58, 0.02), vec2(0.40, -0.22));
	float w2 = tri_sd(q, vec2(0.10, -0.02), vec2(0.44, -0.10), vec2(0.20, -0.30));
	float w3 = tri_sd(q, vec2(0.08, -0.04), vec2(0.26, -0.14), vec2(0.06, -0.34));
	float wing = min(min(w0, w1), min(w2, w3));
	// Tail fan.
	float t0 = tri_sd(q, vec2(0.0, -0.10), vec2(0.15, -0.46), vec2(0.0, -0.30));
	float t1 = tri_sd(q, vec2(0.0, -0.08), vec2(0.06, -0.52), vec2(-0.06, -0.52));
	float tail_f = min(t0, t1);
	return min(min(min(body, head), min(beak, wing)), tail_f);
}

void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float r = length(p);
	if (r > 1.0) {
		discard;
	}

	float c = cos(spin_angle);
	float s = sin(spin_angle);
	vec2 rp = vec2(p.x * c - p.y * s, p.x * s + p.y * c);
	float ang = atan(p.x, -p.y); // 0 at the top, grows clockwise
	float frac_ang = (ang < 0.0 ? ang + 6.2831853 : ang) / 6.2831853;

	// Outer ring: bright part is the remaining time, the consumed part is dim ink.
	float d_ring = abs(r - 0.90);
	float ring_ink = 1.0 - smoothstep(0.065, 0.080, d_ring);
	float ring_fill = 1.0 - smoothstep(0.032, 0.046, d_ring);
	float alive = step(frac_ang, remaining);
	float head_glow = exp(-abs(frac_ang - remaining) * 60.0) * step(0.001, remaining);

	// Dagger ticks pointing inward, counter-rotating.
	float c2 = cos(-spin_angle * 0.7);
	float s2 = sin(-spin_angle * 0.7);
	vec2 tp = vec2(p.x * c2 - p.y * s2, p.x * s2 + p.y * c2);
	float ta = atan(tp.x, tp.y);
	float sector = 6.2831853 / 8.0;
	float la = mod(ta + sector * 0.5, sector) - sector * 0.5;
	vec2 tl = vec2(r * sin(la), r * cos(la));
	float tick = tri_sd(tl, vec2(-0.045, 0.84), vec2(0.045, 0.84), vec2(0.0, 0.66));
	float tick_ink = 1.0 - smoothstep(0.010, 0.020, tick);
	float tick_fill = 1.0 - smoothstep(-0.014, -0.006, tick);

	// Thin inner ring.
	float d_in = abs(r - 0.58);
	float in_ink = (1.0 - smoothstep(0.030, 0.040, d_in)) * 0.9;
	float in_fill = (1.0 - smoothstep(0.010, 0.018, d_in)) * step(0.35, sin(atan(rp.y, rp.x) * 12.0 + 1.0));

	// Crow sigil in the middle.
	vec2 cq = vec2(abs(rp.x), rp.y) * 1.38;
	float cd = crow_sd(cq) / 1.38;
	float crow_ink = 1.0 - smoothstep(0.012, 0.022, cd);
	float crow_fill = 1.0 - smoothstep(-0.016, -0.006, cd);
	float crow_rim = crow_fill * smoothstep(-0.05, -0.018, cd);
	float eye = 1.0 - smoothstep(0.012, 0.022, length(vec2(abs(rp.x), rp.y) * 1.38 - vec2(0.03, 0.18)) / 1.38);
	float feather_cut = step(0.90, sin(rp.y * 42.0 + abs(rp.x) * 9.0)) * 0.3;

	float disc = (1.0 - smoothstep(0.84, 0.92, r)) * 0.30;

	float ink_mask = max(max(ring_ink, tick_ink * 0.9), max(in_ink, crow_ink));
	vec3 col = ink_color.rgb;
	float a = max(ink_mask, disc);

	vec3 ring_col = mix(vec3(0.20, 0.10, 0.32), mix(main_color.rgb, glow_color.rgb, 0.4), alive);
	ring_col = mix(ring_col, core_color.rgb, head_glow);
	col = mix(col, ring_col, ring_fill);
	col = mix(col, mix(main_color.rgb, glow_color.rgb, 0.35), tick_fill);
	col = mix(col, main_color.rgb, in_fill);

	vec3 crow_col = mix(main_color.rgb * 0.55, main_color.rgb, 0.5 + 0.5 * rp.y);
	crow_col -= vec3(feather_cut);
	crow_col = mix(crow_col, glow_color.rgb, crow_rim);
	col = mix(col, crow_col, crow_fill);
	col = mix(col, gold_color.rgb, eye);
	col = mix(col, core_color.rgb, eye * 0.4);

	a = max(a, max(ring_fill, max(crow_fill, tick_fill)));
	ALBEDO = col;
	ALPHA = clamp(a * alpha_mul, 0.0, 1.0);
}
