extends AbilityEffect
## Bulli rock shatter one-shot: chunky rock shards bursting outward with impact flash and dust.

const SHARD_COUNT := 12

var _shards: Array[MeshInstance3D] = []
var _shard_vel: Array[Vector3] = []
var _shard_spin: Array[Vector3] = []
var _shard_base_scale: PackedFloat32Array = PackedFloat32Array()
var _flash_ring: MeshInstance3D
var _flash_mat: ShaderMaterial
var _dust_particles: CPUParticles3D
var _grit_particles: CPUParticles3D
var _scale_factor := 1.0


func _get_default_radius() -> float:
	return 1.2


func _get_natural_duration() -> float:
	return 0.88


func _get_fade_duration() -> float:
	return 0.16


func _build_effect(radius_val: float) -> void:
	_scale_factor = clampf(radius_val / 1.2, 0.6, 2.5)

	# Chunky sculpted cartoon rock pieces flying outward.
	var rock_mat := EffectCache.get_rock_material()
	_shards.clear()
	_shard_vel.clear()
	_shard_spin.clear()
	_shard_base_scale.resize(SHARD_COUNT)

	for i in SHARD_COUNT:
		var mi := MeshInstance3D.new()
		mi.mesh = EffectCache.get_rock_shard_mesh(i % 3)
		mi.material_override = rock_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_shards.append(mi)

		var a := TAU * float(i) / float(SHARD_COUNT) + float(i % 3) * 0.24
		var elev := 0.22 + float(i % 4) * 0.26
		var speed := 3.4 + float((i * 5) % 7) * 0.62
		var dir := Vector3(cos(a) * cos(elev), sin(elev) + 0.35, sin(a) * cos(elev)).normalized()
		_shard_vel.append(dir * speed)
		_shard_spin.append(Vector3(
			6.0 + float(i % 4) * 2.4,
			-5.0 + float(i % 3) * 4.5,
			4.5 - float(i % 5) * 2.0
		))
		_shard_base_scale[i] = 0.72 + float(i % 3) * 0.26

	# Quick cartoon impact shock ring facing outward.
	_flash_mat = ShaderMaterial.new()
	_flash_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_flash_mat.set_shader_parameter("main_color", Color(1.0, 0.72, 0.24))
	_flash_mat.set_shader_parameter("core_color", Color(1.0, 0.98, 0.88))
	_flash_mat.set_shader_parameter("ring_thickness", 0.28)
	_flash_mat.set_shader_parameter("ring_radius", 0.76)
	_flash_mat.set_shader_parameter("streak_count", 9.0)
	_flash_mat.set_shader_parameter("streak_amp", 0.24)
	_flash_mat.set_shader_parameter("spin_speed", 4.0)

	_flash_ring = MeshInstance3D.new()
	_flash_ring.mesh = EffectCache.get_unit_xy_quad()
	_flash_ring.material_override = _flash_mat
	_flash_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flash_ring)

	# Billowing cartoon dust puff burst (65 particles).
	_dust_particles = CPUParticles3D.new()
	_dust_particles.name = "ShatterDust"
	_dust_particles.mesh = EffectCache.get_particle_puff_mesh()
	_dust_particles.one_shot = true
	_dust_particles.explosiveness = 0.95
	_dust_particles.amount = 65
	_dust_particles.lifetime = 0.72
	_dust_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_dust_particles.emission_sphere_radius = 0.28
	_dust_particles.direction = Vector3.UP
	_dust_particles.spread = 180.0
	_dust_particles.gravity = Vector3(0.0, 0.8, 0.0)
	_dust_particles.initial_velocity_min = 1.6
	_dust_particles.initial_velocity_max = 4.8
	_dust_particles.damping_min = 4.5
	_dust_particles.damping_max = 7.5
	_dust_particles.scale_amount_min = 0.9
	_dust_particles.scale_amount_max = 2.0
	_dust_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.45), Vector2(0.22, 1.0), Vector2(1.0, 0.05)
	])
	_dust_particles.color_ramp = _make_gradient([
		[0.0, Color(0.95, 0.86, 0.70, 0.92)],
		[0.45, Color(0.84, 0.74, 0.58, 0.72)],
		[1.0, Color(0.76, 0.68, 0.56, 0.0)],
	])
	_dust_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust_particles)

	# Small flying grit splinters (35 particles; total = 100 <= 150).
	_grit_particles = CPUParticles3D.new()
	_grit_particles.name = "ShatterGrit"
	_grit_particles.mesh = EffectCache.get_particle_chip_mesh()
	_grit_particles.one_shot = true
	_grit_particles.explosiveness = 0.98
	_grit_particles.amount = 35
	_grit_particles.lifetime = 0.65
	_grit_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_grit_particles.emission_sphere_radius = 0.22
	_grit_particles.direction = Vector3.UP
	_grit_particles.spread = 150.0
	_grit_particles.gravity = Vector3(0.0, -14.0, 0.0)
	_grit_particles.initial_velocity_min = 3.2
	_grit_particles.initial_velocity_max = 7.8
	_grit_particles.scale_amount_min = 0.5
	_grit_particles.scale_amount_max = 1.15
	_grit_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 1.0), Vector2(0.68, 0.85), Vector2(1.0, 0.0)
	])
	_grit_particles.color_ramp = _make_gradient([
		[0.0, Color(0.60, 0.46, 0.36, 1.0)],
		[0.75, Color(0.48, 0.36, 0.28, 0.9)],
		[1.0, Color(0.38, 0.28, 0.22, 0.0)],
	])
	_grit_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_grit_particles)


func _on_play(_duration_val: float, radius_val: float) -> void:
	_scale_factor = clampf(radius_val / 1.2, 0.6, 2.5)
	_emit_burst(_dust_particles)
	_emit_burst(_grit_particles)
	_update_visuals(0.0, 1.0)


func _on_fade_begin() -> void:
	_dust_particles.emitting = false
	_grit_particles.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_update_visuals(time, alpha)


func _update_visuals(time: float, alpha: float) -> void:
	var t := clampf(time / maxf(_duration, 0.01), 0.0, 1.0)

	# Brief fiery-cream impact flash ring in the first 0.26s.
	var ft := clampf(time / 0.26, 0.0, 1.0)
	var ring_s := lerpf(0.25, 1.45, 1.0 - pow(1.0 - ft, 2.4)) * _scale_factor
	_flash_ring.scale = Vector3(ring_s, ring_s, 1.0)
	_flash_mat.set_shader_parameter("alpha_mul", (1.0 - ft) * alpha)
	_flash_ring.visible = ft < 0.99

	# Ballistic cartoon rock shards tumbling with gravity and shrinking cleanly at end.
	var grav := Vector3(0.0, -13.5, 0.0)
	var shrink := clampf((1.0 - t) / 0.32, 0.0, 1.0) * alpha
	for i in SHARD_COUNT:
		var mi := _shards[i]
		var v := _shard_vel[i] * _scale_factor
		mi.position = v * time + 0.5 * grav * time * time
		mi.rotation = _shard_spin[i] * time
		var s := _shard_base_scale[i] * _scale_factor * shrink
		mi.scale = Vector3.ONE * maxf(s, 0.005)
		mi.visible = s > 0.01
