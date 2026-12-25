class_name BloodFx
extends RefCounted
## Shared look of Drak's effects: bright cartoon red, dark wine shadows.

const RED := Color(0.86, 0.05, 0.12)
const DARK := Color(0.34, 0.01, 0.07)
const HOT := Color(1.0, 0.36, 0.34)


static func blood_material() -> ShaderMaterial:
	return EffectCache.material("blood_toon", func() -> Material:
		var mat := ToonMaterial.create(RED, 0.016, 0.09, 0.4, RED, 0.25)
		ToonMaterial.with_shadow_tint(mat, Color(0.46, 0.04, 0.24), 0.2)
		return mat
	) as ShaderMaterial


static func claw_material() -> ShaderMaterial:
	return EffectCache.material("blood_claw_toon", func() -> Material:
		return ToonMaterial.create_emissive(HOT, Color(1.0, 0.10, 0.12), 1.9, 0.02, 0.001)
	) as ShaderMaterial


## Drop with the round end at the bottom and the tail along +Y, about 0.4 m long.
static func drop_mesh() -> ArrayMesh:
	return EffectCache.mesh("blood_drop", func() -> Mesh:
		return ToonSculpt.sculpted_lathe([
			[0.03, 0.03, -0.12, 0.0, 0.8],
			[0.10, 0.10, -0.06, 0.0, 0.92],
			[0.11, 0.11, 0.02, 0.0, 1.0],
			[0.06, 0.06, 0.13, 0.0, 1.08],
			[0.004, 0.004, 0.28, 0.0, 1.14],
		], 8)
	) as ArrayMesh


static func ring_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	mat.set_shader_parameter("main_color", RED)
	mat.set_shader_parameter("core_color", HOT)
	mat.set_shader_parameter("ink_color", DARK)
	return mat


static func part(parent: Node3D, mesh: Mesh, material: Material, part_name: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part_name
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


static func droplets(parent: Node3D, count: int, seconds: float, speed: float) -> CPUParticles3D:
	var drops := CPUParticles3D.new()
	drops.name = "Droplets"
	drops.mesh = EffectCache.get_particle_ember_mesh()
	drops.amount = count
	drops.lifetime = seconds
	drops.one_shot = true
	drops.explosiveness = 0.95
	drops.emitting = false
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	drops.emission_sphere_radius = 0.2
	drops.direction = Vector3.UP
	drops.spread = 110.0
	drops.gravity = Vector3.DOWN * 13.0
	drops.initial_velocity_min = speed * 0.5
	drops.initial_velocity_max = speed
	drops.particle_flag_align_y = true
	drops.scale_amount_min = 0.7
	drops.scale_amount_max = 1.7
	drops.scale_amount_curve = AbilityEffect._make_curve([Vector2(0.0, 1.0), Vector2(0.6, 0.9), Vector2(1.0, 0.0)])
	drops.color_ramp = AbilityEffect._make_gradient([[0.0, HOT], [0.3, RED], [1.0, DARK]])
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(drops)
	return drops


static func puffs(parent: Node3D, count: int, seconds: float) -> CPUParticles3D:
	var mist := CPUParticles3D.new()
	mist.name = "Mist"
	mist.mesh = EffectCache.get_particle_puff_mesh()
	mist.amount = count
	mist.lifetime = seconds
	mist.emitting = false
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	mist.direction = Vector3.UP
	mist.spread = 80.0
	mist.gravity = Vector3.UP * 0.4
	mist.scale_amount_curve = AbilityEffect._make_curve([Vector2(0.0, 0.3), Vector2(0.25, 1.0), Vector2(1.0, 0.0)])
	mist.color_ramp = AbilityEffect._make_gradient([
		[0.0, Color(0.92, 0.12, 0.16, 0.85)], [0.5, Color(0.62, 0.02, 0.09, 0.7)], [1.0, Color(DARK, 0.0)]])
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mist)
	return mist
