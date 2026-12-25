extends AbilityEffect
## Morvi crow cross: two violet dagger cuts form a glowing X facing -Z, then fly apart. One-shot, 0.5 s.

const DEFAULT_RADIUS := 0.9
const CUT_ANGLE := 0.72

var _scale_factor := 1.0
var _cuts: Array[MeshInstance3D] = []
var _cut_mats: Array[ShaderMaterial] = []
var _star: Array[MeshInstance3D] = []
var _core: MeshInstance3D
var _feathers: Array[MeshInstance3D] = []
var _f_dir: Array[Vector3] = []
var _f_axis: Array[Vector3] = []
var _shards: CPUParticles3D
var _plumes: CPUParticles3D


func _get_default_radius() -> float:
	return DEFAULT_RADIUS


func _get_natural_duration() -> float:
	return 0.5


func _get_fade_duration() -> float:
	return 0.12


func _build_effect(radius_val: float) -> void:
	_scale_factor = clampf(radius_val / DEFAULT_RADIUS, 0.4, 2.5)

	var cut_mesh := EffectCache.get_curved_crescent_quad()
	for i in 2:
		var sm := EffectCache.make_morvi_slash_material()
		sm.set_shader_parameter("main_color", Color(0.50, 0.14, 0.94) if i == 0 else Color(0.62, 0.20, 0.96))
		sm.set_shader_parameter("edge_color", Color(0.96, 0.34, 1.0))
		sm.set_shader_parameter("core_color", Color(1.0, 0.94, 1.0))
		sm.set_shader_parameter("arch", 0.5)
		sm.set_shader_parameter("thickness", 0.36)
		sm.set_shader_parameter("cam_fade_near", 0.3)
		sm.set_shader_parameter("cam_fade_far", 1.1)
		sm.set_shader_parameter("sweep", 0.0)
		sm.set_shader_parameter("alpha_mul", 0.0)
		var mi := MeshInstance3D.new()
		mi.name = "Cut%d" % i
		mi.mesh = cut_mesh
		mi.material_override = sm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_cuts.append(mi)
		_cut_mats.append(sm)

	# Four-point star where the cuts cross, plus a small hot core.
	var star_mesh := EffectCache.get_ember_mesh()
	for i in 2:
		var st := MeshInstance3D.new()
		st.name = "Star%d" % i
		st.mesh = star_mesh
		st.material_override = EffectCache.get_morvi_eye_material()
		st.rotation.z = float(i) * PI * 0.5
		st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(st)
		_star.append(st)
	_core = MeshInstance3D.new()
	_core.name = "Core"
	_core.mesh = EffectCache.mesh("morvi_flash_sphere", func() -> Mesh:
		var m := SphereMesh.new()
		m.radius = 0.5
		m.height = 1.0
		m.radial_segments = 12
		m.rings = 6
		return m
	)
	_core.material_override = EffectCache.get_morvi_eye_material()
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core)

	# Solid feathers thrown out in the cut plane.
	var feather_mesh := EffectCache.get_morvi_blade_feather_mesh()
	for i in 6:
		var f := MeshInstance3D.new()
		f.name = "Feather%d" % i
		f.mesh = feather_mesh
		f.material_override = EffectCache.get_morvi_purple_material() if i % 2 == 0 else EffectCache.get_morvi_plum_material()
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(f)
		_feathers.append(f)
		var a := float(i) / 6.0 * TAU + 0.5
		_f_dir.append(Vector3(cos(a), sin(a) * 0.8, -0.5 - 0.3 * fposmod(float(i) * 0.7, 1.0)).normalized())
		_f_axis.append(Vector3(sin(a * 1.7), cos(a * 0.9), 0.6).normalized())

	# Hot violet shards (20) and dark plumes (18): 38 particles.
	_shards = CPUParticles3D.new()
	_shards.name = "Shards"
	_shards.mesh = EffectCache.get_particle_streak_mesh()
	_shards.one_shot = true
	_shards.explosiveness = 0.95
	_shards.amount = 20
	_shards.lifetime = 0.42
	_shards.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_shards.emission_sphere_radius = 0.12
	_shards.direction = Vector3(0.0, 0.0, -1.0)
	_shards.spread = 75.0
	_shards.gravity = Vector3.ZERO
	_shards.initial_velocity_min = 3.0
	_shards.initial_velocity_max = 7.0
	_shards.damping_min = 4.0
	_shards.damping_max = 7.0
	_shards.particle_flag_align_y = true
	_shards.scale_amount_min = 0.7
	_shards.scale_amount_max = 1.4
	_shards.scale_amount_curve = _make_curve([Vector2(0.0, 0.8), Vector2(0.3, 1.0), Vector2(1.0, 0.0)])
	_shards.color_ramp = _make_gradient([
		[0.0, Color(1.0, 0.92, 1.0, 1.0)],
		[0.4, Color(0.86, 0.38, 1.0, 0.92)],
		[1.0, Color(0.44, 0.14, 0.84, 0.0)],
	])
	_shards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shards)

	_plumes = CPUParticles3D.new()
	_plumes.name = "Plumes"
	_plumes.mesh = EffectCache.get_morvi_feather_mesh()
	_plumes.one_shot = true
	_plumes.explosiveness = 0.92
	_plumes.amount = 18
	_plumes.lifetime = 0.55
	_plumes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_plumes.emission_sphere_radius = 0.15
	_plumes.direction = Vector3(0.0, 0.0, -1.0)
	_plumes.spread = 110.0
	_plumes.gravity = Vector3(0.0, -2.5, 0.0)
	_plumes.initial_velocity_min = 1.6
	_plumes.initial_velocity_max = 4.0
	_plumes.damping_min = 1.6
	_plumes.damping_max = 2.6
	_plumes.angle_min = 0.0
	_plumes.angle_max = 360.0
	_plumes.angular_velocity_min = -540.0
	_plumes.angular_velocity_max = 540.0
	_plumes.particle_flag_align_y = true
	_plumes.particle_flag_rotate_y = true
	_plumes.scale_amount_min = 0.5
	_plumes.scale_amount_max = 0.9
	_plumes.scale_amount_curve = _make_curve([Vector2(0.0, 0.3), Vector2(0.12, 1.0), Vector2(0.7, 1.0), Vector2(1.0, 0.0)])
	_plumes.color_ramp = _make_gradient([
		[0.0, Color(0.9, 0.5, 1.0, 1.0)],
		[0.6, Color(0.46, 0.2, 0.7, 1.0)],
		[1.0, Color(0.22, 0.09, 0.34, 0.0)],
	])
	_plumes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_plumes)


func _on_play(_duration_val: float, radius_val: float) -> void:
	_scale_factor = clampf(radius_val / DEFAULT_RADIUS, 0.4, 2.5)
	_shards.initial_velocity_min = 3.0 * _scale_factor
	_shards.initial_velocity_max = 7.0 * _scale_factor
	_emit_burst(_shards)
	_emit_burst(_plumes)
	_update_visuals(0.0, 1.0)


func _on_fade_begin() -> void:
	_shards.emitting = false
	_plumes.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_update_visuals(time, alpha)


func _update_visuals(time: float, alpha: float) -> void:
	var s := _scale_factor
	var apart := clampf((time - 0.26) / 0.24, 0.0, 1.0)
	var apart_e := apart * apart
	# Fade out while flying apart so the cuts are gone at 0.5 s.
	var env := (1.0 - smoothstep(0.62, 1.0, apart)) * alpha

	for i in 2:
		var mi := _cuts[i]
		var mat := _cut_mats[i]
		var start := 0.0 if i == 0 else 0.05
		var draw := 1.0 - pow(1.0 - clampf((time - start) / 0.13, 0.0, 1.0), 2.4)
		mat.set_shader_parameter("sweep", lerpf(-0.1, 1.4, draw))
		mat.set_shader_parameter("tail", clampf(apart * 0.9, 0.0, 1.3))
		mat.set_shader_parameter("alpha_mul", clampf(env * 1.15, 0.0, 1.0))
		var side := 1.0 if i == 0 else -1.0
		# A rises to the right, B to the left; the arch of each cut faces up.
		var roll := side * CUT_ANGLE
		var len_s := s * 1.12 * lerpf(1.0, 1.35, apart)
		mi.basis = Basis.from_euler(Vector3(0.0, 0.0, roll)) * Basis.from_scale(Vector3(len_s, len_s * 0.9, len_s))
		mi.position = Vector3(side * apart_e * 1.9 * s, apart_e * 0.35 * s, -apart_e * 1.6 * s)
		mi.visible = time >= start and env > 0.02

	# Star and core flash when the cuts meet.
	var flash := sin(clampf((time - 0.10) / 0.22, 0.0, 1.0) * PI)
	for i in 2:
		var st := _star[i]
		st.scale = Vector3(2.4, 4.6 * s, 2.4) * maxf(flash, 0.0) * (1.0 if i == 0 else 0.8)
		st.visible = flash > 0.03
	_core.scale = Vector3.ONE * (0.2 * s) * maxf(flash, 0.0)
	_core.visible = flash > 0.03

	for i in _feathers.size():
		var f := _feathers[i]
		var ft := clampf((time - 0.12) / 0.38, 0.0, 1.0)
		var sz := sin(clampf(ft * 1.15, 0.0, 1.0) * PI) * (0.9 + 0.3 * fposmod(float(i) * 0.53, 1.0)) * s * alpha
		f.position = _f_dir[i] * (1.0 - exp(-ft * 4.0)) * 1.4 * s
		f.basis = Basis(_f_axis[i], ft * 10.0 + float(i)) * Basis.from_scale(Vector3.ONE * maxf(sz, 0.001))
		f.visible = sz > 0.03
