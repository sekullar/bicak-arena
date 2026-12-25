extends AbilityEffect
## Windy ultimate big tornado: towering multi-layer funnel, dark-to-turquoise gradient,
## orbiting debris, ground dust ring, and near-camera thinning so players inside can still see.

const DEBRIS_COUNT := 56
const LEAF_COUNT := 40

var _pivot: Node3D
var _core_funnel: MeshInstance3D
var _mid_funnel: MeshInstance3D
var _outer_funnel: MeshInstance3D
var _ground_ring: MeshInstance3D
var _debris_mm: MultiMeshInstance3D
var _leaves_mm: MultiMeshInstance3D
var _dust_particles: CPUParticles3D
var _wind_particles: CPUParticles3D

var _core_mat: ShaderMaterial
var _mid_mat: ShaderMaterial
var _outer_mat: ShaderMaterial
var _ring_mat: ShaderMaterial
var _scale_factor := 1.0
var _debris_params: Array[Vector4] = []
var _leaf_params: Array[Vector4] = []


func _get_default_radius() -> float:
	return 7.0


func _get_natural_duration() -> float:
	return 6.0


func _get_fade_duration() -> float:
	return 0.45


func _build_effect(radius_val: float) -> void:
	_scale_factor = radius_val / 7.0

	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	add_child(_pivot)

	# Three nested funnel meshes normalized to radius 7.0, height 16.0.
	var core_mesh := EffectCache.mesh("big_tornado_core", func() -> Mesh:
		return EffectCache.build_funnel_mesh(PackedVector2Array([
			Vector2(1.4, 0.10),
			Vector2(1.8, 2.8),
			Vector2(2.6, 6.4),
			Vector2(3.6, 10.6),
			Vector2(4.6, 14.4),
			Vector2(5.1, 15.8),
		]), 28)
	)
	var mid_mesh := EffectCache.mesh("big_tornado_mid", func() -> Mesh:
		return EffectCache.build_funnel_mesh(PackedVector2Array([
			Vector2(2.2, 0.12),
			Vector2(2.9, 3.0),
			Vector2(4.1, 6.8),
			Vector2(5.4, 11.0),
			Vector2(6.5, 14.5),
			Vector2(7.0, 16.0),
		]), 32)
	)
	var outer_mesh := EffectCache.mesh("big_tornado_outer", func() -> Mesh:
		return EffectCache.build_funnel_mesh(PackedVector2Array([
			Vector2(3.2, 0.20),
			Vector2(4.0, 3.4),
			Vector2(5.3, 7.6),
			Vector2(6.4, 11.8),
			Vector2(7.2, 15.4),
		]), 28)
	)

	# Core vortex: fast spinning luminous turquoise core, thins near camera.
	_core_mat = ShaderMaterial.new()
	_core_mat.shader = EffectCache.WIND_SWIRL_SHADER
	_core_mat.set_shader_parameter("bottom_color", Color(0.56, 1.0, 0.96))
	_core_mat.set_shader_parameter("mid_color", Color(0.16, 0.84, 0.84))
	_core_mat.set_shader_parameter("top_color", Color(0.11, 0.28, 0.44))
	_core_mat.set_shader_parameter("highlight_color", Color(0.94, 1.0, 1.0))
	_core_mat.set_shader_parameter("scroll_speed", 3.4)
	_core_mat.set_shader_parameter("spin_speed", 2.4)
	_core_mat.set_shader_parameter("swirl_turns", 3.6)
	_core_mat.set_shader_parameter("band_count", 5.0)
	_core_mat.set_shader_parameter("band_fill", 0.56)
	_core_mat.set_shader_parameter("ink_edge", 0.08)
	_core_mat.set_shader_parameter("wobble_amp", 0.35)
	_core_mat.set_shader_parameter("wobble_freq", 3.2)
	_core_mat.set_shader_parameter("opacity", 0.82)
	_core_mat.set_shader_parameter("cam_fade_near", 3.2)
	_core_mat.set_shader_parameter("cam_fade_far", 9.5)
	_core_mat.set_shader_parameter("cam_fade_min", 0.08)

	_core_funnel = MeshInstance3D.new()
	_core_funnel.mesh = core_mesh
	_core_funnel.material_override = _core_mat
	_core_funnel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(_core_funnel)

	# Main storm funnel: dramatic dark storm-slate top to vivid turquoise lower half.
	_mid_mat = ShaderMaterial.new()
	_mid_mat.shader = EffectCache.WIND_SWIRL_SHADER
	_mid_mat.set_shader_parameter("bottom_color", Color(0.24, 0.92, 0.86))
	_mid_mat.set_shader_parameter("mid_color", Color(0.10, 0.56, 0.68))
	_mid_mat.set_shader_parameter("top_color", Color(0.09, 0.14, 0.28))
	_mid_mat.set_shader_parameter("highlight_color", Color(0.76, 0.99, 0.96))
	_mid_mat.set_shader_parameter("scroll_speed", 2.3)
	_mid_mat.set_shader_parameter("spin_speed", 1.3)
	_mid_mat.set_shader_parameter("swirl_turns", 4.2)
	_mid_mat.set_shader_parameter("band_count", 4.0)
	_mid_mat.set_shader_parameter("band_fill", 0.48)
	_mid_mat.set_shader_parameter("ink_edge", 0.10)
	_mid_mat.set_shader_parameter("fresnel_ink", 0.65)
	_mid_mat.set_shader_parameter("wobble_amp", 0.45)
	_mid_mat.set_shader_parameter("wobble_freq", 2.6)
	_mid_mat.set_shader_parameter("opacity", 0.78)
	_mid_mat.set_shader_parameter("cam_fade_near", 3.5)
	_mid_mat.set_shader_parameter("cam_fade_far", 10.5)
	_mid_mat.set_shader_parameter("cam_fade_min", 0.08)

	_mid_funnel = MeshInstance3D.new()
	_mid_funnel.mesh = mid_mesh
	_mid_funnel.material_override = _mid_mat
	_mid_funnel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(_mid_funnel)

	# Outer wind sheath: sparser ribbon bands turning slower for strong parallax depth.
	_outer_mat = ShaderMaterial.new()
	_outer_mat.shader = EffectCache.WIND_SWIRL_SHADER
	_outer_mat.set_shader_parameter("bottom_color", Color(0.32, 0.96, 0.90))
	_outer_mat.set_shader_parameter("mid_color", Color(0.14, 0.48, 0.62))
	_outer_mat.set_shader_parameter("top_color", Color(0.08, 0.12, 0.24))
	_outer_mat.set_shader_parameter("highlight_color", Color(0.90, 1.0, 0.99))
	_outer_mat.set_shader_parameter("scroll_speed", 1.5)
	_outer_mat.set_shader_parameter("spin_speed", 0.8)
	_outer_mat.set_shader_parameter("swirl_turns", 2.8)
	_outer_mat.set_shader_parameter("band_count", 3.0)
	_outer_mat.set_shader_parameter("band_fill", 0.28)
	_outer_mat.set_shader_parameter("ink_edge", 0.08)
	_outer_mat.set_shader_parameter("fresnel_ink", 0.45)
	_outer_mat.set_shader_parameter("wobble_amp", 0.55)
	_outer_mat.set_shader_parameter("wobble_freq", 2.1)
	_outer_mat.set_shader_parameter("opacity", 0.65)
	_outer_mat.set_shader_parameter("cam_fade_near", 3.8)
	_outer_mat.set_shader_parameter("cam_fade_far", 11.5)
	_outer_mat.set_shader_parameter("cam_fade_min", 0.06)

	_outer_funnel = MeshInstance3D.new()
	_outer_funnel.mesh = outer_mesh
	_outer_funnel.material_override = _outer_mat
	_outer_funnel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(_outer_funnel)

	# Ground vortex ring marking the 7m danger footprint.
	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_ring_mat.set_shader_parameter("main_color", Color(0.18, 0.88, 0.84))
	_ring_mat.set_shader_parameter("core_color", Color(0.92, 1.0, 0.98))
	_ring_mat.set_shader_parameter("ring_thickness", 0.16)
	_ring_mat.set_shader_parameter("ring_radius", 0.88)
	_ring_mat.set_shader_parameter("streak_count", 12.0)
	_ring_mat.set_shader_parameter("streak_amp", 0.25)
	_ring_mat.set_shader_parameter("spin_speed", 4.5)

	_ground_ring = MeshInstance3D.new()
	_ground_ring.mesh = EffectCache.get_unit_floor_quad()
	_ground_ring.material_override = _ring_mat
	_ground_ring.position.y = 0.05
	_ground_ring.scale = Vector3(7.0, 1.0, 7.0)
	_ground_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(_ground_ring)

	# Orbiting chunky toon rock debris (single MultiMesh draw call).
	var d_mm := MultiMesh.new()
	d_mm.transform_format = MultiMesh.TRANSFORM_3D
	d_mm.mesh = EffectCache.get_rock_shard_mesh(0)
	d_mm.instance_count = DEBRIS_COUNT
	_debris_mm = MultiMeshInstance3D.new()
	# Animated every frame, so the engine must not interpolate it as well.
	_debris_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_debris_mm.multimesh = d_mm
	_debris_mm.material_override = EffectCache.get_rock_material()
	_debris_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(_debris_mm)

	_debris_params.clear()
	for i in DEBRIS_COUNT:
		var frac := float(i) / float(DEBRIS_COUNT)
		_debris_params.append(Vector4(
			frac * TAU * 5.0,
			frac,
			1.6 + fmod(float(i) * 0.73, 1.9),
			1.35 + fmod(float(i) * 0.61, 1.85)
		))

	# Orbiting cartoon leaves / turf splinters (single MultiMesh draw call).
	var l_mm := MultiMesh.new()
	l_mm.transform_format = MultiMesh.TRANSFORM_3D
	l_mm.mesh = EffectCache.get_leaf_mesh()
	l_mm.instance_count = LEAF_COUNT
	_leaves_mm = MultiMeshInstance3D.new()
	# Animated every frame, so the engine must not interpolate it as well.
	_leaves_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_leaves_mm.multimesh = l_mm
	_leaves_mm.material_override = EffectCache.get_leaf_material()
	_leaves_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(_leaves_mm)

	_leaf_params.clear()
	for i in LEAF_COUNT:
		var frac := float(i) / float(LEAF_COUNT)
		_leaf_params.append(Vector4(
			frac * TAU * 3.0 + 0.5,
			frac,
			2.4 + fmod(float(i) * 0.91, 2.2),
			2.2 + fmod(float(i) * 0.47, 1.4)
		))

	# Ground dust ring hugging the outer perimeter (170 particles, thins out near camera!).
	_dust_particles = CPUParticles3D.new()
	_dust_particles.name = "GroundDustRing"
	_dust_particles.mesh = EffectCache.get_tornado_dust_mesh()
	_dust_particles.amount = 170
	_dust_particles.lifetime = 1.05
	_dust_particles.preprocess = 0.45
	_dust_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_dust_particles.emission_ring_radius = 6.9
	_dust_particles.emission_ring_inner_radius = 5.4
	_dust_particles.emission_ring_height = 0.45
	_dust_particles.emission_ring_axis = Vector3.UP
	_dust_particles.direction = Vector3.UP
	_dust_particles.spread = 38.0
	_dust_particles.gravity = Vector3(0.0, 0.85, 0.0)
	_dust_particles.initial_velocity_min = 0.9
	_dust_particles.initial_velocity_max = 2.2
	_dust_particles.scale_amount_min = 1.6
	_dust_particles.scale_amount_max = 3.2
	_dust_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.25), Vector2(0.25, 1.0), Vector2(1.0, 0.1)
	])
	_dust_particles.color_ramp = _make_gradient([
		[0.0, Color(0.92, 0.84, 0.70, 0.0)],
		[0.20, Color(0.88, 0.80, 0.66, 0.72)],
		[0.70, Color(0.50, 0.86, 0.84, 0.44)],
		[1.0, Color(0.75, 0.96, 0.96, 0.0)],
	])
	_dust_particles.position.y = 0.25
	_dust_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(_dust_particles)

	# Rising storm wind streaks (120 particles; total = 290 <= 500).
	_wind_particles = CPUParticles3D.new()
	_wind_particles.name = "StormWindStreaks"
	_wind_particles.mesh = EffectCache.get_particle_streak_mesh()
	_wind_particles.amount = 120
	_wind_particles.lifetime = 0.95
	_wind_particles.preprocess = 0.35
	_wind_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_wind_particles.emission_ring_radius = 6.2
	_wind_particles.emission_ring_inner_radius = 2.8
	_wind_particles.emission_ring_height = 12.0
	_wind_particles.emission_ring_axis = Vector3.UP
	_wind_particles.direction = Vector3.UP
	_wind_particles.spread = 28.0
	_wind_particles.gravity = Vector3(0.0, 4.0, 0.0)
	_wind_particles.initial_velocity_min = 3.5
	_wind_particles.initial_velocity_max = 7.5
	_wind_particles.particle_flag_align_y = true
	_wind_particles.scale_amount_min = 1.6
	_wind_particles.scale_amount_max = 3.2
	_wind_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.15), Vector2(0.35, 1.0), Vector2(1.0, 0.0)
	])
	_wind_particles.color_ramp = _make_gradient([
		[0.0, Color(0.30, 0.96, 0.90, 0.0)],
		[0.25, Color(0.50, 0.98, 0.96, 0.85)],
		[1.0, Color(0.18, 0.42, 0.62, 0.0)],
	])
	_wind_particles.position.y = 7.0
	_wind_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(_wind_particles)


func _on_play(_duration_val: float, radius_val: float) -> void:
	_scale_factor = radius_val / 7.0
	_pivot.scale = Vector3.ONE * (_scale_factor * 0.1)
	_dust_particles.emitting = true
	_wind_particles.emitting = true
	_update_orbiters(0.0, 1.0)


func _on_fade_begin() -> void:
	_dust_particles.emitting = false
	_wind_particles.emitting = false


func _update_effect(delta: float, time: float, alpha: float) -> void:
	var pop := clampf(time / 0.35, 0.0, 1.0)
	var ease_pop := 1.0 - pow(1.0 - pop, 3.0)
	var shrink := lerpf(0.35, 1.0, alpha)
	_pivot.scale = Vector3(_scale_factor * ease_pop * shrink, _scale_factor * ease_pop * lerpf(0.65, 1.0, alpha), _scale_factor * ease_pop * shrink)

	# Three funnel layers turning at distinct speeds for dramatic storm parallax.
	_core_funnel.rotation.y += delta * 4.2
	_mid_funnel.rotation.y += delta * 2.4
	_outer_funnel.rotation.y += delta * 1.15
	_pivot.rotation.z = sin(time * 2.1) * 0.032
	_pivot.rotation.x = cos(time * 1.7) * 0.026

	_core_mat.set_shader_parameter("alpha_mul", alpha)
	_mid_mat.set_shader_parameter("alpha_mul", alpha)
	_outer_mat.set_shader_parameter("alpha_mul", alpha)
	_ring_mat.set_shader_parameter("alpha_mul", alpha * 0.85)

	_update_orbiters(time, alpha)


func _update_orbiters(time: float, alpha: float) -> void:
	var d_mm := _debris_mm.multimesh
	for i in DEBRIS_COUNT:
		var p := _debris_params[i]
		var h_frac := fposmod(p.y + time * 0.16, 1.0)
		var y := 0.8 + h_frac * 14.4
		var r := lerpf(3.4, 7.3, pow(h_frac, 0.82)) + sin(time * 2.5 + float(i)) * 0.35
		var angle := p.x + time * p.z
		var pos := Vector3(cos(angle) * r, y, sin(angle) * r)
		var basis := Basis.from_euler(Vector3(
			time * 2.8 + p.x,
			time * 2.1 + float(i),
			time * 3.3
		))
		var s := p.w * sin(h_frac * PI) * alpha
		d_mm.set_instance_transform(i, Transform3D(basis.scaled(Vector3.ONE * maxf(s, 0.01)), pos))

	var l_mm := _leaves_mm.multimesh
	for i in LEAF_COUNT:
		var p := _leaf_params[i]
		var h_frac := fposmod(p.y + time * 0.24, 1.0)
		var y := 0.6 + h_frac * 14.8
		var r := lerpf(3.0, 7.6, pow(h_frac, 0.85))
		var angle := p.x + time * p.z
		var pos := Vector3(cos(angle) * r, y, sin(angle) * r)
		var basis := Basis.from_euler(Vector3(
			time * 4.0 + p.x,
			-angle + PI * 0.5,
			sin(time * 5.0 + float(i)) * 0.9
		))
		var s := p.w * sin(h_frac * PI) * alpha
		l_mm.set_instance_transform(i, Transform3D(basis.scaled(Vector3.ONE * maxf(s, 0.01)), pos))
