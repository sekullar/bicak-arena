extends AbilityEffect
## Morvi flurry tunnel: a horizontal cylinder of violet crescent cuts and feathers.
## Root at the start on the ground, axis 1.0 m above it along -Z. Call set_length() before play().

const DEFAULT_RADIUS := 1.8
const AXIS_HEIGHT := 1.0
const MAX_SLASHES := 16
const MAX_LENGTH := 12.0

var _length := 8.0
var _count := MAX_SLASHES
var _scale_factor := 1.0
var _tube: MeshInstance3D
var _tube_mat: ShaderMaterial
var _slashes: Array[MeshInstance3D] = []
var _slash_mats: Array[ShaderMaterial] = []
var _slash_t0: Array[float] = []
var _feathers: Array[MeshInstance3D] = []
var _f_base: Array[Vector3] = []
var _f_dir: Array[Vector3] = []
var _f_axis: Array[Vector3] = []
var _rings: Array[MeshInstance3D] = []
var _sweeper: Node3D
var _black: CPUParticles3D
var _violet: CPUParticles3D


func set_length(meters: float) -> void:
	_length = clampf(meters, 1.0, MAX_LENGTH)
	if _built:
		_layout()


func _get_default_radius() -> float:
	return DEFAULT_RADIUS


func _get_natural_duration() -> float:
	return 0.5


func _get_fade_duration() -> float:
	return 0.4


func _build_effect(radius_val: float) -> void:
	_scale_factor = clampf(radius_val / DEFAULT_RADIUS, 0.4, 2.0)

	# Faint streaming tube so the cylinder volume reads (the tube grows with the cuts).
	_tube_mat = EffectCache.make_morvi_stream_material()
	_tube_mat.set_shader_parameter("body_color", Color(0.12, 0.04, 0.24))
	_tube_mat.set_shader_parameter("glow_color", Color(0.78, 0.32, 1.0))
	_tube_mat.set_shader_parameter("strands", 9.0)
	_tube_mat.set_shader_parameter("flow_speed", 3.0)
	_tube_mat.set_shader_parameter("opacity", 0.30)
	_tube_mat.set_shader_parameter("rim_power", 2.0)
	_tube_mat.set_shader_parameter("rim_gain", 0.9)
	_tube_mat.set_shader_parameter("bottom_fade", 0.02)
	_tube_mat.set_shader_parameter("top_fade", 0.25)
	_tube_mat.set_shader_parameter("cam_fade_near", 0.8)
	_tube_mat.set_shader_parameter("cam_fade_far", 3.2)
	_tube_mat.set_shader_parameter("cam_fade_min", 0.0)
	_tube = MeshInstance3D.new()
	_tube.name = "CutTube"
	_tube.mesh = EffectCache.get_beam_cylinder_mesh()
	_tube.material_override = _tube_mat
	_tube.position.y = AXIS_HEIGHT
	_tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tube)

	# Entry and front rings mark the cylinder ends.
	for i in 2:
		var ring := MeshInstance3D.new()
		ring.name = "Ring%d" % i
		ring.mesh = EffectCache.get_closing_ring_mesh()
		ring.material_override = EffectCache.get_morvi_glow_material()
		ring.rotation.x = PI * 0.5
		ring.position.y = AXIS_HEIGHT
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		_rings.append(ring)

	# Crescent cuts, one after another along the axis.
	var slash_mesh := EffectCache.get_curved_crescent_quad()
	var feather_mesh := EffectCache.get_morvi_blade_feather_mesh()
	for i in MAX_SLASHES:
		var sm := EffectCache.make_morvi_slash_material()
		sm.set_shader_parameter("main_color", Color(0.50, 0.14, 0.92))
		sm.set_shader_parameter("edge_color", Color(0.96, 0.34, 1.0))
		sm.set_shader_parameter("core_color", Color(1.0, 0.92, 1.0))
		sm.set_shader_parameter("cam_fade_near", 1.0)
		sm.set_shader_parameter("cam_fade_far", 3.0)
		sm.set_shader_parameter("sweep", 0.0)
		sm.set_shader_parameter("alpha_mul", 0.0)
		var mi := MeshInstance3D.new()
		mi.name = "Cut%d" % i
		mi.mesh = slash_mesh
		mi.material_override = sm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_slashes.append(mi)
		_slash_mats.append(sm)
		_slash_t0.append(0.0)

		var f := MeshInstance3D.new()
		f.name = "Feather%d" % i
		f.mesh = feather_mesh
		f.material_override = EffectCache.get_morvi_purple_material() if i % 3 == 1 else EffectCache.get_morvi_plum_material()
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(f)
		_feathers.append(f)
		_f_base.append(Vector3.ZERO)
		_f_dir.append(Vector3.ZERO)
		_f_axis.append(Vector3.UP)

	# A ring-shaped emitter sweeps along the tunnel and drops flat feathers: 2 x 44 = 88 particles.
	_sweeper = Node3D.new()
	_sweeper.name = "Sweeper"
	_sweeper.position.y = AXIS_HEIGHT
	add_child(_sweeper)
	_black = _make_feathers("TunnelFeathersBlack", [
		[0.0, Color(0.42, 0.20, 0.60, 1.0)],
		[0.7, Color(0.30, 0.14, 0.44, 1.0)],
		[1.0, Color(0.16, 0.07, 0.26, 0.0)],
	])
	_violet = _make_feathers("TunnelFeathersViolet", [
		[0.0, Color(1.0, 0.55, 1.0, 1.0)],
		[0.7, Color(0.78, 0.32, 1.0, 1.0)],
		[1.0, Color(0.46, 0.16, 0.86, 0.0)],
	])
	_layout()


func _make_feathers(node_name: String, ramp: Array) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = node_name
	p.mesh = EffectCache.get_morvi_feather_mesh()
	p.amount = 44
	p.lifetime = 0.7
	p.lifetime_randomness = 0.25
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3(0.0, 0.0, 1.0)
	p.emission_ring_radius = DEFAULT_RADIUS * 0.95
	p.emission_ring_inner_radius = DEFAULT_RADIUS * 0.35
	p.emission_ring_height = 0.3
	p.direction = Vector3(0.0, 0.0, -1.0)
	p.spread = 70.0
	p.gravity = Vector3(0.0, -2.2, 0.0)
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 3.0
	p.damping_min = 1.0
	p.damping_max = 2.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -540.0
	p.angular_velocity_max = 540.0
	p.particle_flag_align_y = true
	p.particle_flag_rotate_y = true
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.5
	p.scale_amount_curve = _make_curve([Vector2(0.0, 0.3), Vector2(0.12, 1.0), Vector2(0.7, 1.0), Vector2(1.0, 0.0)])
	p.color_ramp = _make_gradient(ramp)
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sweeper.add_child(p)
	return p


## Places the cuts for the current length / radius (called before play and when the length changes).
func _layout() -> void:
	var r := DEFAULT_RADIUS * _scale_factor
	_count = clampi(roundi(_length * 1.3), 6, MAX_SLASHES)
	var step := _length / float(_count)
	for i in MAX_SLASHES:
		var active := i < _count
		var mi := _slashes[i]
		var f := _feathers[i]
		mi.visible = active
		f.visible = false
		if not active:
			continue
		var z := -(float(i) + 0.5) * step
		var phi := float(i) * 2.399 + 0.6
		var sgn := 1.0 if i % 2 == 0 else -1.0
		_slash_t0[i] = float(i) / float(_count) * 0.92
		var rd := Vector3(cos(phi), sin(phi), 0.0)
		if i % 3 != 2:
			# Face cut: diagonal crescent across the tunnel, tilted so the side view sees it too.
			var off := rd * r * 0.22
			mi.position = Vector3(off.x, AXIS_HEIGHT + off.y, z)
			var roll := sgn * (0.45 + 0.5 * fposmod(float(i) * 0.37, 1.0))
			mi.basis = Basis.from_euler(Vector3(0.0, sgn * 0.42, roll)) * Basis.from_scale(Vector3(r * 1.2, r * 1.2, r))
		else:
			# Wall cut: lies on the cylinder and streaks along the axis.
			mi.position = Vector3(rd.x * r * 0.84, AXIS_HEIGHT + rd.y * r * 0.84, z)
			var normal := -rd
			var tangent := Vector3(-rd.y, rd.x, 0.0)
			var beta := sgn * 0.7
			var blade := (Vector3(0.0, 0.0, -1.0) * cos(beta) + tangent * sin(beta)).normalized()
			var yy := normal.cross(blade).normalized()
			mi.basis = Basis(blade * r * 1.15, yy * r * 0.8, normal * r)
		# Feather flies off next to the cut.
		var fp := rd * r * 0.62
		_f_base[i] = Vector3(fp.x, AXIS_HEIGHT + fp.y, z - step * 0.2)
		_f_dir[i] = (rd * 0.7 + Vector3(0.0, 0.25, -0.5)).normalized()
		_f_axis[i] = Vector3(sin(phi * 1.3), cos(phi * 0.7), sin(phi * 2.1)).normalized()
		f.position = _f_base[i]
	_tube.scale = Vector3(r, r, maxf(_length, 0.1))
	_rings[0].scale = Vector3.ONE * r
	_rings[1].scale = Vector3.ONE * r


func _on_play(duration_val: float, radius_val: float) -> void:
	_scale_factor = clampf(radius_val / DEFAULT_RADIUS, 0.4, 2.0)
	_layout()
	var r := DEFAULT_RADIUS * _scale_factor
	for p in [_black, _violet]:
		var ps := p as CPUParticles3D
		ps.emission_ring_radius = r * 0.95
		ps.emission_ring_inner_radius = r * 0.35
		ps.emitting = true
	_sweeper.position = Vector3(0.0, AXIS_HEIGHT, 0.0)
	_update_visuals(0.0, 1.0, duration_val)


func _on_fade_begin() -> void:
	_black.emitting = false
	_violet.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_update_visuals(time, alpha, _duration)


func _update_visuals(time: float, alpha: float, duration: float) -> void:
	var r := DEFAULT_RADIUS * _scale_factor
	var p := clampf(time / maxf(duration, 0.01), 0.0, 1.0)
	var run := 1.0 - pow(1.0 - p, 2.0)
	var reach := _length * clampf(run * 1.08, 0.0, 1.0)

	# Tube grows along the axis together with the cuts.
	_tube.scale = Vector3(r, r, maxf(reach, 0.05))
	_tube_mat.set_shader_parameter("alpha_mul", clampf(alpha, 0.0, 1.0) * clampf(time / 0.06, 0.0, 1.0))
	_tube.visible = alpha > 0.02

	_rings[0].visible = alpha > 0.02
	_rings[0].scale = Vector3.ONE * r * lerpf(1.0, 1.0, alpha)
	_rings[1].position.z = -reach
	_rings[1].scale = Vector3.ONE * r * (0.9 + 0.1 * alpha)
	_rings[1].visible = alpha > 0.02 and time > 0.0
	# A ring passing through the camera would cover the whole screen.
	var eye := get_viewport().get_camera_3d()
	if eye != null:
		for ring in _rings:
			if eye.global_position.distance_to(ring.global_position) < r + 1.0:
				ring.visible = false
	_sweeper.position.z = -reach

	var tail_cut := clampf((1.0 - alpha) * 1.5, 0.0, 1.5)
	for i in _count:
		var lt := time - _slash_t0[i] * duration
		var mat := _slash_mats[i]
		var mi := _slashes[i]
		if lt < 0.0:
			mi.visible = false
			_feathers[i].visible = false
			continue
		mi.visible = alpha > 0.02
		var draw := 1.0 - pow(1.0 - clampf(lt / 0.13, 0.0, 1.0), 2.5)
		mat.set_shader_parameter("sweep", lerpf(-0.1, 1.4, draw))
		mat.set_shader_parameter("tail", tail_cut)
		mat.set_shader_parameter("alpha_mul", clampf(alpha * 1.1, 0.0, 1.0))

		# Feather appears right after the cut, drifts outward and tumbles.
		var f := _feathers[i]
		var fl := lt - 0.04
		if fl < 0.0:
			f.visible = false
			continue
		var grow := clampf(fl / 0.08, 0.0, 1.0)
		var sz := (0.9 + 0.5 * fposmod(float(i) * 0.61, 1.0)) * grow * clampf(alpha * 1.2, 0.0, 1.0) * _scale_factor
		f.position = _f_base[i] + _f_dir[i] * (1.0 - exp(-fl * 3.0)) * 0.9 * _scale_factor + Vector3(0.0, -0.25 * fl * fl, 0.0)
		f.basis = Basis(_f_axis[i], fl * (5.0 + float(i % 4))).scaled(Vector3.ONE * maxf(sz, 0.001))
		f.visible = sz > 0.03 and (eye == null or eye.global_position.distance_to(f.global_position) > 1.6)
