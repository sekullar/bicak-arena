extends AbilityEffect
## Fismo scythe quake one-shot: burning cracks racing along -Z in a 140-deg fan to exact radius (7) + fire spikes.

const HALF_FAN_RAD := deg_to_rad(70.0)
const CRACK_RACE_TIME := 0.30

var _cracks: MeshInstance3D
var _cracks_mat: ShaderMaterial
var _spikes: Array[Node3D] = []
var _spike_meta: Array[Vector4] = []
var _ember_particles: CPUParticles3D
var _soot_particles: CPUParticles3D


func _get_default_radius() -> float:
	return 7.0


func _get_natural_duration() -> float:
	return 1.35


func _get_fade_duration() -> float:
	return 0.30


func _build_effect(radius_val: float) -> void:
	# Ground 140-degree fan of burning magma cracks spanning exact radius along -Z.
	_cracks_mat = ShaderMaterial.new()
	_cracks_mat.shader = EffectCache.SCYTHE_CRACKS_SHADER
	_cracks_mat.set_shader_parameter("spread", 0.0)
	_cracks_mat.set_shader_parameter("alpha_mul", 1.0)
	_cracks_mat.set_shader_parameter("heat_mul", 1.0)
	_cracks_mat.set_shader_parameter("half_angle", HALF_FAN_RAD)
	_cracks_mat.set_shader_parameter("seed", randf() * TAU)

	_cracks = MeshInstance3D.new()
	_cracks.name = "ScytheFanCracks"
	_cracks.mesh = EffectCache.get_unit_floor_quad()
	_cracks.material_override = _cracks_mat
	_cracks.position.y = 0.036
	_cracks.scale = Vector3(radius_val, 1.0, radius_val)
	_cracks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cracks)

	# 13 layered fire spikes (molten flame blade + charred basalt crust base) racing along 5 fan rays.
	var flame_mesh_0 := EffectCache.get_flame_tongue_mesh(0)
	var flame_mesh_1 := EffectCache.get_flame_tongue_mesh(1)
	var hot_mat := EffectCache.get_lava_hot_material()
	var org_mat := EffectCache.get_lava_orange_material()
	var crust_mesh := EffectCache.get_rock_spike_mesh(0)
	var crust_mat := EffectCache.get_lava_crust_material()

	# Layout across 5 rays within +/- 70 degrees: inner (0.30*R), mid (0.60*R), outer (0.90*R).
	var layout: Array = [
		[-32.0, 0.30, 0.95], [0.0, 0.28, 1.10], [32.0, 0.30, 0.95],
		[-54.0, 0.58, 1.12], [-22.0, 0.60, 1.32], [22.0, 0.60, 1.32], [54.0, 0.58, 1.12],
		[-62.0, 0.90, 1.25], [-34.0, 0.92, 1.48], [0.0, 0.94, 1.62], [34.0, 0.92, 1.48], [62.0, 0.90, 1.25],
		[0.0, 0.62, 1.42],
	]

	_spikes.clear()
	_spike_meta.clear()
	for i in layout.size():
		var item: Array = layout[i]
		var ang := deg_to_rad(float(item[0]))
		var r_frac := float(item[1])
		var h_target := float(item[2])

		var root := Node3D.new()
		root.name = "FireSpike%d" % i
		add_child(root)

		# Charred dark volcanic crust base collar.
		var base := MeshInstance3D.new()
		base.mesh = crust_mesh
		base.material_override = crust_mat
		base.scale = Vector3(0.68, 0.42, 0.68)
		base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(base)

		# Outer roaring orange-red flame spire.
		var outer_f := MeshInstance3D.new()
		outer_f.mesh = flame_mesh_0 if (i % 2 == 0) else flame_mesh_1
		outer_f.material_override = org_mat
		outer_f.scale = Vector3(1.15, 1.0, 1.15)
		outer_f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(outer_f)

		# Inner bright yellow molten core flame.
		var inner_f := MeshInstance3D.new()
		inner_f.mesh = flame_mesh_1 if (i % 2 == 0) else flame_mesh_0
		inner_f.material_override = hot_mat
		inner_f.scale = Vector3(0.72, 0.72, 0.72)
		inner_f.position.y = 0.05
		inner_f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(inner_f)

		_spikes.append(root)
		# Vector4(angle_rad, radial_frac, height_scale, delay_seconds)
		var delay := r_frac * CRACK_RACE_TIME * 0.85
		_spike_meta.append(Vector4(ang, r_frac, h_target, delay))

	# Forward-spraying molten embers along the 140-deg fan (56 particles).
	_ember_particles = CPUParticles3D.new()
	_ember_particles.name = "QuakeEmbers"
	_ember_particles.mesh = EffectCache.get_particle_ember_mesh()
	_ember_particles.one_shot = true
	_ember_particles.explosiveness = 0.86
	_ember_particles.amount = 56
	_ember_particles.lifetime = 0.82
	_ember_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_ember_particles.emission_box_extents = Vector3(0.55, 0.12, 0.35)
	_ember_particles.direction = Vector3(0.0, 0.45, -1.0).normalized()
	_ember_particles.spread = 58.0
	_ember_particles.gravity = Vector3(0.0, -7.5, 0.0)
	_ember_particles.particle_flag_align_y = true
	_ember_particles.scale_amount_min = 0.85
	_ember_particles.scale_amount_max = 1.85
	_ember_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.45), Vector2(0.22, 1.0), Vector2(1.0, 0.0)
	])
	_ember_particles.color_ramp = _make_gradient([
		[0.0, Color(1.0, 0.95, 0.36, 1.0)],
		[0.42, Color(1.0, 0.48, 0.07, 0.95)],
		[0.82, Color(0.84, 0.14, 0.04, 0.80)],
		[1.0, Color(0.14, 0.10, 0.12, 0.0)],
	])
	_ember_particles.position = Vector3(0.0, 0.25, -0.8)
	_ember_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ember_particles)

	# Black volcanic soot puffs erupting forward along the quake (40 particles; total = 96 <= 120).
	_soot_particles = CPUParticles3D.new()
	_soot_particles.name = "QuakeSoot"
	_soot_particles.mesh = EffectCache.get_particle_puff_mesh()
	_soot_particles.one_shot = true
	_soot_particles.explosiveness = 0.82
	_soot_particles.amount = 40
	_soot_particles.lifetime = 0.92
	_soot_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_soot_particles.emission_box_extents = Vector3(1.2, 0.16, 0.8)
	_soot_particles.direction = Vector3(0.0, 0.55, -1.0).normalized()
	_soot_particles.spread = 64.0
	_soot_particles.gravity = Vector3(0.0, 1.8, 0.0)
	_soot_particles.damping_min = 3.2
	_soot_particles.damping_max = 5.5
	_soot_particles.scale_amount_min = 0.95
	_soot_particles.scale_amount_max = 2.15
	_soot_particles.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.3), Vector2(0.28, 1.0), Vector2(1.0, 0.0)
	])
	_soot_particles.color_ramp = _make_gradient([
		[0.0, Color(0.26, 0.12, 0.09, 0.80)],
		[0.35, Color(0.10, 0.08, 0.11, 0.72)],
		[1.0, Color(0.07, 0.06, 0.09, 0.0)],
	])
	_soot_particles.position = Vector3(0.0, 0.28, -1.8)
	_soot_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_soot_particles)


func _on_play(_duration_val: float, radius_val: float) -> void:
	_cracks.scale = Vector3(radius_val, 1.0, radius_val)
	_ember_particles.initial_velocity_min = radius_val * 0.95
	_ember_particles.initial_velocity_max = radius_val * 1.65
	_soot_particles.initial_velocity_min = radius_val * 0.55
	_soot_particles.initial_velocity_max = radius_val * 1.05
	_emit_burst(_ember_particles)
	_emit_burst(_soot_particles)
	_update_visuals(0.0, 1.0)


## Opens the fan to another half angle in radians.
func widen(half_angle: float) -> void:
	_cracks_mat.set_shader_parameter("half_angle", half_angle)
	for i in _spike_meta.size():
		_spike_meta[i].x *= half_angle / HALF_FAN_RAD


func _on_fade_begin() -> void:
	_ember_particles.emitting = false
	_soot_particles.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_update_visuals(time, alpha)


func _update_visuals(time: float, alpha: float) -> void:
	var t := clampf(time / maxf(_duration, 0.01), 0.0, 1.0)
	var r_scale := clampf(_radius / 7.0, 0.45, 2.0)

	# Burning cracks race outward along -Z in the 140-deg fan to exact radius in 0.30s.
	var spread := 1.0 - pow(1.0 - clampf(time / CRACK_RACE_TIME, 0.0, 1.0), 2.2)
	var heat := lerpf(1.25, 0.25, clampf((t - 0.35) / 0.65, 0.0, 1.0))
	_cracks_mat.set_shader_parameter("spread", spread)
	_cracks_mat.set_shader_parameter("heat_mul", heat)
	_cracks_mat.set_shader_parameter("alpha_mul", alpha)

	# Fire spikes erupt sequentially as the fissure front passes, flicker, then sink smoothly.
	for i in _spikes.size():
		var meta := _spike_meta[i]
		var ang := meta.x
		var rad := meta.y * _radius
		var h_target := meta.z * r_scale
		var delay := meta.w

		var local_t := time - delay
		var node := _spikes[i]
		if local_t <= 0.0:
			node.visible = false
			continue

		var rise := 1.0 - pow(1.0 - clampf(local_t / 0.14, 0.0, 1.0), 3.0)
		var overshoot := 1.0 + sin(clampf(local_t / 0.22, 0.0, 1.0) * PI) * 0.22
		var sink := clampf((0.88 - local_t) / 0.36, 0.0, 1.0) * alpha
		var flicker := 0.90 + 0.16 * sin(time * 18.0 + float(i) * 1.4)

		var cur_h := h_target * rise * overshoot * sink * flicker
		var cur_w := (0.95 + float(i % 2) * 0.22) * r_scale * lerpf(0.30, 1.0, sink)

		# Position along -Z fan: x = sin(ang) * rad, z = -cos(ang) * rad.
		node.position = Vector3(sin(ang) * rad, -0.04, -cos(ang) * rad)
		# Lean spikes aggressively forward along their ray direction.
		var b := Basis(Vector3.UP, -ang) * Basis(Vector3.RIGHT, -0.24)
		node.basis = b.scaled(Vector3(maxf(cur_w, 0.01), maxf(cur_h, 0.01), maxf(cur_w, 0.01)))
		node.visible = cur_h > 0.02
