extends AbilityEffect
## Foxi shadow slash one-shot: three crossing violet crescents + shadow fox silhouette rushing along -Z.

const CRESCENT_COUNT := 3

var _crescents: Array[MeshInstance3D] = []
var _crescent_mats: Array[ShaderMaterial] = []
var _crescent_delays := PackedFloat32Array([0.0, 0.05, 0.10])
var _fox_pivot: Node3D
var _fox_body: MeshInstance3D
var _fox_eye_l: MeshInstance3D
var _fox_eye_r: MeshInstance3D
var _slash_sparks: CPUParticles3D
var _shadow_wisps: CPUParticles3D
var _scale_factor := 1.0


func _get_default_radius() -> float:
	return 1.5


func _get_natural_duration() -> float:
	return 0.56


func _get_fade_duration() -> float:
	return 0.14


func _build_effect(radius_val: float) -> void:
	_scale_factor = clampf(radius_val / 1.5, 0.65, 2.2)

	# Three dramatic crossing violet crescent slashes around chest height.
	var quad := EffectCache.get_curved_crescent_quad()
	var orientations: Array[Vector3] = [
		Vector3(12.0, 20.0, 34.0),
		Vector3(-12.0, -24.0, -38.0),
		Vector3(6.0, 8.0, -8.0),
	]
	var offsets: Array[Vector3] = [
		Vector3(-0.10, 1.24, 0.18),
		Vector3(0.10, 1.10, -0.10),
		Vector3(0.0, 1.32, -0.34),
	]

	_crescents.clear()
	_crescent_mats.clear()
	for i in CRESCENT_COUNT:
		var mat := ShaderMaterial.new()
		mat.shader = EffectCache.SHADOW_CRESCENT_SHADER
		mat.set_shader_parameter("main_color", Color(0.72, 0.42, 0.98) if i != 2 else Color(0.86, 0.34, 1.0))
		mat.set_shader_parameter("core_color", Color(1.0, 0.94, 1.0))
		mat.set_shader_parameter("accent_color", Color(1.0, 0.56, 0.16))
		mat.set_shader_parameter("sweep", 0.0)
		mat.set_shader_parameter("alpha_mul", 1.0)

		var mi := MeshInstance3D.new()
		mi.name = "ShadowCrescent%d" % i
		mi.mesh = quad
		mi.material_override = mat
		mi.position = offsets[i]
		mi.rotation_degrees = orientations[i]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_crescents.append(mi)
		_crescent_mats.append(mat)

	# Sculpted shadow-fox silhouette rushing straight through the victim along -Z.
	_fox_pivot = Node3D.new()
	_fox_pivot.name = "ShadowFoxPivot"
	add_child(_fox_pivot)

	_fox_body = MeshInstance3D.new()
	_fox_body.name = "ShadowFoxSilhouette"
	_fox_body.mesh = EffectCache.get_shadow_fox_mesh()
	_fox_body.material_override = EffectCache.get_shadow_fox_material()
	_fox_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fox_pivot.add_child(_fox_body)

	# Glowing fierce orange fox eyes on the leaping shadow fox head.
	var eye_mesh := EffectCache.get_ember_mesh()
	var eye_mat := EffectCache.get_fox_mask_glow_material()
	_fox_eye_l = MeshInstance3D.new()
	_fox_eye_l.mesh = eye_mesh
	_fox_eye_l.material_override = eye_mat
	_fox_eye_l.position = Vector3(-0.095, 0.165, -0.66)
	_fox_eye_l.rotation_degrees = Vector3(85.0, 0.0, 18.0)
	_fox_eye_l.scale = Vector3(0.75, 0.95, 0.75)
	_fox_eye_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fox_pivot.add_child(_fox_eye_l)

	_fox_eye_r = MeshInstance3D.new()
	_fox_eye_r.mesh = eye_mesh
	_fox_eye_r.material_override = eye_mat
	_fox_eye_r.position = Vector3(0.095, 0.165, -0.66)
	_fox_eye_r.rotation_degrees = Vector3(85.0, 0.0, -18.0)
	_fox_eye_r.scale = Vector3(0.75, 0.95, 0.75)
	_fox_eye_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fox_pivot.add_child(_fox_eye_r)

	# Violet slash wisps bursting forward along -Z (42 particles).
	_shadow_wisps = CPUParticles3D.new()
	_shadow_wisps.name = "SlashWisps"
	_shadow_wisps.mesh = EffectCache.get_particle_streak_mesh()
	_shadow_wisps.one_shot = true
	_shadow_wisps.explosiveness = 0.90
	_shadow_wisps.amount = 42
	_shadow_wisps.lifetime = 0.45
	_shadow_wisps.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_shadow_wisps.emission_sphere_radius = 0.42
	_shadow_wisps.direction = Vector3.FORWARD
	_shadow_wisps.spread = 52.0
	_shadow_wisps.gravity = Vector3(0.0, 0.5, 0.0)
	_shadow_wisps.initial_velocity_min = 4.0
	_shadow_wisps.initial_velocity_max = 9.0
	_shadow_wisps.damping_min = 5.5
	_shadow_wisps.damping_max = 8.5
	_shadow_wisps.particle_flag_align_y = true
	_shadow_wisps.scale_amount_min = 0.75
	_shadow_wisps.scale_amount_max = 1.55
	_shadow_wisps.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.5), Vector2(0.22, 1.0), Vector2(1.0, 0.0)
	])
	_shadow_wisps.color_ramp = _make_gradient([
		[0.0, Color(0.98, 0.88, 1.0, 0.96)],
		[0.4, Color(0.72, 0.36, 0.98, 0.90)],
		[1.0, Color(0.26, 0.10, 0.48, 0.0)],
	])
	_shadow_wisps.position = Vector3(0.0, 1.12, 0.0)
	_shadow_wisps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow_wisps)

	# Sharp orange fox-fire hit sparks (32 particles; total = 74 <= 120).
	_slash_sparks = CPUParticles3D.new()
	_slash_sparks.name = "SlashFoxSparks"
	_slash_sparks.mesh = EffectCache.get_particle_ember_mesh()
	_slash_sparks.one_shot = true
	_slash_sparks.explosiveness = 0.94
	_slash_sparks.amount = 32
	_slash_sparks.lifetime = 0.48
	_slash_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_slash_sparks.emission_sphere_radius = 0.35
	_slash_sparks.direction = Vector3.FORWARD
	_slash_sparks.spread = 85.0
	_slash_sparks.gravity = Vector3(0.0, -3.5, 0.0)
	_slash_sparks.initial_velocity_min = 3.2
	_slash_sparks.initial_velocity_max = 7.6
	_slash_sparks.particle_flag_align_y = true
	_slash_sparks.scale_amount_min = 0.65
	_slash_sparks.scale_amount_max = 1.3
	_slash_sparks.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.7), Vector2(0.25, 1.0), Vector2(1.0, 0.0)
	])
	_slash_sparks.color_ramp = _make_gradient([
		[0.0, Color(1.0, 0.92, 0.50, 1.0)],
		[0.45, Color(1.0, 0.52, 0.12, 0.92)],
		[1.0, Color(0.84, 0.24, 0.78, 0.0)],
	])
	_slash_sparks.position = Vector3(0.0, 1.12, 0.0)
	_slash_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_slash_sparks)


func _on_play(_duration_val: float, radius_val: float) -> void:
	_scale_factor = clampf(radius_val / 1.5, 0.65, 2.2)
	_emit_burst(_shadow_wisps)
	_emit_burst(_slash_sparks)
	_update_visuals(0.0, 1.0)


func _on_fade_begin() -> void:
	_shadow_wisps.emitting = false
	_slash_sparks.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_update_visuals(time, alpha)


func _update_visuals(time: float, alpha: float) -> void:
	var t := clampf(time / maxf(_duration, 0.01), 0.0, 1.0)

	# Animate three crossing crescents slicing swiftly across the target.
	for i in CRESCENT_COUNT:
		var local_t := clampf((time - _crescent_delays[i]) / 0.40, 0.0, 1.0)
		var mi := _crescents[i]
		var mat := _crescent_mats[i]
		var sweep := lerpf(0.15, 1.55, 1.0 - pow(1.0 - local_t, 2.0))
		var c_alpha := sin(clampf(local_t, 0.0, 1.0) * PI) * 1.25 * alpha
		var s := lerpf(1.05, 1.55, local_t) * _scale_factor
		mi.scale = Vector3(s * 1.28, s * 1.10, s)
		mat.set_shader_parameter("sweep", sweep)
		mat.set_shader_parameter("alpha_mul", clampf(c_alpha, 0.0, 1.0))
		mi.visible = local_t > 0.0 and local_t < 0.99 and c_alpha > 0.02

	# Shadow fox silhouette lunges explosively from +Z through origin along -Z!
	var fox_t := clampf(time / 0.48, 0.0, 1.0)
	var fox_ease := 1.0 - pow(1.0 - fox_t, 2.0)
	var fox_env := sin(clampf(fox_t, 0.0, 1.0) * PI) * alpha
	var z_pos := lerpf(1.45, -2.55, fox_ease) * _scale_factor
	var y_arc := 1.08 + sin(fox_t * PI) * 0.34
	_fox_pivot.position = Vector3(0.0, y_arc, z_pos)
	var base_s := 1.18 * _scale_factor * maxf(fox_env, 0.01)
	# Subtle motion-stretch along -Z as it streaks through.
	var z_stretch := lerpf(1.0, 1.38, sin(fox_t * PI))
	_fox_pivot.scale = Vector3(base_s, base_s, base_s * z_stretch)
	_fox_pivot.visible = fox_t < 0.99 and fox_env > 0.03
