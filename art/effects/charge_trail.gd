extends AbilityEffect
## Bulli charge trail: ground dust, red-orange speed streaks, and horn-shaped shockwave in front (-Z).

const STREAK_COUNT := 10

var _horn_pivot: Node3D
var _front_ring: MeshInstance3D
var _front_ring_mat: ShaderMaterial
var _streaks: Array[MeshInstance3D] = []
var _streak_offsets: Array[Vector3] = []
var _streak_phases: PackedFloat32Array = PackedFloat32Array()
var _dust_particles: CPUParticles3D
var _ember_particles: CPUParticles3D
var _scale_factor := 1.0


func _get_default_radius() -> float:
	return 1.2


func _get_natural_duration() -> float:
	return 2.0


func _get_fade_duration() -> float:
	return 0.24


func _build_effect(radius_val: float) -> void:
	_scale_factor = clampf(radius_val / 1.2, 0.7, 2.0)

	# Sweeping twin bull-horn shockwave blades right in front of Bulli (-Z).
	_horn_pivot = Node3D.new()
	_horn_pivot.name = "HornShockwave"
	_horn_pivot.position = Vector3(0.0, 1.02, -0.95)
	add_child(_horn_pivot)

	var horn_mat := EffectCache.get_fire_horn_material()
	var horn_core_mat := EffectCache.material("effect_fire_horn_core", func() -> Material:
		return ToonMaterial.create_emissive(
			Color(1.0, 0.92, 0.45), Color(1.0, 0.76, 0.22), 1.65, 0.012
		)
	)

	for side in [-1.0, 1.0]:
		var s_key := "l" if side < 0.0 else "r"
		var outer_horn := EffectCache.mesh("charge_horn_outer_%s" % s_key, func() -> Mesh:
			var pts := PackedVector3Array([
				Vector3(0.0, -0.10, -0.42),
				Vector3(side * 0.42, -0.02, -0.28),
				Vector3(side * 0.88, 0.16, -0.02),
				Vector3(side * 1.22, 0.48, 0.26),
				Vector3(side * 1.18, 0.86, 0.18),
				Vector3(side * 0.92, 1.12, -0.08),
			])
			var rads := PackedFloat32Array([0.16, 0.18, 0.16, 0.125, 0.08, 0.018])
			var shades := PackedFloat32Array([1.15, 1.10, 1.02, 0.95, 1.05, 1.15])
			return ToonSculpt.curved_tube_shaded(pts, rads, shades, 9, Vector2(0.85, 1.35), true, true, 0.95)
		)
		var mi := MeshInstance3D.new()
		mi.mesh = outer_horn
		mi.material_override = horn_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_horn_pivot.add_child(mi)

		# Inner bright gold energy crescent hugging the horn sweep.
		var inner_horn := EffectCache.mesh("charge_horn_inner_%s" % s_key, func() -> Mesh:
			var pts := PackedVector3Array([
				Vector3(0.0, -0.04, -0.34),
				Vector3(side * 0.36, 0.02, -0.20),
				Vector3(side * 0.74, 0.18, 0.04),
				Vector3(side * 0.98, 0.46, 0.24),
				Vector3(side * 0.86, 0.76, 0.12),
			])
			var rads := PackedFloat32Array([0.085, 0.095, 0.085, 0.06, 0.014])
			var shades := PackedFloat32Array([1.15, 1.12, 1.08, 1.04, 1.12])
			return ToonSculpt.curved_tube_shaded(pts, rads, shades, 8, Vector2(0.75, 1.25), true, true, 0.55)
		)
		var mi_inner := MeshInstance3D.new()
		mi_inner.mesh = inner_horn
		mi_inner.material_override = horn_core_mat
		mi_inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_horn_pivot.add_child(mi_inner)

	# Forward pulsing shockwave pressure ring right at the horn brow.
	_front_ring_mat = ShaderMaterial.new()
	_front_ring_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_front_ring_mat.set_shader_parameter("main_color", Color(1.0, 0.38, 0.14))
	_front_ring_mat.set_shader_parameter("core_color", Color(1.0, 0.90, 0.42))
	_front_ring_mat.set_shader_parameter("ring_thickness", 0.22)
	_front_ring_mat.set_shader_parameter("ring_radius", 0.78)
	_front_ring_mat.set_shader_parameter("streak_count", 8.0)
	_front_ring_mat.set_shader_parameter("streak_amp", 0.22)
	_front_ring_mat.set_shader_parameter("spin_speed", 8.0)

	_front_ring = MeshInstance3D.new()
	_front_ring.mesh = EffectCache.get_unit_xy_quad()
	_front_ring.material_override = _front_ring_mat
	_front_ring.position = Vector3(0.0, 1.02, -1.12)
	_front_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_front_ring)

	# Animated red-orange speed streaks whipping backward along Bulli's flanks (+Z).
	var streak_mesh := EffectCache.get_streak_mesh()
	var streak_mat := EffectCache.get_fire_streak_material()
	_streaks.clear()
	_streak_offsets.clear()
	_streak_phases.resize(STREAK_COUNT)
	for i in STREAK_COUNT:
		var side_sign := -1.0 if (i % 2 == 0) else 1.0
		var tier := float(i / 2)
		var ox := side_sign * (0.68 + fmod(tier * 0.21, 0.48))
		var oy := 0.38 + tier * 0.30
		var oz := -0.35 + fmod(float(i) * 0.37, 0.75)
		var mi := MeshInstance3D.new()
		mi.mesh = streak_mesh
		mi.material_override = streak_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_streaks.append(mi)
		_streak_offsets.append(Vector3(ox, oy, oz))
		_streak_phases[i] = float(i) / float(STREAK_COUNT)

	# Heavy ground dust trail kicked up behind hooves (70 particles).
	_dust_particles = CPUParticles3D.new()
	_dust_particles.name = "ChargeDust"
	_dust_particles.mesh = EffectCache.get_particle_puff_mesh()
	_dust_particles.local_coords = false
	_dust_particles.amount = 70
	_dust_particles.lifetime = 0.62
	_dust_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust_particles.emission_box_extents = Vector3(0.65, 0.14, 0.30)
	_dust_particles.direction = Vector3(0.0, 0.32, 1.0).normalized()
	_dust_particles.spread = 32.0
	_dust_particles.gravity = Vector3(0.0, 1.0, 0.0)
	_dust_particles.initial_velocity_min = 1.6
	_dust_particles.initial_velocity_max = 3.8
	_dust_particles.scale_amount_min = 0.85
	_dust_particles.scale_amount_max = 1.85
	_dust_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.4), Vector2(0.25, 1.0), Vector2(1.0, 0.08)
	])
	_dust_particles.color_ramp = _make_gradient([
		[0.0, Color(0.95, 0.78, 0.56, 0.88)],
		[0.45, Color(0.84, 0.66, 0.48, 0.70)],
		[1.0, Color(0.74, 0.60, 0.48, 0.0)],
	])
	_dust_particles.position = Vector3(0.0, 0.16, 0.42)
	_dust_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust_particles)

	# Fiery orange-red sparks whipping backward (40 particles; total = 110 <= 150).
	_ember_particles = CPUParticles3D.new()
	_ember_particles.name = "ChargeSparks"
	_ember_particles.mesh = EffectCache.get_particle_streak_mesh()
	_ember_particles.local_coords = false
	_ember_particles.amount = 40
	_ember_particles.lifetime = 0.42
	_ember_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_ember_particles.emission_box_extents = Vector3(0.85, 0.55, 0.35)
	_ember_particles.direction = Vector3.BACK
	_ember_particles.spread = 22.0
	_ember_particles.gravity = Vector3(0.0, 0.8, 0.0)
	_ember_particles.initial_velocity_min = 4.2
	_ember_particles.initial_velocity_max = 8.4
	_ember_particles.particle_flag_align_y = true
	_ember_particles.scale_amount_min = 0.65
	_ember_particles.scale_amount_max = 1.35
	_ember_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.5), Vector2(0.25, 1.0), Vector2(1.0, 0.0)
	])
	_ember_particles.color_ramp = _make_gradient([
		[0.0, Color(1.0, 0.92, 0.42, 0.96)],
		[0.45, Color(1.0, 0.38, 0.12, 0.90)],
		[1.0, Color(0.85, 0.14, 0.08, 0.0)],
	])
	_ember_particles.position = Vector3(0.0, 0.95, 0.15)
	_ember_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ember_particles)


func _on_play(_duration_val: float, radius_val: float) -> void:
	_scale_factor = clampf(radius_val / 1.2, 0.7, 2.0)
	_dust_particles.emitting = true
	_ember_particles.emitting = true
	_update_visuals(0.0, 1.0)


func _on_fade_begin() -> void:
	_dust_particles.emitting = false
	_ember_particles.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_update_visuals(time, alpha)


func _update_visuals(time: float, alpha: float) -> void:
	var pop := clampf(time / 0.12, 0.0, 1.0)
	var pulse := 1.0 + sin(time * 22.0) * 0.065
	var h_scale := _scale_factor * lerpf(0.25, 1.0, pop) * pulse * alpha
	_horn_pivot.scale = Vector3.ONE * maxf(h_scale, 0.01)
	_horn_pivot.position = Vector3(0.0, 1.02 * _scale_factor, (-0.95 - sin(time * 18.0) * 0.08) * _scale_factor)
	_horn_pivot.visible = alpha > 0.02

	var ring_cycle := fposmod(time * 3.8, 1.0)
	var ring_s := lerpf(0.65, 1.52, ring_cycle) * _scale_factor
	_front_ring.scale = Vector3(ring_s, ring_s * 0.85, 1.0)
	_front_ring.position = Vector3(0.0, 1.02 * _scale_factor, lerpf(-1.28, -0.35, ring_cycle) * _scale_factor)
	_front_ring_mat.set_shader_parameter("alpha_mul", sin(ring_cycle * PI) * 0.85 * alpha)

	# Continuous cycling red-orange flank streaks whipping past Bulli toward +Z.
	for i in STREAK_COUNT:
		var mi := _streaks[i]
		var base := _streak_offsets[i]
		var cyc := fposmod(time * 3.4 + _streak_phases[i], 1.0)
		var z := (base.z + lerpf(-0.35, 1.95, cyc)) * _scale_factor
		mi.position = Vector3(base.x * _scale_factor, base.y * _scale_factor, z)
		var env := sin(cyc * PI) * alpha
		var s_len := (0.55 + env * 0.82) * _scale_factor
		var s_thick := maxf(env * 0.92 * _scale_factor, 0.01)
		mi.scale = Vector3(s_thick, s_thick, s_len)
		mi.visible = env > 0.03
