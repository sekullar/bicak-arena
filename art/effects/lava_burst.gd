extends AbilityEffect
## Fismo lava burst one-shot: molten lava gouts arcing out to radius (5), heat ring, and black soot spatter.

const GOUT_COUNT := 14
const GRAVITY := 18.0

var _heat_ring: MeshInstance3D
var _heat_ring_mat: ShaderMaterial
var _inner_ring: MeshInstance3D
var _inner_ring_mat: ShaderMaterial
var _core_flash: MeshInstance3D
var _gouts: Array[MeshInstance3D] = []
var _gout_vel: Array[Vector3] = []
var _gout_land_time: PackedFloat32Array = PackedFloat32Array()
var _gout_scale: PackedFloat32Array = PackedFloat32Array()
var _spatter_particles: CPUParticles3D
var _soot_particles: CPUParticles3D


func _get_default_radius() -> float:
	return 5.0


func _get_natural_duration() -> float:
	return 1.05


func _get_fade_duration() -> float:
	return 0.22


func _build_effect(radius_val: float) -> void:
	# Outer expanding heat ring racing cleanly to exact radius.
	_heat_ring_mat = ShaderMaterial.new()
	_heat_ring_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_heat_ring_mat.set_shader_parameter("main_color", Color(1.0, 0.44, 0.06))
	_heat_ring_mat.set_shader_parameter("core_color", Color(1.0, 0.94, 0.30))
	_heat_ring_mat.set_shader_parameter("ring_thickness", 0.20)
	_heat_ring_mat.set_shader_parameter("ring_radius", 0.90)
	_heat_ring_mat.set_shader_parameter("streak_count", 14.0)
	_heat_ring_mat.set_shader_parameter("streak_amp", 0.22)
	_heat_ring_mat.set_shader_parameter("spin_speed", 4.0)

	_heat_ring = MeshInstance3D.new()
	_heat_ring.name = "HeatRing"
	_heat_ring.mesh = EffectCache.get_unit_floor_quad()
	_heat_ring.material_override = _heat_ring_mat
	_heat_ring.position.y = 0.055
	_heat_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_heat_ring)

	# Secondary fiery inner wave ring trailing slightly behind.
	_inner_ring_mat = ShaderMaterial.new()
	_inner_ring_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_inner_ring_mat.set_shader_parameter("main_color", Color(0.88, 0.16, 0.05))
	_inner_ring_mat.set_shader_parameter("core_color", Color(1.0, 0.62, 0.12))
	_inner_ring_mat.set_shader_parameter("ring_thickness", 0.16)
	_inner_ring_mat.set_shader_parameter("ring_radius", 0.82)
	_inner_ring_mat.set_shader_parameter("streak_count", 10.0)
	_inner_ring_mat.set_shader_parameter("streak_amp", 0.25)
	_inner_ring_mat.set_shader_parameter("spin_speed", -3.2)

	_inner_ring = MeshInstance3D.new()
	_inner_ring.name = "HeatRingInner"
	_inner_ring.mesh = EffectCache.get_unit_floor_quad()
	_inner_ring.material_override = _inner_ring_mat
	_inner_ring.position.y = 0.045
	_inner_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_inner_ring)

	# Brief central lava eruption dome popping up at origin.
	_core_flash = MeshInstance3D.new()
	_core_flash.name = "EruptionDome"
	_core_flash.mesh = EffectCache.get_lava_bubble_mesh()
	_core_flash.material_override = EffectCache.get_lava_hot_material()
	_core_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core_flash)

	# 14 ballistic molten lava gouts arcing outward to exact radius.
	var hot_mat := EffectCache.get_lava_hot_material()
	var org_mat := EffectCache.get_lava_orange_material()
	_gouts.clear()
	_gout_vel.clear()
	_gout_land_time.resize(GOUT_COUNT)
	_gout_scale.resize(GOUT_COUNT)
	for i in GOUT_COUNT:
		var mi := MeshInstance3D.new()
		mi.mesh = EffectCache.get_lava_gout_mesh(i % 2)
		mi.material_override = hot_mat if (i % 3 == 0) else org_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_gouts.append(mi)
		_gout_scale[i] = 0.85 + float(i % 3) * 0.28
	_recompute_gouts(radius_val)

	# Molten yellow-orange lava spatter droplets (62 particles).
	_spatter_particles = CPUParticles3D.new()
	_spatter_particles.name = "LavaSpatter"
	_spatter_particles.mesh = EffectCache.get_particle_ember_mesh()
	_spatter_particles.one_shot = true
	_spatter_particles.explosiveness = 0.94
	_spatter_particles.amount = 62
	_spatter_particles.lifetime = 0.84
	_spatter_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_spatter_particles.emission_ring_radius = 0.45
	_spatter_particles.emission_ring_inner_radius = 0.10
	_spatter_particles.emission_ring_height = 0.16
	_spatter_particles.emission_ring_axis = Vector3.UP
	_spatter_particles.direction = Vector3.UP
	_spatter_particles.spread = 68.0
	_spatter_particles.gravity = Vector3(0.0, -16.0, 0.0)
	_spatter_particles.particle_flag_align_y = true
	_spatter_particles.scale_amount_min = 0.85
	_spatter_particles.scale_amount_max = 1.95
	_spatter_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.6), Vector2(0.20, 1.0), Vector2(0.80, 0.72), Vector2(1.0, 0.0)
	])
	_spatter_particles.color_ramp = _make_gradient([
		[0.0, Color(1.0, 0.95, 0.34, 1.0)],
		[0.35, Color(1.0, 0.50, 0.07, 0.96)],
		[0.78, Color(0.84, 0.14, 0.05, 0.85)],
		[1.0, Color(0.16, 0.12, 0.14, 0.0)],
	])
	_spatter_particles.position.y = 0.18
	_spatter_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_spatter_particles)

	# Dark black soot smoke puffs billowing upward from eruption core (46 particles; total = 108 <= 120).
	_soot_particles = CPUParticles3D.new()
	_soot_particles.name = "LavaSoot"
	_soot_particles.mesh = EffectCache.get_particle_puff_mesh()
	_soot_particles.one_shot = true
	_soot_particles.explosiveness = 0.86
	_soot_particles.amount = 46
	_soot_particles.lifetime = 0.95
	_soot_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_soot_particles.emission_ring_radius = 0.85
	_soot_particles.emission_ring_inner_radius = 0.18
	_soot_particles.emission_ring_height = 0.25
	_soot_particles.emission_ring_axis = Vector3.UP
	_soot_particles.direction = Vector3.UP
	_soot_particles.spread = 85.0
	_soot_particles.gravity = Vector3(0.0, 2.2, 0.0)
	_soot_particles.initial_velocity_min = 1.8
	_soot_particles.initial_velocity_max = 4.6
	_soot_particles.damping_min = 3.5
	_soot_particles.damping_max = 6.0
	_soot_particles.scale_amount_min = 1.0
	_soot_particles.scale_amount_max = 2.4
	_soot_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.35), Vector2(0.28, 1.0), Vector2(1.0, 0.0)
	])
	_soot_particles.color_ramp = _make_gradient([
		[0.0, Color(0.18, 0.09, 0.08, 0.92)],
		[0.32, Color(0.07, 0.06, 0.09, 0.88)],
		[1.0, Color(0.05, 0.04, 0.07, 0.0)],
	])
	_soot_particles.position.y = 0.28
	_soot_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_soot_particles)


func _recompute_gouts(radius_val: float) -> void:
	_gout_vel.clear()
	for i in GOUT_COUNT:
		var a := TAU * float(i) / float(GOUT_COUNT) + float(i % 3) * 0.14
		# Outer gouts land right at ~0.96*R, inner gouts fill 0.56..0.84*R.
		var r_frac := 0.96 if (i % 2 == 0) else (0.58 + float(i % 3) * 0.13)
		var target_r := radius_val * r_frac
		var flight_t := 0.62 + float(i % 4) * 0.07
		_gout_land_time[i] = flight_t
		var vh := target_r / flight_t
		var vy := 0.5 * GRAVITY * flight_t
		_gout_vel.append(Vector3(cos(a) * vh, vy, sin(a) * vh))


func _on_play(_duration_val: float, radius_val: float) -> void:
	_recompute_gouts(radius_val)
	_spatter_particles.initial_velocity_min = radius_val * 1.25
	_spatter_particles.initial_velocity_max = radius_val * 2.05
	_emit_burst(_spatter_particles)
	_emit_burst(_soot_particles)
	_update_visuals(0.0, 1.0)


func _on_fade_begin() -> void:
	_spatter_particles.emitting = false
	_soot_particles.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_update_visuals(time, alpha)


func _update_visuals(time: float, alpha: float) -> void:
	var r_scale := clampf(_radius / 5.0, 0.45, 2.0)

	# Outer blazing heat ring races cleanly to exact radius in 0.48s, staying vivid before fading.
	var rt := clampf(time / 0.52, 0.0, 1.0)
	var hr := lerpf(_radius * 0.14, _radius, 1.0 - pow(1.0 - rt, 2.2))
	_heat_ring.scale = Vector3(hr, 1.0, hr)
	_heat_ring_mat.set_shader_parameter("alpha_mul", clampf((1.0 - rt) * 2.1, 0.0, 1.0) * alpha)
	_heat_ring.visible = rt < 0.99

	# Inner wave ring expands slightly slower.
	var it := clampf((time - 0.05) / 0.58, 0.0, 1.0)
	var ir := lerpf(_radius * 0.10, _radius * 0.82, 1.0 - pow(1.0 - it, 2.0))
	_inner_ring.scale = Vector3(ir, 1.0, ir)
	_inner_ring_mat.set_shader_parameter("alpha_mul", clampf((1.0 - it) * 1.85, 0.0, 0.95) * alpha)
	_inner_ring.visible = time >= 0.05 and it < 0.99

	# Central eruption dome pops up sharply then subsides.
	var dt := clampf(time / 0.32, 0.0, 1.0)
	var dome_s := sin(dt * PI) * 2.6 * r_scale * alpha
	_core_flash.scale = Vector3(maxf(dome_s, 0.01), maxf(dome_s * 1.35, 0.01), maxf(dome_s, 0.01))
	_core_flash.visible = dt < 0.99 and dome_s > 0.03

	# Ballistic molten lava gouts arc outward and splat into hot puddles upon hitting the floor.
	for i in GOUT_COUNT:
		var mi := _gouts[i]
		var v0 := _gout_vel[i]
		var land_t := _gout_land_time[i]
		var s_base := _gout_scale[i] * r_scale

		if time < land_t:
			var pos := Vector3(v0.x * time, 0.14 + v0.y * time - 0.5 * GRAVITY * time * time, v0.z * time)
			var vel := Vector3(v0.x, v0.y - GRAVITY * time, v0.z)
			mi.position = pos
			if vel.length_squared() > 0.01:
				var up_dir := vel.normalized()
				var side_ref := Vector3.RIGHT if absf(up_dir.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
				var right := up_dir.cross(side_ref).normalized()
				var fwd := right.cross(up_dir).normalized()
				mi.basis = Basis(right, up_dir, fwd).scaled(Vector3(s_base, s_base * 1.25, s_base))
			mi.visible = alpha > 0.02
		else:
			var splat_t := clampf((time - land_t) / 0.34, 0.0, 1.0)
			var shrink := (1.0 - splat_t) * alpha
			mi.position = Vector3(v0.x * land_t, 0.06, v0.z * land_t)
			mi.basis = Basis.IDENTITY.scaled(Vector3(
				maxf(s_base * 1.45 * shrink, 0.005),
				maxf(s_base * 0.24 * shrink, 0.005),
				maxf(s_base * 1.45 * shrink, 0.005)
			))
			mi.visible = splat_t < 0.98 and shrink > 0.02
