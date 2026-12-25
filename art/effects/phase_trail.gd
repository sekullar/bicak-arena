extends AbilityEffect
## Morvi phase trail: the body becomes streaming dark violet shadow, feathers are left behind in the world.
## Attach to the body (ground level root). The shadow keeps a glowing rim, eyes and a floor ring so the position stays readable.

const DEFAULT_RADIUS := 1.0
const FEATHER_TAIL := 1.15

var _shell_pivot: Node3D
var _shell: MeshInstance3D
var _shell_mat: ShaderMaterial
var _eyes: Array[MeshInstance3D] = []
var _trail_pivot: Node3D
var _streamers: Array[MeshInstance3D] = []
var _streamer_mats: Array[ShaderMaterial] = []
var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial
var _black: CPUParticles3D
var _violet: CPUParticles3D
var _wisps: CPUParticles3D
var _last_pos := Vector3.ZERO
var _vel := Vector3.ZERO
var _trail_yaw := 0.0
var _have_last := false
var _orphaned := false


func _get_default_radius() -> float:
	return DEFAULT_RADIUS


func _get_natural_duration() -> float:
	return 1.0


func _get_fade_duration() -> float:
	return 0.22


func _build_effect(_radius_val: float) -> void:
	# Body-shaped shadow shell (thin so enemies still read a silhouette and glow).
	var shell_mesh := EffectCache.mesh("morvi_phase_shell", func() -> Mesh:
		return EffectCache.build_funnel_mesh(PackedVector2Array([
			Vector2(0.24, 0.02),
			Vector2(0.36, 0.30),
			Vector2(0.38, 0.80),
			Vector2(0.44, 1.22),
			Vector2(0.36, 1.50),
			Vector2(0.27, 1.72),
			Vector2(0.14, 1.98),
		]), 20)
	)
	_shell_mat = EffectCache.make_morvi_stream_material()
	_shell_mat.set_shader_parameter("body_color", Color(0.08, 0.02, 0.16))
	_shell_mat.set_shader_parameter("glow_color", Color(0.74, 0.30, 1.0))
	_shell_mat.set_shader_parameter("strands", 7.0)
	_shell_mat.set_shader_parameter("flow_speed", 2.4)
	_shell_mat.set_shader_parameter("opacity", 0.80)
	_shell_mat.set_shader_parameter("rim_power", 1.6)
	_shell_mat.set_shader_parameter("rim_gain", 1.1)
	_shell_mat.set_shader_parameter("bottom_fade", 0.04)
	_shell_mat.set_shader_parameter("top_fade", 0.22)
	_shell_mat.set_shader_parameter("cam_fade_near", 0.9)
	_shell_mat.set_shader_parameter("cam_fade_far", 2.2)
	_shell_mat.set_shader_parameter("cam_fade_min", 0.06)

	_shell_pivot = Node3D.new()
	_shell_pivot.name = "ShellPivot"
	add_child(_shell_pivot)
	_shell = MeshInstance3D.new()
	_shell.name = "ShadowBody"
	_shell.mesh = shell_mesh
	_shell.material_override = _shell_mat
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shell_pivot.add_child(_shell)

	# Two glowing eyes keep the facing direction readable (-Z).
	var eye_mesh := EffectCache.mesh("morvi_eye_slit", func() -> Mesh:
		var m := SphereMesh.new()
		m.radius = 0.5
		m.height = 1.0
		m.radial_segments = 8
		m.rings = 4
		return m
	)
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		eye.name = "Eye"
		eye.mesh = eye_mesh
		eye.material_override = EffectCache.get_morvi_eye_material()
		eye.position = Vector3(side * 0.11, 1.62, -0.26)
		eye.scale = Vector3(0.09, 0.05, 0.05)
		eye.rotation.z = side * 0.35
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shell_pivot.add_child(eye)
		_eyes.append(eye)

	# Flowing shadow streamers that always point away from the direction of travel.
	_trail_pivot = Node3D.new()
	_trail_pivot.name = "TrailPivot"
	add_child(_trail_pivot)
	var streamer_mesh := EffectCache.get_morvi_streamer_mesh()
	var specs: Array = [
		# height, base width, length, roll (rad), pitch up (rad), x offset
		[0.55, 0.60, 2.2, 0.0, 0.10, -0.10],
		[1.00, 0.55, 2.8, 1.5708, 0.16, 0.12],
		[1.35, 0.50, 2.4, 0.6, 0.22, -0.14],
		[1.65, 0.42, 2.0, -0.9, 0.30, 0.10],
		[0.85, 0.38, 1.8, 2.3, 0.08, 0.0],
	]
	for spec in specs:
		var sm := EffectCache.make_morvi_stream_material()
		sm.set_shader_parameter("body_color", Color(0.10, 0.03, 0.20))
		sm.set_shader_parameter("glow_color", Color(0.86, 0.36, 1.0))
		sm.set_shader_parameter("strands", 3.0)
		sm.set_shader_parameter("flow_speed", 3.0)
		sm.set_shader_parameter("flow_dir", -1.0)
		sm.set_shader_parameter("opacity", 0.78)
		sm.set_shader_parameter("rim_gain", 0.0)
		sm.set_shader_parameter("bottom_fade", 0.02)
		sm.set_shader_parameter("top_fade", 0.65)
		sm.set_shader_parameter("side_fade", 0.18)
		sm.set_shader_parameter("cam_fade_near", 0.8)
		sm.set_shader_parameter("cam_fade_far", 2.0)
		var mi := MeshInstance3D.new()
		mi.name = "Streamer"
		mi.mesh = streamer_mesh
		mi.material_override = sm
		mi.position = Vector3(float(spec[5]), float(spec[0]), 0.25)
		mi.rotation = Vector3(-float(spec[4]), 0.0, float(spec[3]))
		mi.scale = Vector3(float(spec[1]), 1.0, float(spec[2]))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_trail_pivot.add_child(mi)
		_streamers.append(mi)
		_streamer_mats.append(sm)

	# Floor ring marks where the fighter is.
	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_ring_mat.set_shader_parameter("main_color", Color(0.58, 0.20, 0.98))
	_ring_mat.set_shader_parameter("core_color", Color(0.98, 0.62, 1.0))
	_ring_mat.set_shader_parameter("ring_thickness", 0.10)
	_ring_mat.set_shader_parameter("ring_radius", 0.82)
	_ring_mat.set_shader_parameter("streak_count", 12.0)
	_ring_mat.set_shader_parameter("streak_amp", 0.2)
	_ring_mat.set_shader_parameter("spin_speed", 5.0)
	_ring = MeshInstance3D.new()
	_ring.name = "FloorRing"
	_ring.mesh = EffectCache.get_unit_floor_quad()
	_ring.material_override = _ring_mat
	_ring.position.y = 0.04
	_ring.scale = Vector3(0.8, 1.0, 0.8)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)

	# Particles stay in the world so feathers are left behind: 26 + 22 + 24 = 72.
	_black = _make_feathers("TrailFeathersBlack", 26, [
		[0.0, Color(0.42, 0.20, 0.60, 1.0)],
		[0.7, Color(0.30, 0.14, 0.44, 1.0)],
		[1.0, Color(0.16, 0.07, 0.26, 0.0)],
	])
	_violet = _make_feathers("TrailFeathersViolet", 22, [
		[0.0, Color(1.0, 0.55, 1.0, 1.0)],
		[0.7, Color(0.76, 0.30, 1.0, 1.0)],
		[1.0, Color(0.46, 0.16, 0.86, 0.0)],
	])

	_wisps = CPUParticles3D.new()
	_wisps.name = "ShadowWisps"
	_wisps.mesh = EffectCache.get_particle_puff_mesh()
	_wisps.amount = 24
	_wisps.lifetime = 0.55
	_wisps.local_coords = false
	_wisps.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_wisps.emission_box_extents = Vector3(0.28, 0.8, 0.28)
	_wisps.direction = Vector3.UP
	_wisps.spread = 60.0
	_wisps.gravity = Vector3(0.0, 0.5, 0.0)
	_wisps.initial_velocity_min = 0.2
	_wisps.initial_velocity_max = 0.8
	_wisps.scale_amount_min = 0.5
	_wisps.scale_amount_max = 0.9
	_wisps.scale_amount_curve = _make_curve([Vector2(0.0, 0.3), Vector2(0.3, 1.0), Vector2(1.0, 0.0)])
	_wisps.color_ramp = _make_gradient([
		[0.0, Color(0.36, 0.14, 0.56, 0.8)],
		[0.5, Color(0.16, 0.06, 0.28, 0.65)],
		[1.0, Color(0.06, 0.02, 0.12, 0.0)],
	])
	_wisps.position.y = 0.95
	_wisps.emitting = false
	_wisps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wisps)


func _make_feathers(node_name: String, count: int, ramp: Array) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = node_name
	p.mesh = EffectCache.get_morvi_feather_mesh()
	p.amount = count
	p.lifetime = FEATHER_TAIL
	p.lifetime_randomness = 0.25
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.3, 0.8, 0.3)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.gravity = Vector3(0.0, -1.5, 0.0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.1
	p.damping_min = 0.6
	p.damping_max = 1.4
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.particle_flag_align_y = true
	p.particle_flag_rotate_y = true
	p.scale_amount_min = 0.75
	p.scale_amount_max = 1.3
	p.scale_amount_curve = _make_curve([Vector2(0.0, 0.3), Vector2(0.12, 1.0), Vector2(0.75, 1.0), Vector2(1.0, 0.0)])
	p.color_ramp = _make_gradient(ramp)
	p.position.y = 0.95
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_have_last = false
	_vel = Vector3.ZERO
	_trail_yaw = global_rotation.y
	_orphaned = false
	for p in [_black, _violet, _wisps]:
		(p as CPUParticles3D).emitting = true
	_update_visuals(0.0, 0.0, 1.0)


func _on_fade_begin() -> void:
	for p in [_black, _violet, _wisps]:
		(p as CPUParticles3D).emitting = false
	_orphan_particles()


## Feathers that are already in the air keep falling in the world after the effect ends.
func _orphan_particles() -> void:
	if _orphaned or not is_inside_tree():
		return
	_orphaned = true
	var host := get_tree().current_scene
	if host == null:
		host = get_tree().root
	for p in [_black, _violet, _wisps]:
		var ps := p as CPUParticles3D
		var xf := ps.global_transform
		remove_child(ps)
		host.add_child(ps)
		ps.global_transform = xf
		ps.emitting = false
		get_tree().create_timer(FEATHER_TAIL * 1.3 + 0.2).timeout.connect(ps.queue_free)


func _update_effect(delta: float, time: float, alpha: float) -> void:
	_update_visuals(delta, time, alpha)


func _update_visuals(delta: float, time: float, alpha: float) -> void:
	if _shell == null or not is_instance_valid(_shell):
		return
	# Motion estimate from the world position (the effect is attached to a moving body).
	var gp := global_position
	if _have_last and delta > 0.0:
		var v := (gp - _last_pos) / delta
		v.y = 0.0
		_vel = _vel.lerp(v, 1.0 - exp(-9.0 * delta))
	_last_pos = gp
	_have_last = true
	var speed := _vel.length()
	var idle_yaw := global_rotation.y
	var target_yaw := idle_yaw
	if speed > 0.5:
		var back := -_vel.normalized()
		target_yaw = atan2(back.x, back.z)
	_trail_yaw = lerp_angle(_trail_yaw, target_yaw, 1.0 - exp(-10.0 * delta)) if delta > 0.0 else target_yaw
	var yaw_basis := Basis(Vector3.UP, _trail_yaw)
	var lean := clampf(speed * 0.05, 0.0, 0.5)
	_trail_pivot.global_basis = yaw_basis
	_shell_pivot.global_basis = yaw_basis * Basis(Vector3.RIGHT, lean) * Basis(Vector3.UP, -_trail_yaw + idle_yaw)

	var intro := 1.0 - pow(1.0 - clampf(time / 0.12, 0.0, 1.0), 3.0)
	var env := intro * alpha
	var flicker := 0.5 + 0.5 * sin(time * 17.0)

	# Shell wobbles slightly and thins/stretches while moving fast.
	var xz := lerpf(0.55, 1.0, intro) * (1.0 - clampf(speed * 0.012, 0.0, 0.18))
	_shell.scale = Vector3(xz, lerpf(0.85, 1.0, intro) * (1.0 + clampf(speed * 0.01, 0.0, 0.12)), xz)
	_shell_mat.set_shader_parameter("alpha_mul", clampf(env, 0.0, 1.0))
	_shell.visible = env > 0.02

	for eye in _eyes:
		eye.scale = Vector3(0.09, 0.05 + 0.012 * flicker, 0.05) * clampf(env * 1.2, 0.01, 1.0)
		eye.visible = env > 0.05

	# Streamers: stretch with speed, vanish with the envelope.
	var stretch := 1.0 + clampf(speed * 0.06, 0.0, 1.4)
	for i in _streamers.size():
		var mi := _streamers[i]
		var base_len := [2.2, 2.8, 2.4, 2.0, 1.8][i] as float
		var base_w := [0.60, 0.55, 0.50, 0.42, 0.38][i] as float
		var sway := sin(time * 5.0 + float(i) * 1.7) * 0.12
		mi.scale = Vector3(base_w, 1.0, base_len * stretch * maxf(intro, 0.05))
		mi.rotation.y = sway
		_streamer_mats[i].set_shader_parameter("alpha_mul", clampf(env, 0.0, 1.0))
		mi.visible = env > 0.02

	var rr := 0.9 + 0.08 * sin(time * 8.0)
	_ring.scale = Vector3(rr * intro, 1.0, rr * intro)
	_ring_mat.set_shader_parameter("alpha_mul", clampf(env * 0.9, 0.0, 1.0))
	_ring.visible = env > 0.02
