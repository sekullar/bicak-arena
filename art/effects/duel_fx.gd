class_name DuelFx
extends RefCounted
## Shared looks of Hanz (azure) and Shad (shade green): materials, crescents and particles.

const AZURE := Color(0.10, 0.45, 1.0)
const AZURE_CORE := Color(0.82, 0.95, 1.0)
const AZURE_INK := Color(0.03, 0.06, 0.22)
const SHADE := Color(0.10, 0.62, 0.36)
const SHADE_CORE := Color(0.62, 1.0, 0.74)
const SHADE_INK := Color(0.01, 0.05, 0.05)


static func glow(azure: bool) -> ShaderMaterial:
	return EffectCache.material("duel_glow_%s" % azure, func() -> Material:
		return ToonMaterial.create_emissive(Color(0.42, 0.78, 1.0) if azure else Color(0.30, 0.92, 0.52),
				AZURE if azure else Color(0.05, 0.85, 0.34), 1.7, 0.02, 0.001)) as ShaderMaterial


static func core(azure: bool) -> ShaderMaterial:
	return EffectCache.material("duel_core_%s" % azure, func() -> Material:
		return ToonMaterial.create_emissive(AZURE_CORE if azure else SHADE_CORE, Color(0.5, 0.8, 1.0) if azure else Color(0.3, 1.0, 0.5), 2.2, 0.0)) as ShaderMaterial


static func scales() -> ShaderMaterial:
	return EffectCache.material("duel_scales", func() -> Material:
		return ToonMaterial.create_emissive(Color(0.09, 0.32, 0.95), Color(0.02, 0.16, 0.85), 0.45, 0.02, 0.001)) as ShaderMaterial


static func dark() -> ShaderMaterial:
	return EffectCache.material("duel_dark", func() -> Material:
		return ToonMaterial.create(Color(0.02, 0.05, 0.05), 0.0, 0.0, 0.7, Color(0.02, 0.20, 0.10), 0.5)) as ShaderMaterial


static func ring(azure: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	mat.set_shader_parameter("main_color", AZURE if azure else SHADE)
	mat.set_shader_parameter("core_color", AZURE_CORE if azure else SHADE_CORE)
	mat.set_shader_parameter("ink_color", AZURE_INK if azure else SHADE_INK)
	return mat


static func crescent_material(azure: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = EffectCache.SHADOW_CRESCENT_SHADER
	mat.set_shader_parameter("main_color", AZURE if azure else SHADE)
	mat.set_shader_parameter("core_color", AZURE_CORE if azure else SHADE_CORE)
	mat.set_shader_parameter("accent_color", Color(0.35, 0.90, 1.0) if azure else Color(0.02, 0.16, 0.12))
	mat.set_shader_parameter("ink_color", AZURE_INK if azure else SHADE_INK)
	return mat


static func sparks(parent: Node3D, azure: bool, count: int, seconds: float, speed: float) -> CPUParticles3D:
	var bits := SparkFx.sparks(parent, count, seconds, speed)
	bits.color_ramp = AbilityEffect._make_gradient([[0.0, AZURE_CORE], [0.35, Color(0.35, 0.72, 1.0)], [1.0, AZURE]] if azure
			else [[0.0, SHADE_CORE], [0.35, Color(0.25, 0.95, 0.5)], [1.0, Color(0.02, 0.25, 0.15)]])
	return bits


static func smoke(parent: Node3D, count: int, seconds: float) -> CPUParticles3D:
	var mist := BloodFx.puffs(parent, count, seconds)
	mist.color_ramp = AbilityEffect._make_gradient([[0.0, Color(0.10, 0.32, 0.22, 0.85)], [0.4, Color(0.03, 0.10, 0.08, 0.8)], [1.0, Color(0.01, 0.03, 0.03, 0.0)]])
	return mist


## Flat crescent in the XZ plane, 1 to each side, bulging towards -Z.
static func crescent_mesh(thick: float) -> Mesh:
	return EffectCache.mesh("duel_crescent_%.2f" % thick, func() -> Mesh:
		var outline := PackedVector2Array()
		for i in 21:
			var x := lerpf(-1.0, 1.0, i / 20.0)
			outline.append(Vector2(x, 0.42 * (1.0 - x * x)))
		for i in range(1, 20):
			var x := lerpf(1.0, -1.0, i / 20.0)
			outline.append(Vector2(x, (0.42 - thick) * (1.0 - x * x)))
		var st := SurfaceTool.new()
		st.append_from(SparkFx.extrude(outline, 0.03), 0, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO))
		return st.commit())
