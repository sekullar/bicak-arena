class_name DrakWeapon
extends RefCounted
## Materials and claw meshes shared by Drak's model and viewmodel.

const SKIN := Color(0.74, 0.82, 0.74)
const CLOTH := Color(0.10, 0.08, 0.12)
const LINING := Color(0.78, 0.04, 0.12)
const SHIRT := Color(0.95, 0.93, 0.90)
const GOLD := Color(1.0, 0.76, 0.22)
const CLAW := Color(0.90, 0.08, 0.14)


static func skin(outline := 0.014, distance_scale := 0.0022) -> ShaderMaterial:
	var mat := ToonMaterial.create(SKIN, outline, 0.0, 0.24, Color.BLACK, 0.0, distance_scale)
	return ToonMaterial.dress(ToonMaterial.with_shadow_tint(mat, Color(0.42, 0.42, 0.62), 0.16), ToonMaterial.Kind.SKIN)


static func cloth(outline := 0.014, distance_scale := 0.0022) -> ShaderMaterial:
	var mat := ToonMaterial.create(CLOTH, outline, 0.0, 0.34, Color.BLACK, 0.0, distance_scale)
	mat.set_shader_parameter("rim_color", Color(1.0, 0.42, 0.52))
	return ToonMaterial.dress(ToonMaterial.with_shadow_tint(mat, Color(0.34, 0.14, 0.30), 0.22), ToonMaterial.Kind.WOOL)


static func lining(outline := 0.012, distance_scale := 0.0022) -> ShaderMaterial:
	var mat := ToonMaterial.create(LINING, outline, 0.0, 0.24, Color.BLACK, 0.0, distance_scale)
	return ToonMaterial.dress(ToonMaterial.with_shadow_tint(mat, Color(0.42, 0.06, 0.26), 0.16), ToonMaterial.Kind.VELVET)


static func shirt(outline := 0.012, distance_scale := 0.0022) -> ShaderMaterial:
	return ToonMaterial.dress(ToonMaterial.create(SHIRT, outline, 0.0, 0.2, Color.BLACK, 0.0, distance_scale), ToonMaterial.Kind.LINEN)


static func gold(outline := 0.010, distance_scale := 0.0022) -> ShaderMaterial:
	return ToonMaterial.with_detail_outline(ToonMaterial.create_metal(GOLD, outline, distance_scale), 0.6)


static func claw(outline := 0.008, distance_scale := 0.0020) -> ShaderMaterial:
	var mat := ToonMaterial.create(CLAW, outline, 0.10, 0.4, Color(1.0, 0.05, 0.10), 0.14 if Graphics.high else 0.45, distance_scale)
	return ToonMaterial.dress(ToonMaterial.with_detail_outline(mat, 0.6), ToonMaterial.Kind.BONE)


static func eyes(outline := 0.006, distance_scale := 0.0020) -> ShaderMaterial:
	return ToonMaterial.create_emissive(Color(1.0, 0.86, 0.30), Color(1.0, 0.40, 0.08), 1.5, outline, distance_scale)


## One long hooked claw from the origin along -Z, bending to -Y.
static func claw_mesh() -> ArrayMesh:
	return ToonSculpt.cached("drak_claw_v1", func() -> ArrayMesh:
		return ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(0.0, 0.0, 0.02), Vector3(0.0, 0.012, -0.07), Vector3(0.0, 0.010, -0.16),
				Vector3(0.0, -0.014, -0.25), Vector3(0.0, -0.062, -0.33),
			]),
			PackedFloat32Array([0.0125, 0.0145, 0.0120, 0.0078, 0.0010]),
			PackedFloat32Array([0.62, 0.86, 1.0, 1.10, 1.18]),
			7, Vector2(0.66, 1.25), true, true, 0.6)
	)


## Four claws fanned out over a hand. The hand points along -Z, its back along +Y.
static func claw_fan(at: Vector3, width: float, size: float) -> Array:
	var parts: Array = []
	for i in 4:
		var x := (i - 1.5) / 1.5
		var length: float = [0.90, 1.05, 1.0, 0.84][i]
		parts.append([claw_mesh(), MorviWeapon.xf(at + Vector3(x * width * 0.5, 0.006 * (1.0 - x * x), 0.0),
				Vector3(0.0, -x * 9.0, 0.0), Vector3(1.0, 1.0, length) * size)])
	return parts
