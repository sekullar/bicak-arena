class_name HanzWeapon
extends RefCounted
## Materials and the katana shared by Hanz's model and viewmodel.

## Course of the ultimate, shared by the rules, the body and the hands: calling the dragon, its leap, the climb
## up to the cut. Here, because models must not depend on the abilities.
const DRAGON_WINDUP := 0.4
const DRAGON_LEAP := 0.5
const DRAGON_CLIMB := 0.6

const ARMOR := Color(0.075, 0.13, 0.30)
const COAT := Color(0.07, 0.34, 0.86)
const IRON := Color(0.17, 0.19, 0.24)
const MASK_STEEL := Color(0.62, 0.68, 0.78)
const HAIR := Color(0.93, 0.95, 0.98)
const CLOTH := Color(0.085, 0.10, 0.17)
const CORD := Color(0.86, 0.93, 1.0)
const GOLD := Color(0.95, 0.74, 0.26)
const MASK := Color(0.90, 0.92, 0.95)
const GLOW := Color(0.45, 0.82, 1.0)
const STEEL := Color(0.80, 0.87, 0.95)
## Height of the point above the middle of the grip.
const TIP := 1.02


static func armor(outline := 0.012, distance_scale := 0.0022) -> ShaderMaterial:
	# Lacquered iron.
	var mat := ToonMaterial.create_metal(ARMOR, outline, distance_scale)
	mat.set_shader_parameter("metal_sheen", 0.35)
	mat.set_shader_parameter("rim_color", Color(0.45, 0.70, 1.0))
	return ToonMaterial.with_shadow_tint(mat, Color(0.16, 0.18, 0.46), 0.18)


static func coat(outline := 0.012, distance_scale := 0.0022) -> ShaderMaterial:
	var mat := ToonMaterial.create(COAT, outline, 0.0, 0.26, Color.BLACK, 0.0, distance_scale)
	mat.set_shader_parameter("rim_color", Color(0.55, 0.85, 1.0))
	return ToonMaterial.dress(ToonMaterial.with_shadow_tint(mat, Color(0.10, 0.16, 0.55), 0.2), ToonMaterial.Kind.WOOL)


static func iron(outline := 0.010, distance_scale := 0.0022) -> ShaderMaterial:
	return ToonMaterial.with_detail_outline(ToonMaterial.create_metal(IRON, outline, distance_scale), 0.6)


static func hair(outline := 0.010, distance_scale := 0.0022) -> ShaderMaterial:
	return ToonMaterial.dress(ToonMaterial.create(HAIR, outline, 0.0, 0.20, Color.BLACK, 0.0, distance_scale), ToonMaterial.Kind.HAIR)


static func cloth(outline := 0.014, distance_scale := 0.0022) -> ShaderMaterial:
	var mat := ToonMaterial.create(CLOTH, outline, 0.0, 0.30, Color.BLACK, 0.0, distance_scale)
	mat.set_shader_parameter("rim_color", Color(0.45, 0.62, 1.0))
	return ToonMaterial.dress(ToonMaterial.with_shadow_tint(mat, Color(0.20, 0.18, 0.42), 0.22), ToonMaterial.Kind.WOOL)


static func cord(outline := 0.010, distance_scale := 0.0022) -> ShaderMaterial:
	return ToonMaterial.dress(ToonMaterial.create(CORD, outline, 0.0, 0.22, Color.BLACK, 0.0, distance_scale), ToonMaterial.Kind.LINEN)


static func gold(outline := 0.010, distance_scale := 0.0022) -> ShaderMaterial:
	return ToonMaterial.with_detail_outline(ToonMaterial.create_metal(GOLD, outline, distance_scale), 0.6)


static func mask(outline := 0.010, distance_scale := 0.0022) -> ShaderMaterial:
	return ToonMaterial.with_detail_outline(ToonMaterial.create_metal(MASK_STEEL, outline, distance_scale), 0.6)


static func steel(outline := 0.008, distance_scale := 0.0020) -> ShaderMaterial:
	return ToonMaterial.with_detail_outline(ToonMaterial.create_metal(STEEL, outline, distance_scale), 0.6)


static func glow(outline := 0.006, distance_scale := 0.0020) -> ShaderMaterial:
	return ToonMaterial.with_detail_outline(
			ToonMaterial.create_emissive(GLOW, Color(0.12, 0.45, 1.0), 1.7, outline, distance_scale), 0.4)


## [y, z of the back, z of the edge] along the blade: the back bends away from the edge at -Z.
static func _profile(t: float) -> Vector3:
	var bend := 0.095 * t * t
	var width := lerpf(0.050, 0.038, t)
	var back := bend + width * 0.5
	var edge := bend - width * 0.5
	# The point: the edge runs up to the back.
	edge = lerpf(edge, back - 0.001, smoothstep(0.93, 1.0, t))
	return Vector3(lerpf(0.10, TIP, t), back, edge)


## Moves along the bend of the blade, which is part of a circle: whatever slides like this stays in its scabbard.
static func slide(distance: float) -> Transform3D:
	const RADIUS := 0.92 * 0.92 / (2.0 * 0.095)
	var centre := Vector3(0.0, 0.10, RADIUS)
	var turn := Basis(Vector3.RIGHT, distance / RADIUS)
	return Transform3D(turn, centre - turn * centre)


## Scabbard in the same space as the katana it covers: [mesh, material name].
static func scabbard_parts() -> Array:
	return [
		[MorviWeapon.merge_cached("hanz_scabbard", func() -> Array:
			var points := PackedVector3Array()
			var widths := PackedFloat32Array()
			var tones := PackedFloat32Array()
			for i in 12:
				var t := i / 11.0
				var p := _profile(t * 0.99)
				points.append(Vector3(0.0, lerpf(0.105, 1.06, t), (p.y + p.z) * 0.5))
				widths.append(lerpf(0.034, 0.025, t))
				tones.append(lerpf(1.06, 0.92, t))
			return [[ToonSculpt.curved_tube_shaded(points, widths, tones, 12, Vector2(0.62, 1.1)), Transform3D.IDENTITY]]), "armor"],
		[MorviWeapon.merge_cached("hanz_scabbard_gold", func() -> Array:
			var ring := ToonSculpt.chamfered_block(Vector3(0.052, 0.026, 0.084), 0.010)
			var parts: Array = []
			for t: float in [0.0, 0.16, 0.985]:
				var p := _profile(t)
				parts.append([ring, MorviWeapon.xf(Vector3(0.0, lerpf(0.112, 1.05, t), (p.y + p.z) * 0.5), Vector3.ZERO, Vector3.ONE * lerpf(1.0, 0.78, t))])
			return parts), "gold"],
		[MorviWeapon.merge_cached("hanz_scabbard_cord", func() -> Array:
			# The cord is wound around the upper third, its knot hangs down.
			var parts: Array = []
			for i in 5:
				var p := _profile(0.06 + i * 0.018)
				parts.append([ToonSculpt.chamfered_block(Vector3(0.049, 0.011, 0.080), 0.005), MorviWeapon.xf(Vector3(0.0, lerpf(0.112, 1.05, 0.06 + i * 0.018), (p.y + p.z) * 0.5), Vector3(8.0 if i % 2 else -8.0, 0.0, 0.0))])
			return parts), "cord"],
	]


## The katana stands along +Y, the edge looks to -Z, the grip is around the origin: [mesh, material name].
static func katana_parts() -> Array:
	return [
		[ToonSculpt.cached("hanz_blade", func() -> ArrayMesh:
			var rows: Array = []
			for i in 19:
				var t := i / 18.0
				var p := _profile(t)
				var thick := 0.0095 * (1.0 - 0.75 * smoothstep(0.9, 1.0, t))
				rows.append([[p.x, p.y, thick * 0.55, 0.84], [p.x, lerpf(p.y, p.z, 0.35), thick, 1.0], [p.x, lerpf(p.y, p.z, 0.72), thick * 0.7, 1.08],
						[p.x, p.z, 0.0008, 1.16]])
			return ToonSculpt.blade_sheet(rows, 0.7)), "steel"],
		[ToonSculpt.cached("hanz_edge", func() -> ArrayMesh:
			# The hardened edge glows in waves.
			var rows: Array = []
			for i in 33:
				var t := i / 32.0
				var p := _profile(t)
				var wave := 0.72 + 0.035 * sin(t * 44.0)
				rows.append([[p.x, lerpf(p.y, p.z, wave), 0.0092 * (1.0 - 0.7 * smoothstep(0.88, 1.0, t)), 1.0], [p.x, p.z - 0.004, 0.0012, 1.1]])
			return ToonSculpt.blade_sheet(rows, 0.3)), "glow"],
		[MorviWeapon.merge_cached("hanz_guard", func() -> Array:
			var plate := ToonSculpt.sculpted_lathe([[0.050, 0.058, 0.078, 0.0, 0.84], [0.060, 0.068, 0.084, 0.0, 1.08], [0.060, 0.068, 0.092, 0.0, 1.08], [0.050, 0.058, 0.098, 0.0, 0.9]], 14)
			var collar := ToonSculpt.chamfered_block(Vector3(0.024, 0.040, 0.056), 0.006)
			var cap := ToonSculpt.sculpted_lathe([[0.016, 0.020, -0.196, 0.0, 0.8], [0.023, 0.028, -0.188, 0.0, 1.06], [0.022, 0.027, -0.164, 0.0, 0.95]], 10)
			return [[plate, Transform3D.IDENTITY], [collar, MorviWeapon.xf(Vector3(0.0, 0.112, 0.0))], [cap, Transform3D.IDENTITY]]), "gold"],
		[ToonSculpt.cached("hanz_grip", func() -> ArrayMesh:
			return ToonSculpt.sculpted_lathe([[0.019, 0.024, -0.172, 0.0, 0.9], [0.017, 0.022, -0.05, 0.0, 1.0], [0.019, 0.024, 0.080, 0.0, 0.92]], 10)), "cloth"],
		[MorviWeapon.merge_cached("hanz_wrap", func() -> Array:
			var diamond := ToonSculpt.chamfered_block(Vector3(0.012, 0.022, 0.022), 0.004)
			var parts: Array = []
			for i in 6:
				for side: float in [-1.0, 1.0]:
					parts.append([diamond, MorviWeapon.xf(Vector3(side * 0.016, -0.150 + i * 0.041, 0.0), Vector3(45.0, 0.0, 0.0))])
			return parts), "cord"],
	]
