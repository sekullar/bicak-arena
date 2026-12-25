class_name ZappiWeapon
extends RefCounted
## Materials and the plug blade shared by Zappi's model and viewmodel.

const FUR := Color(0.22, 0.33, 0.66)
const PALE := Color(0.93, 0.95, 1.0)
const JACKET := Color(1.0, 0.76, 0.08)
const RUBBER := Color(0.13, 0.14, 0.22)
const COPPER := Color(0.95, 0.52, 0.24)
const PINK := Color(1.0, 0.52, 0.58)
const BLADE := Color(1.0, 0.86, 0.22)
## Top of the prongs above the middle of the handle, and their distance from its line.
const TIP := 0.66
const PRONG := 0.046
## Where the arc between the prongs begins and ends.
const ARC_LOW := 0.22
const ARC_HIGH := 0.56


static func fur(outline := 0.014, distance_scale := 0.0022) -> ShaderMaterial:
	var mat := ToonMaterial.create(FUR, outline, 0.0, 0.32, Color.BLACK, 0.0, distance_scale)
	mat.set_shader_parameter("rim_color", Color(0.70, 0.92, 1.0))
	return ToonMaterial.dress(ToonMaterial.with_shadow_tint(mat, Color(0.34, 0.26, 0.66), 0.20), ToonMaterial.Kind.FUR, 0.024 if outline > 0.010 else 0.012)


static func pale(outline := 0.012, distance_scale := 0.0022) -> ShaderMaterial:
	return ToonMaterial.dress(ToonMaterial.create(PALE, outline, 0.0, 0.2, Color.BLACK, 0.0, distance_scale), ToonMaterial.Kind.FUR, 0.018 if outline > 0.010 else 0.009)


static func sole(outline := 0.012, distance_scale := 0.0022) -> ShaderMaterial:
	return ToonMaterial.dress(ToonMaterial.create(PALE, outline, 0.0, 0.2, Color.BLACK, 0.0, distance_scale), ToonMaterial.Kind.HIDE)


static func jacket(outline := 0.014, distance_scale := 0.0022) -> ShaderMaterial:
	var mat := ToonMaterial.create(JACKET, outline, 0.0, 0.24, Color.BLACK, 0.0, distance_scale)
	return ToonMaterial.dress(ToonMaterial.with_shadow_tint(mat, Color(0.78, 0.36, 0.30), 0.22), ToonMaterial.Kind.WOOL)


static func rubber(outline := 0.012, distance_scale := 0.0022) -> ShaderMaterial:
	return ToonMaterial.dress(ToonMaterial.create(RUBBER, outline, 0.0, 0.34, Color.BLACK, 0.0, distance_scale), ToonMaterial.Kind.HIDE)


static func copper(outline := 0.010, distance_scale := 0.0022) -> ShaderMaterial:
	return ToonMaterial.with_detail_outline(ToonMaterial.create_metal(COPPER, outline, distance_scale), 0.6)


static func pink(outline := 0.008, distance_scale := 0.0022) -> ShaderMaterial:
	return ToonMaterial.dress(ToonMaterial.create(PINK, outline, 0.0, 0.2, Color.BLACK, 0.0, distance_scale), ToonMaterial.Kind.SKIN)


static func glow(outline := 0.008, distance_scale := 0.0020) -> ShaderMaterial:
	return ToonMaterial.create_emissive(BLADE, Color(1.0, 0.70, 0.08), 0.75, outline, distance_scale)


static func core(outline := 0.0, distance_scale := 0.0020) -> ShaderMaterial:
	return ToonMaterial.create_emissive(Color(1.0, 1.0, 0.92), Color(1.0, 0.95, 0.70), 1.3, outline, distance_scale)


static func steel(outline := 0.010, distance_scale := 0.0022) -> ShaderMaterial:
	return ToonMaterial.create_metal(Color(0.80, 0.88, 0.98), outline, distance_scale)


## One prong is a single-edged blade with its edge outside and the hole of a real plug near the top.
static func _prong(side: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(side * 0.028, 0.150), Vector2(side * 0.062, 0.150), Vector2(side * 0.070, 0.510), Vector2(side * 0.034, TIP),
		Vector2(side * 0.026, 0.575),
	])


static func _edge(side: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(side * 0.058, 0.190), Vector2(side * 0.070, 0.200), Vector2(side * 0.081, 0.515), Vector2(side * 0.034, TIP + 0.022),
		Vector2(side * 0.034, TIP - 0.012), Vector2(side * 0.066, 0.505),
	])


## A power plug whose two prongs are blades, along +Y; the origin is the middle of the handle, the flat side
## looks along Z. Returns [mesh, material kind] pairs: "steel", "glow", "rubber", "jacket" and "copper".
static func plug_parts() -> Array:
	return [
		[MorviWeapon.merge_cached("zappi_prongs", func() -> Array:
			return [[SparkFx.extrude(_prong(-1.0), 0.008), Transform3D.IDENTITY], [SparkFx.extrude(_prong(1.0), 0.008), Transform3D.IDENTITY]]), "steel"],
		[MorviWeapon.merge_cached("zappi_edges", func() -> Array:
			return [[SparkFx.extrude(_edge(-1.0), 0.005), Transform3D.IDENTITY], [SparkFx.extrude(_edge(1.0), 0.005), Transform3D.IDENTITY]]), "glow"],
		[MorviWeapon.merge_cached("zappi_plug_rubber", func() -> Array:
			var rings: Array = []
			for i in 11:
				# Ribbed rubber, never thicker than the grip the fingers expect.
				var wide := i % 2 == 0
				rings.append([0.0195 if wide else 0.0170, 0.0195 if wide else 0.0170, -0.060 + i * 0.011, 0.0, 1.05 if wide else 0.7])
			var cable := ToonSculpt.curved_tube_shaded(
				PackedVector3Array([Vector3(0.0, -0.055, 0.0), Vector3(0.0, -0.090, 0.004), Vector3(0.0, -0.118, 0.022), Vector3(0.0, -0.124, 0.050)]),
				PackedFloat32Array([0.015, 0.011, 0.010, 0.010]), PackedFloat32Array([0.8, 0.95, 1.0, 1.1]), 8)
			var hole := ToonSculpt.chamfered_block(Vector3(0.017, 0.030, 0.0185), 0.006)
			return [[ToonSculpt.sculpted_lathe(rings, 14), Transform3D.IDENTITY], [cable, Transform3D.IDENTITY],
				[ToonSculpt.chamfered_block(Vector3(0.166, 0.020, 0.060), 0.007), MorviWeapon.xf(Vector3(0.0, 0.066, 0.0))],
				[ToonSculpt.chamfered_block(Vector3(0.166, 0.020, 0.060), 0.007), MorviWeapon.xf(Vector3(0.0, 0.140, 0.0))],
				[hole, MorviWeapon.xf(Vector3(-0.047, 0.500, 0.0))], [hole, MorviWeapon.xf(Vector3(0.047, 0.500, 0.0))]]), "rubber"],
		[ToonSculpt.cached("zappi_plug_body", func() -> ArrayMesh:
			var tool := SurfaceTool.new()
			tool.append_from(ToonSculpt.chamfered_block(Vector3(0.152, 0.080, 0.052), 0.016, 0.92, 0.92, 1.0, 0.8), 0,
					Transform3D(Basis.IDENTITY, Vector3(0.0, 0.103, 0.0)))
			return tool.commit()), "jacket"],
		[MorviWeapon.merge_cached("zappi_plug_copper", func() -> Array:
			var socket := ToonSculpt.chamfered_block(Vector3(0.052, 0.026, 0.034), 0.007)
			return [[socket, MorviWeapon.xf(Vector3(-PRONG, 0.160, 0.0))], [socket, MorviWeapon.xf(Vector3(PRONG, 0.160, 0.0))]]), "copper"],
	]


## Bolts between the prongs that climb up and start again below, for SparkLines.
static func climbing_arc(weapon: Transform3D, time: float, width: float) -> Array:
	var lines: Array = []
	for i in 2:
		var climb := fposmod(time * 1.5 + i * 0.5, 1.0)
		var y := lerpf(ARC_LOW, ARC_HIGH, climb)
		lines.append([weapon * Vector3(-0.030, y, 0.0), weapon * Vector3(0.030, y + 0.012, 0.0), width * (1.0 - 0.6 * climb * climb), 0.018])
	return lines
