extends AbilityEffect
## Fismo beam charge at the hands (root = ball center): growing fire ball drawing in sparks for `duration`.

const STREAK_COUNT := 10

var _core_ball: MeshInstance3D
var _outer_shell: MeshInstance3D
var _outer_mat: ShaderMaterial
var _halo_ring: MeshInstance3D
var _halo_mat: ShaderMaterial
var _streaks: Array[MeshInstance3D] = []
var _streak_dirs: Array[Vector3] = []
var _streak_phases: PackedFloat32Array = PackedFloat32Array()
var _inward_sparks: CPUParticles3D


func _get_default_radius() -> float:
	return 0.45


func _get_natural_duration() -> float:
	return 1.2


func _get_fade_duration() -> float:
	return 0.14


func _build_effect(radius_val: float) -> void:
	# Bright glowing white-yellow core fireball centered right at origin (hands).
	var ball_mesh := EffectCache.mesh("fismo_charge_sphere", func() -> Mesh:
		return ToonSculpt.sculpted_lathe([
			[0.02, 0.02, -1.0, 0.0, 0.96],
			[0.62, 0.62, -0.78, 0.0, 1.02],
			[0.96, 0.96, -0.28, 0.0, 1.08],
			[1.0, 1.0, 0.0, 0.0, 1.12],
			[0.96, 0.96, 0.28, 0.0, 1.08],
			[0.62, 0.62, 0.78, 0.0, 1.02],
			[0.02, 0.02, 1.0, 0.0, 0.96],
		], 14, true, true, 0.04, 4.0, 0.0, 0.95)
	)
	_core_ball = MeshInstance3D.new()
	_core_ball.name = "ChargeCoreBall"
	_core_ball.mesh = ball_mesh
	_core_ball.material_override = EffectCache.get_beam_ball_material()
	_core_ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core_ball)

	# Swirling cel-shaded orange-red flame shell orbiting closely around the growing ball.
	var shell_mesh := EffectCache.mesh("fismo_charge_swirl_shell", func() -> Mesh:
		return EffectCache.build_funnel_mesh(PackedVector2Array([
			Vector2(0.28, -0.96),
			Vector2(0.84, -0.58),
			Vector2(1.06, 0.0),
			Vector2(0.84, 0.58),
			Vector2(0.28, 0.96),
		]), 22)
	)
	_outer_mat = ShaderMaterial.new()
	_outer_mat.shader = EffectCache.WIND_SWIRL_SHADER
	_outer_mat.set_shader_parameter("bottom_color", Color(1.0, 0.52, 0.06))
	_outer_mat.set_shader_parameter("mid_color", Color(0.96, 0.26, 0.04))
	_outer_mat.set_shader_parameter("top_color", Color(0.72, 0.09, 0.04))
	_outer_mat.set_shader_parameter("highlight_color", Color(1.0, 0.94, 0.34))
	_outer_mat.set_shader_parameter("scroll_speed", 4.5)
	_outer_mat.set_shader_parameter("spin_speed", 3.2)
	_outer_mat.set_shader_parameter("swirl_turns", 1.8)
	_outer_mat.set_shader_parameter("band_count", 4.0)
	_outer_mat.set_shader_parameter("band_fill", 0.62)
	_outer_mat.set_shader_parameter("ink_edge", 0.09)
	_outer_mat.set_shader_parameter("wobble_amp", 0.03)
	_outer_mat.set_shader_parameter("opacity", 0.86)

	_outer_shell = MeshInstance3D.new()
	_outer_shell.name = "ChargeFlameShell"
	_outer_shell.mesh = shell_mesh
	_outer_shell.material_override = _outer_mat
	_outer_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_outer_shell)

	# Pulsing anime charging energy ring perpendicular to -Z.
	_halo_mat = ShaderMaterial.new()
	_halo_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_halo_mat.set_shader_parameter("main_color", Color(1.0, 0.52, 0.08))
	_halo_mat.set_shader_parameter("core_color", Color(1.0, 0.96, 0.56))
	_halo_mat.set_shader_parameter("ring_thickness", 0.20)
	_halo_mat.set_shader_parameter("ring_radius", 0.78)
	_halo_mat.set_shader_parameter("streak_count", 10.0)
	_halo_mat.set_shader_parameter("streak_amp", 0.24)
	_halo_mat.set_shader_parameter("spin_speed", 8.0)

	_halo_ring = MeshInstance3D.new()
	_halo_ring.name = "ChargeRing"
	_halo_ring.mesh = EffectCache.get_unit_xy_quad()
	_halo_ring.material_override = _halo_mat
	_halo_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_halo_ring)

	# 10 sharp energy streak needles zipping INWARD into the hands from all directions.
	var streak_mesh := EffectCache.get_streak_mesh()
	var streak_mat := EffectCache.get_fire_streak_material()
	_streaks.clear()
	_streak_dirs.clear()
	_streak_phases.resize(STREAK_COUNT)
	for i in STREAK_COUNT:
		var mi := MeshInstance3D.new()
		mi.mesh = streak_mesh
		mi.material_override = streak_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_streaks.append(mi)

		# Fibonacci-like 3D spherical directions around the hands.
		var y := 1.0 - (float(i) + 0.5) * (2.0 / float(STREAK_COUNT))
		var r_xy := sqrt(maxf(1.0 - y * y, 0.0))
		var theta := float(i) * 2.399963
		_streak_dirs.append(Vector3(cos(theta) * r_xy, y, sin(theta) * r_xy).normalized())
		_streak_phases[i] = float(i) / float(STREAK_COUNT)

	# Inward-drawing molten sparks pulled straight into the charging center (72 particles <= 120).
	_inward_sparks = CPUParticles3D.new()
	_inward_sparks.name = "ChargeInwardSparks"
	_inward_sparks.mesh = EffectCache.get_particle_ember_mesh()
	_inward_sparks.amount = 72
	_inward_sparks.lifetime = 0.48
	_inward_sparks.preprocess = 0.16
	_inward_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	_inward_sparks.emission_sphere_radius = maxf(radius_val * 3.1, 1.0)
	_inward_sparks.direction = Vector3.UP
	_inward_sparks.spread = 180.0
	_inward_sparks.gravity = Vector3.ZERO
	_inward_sparks.initial_velocity_min = 0.1
	_inward_sparks.initial_velocity_max = 0.35
	_inward_sparks.radial_accel_min = -18.0
	_inward_sparks.radial_accel_max = -11.0
	_inward_sparks.particle_flag_align_y = true
	_inward_sparks.scale_amount_min = 0.45
	_inward_sparks.scale_amount_max = 1.05
	_inward_sparks.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.25), Vector2(0.35, 1.0), Vector2(0.85, 0.65), Vector2(1.0, 0.0)
	])
	_inward_sparks.color_ramp = _make_gradient([
		[0.0, Color(1.0, 0.38, 0.06, 0.0)],
		[0.25, Color(1.0, 0.54, 0.08, 0.92)],
		[0.75, Color(1.0, 0.94, 0.38, 1.0)],
		[1.0, Color(1.0, 1.0, 0.92, 0.0)],
	])
	_inward_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_inward_sparks)


func _on_play(_duration_val: float, radius_val: float) -> void:
	var spawn_r := maxf(radius_val * 3.1, 0.95)
	_inward_sparks.emission_sphere_radius = spawn_r
	_inward_sparks.radial_accel_min = -spawn_r * 13.5
	_inward_sparks.radial_accel_max = -spawn_r * 8.5
	_inward_sparks.emitting = true
	_update_visuals(0.0, 1.0)


func _on_fade_begin() -> void:
	_inward_sparks.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_update_visuals(time, alpha)


func _update_visuals(time: float, alpha: float) -> void:
	var t := clampf(time / maxf(_duration, 0.01), 0.0, 1.0)
	# Ball grows smoothly from 0.16*radius to full `radius` with energetic anime charge pulsing.
	var grow := lerpf(0.16, 1.0, pow(t, 0.78))
	var pulse := 1.0 + sin(time * (14.0 + t * 18.0)) * (0.06 + t * 0.05)
	var cur_r := _radius * grow * pulse * alpha

	_core_ball.scale = Vector3.ONE * maxf(cur_r * 0.76, 0.005)
	_core_ball.rotation = Vector3(time * 3.2, time * 5.0, time * 2.1)
	_core_ball.visible = cur_r > 0.01

	_outer_shell.scale = Vector3.ONE * maxf(cur_r * 1.02, 0.005)
	_outer_shell.rotation = Vector3(sin(time * 3.0) * 0.35, -time * 6.5, cos(time * 2.5) * 0.35)
	_outer_mat.set_shader_parameter("alpha_mul", clampf(alpha * (0.65 + 0.35 * t), 0.0, 1.0))

	# Contracting charge halo pulses repeatedly inward toward the growing fireball.
	var ring_cycle := fposmod(time * (1.8 + t * 1.4), 1.0)
	var halo_r := lerpf(_radius * 2.5, maxf(cur_r * 0.9, 0.08), ring_cycle)
	_halo_ring.scale = Vector3(halo_r, halo_r, 1.0)
	_halo_mat.set_shader_parameter("alpha_mul", sin(ring_cycle * PI) * 0.85 * alpha)

	# 10 converging flame needles zip inward straight into the fireball center.
	for i in STREAK_COUNT:
		var phase := fposmod(time * 2.4 + _streak_phases[i], 1.0)
		var dir := _streak_dirs[i]
		var dist := lerpf(_radius * 3.2, cur_r * 0.45, pow(phase, 1.35))
		var mi := _streaks[i]
		mi.position = dir * dist
		# Point streak mesh (+Z) straight along `dir` (so needle aims radially into center).
		var up_ref := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
		var b := Basis.looking_at(-dir, up_ref)
		var s_env := sin(phase * PI) * alpha
		var len_s := lerpf(0.55, 1.25, t) * _radius * maxf(s_env, 0.01) * 1.6
		var w_s := maxf(_radius * 0.95 * s_env, 0.005)
		mi.basis = b.scaled(Vector3(w_s, w_s, len_s))
		mi.visible = s_env > 0.03
