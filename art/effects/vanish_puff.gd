extends AbilityEffect
## Foxi vanish/reappear one-shot: thin rising violet swirl and crisp orange fox-fire sparks.

var _swirl_shell: MeshInstance3D
var _swirl_mat: ShaderMaterial
var _ribbon_a: MeshInstance3D
var _ribbon_b: MeshInstance3D
var _floor_ring: MeshInstance3D
var _floor_mat: ShaderMaterial
var _smoke_particles: CPUParticles3D
var _spark_particles: CPUParticles3D
var _scale_factor := 1.0


func _get_default_radius() -> float:
	return 0.95


func _get_natural_duration() -> float:
	return 0.56


func _get_fade_duration() -> float:
	return 0.16


func _build_effect(radius_val: float) -> void:
	_scale_factor = clampf(radius_val / 0.95, 0.65, 2.0)

	# Thin wispy vertical violet swirl shell (open center, low opacity so sight stays clear).
	var shell_mesh := EffectCache.mesh("foxi_vanish_shell", func() -> Mesh:
		return EffectCache.build_funnel_mesh(PackedVector2Array([
			Vector2(0.46, 0.05),
			Vector2(0.62, 0.55),
			Vector2(0.54, 1.15),
			Vector2(0.36, 1.72),
			Vector2(0.18, 2.05),
		]), 24)
	)
	_swirl_mat = ShaderMaterial.new()
	_swirl_mat.shader = EffectCache.WIND_SWIRL_SHADER
	_swirl_mat.set_shader_parameter("bottom_color", Color(0.56, 0.24, 0.92))
	_swirl_mat.set_shader_parameter("mid_color", Color(0.76, 0.44, 1.0))
	_swirl_mat.set_shader_parameter("top_color", Color(0.24, 0.10, 0.42))
	_swirl_mat.set_shader_parameter("highlight_color", Color(1.0, 0.68, 0.28))
	_swirl_mat.set_shader_parameter("scroll_speed", 4.2)
	_swirl_mat.set_shader_parameter("spin_speed", 2.4)
	_swirl_mat.set_shader_parameter("swirl_turns", 2.4)
	_swirl_mat.set_shader_parameter("band_count", 3.0)
	_swirl_mat.set_shader_parameter("band_fill", 0.34)
	_swirl_mat.set_shader_parameter("ink_edge", 0.07)
	_swirl_mat.set_shader_parameter("wobble_amp", 0.04)
	_swirl_mat.set_shader_parameter("opacity", 0.72)

	_swirl_shell = MeshInstance3D.new()
	_swirl_shell.name = "VanishSwirlShell"
	_swirl_shell.mesh = shell_mesh
	_swirl_shell.material_override = _swirl_mat
	_swirl_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_swirl_shell)

	# Two sleek thin helical violet ribbons coiling rapidly upward.
	var rib_mesh_a := EffectCache.mesh("foxi_vanish_ribbon_a", func() -> Mesh:
		return EffectCache.build_spiral_ribbon(0.52, 0.24, 0.10, 1.88, 1.65, 0.0, 0.036, 26, 0.80)
	)
	var rib_mesh_b := EffectCache.mesh("foxi_vanish_ribbon_b", func() -> Mesh:
		return EffectCache.build_spiral_ribbon(0.46, 0.18, 0.22, 1.98, 1.75, PI, 0.030, 26, 0.80)
	)
	var rib_mat := EffectCache.get_foxi_ribbon_material()

	_ribbon_a = MeshInstance3D.new()
	_ribbon_a.mesh = rib_mesh_a
	_ribbon_a.material_override = rib_mat
	_ribbon_a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ribbon_a)

	_ribbon_b = MeshInstance3D.new()
	_ribbon_b.mesh = rib_mesh_b
	_ribbon_b.material_override = rib_mat
	_ribbon_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ribbon_b)

	# Thin floor swirl ring anchoring the teleport/vanish spot.
	_floor_mat = ShaderMaterial.new()
	_floor_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_floor_mat.set_shader_parameter("main_color", Color(0.72, 0.42, 0.98))
	_floor_mat.set_shader_parameter("core_color", Color(1.0, 0.64, 0.22))
	_floor_mat.set_shader_parameter("ring_thickness", 0.13)
	_floor_mat.set_shader_parameter("ring_radius", 0.84)
	_floor_mat.set_shader_parameter("streak_count", 8.0)
	_floor_mat.set_shader_parameter("streak_amp", 0.22)
	_floor_mat.set_shader_parameter("spin_speed", 7.0)

	_floor_ring = MeshInstance3D.new()
	_floor_ring.mesh = EffectCache.get_unit_floor_quad()
	_floor_ring.material_override = _floor_mat
	_floor_ring.position.y = 0.04
	_floor_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_floor_ring)

	# Wispy violet smoke particles (32 particles).
	_smoke_particles = CPUParticles3D.new()
	_smoke_particles.name = "VanishSmoke"
	_smoke_particles.mesh = EffectCache.get_particle_puff_mesh()
	_smoke_particles.one_shot = true
	_smoke_particles.explosiveness = 0.85
	_smoke_particles.amount = 32
	_smoke_particles.lifetime = 0.58
	_smoke_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_smoke_particles.emission_ring_radius = 0.56
	_smoke_particles.emission_ring_inner_radius = 0.24
	_smoke_particles.emission_ring_height = 1.15
	_smoke_particles.emission_ring_axis = Vector3.UP
	_smoke_particles.direction = Vector3.UP
	_smoke_particles.spread = 38.0
	_smoke_particles.gravity = Vector3(0.0, 2.1, 0.0)
	_smoke_particles.initial_velocity_min = 1.2
	_smoke_particles.initial_velocity_max = 2.8
	_smoke_particles.damping_min = 3.5
	_smoke_particles.damping_max = 5.5
	_smoke_particles.scale_amount_min = 0.34
	_smoke_particles.scale_amount_max = 0.72
	_smoke_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.35), Vector2(0.28, 1.0), Vector2(1.0, 0.0)
	])
	_smoke_particles.color_ramp = _make_gradient([
		[0.0, Color(0.84, 0.58, 1.0, 0.72)],
		[0.5, Color(0.56, 0.26, 0.88, 0.52)],
		[1.0, Color(0.28, 0.12, 0.48, 0.0)],
	])
	_smoke_particles.position.y = 0.92
	_smoke_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_smoke_particles)

	# Rising orange fox-fire sparks (34 particles; total = 66 <= 120).
	_spark_particles = CPUParticles3D.new()
	_spark_particles.name = "VanishSparks"
	_spark_particles.mesh = EffectCache.get_particle_ember_mesh()
	_spark_particles.one_shot = true
	_spark_particles.explosiveness = 0.82
	_spark_particles.amount = 34
	_spark_particles.lifetime = 0.56
	_spark_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_spark_particles.emission_ring_radius = 0.52
	_spark_particles.emission_ring_inner_radius = 0.20
	_spark_particles.emission_ring_height = 1.25
	_spark_particles.emission_ring_axis = Vector3.UP
	_spark_particles.direction = Vector3.UP
	_spark_particles.spread = 28.0
	_spark_particles.gravity = Vector3(0.0, 2.8, 0.0)
	_spark_particles.initial_velocity_min = 1.8
	_spark_particles.initial_velocity_max = 3.8
	_spark_particles.particle_flag_align_y = true
	_spark_particles.scale_amount_min = 0.34
	_spark_particles.scale_amount_max = 0.68
	_spark_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.35), Vector2(0.25, 1.0), Vector2(1.0, 0.0)
	])
	_spark_particles.color_ramp = _make_gradient([
		[0.0, Color(1.0, 0.90, 0.46, 0.96)],
		[0.45, Color(1.0, 0.52, 0.12, 0.88)],
		[1.0, Color(0.84, 0.28, 0.82, 0.0)],
	])
	_spark_particles.position.y = 0.90
	_spark_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_spark_particles)


func _on_play(_duration_val: float, radius_val: float) -> void:
	_scale_factor = clampf(radius_val / 0.95, 0.65, 2.0)
	_emit_burst(_smoke_particles)
	_emit_burst(_spark_particles)
	_update_visuals(0.0, 1.0)


func _on_fade_begin() -> void:
	_smoke_particles.emitting = false
	_spark_particles.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_update_visuals(time, alpha)


func _update_visuals(time: float, alpha: float) -> void:
	var t := clampf(time / maxf(_duration, 0.01), 0.0, 1.0)
	var ease_out := 1.0 - pow(1.0 - t, 2.4)
	var env := sin(clampf(t, 0.0, 1.0) * PI) * alpha

	var r_swirl := lerpf(0.75, 1.25, ease_out) * _scale_factor
	_swirl_shell.scale = Vector3(r_swirl, lerpf(0.82, 1.12, ease_out), r_swirl)
	_swirl_shell.rotation.y = time * 5.8
	_swirl_mat.set_shader_parameter("alpha_mul", env * 0.92)

	var rib_s := maxf(lerpf(0.95, 0.35, t) * env, 0.005)
	_ribbon_a.rotation.y = time * 7.2
	_ribbon_a.position.y = time * 0.45
	_ribbon_a.scale = Vector3(r_swirl * 0.95, lerpf(0.7, 1.15, ease_out) * maxf(env, 0.01), r_swirl * 0.95)
	_ribbon_a.visible = rib_s > 0.02

	_ribbon_b.rotation.y = -time * 6.4
	_ribbon_b.position.y = time * 0.55
	_ribbon_b.scale = Vector3(r_swirl * 0.85, lerpf(0.7, 1.18, ease_out) * maxf(env, 0.01), r_swirl * 0.85)
	_ribbon_b.visible = rib_s > 0.02

	var fr := lerpf(0.35, 1.05, ease_out) * _scale_factor
	_floor_ring.scale = Vector3(fr, 1.0, fr)
	_floor_mat.set_shader_parameter("alpha_mul", (1.0 - t) * alpha)
	_floor_ring.visible = t < 0.99
