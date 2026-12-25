extends AbilityEffect
## Fismo fire shield attached to player: dome of rotating cel-shaded flame plates (radius ~1.1), quick pop at stop().

const LOWER_PLATES := 5
const UPPER_PLATES := 4

var _lower_pivot: Node3D
var _upper_pivot: Node3D
var _plate_mats: Array[ShaderMaterial] = []
var _base_ring: MeshInstance3D
var _base_ring_mat: ShaderMaterial
var _orbit_sparks: CPUParticles3D
var _pop_sparks: CPUParticles3D
var _popping := false
var _pop_elapsed := 0.0


func _get_default_radius() -> float:
	return 1.1


func _get_natural_duration() -> float:
	return 4.0


func _get_fade_duration() -> float:
	return 0.18


func _build_effect(_radius_val: float) -> void:
	var plate_mesh := EffectCache.get_flame_plate_mesh()
	_plate_mats.clear()

	# Lower rotating ring of 5 curved flame plates shielding legs & torso.
	_lower_pivot = Node3D.new()
	_lower_pivot.name = "LowerFlamePlates"
	add_child(_lower_pivot)

	for i in LOWER_PLATES:
		var mat := _make_plate_mat(float(i) * 1.25)
		_plate_mats.append(mat)
		var mi := MeshInstance3D.new()
		mi.name = "LowerPlate%d" % i
		mi.mesh = plate_mesh
		mi.material_override = mat
		mi.rotation.y = TAU * float(i) / float(LOWER_PLATES)
		mi.position.y = 0.08
		mi.scale = Vector3(1.0, 1.22, 1.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lower_pivot.add_child(mi)

	# Upper counter-rotating crown of 4 curved flame plates arching over shoulders & head.
	_upper_pivot = Node3D.new()
	_upper_pivot.name = "UpperFlamePlates"
	add_child(_upper_pivot)

	for i in UPPER_PLATES:
		var mat := _make_plate_mat(float(i) * 1.7 + 0.6)
		_plate_mats.append(mat)
		var mi := MeshInstance3D.new()
		mi.name = "UpperPlate%d" % i
		mi.mesh = plate_mesh
		mi.material_override = mat
		mi.rotation.y = TAU * float(i) / float(UPPER_PLATES) + 0.42
		mi.position.y = 0.94
		mi.scale = Vector3(0.88, 1.08, 0.88)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_upper_pivot.add_child(mi)

	# Fiery ground base ring anchoring the dome.
	_base_ring_mat = ShaderMaterial.new()
	_base_ring_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_base_ring_mat.set_shader_parameter("main_color", Color(1.0, 0.48, 0.06))
	_base_ring_mat.set_shader_parameter("core_color", Color(1.0, 0.94, 0.30))
	_base_ring_mat.set_shader_parameter("ring_thickness", 0.14)
	_base_ring_mat.set_shader_parameter("ring_radius", 0.90)
	_base_ring_mat.set_shader_parameter("streak_count", 12.0)
	_base_ring_mat.set_shader_parameter("streak_amp", 0.18)
	_base_ring_mat.set_shader_parameter("spin_speed", 4.2)

	_base_ring = MeshInstance3D.new()
	_base_ring.name = "ShieldBaseRing"
	_base_ring.mesh = EffectCache.get_unit_floor_quad()
	_base_ring.material_override = _base_ring_mat
	_base_ring.position.y = 0.045
	_base_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_base_ring)

	# Ambient rising sparks circling the shield dome (36 particles).
	_orbit_sparks = CPUParticles3D.new()
	_orbit_sparks.name = "ShieldSparks"
	_orbit_sparks.mesh = EffectCache.get_particle_ember_mesh()
	_orbit_sparks.amount = 36
	_orbit_sparks.lifetime = 0.68
	_orbit_sparks.preprocess = 0.20
	_orbit_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_orbit_sparks.emission_ring_radius = 1.08
	_orbit_sparks.emission_ring_inner_radius = 0.90
	_orbit_sparks.emission_ring_height = 0.40
	_orbit_sparks.emission_ring_axis = Vector3.UP
	_orbit_sparks.direction = Vector3.UP
	_orbit_sparks.spread = 16.0
	_orbit_sparks.gravity = Vector3(0.0, 2.2, 0.0)
	_orbit_sparks.initial_velocity_min = 1.4
	_orbit_sparks.initial_velocity_max = 2.8
	_orbit_sparks.particle_flag_align_y = true
	_orbit_sparks.scale_amount_min = 0.55
	_orbit_sparks.scale_amount_max = 1.15
	_orbit_sparks.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.3), Vector2(0.3, 1.0), Vector2(1.0, 0.0)
	])
	_orbit_sparks.color_ramp = _make_gradient([
		[0.0, Color(1.0, 0.95, 0.38, 0.96)],
		[0.5, Color(1.0, 0.48, 0.08, 0.88)],
		[1.0, Color(0.84, 0.12, 0.04, 0.0)],
	])
	_orbit_sparks.position.y = 0.22
	_orbit_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_orbit_sparks)

	# Quick radial burst pop on stop() (40 particles; total = 76 <= 120).
	_pop_sparks = CPUParticles3D.new()
	_pop_sparks.name = "ShieldPopBurst"
	_pop_sparks.mesh = EffectCache.get_particle_ember_mesh()
	_pop_sparks.one_shot = true
	_pop_sparks.explosiveness = 0.96
	_pop_sparks.emitting = false
	_pop_sparks.amount = 40
	_pop_sparks.lifetime = 0.24
	_pop_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_pop_sparks.emission_sphere_radius = 0.85
	_pop_sparks.direction = Vector3.UP
	_pop_sparks.spread = 180.0
	_pop_sparks.gravity = Vector3(0.0, -3.0, 0.0)
	_pop_sparks.initial_velocity_min = 4.5
	_pop_sparks.initial_velocity_max = 9.0
	_pop_sparks.particle_flag_align_y = true
	_pop_sparks.scale_amount_min = 0.75
	_pop_sparks.scale_amount_max = 1.55
	_pop_sparks.scale_amount_curve = _make_curve([
		Vector2(0.0, 1.0), Vector2(0.45, 0.9), Vector2(1.0, 0.0)
	])
	_pop_sparks.color_ramp = _make_gradient([
		[0.0, Color(1.0, 0.98, 0.72, 1.0)],
		[0.45, Color(1.0, 0.55, 0.12, 0.95)],
		[1.0, Color(0.20, 0.14, 0.16, 0.0)],
	])
	_pop_sparks.position.y = 1.05
	_pop_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pop_sparks)


func _make_plate_mat(phase: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = EffectCache.TOON_FLAME_PLATE_SHADER
	mat.set_shader_parameter("flicker_speed", 9.5)
	mat.set_shader_parameter("sway_amp", 0.045)
	mat.set_shader_parameter("phase_offset", phase)
	mat.set_shader_parameter("flash_amount", 0.0)
	mat.set_shader_parameter("alpha_mul", 0.88)
	return mat


func _on_play(_duration_val: float, radius_val: float) -> void:
	_popping = false
	_pop_elapsed = 0.0
	_orbit_sparks.emission_ring_radius = radius_val
	_orbit_sparks.emission_ring_inner_radius = radius_val * 0.82
	_orbit_sparks.emitting = true
	_pop_sparks.emitting = false
	_update_visuals(0.0, 1.0)


func _on_fade_begin() -> void:
	_orbit_sparks.emitting = false


func _on_stop() -> void:
	_popping = true
	_pop_elapsed = 0.0
	_orbit_sparks.emitting = false
	_emit_burst(_pop_sparks)


func _update_effect(delta: float, time: float, alpha: float) -> void:
	if _popping:
		_pop_elapsed += delta
	_update_visuals(time, alpha)


func _update_visuals(time: float, alpha: float) -> void:
	var intro := 1.0 - pow(1.0 - clampf(time / 0.16, 0.0, 1.0), 3.0)
	var pop_t := clampf(_pop_elapsed / 0.18, 0.0, 1.0) if _popping else 0.0

	# Expand outward rapidly with bright white-gold flash during stop() pop.
	var pop_expand := 1.0 + sin(pop_t * PI * 0.5) * 0.44 if _popping else 1.0
	var dome_r := _radius * intro * pop_expand
	var pulse := 1.0 + sin(time * 7.5) * 0.03

	_lower_pivot.rotation.y = time * 2.15
	_lower_pivot.scale = Vector3(dome_r * pulse, intro * (1.0 + pop_t * 0.15), dome_r * pulse)

	_upper_pivot.rotation.y = -time * 2.85
	_upper_pivot.scale = Vector3(dome_r * pulse, intro * (1.0 + pop_t * 0.18), dome_r * pulse)

	var flash := sin(pop_t * PI) * 0.92 if _popping else 0.0
	var plate_alpha := (1.0 - pop_t) * alpha * 0.86 if _popping else alpha * 0.86
	for mat in _plate_mats:
		mat.set_shader_parameter("flash_amount", flash)
		mat.set_shader_parameter("alpha_mul", plate_alpha)

	var ring_r := dome_r * 1.06
	_base_ring.scale = Vector3(maxf(ring_r, 0.01), 1.0, maxf(ring_r, 0.01))
	_base_ring_mat.set_shader_parameter("alpha_mul", (1.0 - pop_t) * alpha * 0.88)
