extends AbilityEffect
## Bulli rage aura (5s): rising red-orange embers and pulsing rings, keeping the body clearly visible.

const RISING_RING_COUNT := 3

var _ground_ring: MeshInstance3D
var _ground_ring_mat: ShaderMaterial
var _rising_rings: Array[MeshInstance3D] = []
var _rising_mats: Array[ShaderMaterial] = []
var _ember_particles: CPUParticles3D
var _wisp_particles: CPUParticles3D
var _scale_factor := 1.0


func _get_default_radius() -> float:
	return 1.2


func _get_natural_duration() -> float:
	return 5.0


func _get_fade_duration() -> float:
	return 0.30


func _build_effect(radius_val: float) -> void:
	_scale_factor = clampf(radius_val / 1.2, 0.75, 2.0)

	# Pulsing fiery ground ring around Bulli's feet (center remains completely open).
	_ground_ring_mat = ShaderMaterial.new()
	_ground_ring_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_ground_ring_mat.set_shader_parameter("main_color", Color(1.0, 0.32, 0.12))
	_ground_ring_mat.set_shader_parameter("core_color", Color(1.0, 0.86, 0.28))
	_ground_ring_mat.set_shader_parameter("ring_thickness", 0.20)
	_ground_ring_mat.set_shader_parameter("ring_radius", 0.82)
	_ground_ring_mat.set_shader_parameter("streak_count", 10.0)
	_ground_ring_mat.set_shader_parameter("streak_amp", 0.22)
	_ground_ring_mat.set_shader_parameter("spin_speed", 4.0)

	_ground_ring = MeshInstance3D.new()
	_ground_ring.mesh = EffectCache.get_unit_floor_quad()
	_ground_ring.material_override = _ground_ring_mat
	_ground_ring.position.y = 0.045
	_ground_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ground_ring)

	# Staggered 3D cylindrical energy bands circling outside Bulli's silhouette so they read boldly
	# from eye level while keeping Bulli's body completely unobstructed.
	_rising_rings.clear()
	_rising_mats.clear()
	var band_mesh := EffectCache.get_unit_cylinder_band()
	for i in RISING_RING_COUNT:
		var rmat := ShaderMaterial.new()
		rmat.shader = EffectCache.WIND_SWIRL_SHADER
		rmat.set_shader_parameter("bottom_color", Color(1.0, 0.24, 0.10))
		rmat.set_shader_parameter("mid_color", Color(1.0, 0.56, 0.14))
		rmat.set_shader_parameter("top_color", Color(1.0, 0.88, 0.34))
		rmat.set_shader_parameter("highlight_color", Color(1.0, 0.96, 0.65))
		rmat.set_shader_parameter("scroll_speed", 2.8 if (i % 2 == 0) else -2.4)
		rmat.set_shader_parameter("spin_speed", 1.8)
		rmat.set_shader_parameter("swirl_turns", 0.35)
		rmat.set_shader_parameter("band_count", 4.0)
		rmat.set_shader_parameter("band_fill", 0.72)
		rmat.set_shader_parameter("ink_edge", 0.10)
		rmat.set_shader_parameter("wobble_amp", 0.02)
		rmat.set_shader_parameter("opacity", 0.82)

		var mi := MeshInstance3D.new()
		mi.mesh = band_mesh
		mi.material_override = rmat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_rising_rings.append(mi)
		_rising_mats.append(rmat)

	# Rising glowing red-orange embers in a hollow ring around Bulli (80 particles).
	_ember_particles = CPUParticles3D.new()
	_ember_particles.name = "RageEmbers"
	_ember_particles.mesh = EffectCache.get_particle_ember_mesh()
	_ember_particles.amount = 80
	_ember_particles.lifetime = 0.95
	_ember_particles.preprocess = 0.35
	_ember_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_ember_particles.emission_ring_radius = 1.12
	_ember_particles.emission_ring_inner_radius = 0.72
	_ember_particles.emission_ring_height = 0.35
	_ember_particles.emission_ring_axis = Vector3.UP
	_ember_particles.direction = Vector3.UP
	_ember_particles.spread = 16.0
	_ember_particles.gravity = Vector3(0.0, 1.8, 0.0)
	_ember_particles.initial_velocity_min = 1.8
	_ember_particles.initial_velocity_max = 3.6
	_ember_particles.particle_flag_align_y = true
	_ember_particles.scale_amount_min = 0.65
	_ember_particles.scale_amount_max = 1.35
	_ember_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.25), Vector2(0.25, 1.0), Vector2(0.8, 0.75), Vector2(1.0, 0.0)
	])
	_ember_particles.color_ramp = _make_gradient([
		[0.0, Color(1.0, 0.94, 0.44, 0.0)],
		[0.18, Color(1.0, 0.72, 0.18, 0.96)],
		[0.62, Color(1.0, 0.30, 0.10, 0.90)],
		[1.0, Color(0.75, 0.10, 0.08, 0.0)],
	])
	_ember_particles.position.y = 0.16
	_ember_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ember_particles)

	# Perimeter low flame streaks rising around boots/hips (30 particles; total = 110 <= 150).
	_wisp_particles = CPUParticles3D.new()
	_wisp_particles.name = "RageWisps"
	_wisp_particles.mesh = EffectCache.get_particle_streak_mesh()
	_wisp_particles.amount = 30
	_wisp_particles.lifetime = 0.65
	_wisp_particles.preprocess = 0.25
	_wisp_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_wisp_particles.emission_ring_radius = 1.05
	_wisp_particles.emission_ring_inner_radius = 0.78
	_wisp_particles.emission_ring_height = 0.18
	_wisp_particles.emission_ring_axis = Vector3.UP
	_wisp_particles.direction = Vector3.UP
	_wisp_particles.spread = 10.0
	_wisp_particles.gravity = Vector3(0.0, 2.4, 0.0)
	_wisp_particles.initial_velocity_min = 1.6
	_wisp_particles.initial_velocity_max = 3.0
	_wisp_particles.particle_flag_align_y = true
	_wisp_particles.scale_amount_min = 0.75
	_wisp_particles.scale_amount_max = 1.4
	_wisp_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.2), Vector2(0.3, 1.0), Vector2(1.0, 0.0)
	])
	_wisp_particles.color_ramp = _make_gradient([
		[0.0, Color(1.0, 0.55, 0.14, 0.0)],
		[0.25, Color(1.0, 0.34, 0.10, 0.85)],
		[1.0, Color(0.95, 0.16, 0.08, 0.0)],
	])
	_wisp_particles.position.y = 0.12
	_wisp_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wisp_particles)


func _on_play(_duration_val: float, radius_val: float) -> void:
	_scale_factor = clampf(radius_val / 1.2, 0.75, 2.0)
	_ember_particles.emitting = true
	_wisp_particles.emitting = true
	_update_visuals(0.0, 1.0)


func _on_fade_begin() -> void:
	_ember_particles.emitting = false
	_wisp_particles.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_update_visuals(time, alpha)


func _update_visuals(time: float, alpha: float) -> void:
	# Pulsing base rage ring.
	var pulse := 1.0 + sin(time * 9.5) * 0.09
	var gr := 1.22 * _scale_factor * pulse
	_ground_ring.scale = Vector3(gr, 1.0, gr)
	_ground_ring_mat.set_shader_parameter("alpha_mul", (0.78 + 0.20 * sin(time * 9.5)) * alpha)

	# Three staggered 3D energy bands rising cleanly around the outer perimeter.
	for i in RISING_RING_COUNT:
		var phase := fposmod(time * 0.85 + float(i) / float(RISING_RING_COUNT), 1.0)
		var ring := _rising_rings[i]
		var rmat := _rising_mats[i]
		var r := lerpf(0.92, 1.32, phase) * _scale_factor
		var band_h := lerpf(0.24, 0.12, phase)
		ring.position.y = lerpf(0.18, 2.20, phase)
		ring.scale = Vector3(r, band_h, r)
		ring.rotation.y = time * (2.6 if (i % 2 == 0) else -2.2)
		var env := sin(phase * PI) * 0.86 * alpha
		rmat.set_shader_parameter("alpha_mul", env)
