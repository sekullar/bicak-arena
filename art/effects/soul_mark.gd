extends AbilityEffect
## Morvi soul mark: stays on the ground for `duration` with a rotating crow sigil, a tall thin light column
## and a ring that closes in step with the time that is left (the sigil ring is eaten clockwise too).

const DEFAULT_RADIUS := 1.2
const COLUMN_HEIGHT := 4.0
const RING_HEIGHT := 1.0
const RING_FEATHERS := 6

var _scale_factor := 1.0
var _sigil: MeshInstance3D
var _sigil_mat: ShaderMaterial
var _column: MeshInstance3D
var _column_mat: ShaderMaterial
var _core: MeshInstance3D
var _ring: MeshInstance3D
var _ring_feathers: Array[MeshInstance3D] = []
var _motes: CPUParticles3D
var _plumes: CPUParticles3D


func _get_default_radius() -> float:
	return DEFAULT_RADIUS


func _get_natural_duration() -> float:
	return 3.0


func _get_fade_duration() -> float:
	# Short fade so the lifetime matches `duration` closely.
	return 0.12


func _build_effect(radius_val: float) -> void:
	_scale_factor = clampf(radius_val / DEFAULT_RADIUS, 0.5, 2.5)

	_sigil_mat = ShaderMaterial.new()
	_sigil_mat.shader = EffectCache.MORVI_SIGIL_SHADER
	_sigil = MeshInstance3D.new()
	_sigil.name = "GroundSigil"
	_sigil.mesh = EffectCache.get_unit_floor_quad()
	_sigil.material_override = _sigil_mat
	_sigil.position.y = 0.04
	_sigil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sigil)

	# Thin tall light column (soft strands) with a crisp core line.
	var column_mesh := EffectCache.mesh("morvi_soul_column", func() -> Mesh:
		return EffectCache.build_funnel_mesh(PackedVector2Array([
			Vector2(0.20, 0.0),
			Vector2(0.11, 0.5),
			Vector2(0.09, 2.0),
			Vector2(0.06, COLUMN_HEIGHT),
		]), 16)
	)
	_column_mat = EffectCache.make_morvi_stream_material()
	_column_mat.set_shader_parameter("body_color", Color(0.62, 0.30, 1.0))
	_column_mat.set_shader_parameter("glow_color", Color(1.0, 0.66, 1.0))
	_column_mat.set_shader_parameter("core_color", Color(1.0, 0.96, 1.0))
	_column_mat.set_shader_parameter("strands", 3.0)
	_column_mat.set_shader_parameter("flow_speed", 2.2)
	_column_mat.set_shader_parameter("opacity", 0.8)
	_column_mat.set_shader_parameter("rim_power", 1.2)
	_column_mat.set_shader_parameter("rim_gain", 0.5)
	_column_mat.set_shader_parameter("bottom_fade", 0.02)
	_column_mat.set_shader_parameter("top_fade", 0.45)
	_column_mat.set_shader_parameter("cam_fade_near", 0.4)
	_column_mat.set_shader_parameter("cam_fade_far", 1.4)
	_column_mat.set_shader_parameter("cam_fade_min", 0.25)
	_column = MeshInstance3D.new()
	_column.name = "LightColumn"
	_column.mesh = column_mesh
	_column.material_override = _column_mat
	_column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_column)

	_core = MeshInstance3D.new()
	_core.name = "ColumnCore"
	_core.mesh = EffectCache.mesh("morvi_soul_core", func() -> Mesh:
		var m := CylinderMesh.new()
		m.top_radius = 0.012
		m.bottom_radius = 0.03
		m.height = COLUMN_HEIGHT
		m.radial_segments = 6
		m.rings = 1
		return m
	)
	_core.material_override = EffectCache.get_morvi_eye_material()
	_core.position.y = COLUMN_HEIGHT * 0.5
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core)

	# Closing ring: glowing torus with a wreath of feathers.
	_ring = MeshInstance3D.new()
	_ring.name = "ClosingRing"
	_ring.mesh = EffectCache.get_closing_ring_mesh()
	_ring.material_override = EffectCache.get_morvi_glow_material()
	_ring.position.y = RING_HEIGHT
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	var feather_mesh := EffectCache.get_morvi_blade_feather_mesh()
	for i in RING_FEATHERS:
		var f := MeshInstance3D.new()
		f.name = "RingFeather%d" % i
		f.mesh = feather_mesh
		f.material_override = EffectCache.get_morvi_plum_material() if i % 2 == 0 else EffectCache.get_morvi_purple_material()
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := TAU * float(i) / float(RING_FEATHERS)
		f.position = Vector3(cos(a), 0.0, sin(a))
		f.basis = Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(1.0, 1.0, 1.0) * 2.0)
		_ring.add_child(f)
		_ring_feathers.append(f)

	# Rising violet motes (26) and slow falling dark feathers (10): 36 particles.
	_motes = CPUParticles3D.new()
	_motes.name = "Motes"
	_motes.mesh = EffectCache.get_particle_ember_mesh()
	_motes.amount = 26
	_motes.lifetime = 1.5
	_motes.preprocess = 0.4
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_motes.emission_ring_axis = Vector3.UP
	_motes.emission_ring_radius = DEFAULT_RADIUS * 0.85
	_motes.emission_ring_inner_radius = DEFAULT_RADIUS * 0.3
	_motes.emission_ring_height = 0.1
	_motes.direction = Vector3.UP
	_motes.spread = 10.0
	_motes.gravity = Vector3(0.0, 0.6, 0.0)
	_motes.initial_velocity_min = 0.6
	_motes.initial_velocity_max = 1.6
	_motes.particle_flag_align_y = true
	_motes.scale_amount_min = 0.6
	_motes.scale_amount_max = 1.2
	_motes.scale_amount_curve = _make_curve([Vector2(0.0, 0.2), Vector2(0.25, 1.0), Vector2(1.0, 0.0)])
	_motes.color_ramp = _make_gradient([
		[0.0, Color(0.9, 0.5, 1.0, 0.0)],
		[0.2, Color(0.9, 0.5, 1.0, 0.95)],
		[0.7, Color(0.62, 0.28, 1.0, 0.85)],
		[1.0, Color(0.4, 0.14, 0.8, 0.0)],
	])
	_motes.position.y = 0.1
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motes)

	_plumes = CPUParticles3D.new()
	_plumes.name = "Plumes"
	_plumes.mesh = EffectCache.get_morvi_feather_mesh()
	_plumes.amount = 10
	_plumes.lifetime = 2.2
	_plumes.preprocess = 0.8
	_plumes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_plumes.emission_ring_axis = Vector3.UP
	_plumes.emission_ring_radius = 0.7
	_plumes.emission_ring_inner_radius = 0.2
	_plumes.emission_ring_height = 0.1
	_plumes.direction = Vector3.DOWN
	_plumes.spread = 20.0
	_plumes.gravity = Vector3(0.0, -0.5, 0.0)
	_plumes.initial_velocity_min = 0.3
	_plumes.initial_velocity_max = 0.8
	_plumes.angle_min = 0.0
	_plumes.angle_max = 360.0
	_plumes.angular_velocity_min = -180.0
	_plumes.angular_velocity_max = 180.0
	_plumes.particle_flag_align_y = true
	_plumes.particle_flag_rotate_y = true
	_plumes.scale_amount_min = 0.8
	_plumes.scale_amount_max = 1.2
	_plumes.scale_amount_curve = _make_curve([Vector2(0.0, 0.2), Vector2(0.15, 1.0), Vector2(0.8, 1.0), Vector2(1.0, 0.0)])
	_plumes.color_ramp = _make_gradient([
		[0.0, Color(0.42, 0.20, 0.60, 1.0)],
		[0.8, Color(0.30, 0.14, 0.44, 1.0)],
		[1.0, Color(0.16, 0.07, 0.26, 0.0)],
	])
	_plumes.position.y = 3.2
	_plumes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_plumes)


func _on_play(_duration_val: float, radius_val: float) -> void:
	_scale_factor = clampf(radius_val / DEFAULT_RADIUS, 0.5, 2.5)
	_motes.emission_ring_radius = DEFAULT_RADIUS * 0.85 * _scale_factor
	_motes.emission_ring_inner_radius = DEFAULT_RADIUS * 0.3 * _scale_factor
	_motes.emitting = true
	_plumes.emitting = true
	_update_visuals(0.0, 1.0)


func _on_fade_begin() -> void:
	_motes.emitting = false
	_plumes.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_update_visuals(time, alpha)


func _update_visuals(time: float, alpha: float) -> void:
	var t := clampf(time / maxf(_duration, 0.01), 0.0, 1.0)
	var s := _scale_factor
	var intro_t := clampf(time / 0.28, 0.0, 1.0)
	# Back-eased pop so the sigil lands with a little overshoot.
	var intro := 1.0 + 2.2 * pow(intro_t - 1.0, 3.0) + 1.2 * pow(intro_t - 1.0, 2.0)
	var env := clampf(time / 0.12, 0.0, 1.0) * alpha

	# Sigil spins (faster when the time runs out) and its outer ring is eaten clockwise.
	var sig_r := DEFAULT_RADIUS * s * intro
	_sigil.scale = Vector3(sig_r, 1.0, sig_r)
	_sigil_mat.set_shader_parameter("spin_angle", PI + time * (0.9 + t * 1.6))
	_sigil_mat.set_shader_parameter("remaining", 1.0 - t)
	_sigil_mat.set_shader_parameter("alpha_mul", env)

	# Column rises quickly, flickers a little and pulses at the very end.
	var rise := 1.0 - pow(1.0 - clampf(time / 0.22, 0.0, 1.0), 3.0)
	var pulse := 1.0 + 0.5 * pow(smoothstep(0.88, 1.0, t), 2.0)
	var width := (1.0 + 0.08 * sin(time * 9.0)) * pulse
	_column.scale = Vector3(width, maxf(rise, 0.01), width)
	_column_mat.set_shader_parameter("alpha_mul", clampf(env, 0.0, 1.0))
	_column.visible = env > 0.02
	_core.scale = Vector3(width * 0.9, maxf(rise, 0.01), width * 0.9)
	_core.position.y = COLUMN_HEIGHT * 0.5 * maxf(rise, 0.01)
	_core.visible = env > 0.05

	# Ring closes from the full radius down to the column; it spins faster while closing.
	var close := t
	var ring_r := lerpf(DEFAULT_RADIUS * s * 0.98, 0.2, close) * intro
	var ring_s := maxf(ring_r * env, 0.01)
	_ring.scale = Vector3(ring_s, ring_s, ring_s)
	_ring.rotation.y = -time * (1.2 + close * 3.2)
	_ring.position.y = RING_HEIGHT + 0.08 * sin(time * 3.0)
	_ring.visible = env > 0.03
