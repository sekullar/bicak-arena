extends AbilityEffect
## Windy small tornado: cute but fierce spinning toon funnel with swirl bands, dust, and leaves.

const LEAF_COUNT := 22

var _pivot: Node3D
var _funnel_inner: MeshInstance3D
var _funnel_outer: MeshInstance3D
var _ribbons_node: Node3D
var _crown_node: Node3D
var _ground_ring: MeshInstance3D
var _leaves_mm: MultiMeshInstance3D
var _dust_particles: CPUParticles3D
var _mote_particles: CPUParticles3D

var _inner_mat: ShaderMaterial
var _outer_mat: ShaderMaterial
var _ring_mat: ShaderMaterial
var _scale_factor := 1.0
var _leaf_params: Array[Vector4] = []


func _get_default_radius() -> float:
	return 1.8


func _get_natural_duration() -> float:
	return 3.0


func _get_fade_duration() -> float:
	return 0.30


func _build_effect(radius_val: float) -> void:
	_scale_factor = radius_val / 1.8

	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	add_child(_pivot)

	# Cached funnel profiles normalized to radius 1.8, height 3.5.
	var inner_mesh := EffectCache.mesh("small_tornado_inner", func() -> Mesh:
		return EffectCache.build_funnel_mesh(PackedVector2Array([
			Vector2(0.32, 0.05),
			Vector2(0.48, 0.65),
			Vector2(0.76, 1.55),
			Vector2(1.12, 2.55),
			Vector2(1.42, 3.35),
		]), 24)
	)
	var outer_mesh := EffectCache.mesh("small_tornado_outer", func() -> Mesh:
		return EffectCache.build_funnel_mesh(PackedVector2Array([
			Vector2(0.46, 0.08),
			Vector2(0.68, 0.72),
			Vector2(1.06, 1.65),
			Vector2(1.52, 2.65),
			Vector2(1.78, 3.48),
		]), 26)
	)

	_inner_mat = ShaderMaterial.new()
	_inner_mat.shader = EffectCache.WIND_SWIRL_SHADER
	_inner_mat.set_shader_parameter("bottom_color", Color(0.76, 1.0, 0.98))
	_inner_mat.set_shader_parameter("mid_color", Color(0.20, 0.92, 0.86))
	_inner_mat.set_shader_parameter("top_color", Color(0.10, 0.58, 0.70))
	_inner_mat.set_shader_parameter("highlight_color", Color(0.96, 1.0, 1.0))
	_inner_mat.set_shader_parameter("scroll_speed", 3.6)
	_inner_mat.set_shader_parameter("spin_speed", 2.1)
	_inner_mat.set_shader_parameter("swirl_turns", 2.6)
	_inner_mat.set_shader_parameter("band_count", 4.0)
	_inner_mat.set_shader_parameter("band_fill", 0.76)
	_inner_mat.set_shader_parameter("ink_edge", 0.07)
	_inner_mat.set_shader_parameter("wobble_amp", 0.09)
	_inner_mat.set_shader_parameter("opacity", 0.92)

	_funnel_inner = MeshInstance3D.new()
	_funnel_inner.mesh = inner_mesh
	_funnel_inner.material_override = _inner_mat
	_funnel_inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(_funnel_inner)

	_outer_mat = ShaderMaterial.new()
	_outer_mat.shader = EffectCache.WIND_SWIRL_SHADER
	_outer_mat.set_shader_parameter("bottom_color", Color(0.28, 0.94, 0.88))
	_outer_mat.set_shader_parameter("mid_color", Color(0.14, 0.74, 0.80))
	_outer_mat.set_shader_parameter("top_color", Color(0.10, 0.42, 0.58))
	_outer_mat.set_shader_parameter("highlight_color", Color(0.92, 1.0, 0.99))
	_outer_mat.set_shader_parameter("scroll_speed", 2.8)
	_outer_mat.set_shader_parameter("spin_speed", 1.6)
	_outer_mat.set_shader_parameter("swirl_turns", 3.2)
	_outer_mat.set_shader_parameter("band_count", 3.0)
	_outer_mat.set_shader_parameter("band_fill", 0.44)
	_outer_mat.set_shader_parameter("ink_edge", 0.09)
	_outer_mat.set_shader_parameter("wobble_amp", 0.11)
	_outer_mat.set_shader_parameter("opacity", 0.78)

	_funnel_outer = MeshInstance3D.new()
	_funnel_outer.mesh = outer_mesh
	_funnel_outer.material_override = _outer_mat
	_funnel_outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(_funnel_outer)

	# Chunky 3D outlined cartoon swirl ribbon bands wrapping the funnel.
	_ribbons_node = Node3D.new()
	_ribbons_node.name = "SwirlRibbons"
	_pivot.add_child(_ribbons_node)

	var ribbon_mat := EffectCache.get_wind_ribbon_material()
	for i in 3:
		var r_mesh := EffectCache.mesh("small_tornado_ribbon_%d" % i, func() -> Mesh:
			return EffectCache.build_spiral_ribbon(
				0.48 + float(i) * 0.08,
				1.68 + float(i) * 0.06,
				0.28 + float(i) * 0.25,
				3.25 - float(i) * 0.12,
				1.55,
				TAU * float(i) / 3.0,
				0.085,
				26,
				0.9
			)
		)
		var mi := MeshInstance3D.new()
		mi.mesh = r_mesh
		mi.material_override = ribbon_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ribbons_node.add_child(mi)

	# Cohesive swirling cloud puff collar tucked tightly around the top rim.
	_crown_node = Node3D.new()
	_crown_node.name = "CrownPuffs"
	_crown_node.position.y = 3.22
	_pivot.add_child(_crown_node)

	var puff_mesh := EffectCache.get_puff_mesh()
	var puff_mat := EffectCache.get_puff_white_material()
	for i in 11:
		var a := TAU * float(i) / 11.0
		var p := MeshInstance3D.new()
		p.mesh = puff_mesh
		p.material_override = puff_mat
		p.position = Vector3(cos(a) * 1.44, sin(float(i) * 2.1) * 0.10, sin(a) * 1.44)
		var ps := 0.44 + float(i % 3) * 0.10
		p.scale = Vector3(ps * 1.22, ps * 0.82, ps * 1.22)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_crown_node.add_child(p)

	# Spinning ground wind ring.
	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_ring_mat.set_shader_parameter("main_color", Color(0.24, 0.94, 0.88))
	_ring_mat.set_shader_parameter("core_color", Color(0.95, 1.0, 0.99))
	_ring_mat.set_shader_parameter("ring_thickness", 0.22)
	_ring_mat.set_shader_parameter("ring_radius", 0.72)
	_ring_mat.set_shader_parameter("streak_count", 6.0)
	_ring_mat.set_shader_parameter("streak_amp", 0.22)
	_ring_mat.set_shader_parameter("spin_speed", 7.0)

	_ground_ring = MeshInstance3D.new()
	_ground_ring.mesh = EffectCache.get_unit_floor_quad()
	_ground_ring.material_override = _ring_mat
	_ground_ring.position.y = 0.04
	_ground_ring.scale = Vector3(1.55, 1.0, 1.55)
	_ground_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(_ground_ring)

	# Orbiting stylized cartoon leaves in a single MultiMesh draw call.
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = EffectCache.get_leaf_mesh()
	mm.instance_count = LEAF_COUNT
	_leaves_mm = MultiMeshInstance3D.new()
	# Animated every frame, so the engine must not interpolate it as well.
	_leaves_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_leaves_mm.multimesh = mm
	_leaves_mm.material_override = EffectCache.get_leaf_material()
	_leaves_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(_leaves_mm)

	_leaf_params.clear()
	for i in LEAF_COUNT:
		var frac := float(i) / float(LEAF_COUNT)
		_leaf_params.append(Vector4(
			frac * TAU * 2.0,
			frac,
			3.8 + fmod(float(i) * 1.37, 2.4),
			0.85 + fmod(float(i) * 0.53, 0.55)
		))

	# Ground dust collar particles (45 particles).
	_dust_particles = CPUParticles3D.new()
	_dust_particles.name = "DustParticles"
	_dust_particles.mesh = EffectCache.get_particle_puff_mesh()
	_dust_particles.amount = 45
	_dust_particles.lifetime = 0.65
	_dust_particles.preprocess = 0.25
	_dust_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_dust_particles.emission_ring_radius = 1.05
	_dust_particles.emission_ring_inner_radius = 0.45
	_dust_particles.emission_ring_height = 0.22
	_dust_particles.emission_ring_axis = Vector3.UP
	_dust_particles.direction = Vector3.UP
	_dust_particles.spread = 48.0
	_dust_particles.gravity = Vector3(0.0, 0.9, 0.0)
	_dust_particles.initial_velocity_min = 1.2
	_dust_particles.initial_velocity_max = 2.6
	_dust_particles.scale_amount_min = 0.75
	_dust_particles.scale_amount_max = 1.45
	_dust_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.35), Vector2(0.28, 1.0), Vector2(1.0, 0.05)
	])
	_dust_particles.color_ramp = _make_gradient([
		[0.0, Color(0.92, 0.87, 0.74, 0.0)],
		[0.18, Color(0.90, 0.84, 0.70, 0.85)],
		[0.75, Color(0.82, 0.94, 0.92, 0.55)],
		[1.0, Color(0.90, 0.98, 0.98, 0.0)],
	])
	_dust_particles.position.y = 0.18
	_dust_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(_dust_particles)

	# Rising bright aqua wind motes (25 particles).
	_mote_particles = CPUParticles3D.new()
	_mote_particles.name = "WindMotes"
	_mote_particles.mesh = EffectCache.get_particle_streak_mesh()
	_mote_particles.amount = 25
	_mote_particles.lifetime = 0.55
	_mote_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_mote_particles.emission_ring_radius = 1.25
	_mote_particles.emission_ring_inner_radius = 0.55
	_mote_particles.emission_ring_height = 2.2
	_mote_particles.emission_ring_axis = Vector3.UP
	_mote_particles.direction = Vector3.UP
	_mote_particles.spread = 22.0
	_mote_particles.gravity = Vector3(0.0, 2.2, 0.0)
	_mote_particles.initial_velocity_min = 2.0
	_mote_particles.initial_velocity_max = 3.8
	_mote_particles.particle_flag_align_y = true
	_mote_particles.scale_amount_min = 0.55
	_mote_particles.scale_amount_max = 1.0
	_mote_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.2), Vector2(0.35, 1.0), Vector2(1.0, 0.0)
	])
	_mote_particles.color_ramp = _make_gradient([
		[0.0, Color(0.85, 1.0, 0.99, 0.0)],
		[0.25, Color(0.32, 0.96, 0.90, 0.92)],
		[1.0, Color(0.95, 1.0, 1.0, 0.0)],
	])
	_mote_particles.position.y = 1.5
	_mote_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(_mote_particles)


func _on_play(_duration_val: float, radius_val: float) -> void:
	_scale_factor = radius_val / 1.8
	_pivot.scale = Vector3.ONE * (_scale_factor * 0.15)
	_dust_particles.emitting = true
	_mote_particles.emitting = true
	_update_leaves(0.0)


func _on_fade_begin() -> void:
	_dust_particles.emitting = false
	_mote_particles.emitting = false


func _update_effect(delta: float, time: float, alpha: float) -> void:
	# Snappy bouncy cartoon pop-in during the first 0.22s.
	var pop := clampf(time / 0.22, 0.0, 1.0)
	var ease_pop := 1.0 - pow(1.0 - pop, 3.0) + sin(pop * PI) * 0.14
	var shrink := lerpf(0.25, 1.0, alpha)
	var sxz := _scale_factor * ease_pop * shrink
	var sy := _scale_factor * ease_pop * lerpf(0.55, 1.0, alpha)
	_pivot.scale = Vector3(sxz, sy, sxz)

	# Fierce spinning + cheeky playful wobble tilt.
	_funnel_inner.rotation.y += delta * 6.8
	_funnel_outer.rotation.y += delta * 4.6
	_ribbons_node.rotation.y += delta * 7.8
	_crown_node.rotation.y += delta * 5.2
	_pivot.rotation.z = sin(time * 5.2) * 0.055
	_pivot.rotation.x = cos(time * 4.4) * 0.045

	_inner_mat.set_shader_parameter("alpha_mul", alpha)
	_outer_mat.set_shader_parameter("alpha_mul", alpha)
	_ring_mat.set_shader_parameter("alpha_mul", alpha * 0.9)

	_update_leaves(time)


func _update_leaves(time: float) -> void:
	var mm := _leaves_mm.multimesh
	for i in LEAF_COUNT:
		var p := _leaf_params[i]
		var h_frac := fposmod(p.y + time * 0.42, 1.0)
		var y := 0.25 + h_frac * 3.2
		var r := lerpf(0.62, 1.95, pow(h_frac, 0.85))
		var angle := p.x + time * p.z
		var pos := Vector3(cos(angle) * r, y, sin(angle) * r)
		var basis := Basis.from_euler(Vector3(
			time * 4.5 + p.x,
			-angle + PI * 0.5,
			sin(time * 6.0 + float(i)) * 0.8
		))
		var s := p.w * sin(h_frac * PI)
		mm.set_instance_transform(i, Transform3D(basis.scaled(Vector3.ONE * maxf(s, 0.05)), pos))
