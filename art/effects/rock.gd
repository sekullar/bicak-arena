extends AbilityEffect
## Bulli thrown rock projectile: chunky ~0.9m cartoon boulder tumbling with a trailing dust cloud.

var _boulder_pivot: Node3D
var _dust_particles: CPUParticles3D
var _chip_particles: CPUParticles3D
var _scale_factor := 1.0
## Spin speed; 0 while the rock is held.
var tumble := 1.0


func _get_default_radius() -> float:
	return 0.45


func _get_natural_duration() -> float:
	return 2.5


func _get_fade_duration() -> float:
	return 0.18


func _build_effect(radius_val: float) -> void:
	_scale_factor = radius_val / 0.45

	_boulder_pivot = Node3D.new()
	_boulder_pivot.name = "BoulderPivot"
	add_child(_boulder_pivot)

	# Main ~0.9m sculpted faceted cartoon boulder with dark ink outline.
	var core := MeshInstance3D.new()
	core.mesh = EffectCache.get_boulder_mesh()
	core.material_override = EffectCache.get_rock_material()
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boulder_pivot.add_child(core)

	# Chunky protruding rock knobs for strong tumbling silhouette readability.
	var accent_mat := EffectCache.material("effect_rock_accent_toon", func() -> Material:
		var mat := ToonMaterial.create(Color(0.58, 0.44, 0.35), 0.018, 0.0, 0.22)
		ToonMaterial.with_shadow_tint(mat, Color(0.36, 0.26, 0.42), 0.14)
		return mat
	)
	var knobs: Array = [
		[Vector3(0.24, 0.18, 0.14), Vector3(15.0, 40.0, -25.0), 0.88, 0],
		[Vector3(-0.22, -0.15, 0.18), Vector3(-30.0, 120.0, 20.0), 0.80, 1],
		[Vector3(0.06, -0.22, -0.22), Vector3(45.0, -55.0, 10.0), 0.82, 2],
	]
	for k in knobs:
		var mi := MeshInstance3D.new()
		mi.mesh = EffectCache.get_rock_shard_mesh(int(k[3]))
		mi.material_override = accent_mat
		mi.position = k[0] as Vector3
		mi.rotation_degrees = k[1] as Vector3
		mi.scale = Vector3.ONE * float(k[2])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_boulder_pivot.add_child(mi)

	# World-space trailing dust puffs (52 particles).
	_dust_particles = CPUParticles3D.new()
	_dust_particles.name = "RockDustTrail"
	_dust_particles.mesh = EffectCache.get_particle_puff_mesh()
	_dust_particles.local_coords = false
	_dust_particles.amount = 52
	_dust_particles.lifetime = 0.55
	_dust_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_dust_particles.emission_sphere_radius = 0.26
	_dust_particles.direction = Vector3.BACK
	_dust_particles.spread = 38.0
	_dust_particles.gravity = Vector3(0.0, 0.7, 0.0)
	_dust_particles.initial_velocity_min = 0.8
	_dust_particles.initial_velocity_max = 2.4
	_dust_particles.scale_amount_min = 0.65
	_dust_particles.scale_amount_max = 1.45
	_dust_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.45), Vector2(0.25, 1.0), Vector2(1.0, 0.05)
	])
	_dust_particles.color_ramp = _make_gradient([
		[0.0, Color(0.88, 0.76, 0.58, 0.85)],
		[0.55, Color(0.82, 0.72, 0.56, 0.62)],
		[1.0, Color(0.76, 0.68, 0.54, 0.0)],
	])
	_dust_particles.position = Vector3(0.0, 0.0, 0.28)
	_dust_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust_particles)

	# Small trailing pebble chips (22 particles).
	_chip_particles = CPUParticles3D.new()
	_chip_particles.name = "RockChipsTrail"
	_chip_particles.mesh = EffectCache.get_particle_chip_mesh()
	_chip_particles.local_coords = false
	_chip_particles.amount = 22
	_chip_particles.lifetime = 0.42
	_chip_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_chip_particles.emission_sphere_radius = 0.30
	_chip_particles.direction = Vector3.BACK
	_chip_particles.spread = 52.0
	_chip_particles.gravity = Vector3(0.0, -7.5, 0.0)
	_chip_particles.initial_velocity_min = 1.2
	_chip_particles.initial_velocity_max = 3.2
	_chip_particles.scale_amount_min = 0.45
	_chip_particles.scale_amount_max = 0.95
	_chip_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 1.0), Vector2(0.7, 0.8), Vector2(1.0, 0.0)
	])
	_chip_particles.color_ramp = _make_gradient([
		[0.0, Color(0.58, 0.46, 0.36, 1.0)],
		[1.0, Color(0.42, 0.32, 0.26, 0.0)],
	])
	_chip_particles.position = Vector3(0.0, 0.0, 0.22)
	_chip_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_chip_particles)


func _on_play(_duration_val: float, radius_val: float) -> void:
	_scale_factor = radius_val / 0.45
	_boulder_pivot.scale = Vector3.ONE * _scale_factor
	_dust_particles.emitting = true
	_chip_particles.emitting = true


func set_trail(on: bool) -> void:
	_dust_particles.visible = on
	_chip_particles.visible = on


func _on_fade_begin() -> void:
	_dust_particles.emitting = false
	_chip_particles.emitting = false


func _update_effect(delta: float, time: float, alpha: float) -> void:
	# Pop in quickly on spawn and shrink cleanly on fade/stop.
	var pop := clampf(time / 0.09, 0.0, 1.0)
	var s := _scale_factor * lerpf(0.3, 1.0, pop) * lerpf(0.05, 1.0, alpha)
	_boulder_pivot.scale = Vector3.ONE * s
	_boulder_pivot.rotation.x -= delta * 7.8 * tumble
	_boulder_pivot.rotation.z += delta * 3.4 * tumble
	_boulder_pivot.rotation.y += delta * 1.9 * tumble
