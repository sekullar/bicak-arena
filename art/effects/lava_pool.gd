extends AbilityEffect
## Fismo lava pool: irregular bubbling toon lava filling radius, dark cooling rim, cools & shrinks at end.
## Designed to be lightweight so up to 6 pools can run simultaneously.

const BUBBLE_COUNT := 6

var _pool_quad: MeshInstance3D
var _pool_mat: ShaderMaterial
var _bubbles: Array[MeshInstance3D] = []
var _bubble_meta: Array[Vector4] = []
var _ember_particles: CPUParticles3D
var _soot_particles: CPUParticles3D
var _seed := 0.0


func _get_default_radius() -> float:
	return 2.5


func _get_natural_duration() -> float:
	return 5.0


func _get_fade_duration() -> float:
	return 0.45


func _build_effect(radius_val: float) -> void:
	_seed = randf() * TAU

	# Irregular bubbling toon lava floor quad with dark cooling crust rim.
	_pool_mat = ShaderMaterial.new()
	_pool_mat.shader = EffectCache.LAVA_POOL_SHADER
	_pool_mat.set_shader_parameter("seed", _seed)
	_pool_mat.set_shader_parameter("cool_progress", 0.0)
	_pool_mat.set_shader_parameter("alpha_mul", 1.0)

	_pool_quad = MeshInstance3D.new()
	_pool_quad.name = "LavaFloor"
	_pool_quad.mesh = EffectCache.get_unit_floor_quad()
	_pool_quad.material_override = _pool_mat
	_pool_quad.position.y = 0.032
	_pool_quad.scale = Vector3(radius_val, 1.0, radius_val)
	_pool_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pool_quad)

	# 6 animated 3D molten domes swelling and popping across the pool surface.
	var bub_mesh := EffectCache.get_lava_bubble_mesh()
	var bub_mat := EffectCache.get_lava_hot_material()
	_bubbles.clear()
	_bubble_meta.clear()
	for i in BUBBLE_COUNT:
		var mi := MeshInstance3D.new()
		mi.mesh = bub_mesh
		mi.material_override = bub_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_bubbles.append(mi)
		var a := TAU * float(i) / float(BUBBLE_COUNT) + _seed * 0.4
		var r_frac := 0.22 + float(i % 3) * 0.18
		var speed := 1.15 + float(i % 3) * 0.35
		var phase := float(i) * 0.41
		_bubble_meta.append(Vector4(a, r_frac, speed, phase))

	# Lean ember pop particles (16 particles per pool -> <= 96 across 6 pools).
	_ember_particles = CPUParticles3D.new()
	_ember_particles.name = "PoolEmbers"
	_ember_particles.mesh = EffectCache.get_particle_ember_mesh()
	_ember_particles.amount = 16
	_ember_particles.lifetime = 0.72
	_ember_particles.preprocess = 0.25
	_ember_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_ember_particles.emission_ring_radius = radius_val * 0.68
	_ember_particles.emission_ring_inner_radius = 0.08
	_ember_particles.emission_ring_height = 0.08
	_ember_particles.emission_ring_axis = Vector3.UP
	_ember_particles.direction = Vector3.UP
	_ember_particles.spread = 28.0
	_ember_particles.gravity = Vector3(0.0, -4.5, 0.0)
	_ember_particles.initial_velocity_min = 1.6
	_ember_particles.initial_velocity_max = 3.4
	_ember_particles.particle_flag_align_y = true
	_ember_particles.scale_amount_min = 0.55
	_ember_particles.scale_amount_max = 1.15
	_ember_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.35), Vector2(0.25, 1.0), Vector2(1.0, 0.0)
	])
	_ember_particles.color_ramp = _make_gradient([
		[0.0, Color(1.0, 0.94, 0.34, 0.96)],
		[0.50, Color(1.0, 0.48, 0.07, 0.88)],
		[1.0, Color(0.82, 0.14, 0.04, 0.0)],
	])
	_ember_particles.position.y = 0.08
	_ember_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ember_particles)

	# Lean black soot heat wisps (12 particles per pool; total = 28 <= 120).
	_soot_particles = CPUParticles3D.new()
	_soot_particles.name = "PoolSoot"
	_soot_particles.mesh = EffectCache.get_particle_puff_mesh()
	_soot_particles.amount = 12
	_soot_particles.lifetime = 0.95
	_soot_particles.preprocess = 0.25
	_soot_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_soot_particles.emission_ring_radius = radius_val * 0.72
	_soot_particles.emission_ring_inner_radius = 0.12
	_soot_particles.emission_ring_height = 0.08
	_soot_particles.emission_ring_axis = Vector3.UP
	_soot_particles.direction = Vector3.UP
	_soot_particles.spread = 24.0
	_soot_particles.gravity = Vector3(0.0, 1.5, 0.0)
	_soot_particles.initial_velocity_min = 0.6
	_soot_particles.initial_velocity_max = 1.4
	_soot_particles.scale_amount_min = 0.65
	_soot_particles.scale_amount_max = 1.35
	_soot_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.25), Vector2(0.35, 1.0), Vector2(1.0, 0.0)
	])
	_soot_particles.color_ramp = _make_gradient([
		[0.0, Color(0.18, 0.12, 0.12, 0.0)],
		[0.30, Color(0.10, 0.08, 0.11, 0.56)],
		[1.0, Color(0.07, 0.06, 0.09, 0.0)],
	])
	_soot_particles.position.y = 0.12
	_soot_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_soot_particles)


func _on_play(_duration_val: float, radius_val: float) -> void:
	_pool_quad.scale = Vector3(radius_val, 1.0, radius_val)
	_ember_particles.emission_ring_radius = radius_val * 0.68
	_soot_particles.emission_ring_radius = radius_val * 0.72
	_ember_particles.emitting = true
	_soot_particles.emitting = true
	_update_visuals(0.0, 1.0)


func _on_fade_begin() -> void:
	_ember_particles.emitting = false
	_soot_particles.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_update_visuals(time, alpha)


func _update_visuals(time: float, alpha: float) -> void:
	var intro := 1.0 - pow(1.0 - clampf(time / 0.22, 0.0, 1.0), 2.5)
	var t := clampf(time / maxf(_duration, 0.01), 0.0, 1.0)

	# Begin cooling & shrinking cleanly in the final 22% of duration, completing during fade.
	var end_cool := clampf((t - 0.78) / 0.22, 0.0, 1.0) * 0.55
	var cool := clampf(end_cool + (1.0 - alpha) * 0.65, 0.0, 1.0)

	var cur_r := _radius * intro
	_pool_quad.scale = Vector3(maxf(cur_r, 0.01), 1.0, maxf(cur_r, 0.01))
	_pool_mat.set_shader_parameter("cool_progress", cool)
	_pool_mat.set_shader_parameter("alpha_mul", clampf(alpha * 1.15, 0.0, 1.0))

	# Popping 3D molten lava bubbles shrink away as the pool cools.
	var bub_life := (1.0 - cool) * intro * alpha
	var r_scale := clampf(_radius / 2.5, 0.55, 1.8)
	for i in BUBBLE_COUNT:
		var meta := _bubble_meta[i]
		var cycle := fposmod(time * meta.z + meta.w, 1.0)
		var mi := _bubbles[i]
		# Swell slowly (0..0.78), then pop swiftly (0.78..0.92).
		var swell := 0.0
		if cycle < 0.78:
			swell = pow(cycle / 0.78, 0.65)
		elif cycle < 0.92:
			swell = 1.0 - (cycle - 0.78) / 0.14
		var s := swell * (0.68 + float(i % 2) * 0.28) * r_scale * bub_life
		var rad := meta.y * cur_r * (1.0 - cool * 0.5)
		mi.position = Vector3(cos(meta.x) * rad, 0.03, sin(meta.x) * rad)
		mi.scale = Vector3(maxf(s, 0.005), maxf(s * (0.85 + 0.35 * swell), 0.005), maxf(s, 0.005))
		mi.visible = s > 0.025
