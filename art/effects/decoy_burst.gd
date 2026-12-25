extends AbilityEffect
## Foxi decoy burst one-shot (~1.2s, radius 1.6): violet smoke pop with small laughing fox-mask shapes.

const PUFF_COUNT := 10
const MASK_COUNT := 5

var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial
var _puffs: Array[MeshInstance3D] = []
var _puff_meta: Array[Vector4] = []
var _masks: Array[Node3D] = []
var _mask_meta: Array[Vector4] = []
var _smoke_particles: CPUParticles3D
var _spark_particles: CPUParticles3D


func _get_default_radius() -> float:
	return 1.6


func _get_natural_duration() -> float:
	return 1.02


func _get_fade_duration() -> float:
	return 0.18


func _build_effect(_radius_val: float) -> void:
	# Expanding violet-orange floor pop ring.
	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_ring_mat.set_shader_parameter("main_color", Color(0.72, 0.42, 0.98))
	_ring_mat.set_shader_parameter("core_color", Color(1.0, 0.62, 0.20))
	_ring_mat.set_shader_parameter("ring_thickness", 0.22)
	_ring_mat.set_shader_parameter("ring_radius", 0.86)
	_ring_mat.set_shader_parameter("streak_count", 10.0)
	_ring_mat.set_shader_parameter("streak_amp", 0.18)
	_ring_mat.set_shader_parameter("spin_speed", 4.5)

	_ring = MeshInstance3D.new()
	_ring.name = "PopRing"
	_ring.mesh = EffectCache.get_unit_floor_quad()
	_ring.material_override = _ring_mat
	_ring.position.y = 0.05
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)

	# Chunky 3D violet smoke puffs bursting outward in a billowing cartoon ring.
	var puff_mesh := EffectCache.get_puff_mesh()
	var puff_light := EffectCache.get_violet_smoke_material()
	var puff_dark := EffectCache.get_violet_dark_smoke_material()
	_puffs.clear()
	_puff_meta.clear()
	for i in PUFF_COUNT:
		var mi := MeshInstance3D.new()
		mi.mesh = puff_mesh
		mi.material_override = puff_light if (i % 2 == 0) else puff_dark
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_puffs.append(mi)
		var a := TAU * float(i) / float(PUFF_COUNT) + float(i % 3) * 0.18
		var h0 := 0.24 + float(i % 3) * 0.22
		var r_frac := 0.64 + float(i % 2) * 0.24
		var base_s := 0.56 + float(i % 3) * 0.14
		_puff_meta.append(Vector4(a, h0, r_frac, base_s))

	# Small laughing fox-mask shapes popping out playfully with cheeky tilt & bob.
	var mask_mesh := EffectCache.get_fox_mask_mesh()
	var mask_mat := EffectCache.get_fox_mask_material()
	var accent_mesh := EffectCache.get_fox_mask_accents_mesh()
	var accent_mat := EffectCache.get_fox_mask_glow_material()
	_masks.clear()
	_mask_meta.clear()
	for i in MASK_COUNT:
		var pivot := Node3D.new()
		pivot.name = "LaughMask%d" % i
		add_child(pivot)

		var face := MeshInstance3D.new()
		face.mesh = mask_mesh
		face.material_override = mask_mat
		face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(face)

		var eyes := MeshInstance3D.new()
		eyes.mesh = accent_mesh
		eyes.material_override = accent_mat
		eyes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(eyes)

		_masks.append(pivot)
		var a := TAU * float(i) / float(MASK_COUNT) + 0.35
		var y_peak := 1.26 + float(i % 3) * 0.28
		var r_frac := 0.68 + float(i % 2) * 0.22
		var phase := float(i) * 1.35
		_mask_meta.append(Vector4(a, y_peak, r_frac, phase))

	# Violet smoke puff particles (52 particles).
	_smoke_particles = CPUParticles3D.new()
	_smoke_particles.name = "VioletSmoke"
	_smoke_particles.mesh = EffectCache.get_particle_puff_mesh()
	_smoke_particles.one_shot = true
	_smoke_particles.explosiveness = 0.92
	_smoke_particles.amount = 52
	_smoke_particles.lifetime = 0.95
	_smoke_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_smoke_particles.emission_sphere_radius = 0.45
	_smoke_particles.direction = Vector3.UP
	_smoke_particles.spread = 155.0
	_smoke_particles.gravity = Vector3(0.0, 1.3, 0.0)
	_smoke_particles.initial_velocity_min = 1.8
	_smoke_particles.initial_velocity_max = 4.4
	_smoke_particles.damping_min = 3.8
	_smoke_particles.damping_max = 6.2
	_smoke_particles.scale_amount_min = 0.52
	_smoke_particles.scale_amount_max = 1.15
	_smoke_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.35), Vector2(0.24, 1.0), Vector2(0.75, 0.72), Vector2(1.0, 0.0)
	])
	_smoke_particles.color_ramp = _make_gradient([
		[0.0, Color(0.84, 0.56, 1.0, 0.85)],
		[0.45, Color(0.56, 0.28, 0.88, 0.68)],
		[1.0, Color(0.26, 0.12, 0.44, 0.0)],
	])
	_smoke_particles.position.y = 0.62
	_smoke_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_smoke_particles)

	# Orange fox-fire spark particles (40 particles; total = 92 <= 120).
	_spark_particles = CPUParticles3D.new()
	_spark_particles.name = "FoxFireSparks"
	_spark_particles.mesh = EffectCache.get_particle_ember_mesh()
	_spark_particles.one_shot = true
	_spark_particles.explosiveness = 0.88
	_spark_particles.amount = 40
	_spark_particles.lifetime = 0.92
	_spark_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_spark_particles.emission_sphere_radius = 0.36
	_spark_particles.direction = Vector3.UP
	_spark_particles.spread = 140.0
	_spark_particles.gravity = Vector3(0.0, 2.2, 0.0)
	_spark_particles.initial_velocity_min = 2.2
	_spark_particles.initial_velocity_max = 5.2
	_spark_particles.damping_min = 2.6
	_spark_particles.damping_max = 4.5
	_spark_particles.particle_flag_align_y = true
	_spark_particles.scale_amount_min = 0.7
	_spark_particles.scale_amount_max = 1.45
	_spark_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.4), Vector2(0.22, 1.0), Vector2(1.0, 0.0)
	])
	_spark_particles.color_ramp = _make_gradient([
		[0.0, Color(1.0, 0.92, 0.48, 1.0)],
		[0.42, Color(1.0, 0.54, 0.12, 0.95)],
		[1.0, Color(0.86, 0.24, 0.72, 0.0)],
	])
	_spark_particles.position.y = 0.88
	_spark_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_spark_particles)


func _on_play(_duration_val: float, radius_val: float) -> void:
	var r_scale := clampf(radius_val / 1.6, 0.55, 2.2)
	_smoke_particles.initial_velocity_min = 1.8 * r_scale
	_smoke_particles.initial_velocity_max = 4.4 * r_scale
	_spark_particles.initial_velocity_min = 2.2 * r_scale
	_spark_particles.initial_velocity_max = 5.2 * r_scale
	_emit_burst(_smoke_particles)
	_emit_burst(_spark_particles)
	_update_visuals(0.0, 1.0)


func _on_fade_begin() -> void:
	_smoke_particles.emitting = false
	_spark_particles.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_update_visuals(time, alpha)


func _update_visuals(time: float, alpha: float) -> void:
	var t := clampf(time / maxf(_duration, 0.01), 0.0, 1.0)
	var r_scale := clampf(_radius / 1.6, 0.55, 2.2)

	# Ground pop ring expands to exact radius in first 0.42s.
	var rt := clampf(time / 0.42, 0.0, 1.0)
	var ring_r := lerpf(_radius * 0.18, _radius, 1.0 - pow(1.0 - rt, 2.4))
	_ring.scale = Vector3(ring_r, 1.0, ring_r)
	_ring_mat.set_shader_parameter("alpha_mul", (1.0 - rt) * alpha)
	_ring.visible = rt < 0.99

	# Billowing violet smoke puffs pop out cleanly to radius then drift up & shrink.
	var pop_ease := 1.0 - pow(1.0 - clampf(time / 0.34, 0.0, 1.0), 2.8)
	var puff_life := sin(clampf(t, 0.0, 1.0) * PI) * alpha
	for i in PUFF_COUNT:
		var meta := _puff_meta[i]
		var a := meta.x + time * (0.45 if (i % 2 == 0) else -0.45)
		var rad := lerpf(0.18, _radius * meta.z, pop_ease)
		var y := meta.y * r_scale + time * (0.62 + float(i % 3) * 0.16)
		var s := meta.w * r_scale * (0.32 + 0.82 * puff_life)
		var mi := _puffs[i]
		mi.position = Vector3(cos(a) * rad, y, sin(a) * rad)
		mi.scale = Vector3.ONE * maxf(s, 0.005)
		mi.rotation = Vector3(time * 0.8, -a, time * 0.6)
		mi.visible = s > 0.02

	# Laughing fox masks spring outward, giggle-bob & tilt cheekily, then pop away!
	var mask_in := 1.0 - pow(1.0 - clampf(time / 0.24, 0.0, 1.0), 3.0)
	var mask_out := clampf((1.0 - t) / 0.24, 0.0, 1.0) * alpha
	var bounce := 1.0 + sin(clampf(time / 0.28, 0.0, 1.0) * PI) * 0.25
	for i in MASK_COUNT:
		var meta := _mask_meta[i]
		var a := meta.x + time * 0.65
		var rad := lerpf(0.12, _radius * meta.z, mask_in)
		# Playful chuckling vertical bobbing and cheeky head-tilt!
		var giggle := sin(time * 16.0 + meta.w)
		var y := lerpf(0.45, meta.y, mask_in) * r_scale + time * 0.35 + giggle * 0.06
		var pivot := _masks[i]
		pivot.position = Vector3(cos(a) * rad, y, sin(a) * rad)
		# Face outward radially from burst center with a mischievous tilt.
		pivot.rotation = Vector3(giggle * 0.14, atan2(cos(a), sin(a)), giggle * 0.22)
		var ms := (1.16 + float(i % 2) * 0.18) * r_scale * mask_in * bounce * mask_out
		pivot.scale = Vector3.ONE * maxf(ms, 0.005)
		pivot.visible = ms > 0.02
