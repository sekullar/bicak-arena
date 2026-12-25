extends AbilityEffect
## Windy sprint-start one-shot: wind burst ring and speed lines streaming behind the runner (+Z).

const STREAK_COUNT := 12

var _ring_main: MeshInstance3D
var _ring_back: MeshInstance3D
var _ring_main_mat: ShaderMaterial
var _ring_back_mat: ShaderMaterial
var _streaks: Array[MeshInstance3D] = []
var _streak_dirs: Array[Vector3] = []
var _streak_speeds: PackedFloat32Array = PackedFloat32Array()
var _particles: CPUParticles3D
var _scale_factor := 1.0


func _get_default_radius() -> float:
	return 1.2


func _get_natural_duration() -> float:
	return 0.44


func _get_fade_duration() -> float:
	return 0.14


func _build_effect(radius_val: float) -> void:
	_scale_factor = clampf(radius_val / 1.2, 0.65, 2.2)

	# Forward-bursting wind ring around torso (perpendicular to travel axis -Z).
	_ring_main_mat = ShaderMaterial.new()
	_ring_main_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_ring_main_mat.set_shader_parameter("main_color", Color(0.20, 0.94, 0.88))
	_ring_main_mat.set_shader_parameter("core_color", Color(0.98, 1.0, 1.0))
	_ring_main_mat.set_shader_parameter("ring_thickness", 0.24)
	_ring_main_mat.set_shader_parameter("ring_radius", 0.78)
	_ring_main_mat.set_shader_parameter("streak_count", 10.0)
	_ring_main_mat.set_shader_parameter("streak_amp", 0.18)
	_ring_main_mat.set_shader_parameter("spin_speed", 6.0)

	_ring_main = MeshInstance3D.new()
	_ring_main.mesh = EffectCache.get_unit_xy_quad()
	_ring_main.material_override = _ring_main_mat
	_ring_main.position = Vector3(0.0, 0.95, 0.15)
	_ring_main.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring_main)

	_ring_back_mat = ShaderMaterial.new()
	_ring_back_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_ring_back_mat.set_shader_parameter("main_color", Color(0.75, 1.0, 0.98))
	_ring_back_mat.set_shader_parameter("core_color", Color(1.0, 1.0, 1.0))
	_ring_back_mat.set_shader_parameter("ring_thickness", 0.16)
	_ring_back_mat.set_shader_parameter("ring_radius", 0.82)
	_ring_back_mat.set_shader_parameter("streak_count", 8.0)
	_ring_back_mat.set_shader_parameter("streak_amp", 0.22)
	_ring_back_mat.set_shader_parameter("spin_speed", -5.0)

	_ring_back = MeshInstance3D.new()
	_ring_back.mesh = EffectCache.get_unit_xy_quad()
	_ring_back.material_override = _ring_back_mat
	_ring_back.position = Vector3(0.0, 0.95, 0.65)
	_ring_back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring_back)

	# Stylized 3D cartoon speed-line blades streaming behind the runner (+Z).
	var streak_mesh := EffectCache.get_streak_mesh()
	var streak_mat := EffectCache.get_wind_streak_material()
	_streaks.clear()
	_streak_dirs.clear()
	_streak_speeds.resize(STREAK_COUNT)
	for i in STREAK_COUNT:
		var a := TAU * float(i) / float(STREAK_COUNT) + 0.18
		var r := 0.42 + float(i % 3) * 0.20
		var ox := cos(a) * r
		var oy := 0.96 + sin(a) * r * 0.82
		var oz := 0.05 + float(i % 4) * 0.22
		var mi := MeshInstance3D.new()
		mi.mesh = streak_mesh
		mi.material_override = streak_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_streaks.append(mi)
		_streak_dirs.append(Vector3(ox, oy, oz))
		_streak_speeds[i] = 4.6 + float(i % 4) * 1.4

	# Back-blasting wind sparks & dust puffs (48 particles).
	_particles = CPUParticles3D.new()
	_particles.name = "DashWindParticles"
	_particles.mesh = EffectCache.get_particle_streak_mesh()
	_particles.one_shot = true
	_particles.explosiveness = 0.88
	_particles.amount = 48
	_particles.lifetime = 0.42
	_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_particles.emission_ring_radius = 0.72
	_particles.emission_ring_inner_radius = 0.28
	_particles.emission_ring_height = 0.3
	_particles.emission_ring_axis = Vector3.BACK
	_particles.direction = Vector3.BACK
	_particles.spread = 20.0
	_particles.gravity = Vector3(0.0, 0.6, 0.0)
	_particles.initial_velocity_min = 4.5
	_particles.initial_velocity_max = 9.5
	_particles.damping_min = 5.0
	_particles.damping_max = 8.0
	_particles.particle_flag_align_y = true
	_particles.scale_amount_min = 0.65
	_particles.scale_amount_max = 1.45
	_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.4), Vector2(0.2, 1.0), Vector2(1.0, 0.0)
	])
	_particles.color_ramp = _make_gradient([
		[0.0, Color(0.95, 1.0, 1.0, 0.95)],
		[0.35, Color(0.20, 0.94, 0.88, 0.90)],
		[1.0, Color(0.16, 0.72, 0.84, 0.0)],
	])
	_particles.position = Vector3(0.0, 0.92, 0.25)
	_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_particles)


func _on_play(_duration_val: float, radius_val: float) -> void:
	_scale_factor = clampf(radius_val / 1.2, 0.65, 2.2)
	_emit_burst(_particles)
	_update_visuals(0.0, 1.0)


func _on_fade_begin() -> void:
	_particles.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_update_visuals(time, alpha)


func _update_visuals(time: float, alpha: float) -> void:
	var t := clampf(time / maxf(_duration, 0.01), 0.0, 1.0)
	var ease_out := 1.0 - pow(1.0 - t, 2.5)
	var fade := clampf((1.0 - t) * 1.45, 0.0, 1.0) * alpha

	var main_r := lerpf(0.35, 1.45, ease_out) * _scale_factor
	_ring_main.scale = Vector3(main_r, main_r, 1.0)
	_ring_main.position.z = lerpf(0.08, 1.05, ease_out) * _scale_factor
	_ring_main_mat.set_shader_parameter("alpha_mul", fade)

	var back_r := lerpf(0.22, 1.15, ease_out) * _scale_factor
	_ring_back.scale = Vector3(back_r, back_r, 1.0)
	_ring_back.position.z = lerpf(0.45, 2.05, ease_out) * _scale_factor
	_ring_back_mat.set_shader_parameter("alpha_mul", fade * 0.85)

	for i in STREAK_COUNT:
		var mi := _streaks[i]
		var base := _streak_dirs[i]
		var speed := _streak_speeds[i]
		var z_travel := (base.z + time * speed * 0.75) * _scale_factor
		mi.position = Vector3(base.x * _scale_factor, base.y, z_travel)
		var len_s := lerpf(0.65, 1.35, sin(t * PI)) * (0.78 + float(i % 3) * 0.22) * _scale_factor * maxf(fade, 0.01)
		var thick_s := lerpf(0.95, 0.22, t) * _scale_factor * maxf(fade, 0.01)
		mi.scale = Vector3(thick_s, thick_s, len_s)
		mi.visible = fade > 0.02
