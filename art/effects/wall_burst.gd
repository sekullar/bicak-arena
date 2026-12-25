extends AbilityEffect
## Windy wall-bounce one-shot: round cartoon puff with concentric rings; -Z points away from the wall.

const PUFF_COUNT := 8

var _puffs: Array[MeshInstance3D] = []
var _ring_near: MeshInstance3D
var _ring_far: MeshInstance3D
var _ring_near_mat: ShaderMaterial
var _ring_far_mat: ShaderMaterial
var _particles: CPUParticles3D
var _scale_factor := 1.0


func _get_default_radius() -> float:
	return 1.1


func _get_natural_duration() -> float:
	return 0.44


func _get_fade_duration() -> float:
	return 0.14


func _build_effect(radius_val: float) -> void:
	_scale_factor = clampf(radius_val / 1.1, 0.55, 2.5)

	# Round cluster of plump toon cloud puffs expanding radially in XY and away along -Z.
	var puff_mesh := EffectCache.get_puff_mesh()
	var puff_mat := EffectCache.get_puff_white_material()
	_puffs.clear()
	for i in PUFF_COUNT:
		var mi := MeshInstance3D.new()
		mi.mesh = puff_mesh
		mi.material_override = puff_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_puffs.append(mi)

	# Two concentric expanding air rings drifting away from the wall along -Z.
	_ring_near_mat = ShaderMaterial.new()
	_ring_near_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_ring_near_mat.set_shader_parameter("main_color", Color(0.24, 0.94, 0.88))
	_ring_near_mat.set_shader_parameter("core_color", Color(0.98, 1.0, 1.0))
	_ring_near_mat.set_shader_parameter("ring_thickness", 0.24)
	_ring_near_mat.set_shader_parameter("ring_radius", 0.78)
	_ring_near_mat.set_shader_parameter("streak_count", 10.0)
	_ring_near_mat.set_shader_parameter("streak_amp", 0.12)
	_ring_near_mat.set_shader_parameter("spin_speed", 5.0)

	_ring_near = MeshInstance3D.new()
	_ring_near.mesh = EffectCache.get_unit_xy_quad()
	_ring_near.material_override = _ring_near_mat
	_ring_near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring_near)

	_ring_far_mat = ShaderMaterial.new()
	_ring_far_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_ring_far_mat.set_shader_parameter("main_color", Color(0.76, 1.0, 0.98))
	_ring_far_mat.set_shader_parameter("core_color", Color(1.0, 1.0, 1.0))
	_ring_far_mat.set_shader_parameter("ring_thickness", 0.18)
	_ring_far_mat.set_shader_parameter("ring_radius", 0.82)
	_ring_far_mat.set_shader_parameter("streak_count", 8.0)
	_ring_far_mat.set_shader_parameter("streak_amp", 0.16)
	_ring_far_mat.set_shader_parameter("spin_speed", -4.5)

	_ring_far = MeshInstance3D.new()
	_ring_far.mesh = EffectCache.get_unit_xy_quad()
	_ring_far.material_override = _ring_far_mat
	_ring_far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring_far)

	# Radial burst particles spraying outward toward -Z (42 particles, self-lit so bright on shadowed walls).
	_particles = CPUParticles3D.new()
	_particles.name = "WallBurstParticles"
	_particles.mesh = EffectCache.get_particle_puff_bright_mesh()
	_particles.one_shot = true
	_particles.explosiveness = 0.95
	_particles.amount = 42
	_particles.lifetime = 0.40
	_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_particles.emission_ring_radius = 0.30
	_particles.emission_ring_inner_radius = 0.08
	_particles.emission_ring_height = 0.05
	_particles.emission_ring_axis = Vector3.FORWARD
	_particles.direction = Vector3.FORWARD
	_particles.spread = 68.0
	_particles.gravity = Vector3.ZERO
	_particles.initial_velocity_min = 2.6
	_particles.initial_velocity_max = 6.2
	_particles.damping_min = 6.5
	_particles.damping_max = 9.5
	_particles.scale_amount_min = 0.55
	_particles.scale_amount_max = 1.25
	_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.5), Vector2(0.25, 1.0), Vector2(1.0, 0.0)
	])
	_particles.color_ramp = _make_gradient([
		[0.0, Color(0.98, 1.0, 1.0, 0.95)],
		[0.40, Color(0.32, 0.95, 0.90, 0.85)],
		[1.0, Color(0.86, 0.99, 0.99, 0.0)],
	])
	_particles.position = Vector3(0.0, 0.0, -0.06)
	_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_particles)


func _on_play(_duration_val: float, radius_val: float) -> void:
	_scale_factor = clampf(radius_val / 1.1, 0.55, 2.5)
	_emit_burst(_particles)
	_update_visuals(0.0, 1.0)


func _on_fade_begin() -> void:
	_particles.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_update_visuals(time, alpha)


func _update_visuals(time: float, alpha: float) -> void:
	var t := clampf(time / maxf(_duration, 0.01), 0.0, 1.0)
	var ease_out := 1.0 - pow(1.0 - t, 2.6)
	var fade := clampf((1.0 - t) * 1.4, 0.0, 1.0) * alpha

	# Plump ring of puffs popping radially around the wall contact point.
	var puff_r := lerpf(0.18, 0.88, ease_out) * _scale_factor
	var puff_s := sin(clampf(t * 1.15, 0.0, 1.0) * PI) * 0.72 * _scale_factor * alpha
	for i in PUFF_COUNT:
		var a := TAU * float(i) / float(PUFF_COUNT) + t * 0.5
		var mi := _puffs[i]
		var alt := 1.0 + float(i % 2) * 0.16
		mi.position = Vector3(
			cos(a) * puff_r * alt,
			sin(a) * puff_r * alt,
			-lerpf(0.05, 0.38, ease_out) * _scale_factor
		)
		var s := maxf(puff_s * (0.85 + float(i % 2) * 0.25), 0.005)
		mi.scale = Vector3(s, s, s * 0.82)
		mi.visible = puff_s > 0.02

	# Concentric shockwave rings flying off the wall toward -Z.
	var near_r := lerpf(0.32, 1.55, ease_out) * _scale_factor
	_ring_near.scale = Vector3(near_r, near_r, 1.0)
	_ring_near.position = Vector3(0.0, 0.0, -lerpf(0.08, 0.58, ease_out) * _scale_factor)
	_ring_near_mat.set_shader_parameter("alpha_mul", fade)

	var far_r := lerpf(0.22, 1.18, ease_out) * _scale_factor
	_ring_far.scale = Vector3(far_r, far_r, 1.0)
	_ring_far.position = Vector3(0.0, 0.0, -lerpf(0.16, 1.35, ease_out) * _scale_factor)
	_ring_far_mat.set_shader_parameter("alpha_mul", fade * 0.92)
