class_name ShadWeapon
extends RefCounted
## Materials and the hooked twin blades shared by Shad's model and viewmodel.

const SUIT := Color(0.075, 0.085, 0.095)
const PLATE := Color(0.27, 0.31, 0.33)
const CAPE := Color(0.15, 0.21, 0.22)
const WRAP := Color(0.16, 0.36, 0.28)
const GLOW := Color(0.45, 1.0, 0.62)
const BLADE := Color(0.24, 0.28, 0.30)
## Height of the point above the middle of the grip.
const TIP := 0.66


static func suit(outline := 0.014, distance_scale := 0.0022) -> ShaderMaterial:
	var mat := ToonMaterial.create(SUIT, outline, 0.0, 0.38, Color.BLACK, 0.0, distance_scale)
	mat.set_shader_parameter("rim_color", Color(0.45, 0.95, 0.68))
	return ToonMaterial.dress(ToonMaterial.with_shadow_tint(mat, Color(0.10, 0.24, 0.24), 0.2), ToonMaterial.Kind.HIDE)


static func plate(outline := 0.012, distance_scale := 0.0022) -> ShaderMaterial:
	var mat := ToonMaterial.create_metal(PLATE, outline, distance_scale)
	return ToonMaterial.with_shadow_tint(mat, Color(0.16, 0.28, 0.30), 0.16)


static func cape(outline := 0.012, distance_scale := 0.0022) -> ShaderMaterial:
	var mat := ToonMaterial.create(CAPE, outline, 0.0, 0.34, Color.BLACK, 0.0, distance_scale)
	mat.set_shader_parameter("rim_color", Color(0.35, 0.85, 0.62))
	return ToonMaterial.dress(ToonMaterial.with_shadow_tint(mat, Color(0.08, 0.20, 0.22), 0.22), ToonMaterial.Kind.VELVET)


static func wrap(outline := 0.012, distance_scale := 0.0022) -> ShaderMaterial:
	var mat := ToonMaterial.create(WRAP, outline, 0.0, 0.30, Color.BLACK, 0.0, distance_scale)
	return ToonMaterial.dress(ToonMaterial.with_shadow_tint(mat, Color(0.08, 0.22, 0.26), 0.2), ToonMaterial.Kind.LINEN)


static func blade(outline := 0.008, distance_scale := 0.0020) -> ShaderMaterial:
	return ToonMaterial.with_detail_outline(ToonMaterial.create_metal(BLADE, outline, distance_scale), 0.6)


static func glow(outline := 0.006, distance_scale := 0.0020) -> ShaderMaterial:
	return ToonMaterial.with_detail_outline(ToonMaterial.create_emissive(GLOW, Color(0.08, 0.95, 0.38), 1.6, outline, distance_scale), 0.4)


## [y, z of the back, z of the edge]: broad in the middle, hooked forward at the point.
static func _profile(t: float) -> Vector3:
	var bend := 0.050 * sin(t * PI * 0.9) - 0.085 * t * t
	var width := lerpf(0.046, 0.066, smoothstep(0.0, 0.45, t)) * (1.0 - 0.97 * pow(t, 3.2))
	return Vector3(lerpf(0.075, TIP, t), bend + width * 0.5, bend - width * 0.5)


## A blade stands along +Y with its edge to -Z, the grip is around the origin: [mesh, material name].
static func blade_parts() -> Array:
	return [
		[ToonSculpt.cached("shad_blade", func() -> ArrayMesh:
			var rows: Array = []
			for i in 17:
				var t := i / 16.0
				var p := _profile(t)
				var thick := 0.0105 * (1.0 - 0.8 * t * t)
				rows.append([[p.x, p.y, thick * 0.4, 0.8], [p.x, lerpf(p.y, p.z, 0.3), thick, 0.96], [p.x, lerpf(p.y, p.z, 0.65), thick * 0.7, 1.08], [p.x, p.z, 0.0008, 1.16]])
			return ToonSculpt.blade_sheet(rows, 0.8)), "blade"],
		[ToonSculpt.cached("shad_edge", func() -> ArrayMesh:
			var rows: Array = []
			for i in 17:
				var t := i / 16.0
				var p := _profile(t)
				rows.append([[p.x, lerpf(p.y, p.z, 0.80), 0.0070 * (1.0 - 0.8 * t * t), 1.0], [p.x, p.z - 0.005 * (1.0 - t), 0.0012, 1.1]])
			return ToonSculpt.blade_sheet(rows, 0.3)), "glow"],
		[MorviWeapon.merge_cached("shad_guard", func() -> Array:
			var bar := ToonSculpt.chamfered_block(Vector3(0.030, 0.024, 0.096), 0.008)
			var ring := ToonSculpt.sculpted_lathe([[0.020, 0.020, -0.118, 0.0, 0.8], [0.030, 0.030, -0.106, 0.0, 1.08], [0.018, 0.018, -0.090, 0.0, 0.9]], 10)
			return [[bar, MorviWeapon.xf(Vector3(0.0, 0.074, 0.0), Vector3(-10.0, 0.0, 0.0))], [ring, Transform3D.IDENTITY]]), "plate"],
		[ToonSculpt.cached("shad_grip", func() -> ArrayMesh:
			return ToonSculpt.sculpted_lathe([[0.018, 0.022, -0.096, 0.0, 0.88], [0.016, 0.020, -0.02, 0.0, 1.0], [0.018, 0.022, 0.066, 0.0, 0.92]], 10, true, true, 0.05, 6.0)), "wrap"],
	]
