// Outlines of what a blow throws up. See BlowTheme. `x` runs across from -1 to 1, `y` from the root (0) to the tip (1).
// Returns how far inside the point is: above 0 is inside.
float blow_shape(int shape, float x, float y) {
	float a = abs(x);
	float width;
	if (shape == 0) { // Petal: broad, with a notch at the tip.
		width = 0.95 * pow(sin(3.14159 * pow(clamp(y, 0.0, 1.0), 1.35)), 0.55);
		return min(width - a, (1.0 - y) * 1.6 - max(0.0, 0.28 - a) * 0.75);
	}
	if (shape == 1) { // Leaf: slender and pointed.
		return 0.62 * sin(3.14159 * pow(clamp(y, 0.0, 1.0), 0.8)) - a;
	}
	if (shape == 2) { // Chip: a broken stone with straight edges.
		return min(min(0.85 - a - 0.35 * y, y * 1.4 + 0.10 + 0.4 * x), 0.92 - y + 0.25 * x);
	}
	if (shape == 3) { // Ash: a ragged flake.
		width = 0.72 * sin(3.14159 * clamp(y, 0.0, 1.0));
		return width - a - 0.16 * abs(sin(y * 19.0 + x * 5.0));
	}
	if (shape == 4) { // Feather: barbs on both sides of a quill.
		width = 0.55 * pow(sin(3.14159 * pow(clamp(y, 0.0, 1.0), 0.65)), 0.7);
		return max(width - a - 0.14 * step(0.72, fract(y * 9.0 - a * 2.2)), 0.05 - a);
	}
	if (shape == 5) { // Thorn: a claw, bent to one side.
		float bent = x - 0.55 * y * y + 0.15;
		return 0.62 * (1.0 - y) * smoothstep(0.0, 0.12, y) - abs(bent);
	}
	if (shape == 6) { // Bolt: a jagged stroke.
		float zig = abs(fract(y * 1.5) * 2.0 - 1.0) * 0.9 - 0.45;
		return 0.34 * (1.1 - y) - abs(x - zig);
	}
	// Wisp: a tongue that sways.
	return 0.55 * pow(1.0 - y, 0.7) * smoothstep(0.0, 0.2, y) - abs(x - 0.35 * sin(y * 5.0));
}
