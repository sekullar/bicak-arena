extends AbilityEffect
## Bulli ultimate ground slam one-shot: cracks, rock spikes, and dust ring spreading exactly to radius.

const INNER_SPIKES := 6
const OUTER_SPIKES := 10
const DUST_PUFF_COUNT := 14
## Spikes sink again long before the cracks fade.
const SPIKE_SECONDS := 1.9

var _cracks: MeshInstance3D
var _cracks_mat: ShaderMaterial
var _shock_ring: MeshInstance3D
var _shock_mat: ShaderMaterial
var _spikes: Array[MeshInstance3D] = []
var _spike_meta: Array[Vector4] = []
var _dust_puffs: Array[MeshInstance3D] = []
var _dust_particles: CPUParticles3D
var _rubble_particles: CPUParticles3D


func _get_default_radius() -> float:
	return 4.5


func _get_natural_duration() -> float:
	return 5.0


func _get_fade_duration() -> float:
	return 0.8


func _build_effect(radius_val: float) -> void:
	# Radial ground cracks + glowing fissures spanning exact radius.
	_cracks_mat = ShaderMaterial.new()
	_cracks_mat.shader = EffectCache.GROUND_CRACKS_SHADER
	_cracks_mat.set_shader_parameter("spread", 0.0)
	_cracks_mat.set_shader_parameter("seed", randf() * TAU)
	_cracks_mat.set_shader_parameter("alpha_mul", 1.0)

	_cracks = MeshInstance3D.new()
	_cracks.name = "GroundCracks"
	_cracks.mesh = EffectCache.get_unit_floor_quad()
	_cracks.material_override = _cracks_mat
	_cracks.position.y = 0.03
	_cracks.scale = Vector3(radius_val, 1.0, radius_val)
	_cracks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cracks)

	# Expanding cartoon shockwave ring sweeping cleanly to exact radius.
	_shock_mat = ShaderMaterial.new()
	_shock_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_shock_mat.set_shader_parameter("main_color", Color(1.0, 0.52, 0.16))
	_shock_mat.set_shader_parameter("core_color", Color(1.0, 0.94, 0.62))
	_shock_mat.set_shader_parameter("ring_thickness", 0.18)
	_shock_mat.set_shader_parameter("ring_radius", 0.91)
	_shock_mat.set_shader_parameter("streak_count", 14.0)
	_shock_mat.set_shader_parameter("streak_amp", 0.16)
	_shock_mat.set_shader_parameter("spin_speed", 3.5)

	_shock_ring = MeshInstance3D.new()
	_shock_ring.name = "SlamShockRing"
	_shock_ring.mesh = EffectCache.get_unit_floor_quad()
	_shock_ring.material_override = _shock_mat
	_shock_ring.position.y = 0.055
	_shock_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shock_ring)

	# Chunky sculpted cartoon rock spikes erupting in inner + outer rings within exact radius.
	var spike_mat := EffectCache.get_rock_spike_material()
	_spikes.clear()
	_spike_meta.clear()

	for i in INNER_SPIKES:
		var a := TAU * float(i) / float(INNER_SPIKES) + 0.25
		var mi := MeshInstance3D.new()
		mi.mesh = EffectCache.get_rock_spike_mesh(i % 2)
		mi.material_override = spike_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_spikes.append(mi)
		# Vector4(angle, radial_frac, height_scale, delay_time)
		_spike_meta.append(Vector4(a, 0.42, 0.92 + float(i % 2) * 0.24, 0.01))

	for i in OUTER_SPIKES:
		var a := TAU * float(i) / float(OUTER_SPIKES)
		var mi := MeshInstance3D.new()
		mi.mesh = EffectCache.get_rock_spike_mesh((i + 1) % 2)
		mi.material_override = spike_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_spikes.append(mi)
		# Outer spikes sit at ~0.82*R tilted outward so their outer silhouette reaches exact radius.
		_spike_meta.append(Vector4(a, 0.82, 1.15 + float(i % 3) * 0.22, 0.07))

	# Expanding ring of 3D chunky cartoon dust clouds stopping cleanly at exact radius.
	var puff_mesh := EffectCache.get_puff_mesh()
	var puff_mat := EffectCache.get_puff_dust_material()
	_dust_puffs.clear()
	for i in DUST_PUFF_COUNT:
		var mi := MeshInstance3D.new()
		mi.mesh = puff_mesh
		mi.material_override = puff_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_dust_puffs.append(mi)

	# Radial ground dust spray particles (80 particles).
	_dust_particles = CPUParticles3D.new()
	_dust_particles.name = "SlamDustSpray"
	_dust_particles.mesh = EffectCache.get_particle_puff_mesh()
	_dust_particles.one_shot = true
	_dust_particles.explosiveness = 0.94
	_dust_particles.amount = 80
	_dust_particles.lifetime = 0.78
	_dust_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_dust_particles.emission_ring_radius = 0.35
	_dust_particles.emission_ring_inner_radius = 0.15
	_dust_particles.emission_ring_height = 0.12
	_dust_particles.emission_ring_axis = Vector3.UP
	_dust_particles.spread = 180.0
	_dust_particles.flatness = 0.88
	_dust_particles.gravity = Vector3(0.0, 1.1, 0.0)
	_dust_particles.damping_min = 6.0
	_dust_particles.damping_max = 9.0
	_dust_particles.scale_amount_min = 1.1
	_dust_particles.scale_amount_max = 2.4
	_dust_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.4), Vector2(0.22, 1.0), Vector2(1.0, 0.05)
	])
	_dust_particles.color_ramp = _make_gradient([
		[0.0, Color(0.96, 0.86, 0.68, 0.90)],
		[0.45, Color(0.84, 0.72, 0.56, 0.70)],
		[1.0, Color(0.75, 0.65, 0.52, 0.0)],
	])
	_dust_particles.position.y = 0.22
	_dust_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust_particles)

	# Upward erupting rubble chips (45 particles; total = 125 <= 150).
	_rubble_particles = CPUParticles3D.new()
	_rubble_particles.name = "SlamRubble"
	_rubble_particles.mesh = EffectCache.get_particle_chip_mesh()
	_rubble_particles.one_shot = true
	_rubble_particles.explosiveness = 0.96
	_rubble_particles.amount = 45
	_rubble_particles.lifetime = 0.85
	_rubble_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_rubble_particles.emission_ring_radius = radius_val * 0.75
	_rubble_particles.emission_ring_inner_radius = radius_val * 0.15
	_rubble_particles.emission_ring_height = 0.1
	_rubble_particles.emission_ring_axis = Vector3.UP
	_rubble_particles.direction = Vector3.UP
	_rubble_particles.spread = 36.0
	_rubble_particles.gravity = Vector3(0.0, -16.0, 0.0)
	_rubble_particles.initial_velocity_min = 4.5
	_rubble_particles.initial_velocity_max = 9.5
	_rubble_particles.scale_amount_min = 0.75
	_rubble_particles.scale_amount_max = 1.65
	_rubble_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 1.0), Vector2(0.75, 0.9), Vector2(1.0, 0.0)
	])
	_rubble_particles.color_ramp = _make_gradient([
		[0.0, Color(0.58, 0.44, 0.34, 1.0)],
		[0.75, Color(0.46, 0.35, 0.28, 0.92)],
		[1.0, Color(0.38, 0.28, 0.22, 0.0)],
	])
	_rubble_particles.position.y = 0.12
	_rubble_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rubble_particles)


func _on_play(_duration_val: float, radius_val: float) -> void:
	_cracks.scale = Vector3(radius_val, 1.0, radius_val)
	# Tune dust particle radial velocity so particles brake cleanly at radius_val.
	_dust_particles.emission_ring_radius = radius_val * 0.22
	_dust_particles.emission_ring_inner_radius = radius_val * 0.08
	_dust_particles.initial_velocity_min = radius_val * 1.45
	_dust_particles.initial_velocity_max = radius_val * 2.15
	_rubble_particles.emission_ring_radius = radius_val * 0.78
	_rubble_particles.emission_ring_inner_radius = radius_val * 0.14

	_emit_burst(_dust_particles)
	_emit_burst(_rubble_particles)
	_update_visuals(0.0, 1.0)


func _on_fade_begin() -> void:
	_dust_particles.emitting = false
	_rubble_particles.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_update_visuals(time, alpha)


func _update_visuals(time: float, alpha: float) -> void:
	var t := clampf(time / maxf(_duration, 0.01), 0.0, 1.0)
	var r_scale := clampf(_radius / 4.5, 0.45, 2.2)

	# Ground cracks rip outward to exact radius in 0.20s, glow fades over lifetime.
	var crack_spread := 1.0 - pow(1.0 - clampf(time / 0.20, 0.0, 1.0), 2.5)
	var crack_fade := alpha
	_cracks_mat.set_shader_parameter("spread", crack_spread)
	_cracks_mat.set_shader_parameter("glow_strength", lerpf(1.8, 0.2, clampf(t * 1.6, 0.0, 1.0)))
	_cracks_mat.set_shader_parameter("alpha_mul", crack_fade)

	# Shockwave ring expands from 0.15*R to exact 1.0*R in 0.34s.
	var st := clampf(time / 0.34, 0.0, 1.0)
	var shock_r := lerpf(_radius * 0.15, _radius, 1.0 - pow(1.0 - st, 2.4))
	_shock_ring.scale = Vector3(shock_r, 1.0, shock_r)
	_shock_mat.set_shader_parameter("alpha_mul", (1.0 - st) * alpha)
	_shock_ring.visible = st < 0.99

	# Rock spikes erupt dramatically with overshoot bounce, hold, then sink cleanly.
	var sink := clampf((SPIKE_SECONDS - time) / 0.4, 0.0, 1.0)
	for i in _spikes.size():
		var mi := _spikes[i]
		var meta := _spike_meta[i]
		var angle := meta.x
		var rad := meta.y * _radius
		var h_target := meta.z * (1.25 * r_scale)
		var delay := meta.w
		var local_t := clampf((time - delay) / 0.15, 0.0, 1.0)
		var erupt := 1.0 - pow(1.0 - local_t, 3.0) + sin(local_t * PI) * 0.16
		var cur_h := h_target * erupt * sink
		var w_scale := (0.95 + float(i % 2) * 0.22) * r_scale * lerpf(0.35, 1.0, sink)

		mi.position = Vector3(cos(angle) * rad, -0.08 * r_scale, sin(angle) * rad)
		# Tilt spikes radially outward (~22 deg on outer ring, ~12 deg on inner ring).
		var tilt := 0.38 if i >= INNER_SPIKES else 0.20
		var b := Basis(Vector3.UP, -angle + PI * 0.5) * Basis(Vector3.RIGHT, tilt)
		mi.basis = b.scaled(Vector3(w_scale, maxf(cur_h, 0.01), w_scale))
		mi.visible = cur_h > 0.02

	# Chunky 3D dust cloud ring rolling outward and stopping so outer silhouette sits at exact radius.
	var dt := clampf(time / 0.55, 0.0, 1.0)
	var dust_ease := 1.0 - pow(1.0 - dt, 2.6)
	var puff_size := sin(clampf(dt * 1.1, 0.0, 1.0) * PI) * (1.05 * r_scale) * alpha
	var puff_r := lerpf(_radius * 0.18, maxf(_radius - puff_size * 0.45, _radius * 0.72), dust_ease)
	for i in DUST_PUFF_COUNT:
		var a := TAU * float(i) / float(DUST_PUFF_COUNT) + dt * 0.22
		var mi := _dust_puffs[i]
		var alt := 0.88 + float(i % 2) * 0.24
		var s := maxf(puff_size * alt, 0.005)
		mi.position = Vector3(cos(a) * puff_r, s * 0.36, sin(a) * puff_r)
		mi.scale = Vector3(s * 1.15, s * 0.85, s * 1.15)
		mi.rotation.y = -a
		mi.visible = puff_size > 0.03
