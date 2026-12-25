extends AbilityEffect
## Fismo burning DoT attached to a 1.8m body: licking toon flames & rising soot, body stays clearly visible.
## Ignores radius.

const FLAME_COUNT := 8

var _flames: Array[MeshInstance3D] = []
var _flame_meta: Array[Vector4] = []
var _spark_particles: CPUParticles3D
var _soot_particles: CPUParticles3D


func _get_default_radius() -> float:
	return 0.5


func _get_natural_duration() -> float:
	return 3.0


func _get_fade_duration() -> float:
	return 0.22


func _build_effect(_radius_val: float) -> void:
	# 8 slender licking 3D toon flames hugging the outer silhouette of a 1.8m fighter
	# so torso, arms, and head stay clearly readable.
	var hot_mat := EffectCache.get_lava_hot_material()
	var org_mat := EffectCache.get_lava_orange_material()
	_flames.clear()
	_flame_meta.clear()

	# Staggered heights around ankles, hips, ribs, and shoulders.
	var heights := PackedFloat32Array([0.16, 0.38, 0.62, 0.88, 1.10, 1.32, 0.52, 1.46])
	var ring_rads := PackedFloat32Array([0.40, 0.44, 0.46, 0.48, 0.47, 0.42, 0.45, 0.38])
	for i in FLAME_COUNT:
		var mi := MeshInstance3D.new()
		mi.name = "FlameTongue%d" % i
		mi.mesh = EffectCache.get_flame_tongue_mesh(i % 2)
		mi.material_override = hot_mat if (i % 2 == 0) else org_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_flames.append(mi)
		var a := TAU * float(i) / float(FLAME_COUNT) + 0.28
		var h_scale := 0.58 + float(i % 3) * 0.16
		_flame_meta.append(Vector4(a, heights[i], ring_rads[i], h_scale))

	# Bright yellow-orange licking flame sparks around the silhouette (38 particles).
	_spark_particles = CPUParticles3D.new()
	_spark_particles.name = "BurnSparks"
	_spark_particles.mesh = EffectCache.get_particle_ember_mesh()
	_spark_particles.amount = 38
	_spark_particles.lifetime = 0.62
	_spark_particles.preprocess = 0.20
	_spark_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_spark_particles.emission_ring_radius = 0.50
	_spark_particles.emission_ring_inner_radius = 0.34
	_spark_particles.emission_ring_height = 1.25
	_spark_particles.emission_ring_axis = Vector3.UP
	_spark_particles.direction = Vector3.UP
	_spark_particles.spread = 20.0
	_spark_particles.gravity = Vector3(0.0, 2.6, 0.0)
	_spark_particles.initial_velocity_min = 1.2
	_spark_particles.initial_velocity_max = 2.6
	_spark_particles.particle_flag_align_y = true
	_spark_particles.scale_amount_min = 0.55
	_spark_particles.scale_amount_max = 1.15
	_spark_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.35), Vector2(0.28, 1.0), Vector2(1.0, 0.0)
	])
	_spark_particles.color_ramp = _make_gradient([
		[0.0, Color(1.0, 0.95, 0.36, 0.96)],
		[0.45, Color(1.0, 0.50, 0.06, 0.90)],
		[0.82, Color(0.86, 0.14, 0.04, 0.72)],
		[1.0, Color(0.14, 0.10, 0.12, 0.0)],
	])
	_spark_particles.position.y = 0.90
	_spark_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_spark_particles)

	# Black soot puffs curling off the upper flames above head/shoulders (24 particles; total = 62 <= 120).
	_soot_particles = CPUParticles3D.new()
	_soot_particles.name = "BurnSoot"
	_soot_particles.mesh = EffectCache.get_particle_puff_mesh()
	_soot_particles.amount = 24
	_soot_particles.lifetime = 0.78
	_soot_particles.preprocess = 0.20
	_soot_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_soot_particles.emission_ring_radius = 0.44
	_soot_particles.emission_ring_inner_radius = 0.24
	_soot_particles.emission_ring_height = 0.55
	_soot_particles.emission_ring_axis = Vector3.UP
	_soot_particles.direction = Vector3.UP
	_soot_particles.spread = 26.0
	_soot_particles.gravity = Vector3(0.0, 1.8, 0.0)
	_soot_particles.initial_velocity_min = 0.8
	_soot_particles.initial_velocity_max = 1.7
	_soot_particles.scale_amount_min = 0.55
	_soot_particles.scale_amount_max = 1.15
	_soot_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.20), Vector2(0.35, 0.95), Vector2(1.0, 0.0)
	])
	_soot_particles.color_ramp = _make_gradient([
		[0.0, Color(0.24, 0.12, 0.10, 0.0)],
		[0.32, Color(0.10, 0.08, 0.12, 0.62)],
		[1.0, Color(0.06, 0.05, 0.08, 0.0)],
	])
	_soot_particles.position.y = 1.48
	_soot_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_soot_particles)


func _on_play(_duration_val: float, _radius_val: float) -> void:
	# Radius is intentionally ignored for body-sized burning effect.
	_spark_particles.emitting = true
	_soot_particles.emitting = true
	_update_visuals(0.0, 1.0)


func _on_fade_begin() -> void:
	_spark_particles.emitting = false
	_soot_particles.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_update_visuals(time, alpha)


func _update_visuals(time: float, alpha: float) -> void:
	var intro := 1.0 - pow(1.0 - clampf(time / 0.16, 0.0, 1.0), 2.4)
	for i in FLAME_COUNT:
		var meta := _flame_meta[i]
		var phase := float(i) * 1.17
		var a := meta.x + sin(time * 2.2 + phase) * 0.24
		var rad := meta.z
		var lick := 0.78 + 0.30 * sin(time * 13.5 + phase) + 0.12 * cos(time * 21.0 - phase)
		var h := meta.w * lick * intro * alpha
		var w := (0.42 + 0.10 * cos(time * 11.0 + phase)) * intro * alpha

		var mi := _flames[i]
		mi.position = Vector3(cos(a) * rad, meta.y, sin(a) * rad)
		# Lean flame tip gently outward & upward as it licks.
		mi.rotation = Vector3(sin(time * 9.0 + phase) * 0.16, -a + PI * 0.5, -0.18 + cos(time * 8.0 + phase) * 0.12)
		mi.scale = Vector3(maxf(w, 0.005), maxf(h, 0.005), maxf(w, 0.005))
		mi.visible = h > 0.02
