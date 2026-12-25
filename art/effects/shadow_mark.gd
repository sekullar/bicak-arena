extends AbilityEffect
## Foxi shadow mark attached to a victim: rotating ground violet sigil + closing chest ring, exact `duration` long.

const CHEST_HEIGHT := 1.12

var _sigil: MeshInstance3D
var _sigil_mat: ShaderMaterial
var _closing_ring: MeshInstance3D
var _ring_prongs: Array[MeshInstance3D] = []
var _sparks: CPUParticles3D
var _scale_factor := 1.0


func _get_default_radius() -> float:
	return 1.1


func _get_natural_duration() -> float:
	return 2.5


func _get_fade_duration() -> float:
	# Very short fade so total lifetime matches exact `duration`.
	return 0.03


func _build_effect(radius_val: float) -> void:
	_scale_factor = clampf(radius_val / 1.1, 0.65, 2.2)

	# Rotating violet arcane fox sigil on the ground around the victim's feet.
	_sigil_mat = ShaderMaterial.new()
	_sigil_mat.shader = EffectCache.FOX_SIGIL_SHADER
	_sigil_mat.set_shader_parameter("main_color", Color(0.72, 0.42, 0.98))
	_sigil_mat.set_shader_parameter("core_color", Color(0.98, 0.90, 1.0))
	_sigil_mat.set_shader_parameter("accent_color", Color(1.0, 0.56, 0.14))
	_sigil_mat.set_shader_parameter("progress", 0.0)
	_sigil_mat.set_shader_parameter("alpha_mul", 1.0)

	_sigil = MeshInstance3D.new()
	_sigil.name = "GroundSigil"
	_sigil.mesh = EffectCache.get_unit_floor_quad()
	_sigil.material_override = _sigil_mat
	_sigil.position.y = 0.04
	_sigil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sigil)

	# Closing 3D violet target ring at chest height.
	_closing_ring = MeshInstance3D.new()
	_closing_ring.name = "ClosingChestRing"
	_closing_ring.mesh = EffectCache.get_closing_ring_mesh()
	_closing_ring.material_override = EffectCache.get_shadow_ring_material()
	_closing_ring.position.y = CHEST_HEIGHT
	_closing_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_closing_ring)

	# 4 orange fox-fire lock prongs mounted on the closing ring pointing inward toward chest.
	var prong_mesh := EffectCache.get_ember_mesh()
	var prong_mat := EffectCache.get_fox_mask_glow_material()
	_ring_prongs.clear()
	for i in 4:
		var p := MeshInstance3D.new()
		p.mesh = prong_mesh
		p.material_override = prong_mat
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_closing_ring.add_child(p)
		var a := TAU * float(i) / 4.0
		p.position = Vector3(cos(a) * 0.94, 0.0, sin(a) * 0.94)
		# Point diamond prong tip radially inward toward chest center.
		p.rotation = Vector3(0.0, -a, PI * 0.5)
		p.scale = Vector3(1.1, 1.5, 1.1)
		_ring_prongs.append(p)

	# Subtle violet/orange motes rising around outer edge (32 particles <= 120).
	_sparks = CPUParticles3D.new()
	_sparks.name = "MarkSparks"
	_sparks.mesh = EffectCache.get_particle_ember_mesh()
	_sparks.amount = 32
	_sparks.lifetime = 0.72
	_sparks.preprocess = 0.15
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_sparks.emission_ring_radius = 1.05
	_sparks.emission_ring_inner_radius = 0.78
	_sparks.emission_ring_height = 0.18
	_sparks.emission_ring_axis = Vector3.UP
	_sparks.direction = Vector3.UP
	_sparks.spread = 14.0
	_sparks.gravity = Vector3(0.0, 1.4, 0.0)
	_sparks.initial_velocity_min = 1.2
	_sparks.initial_velocity_max = 2.4
	_sparks.particle_flag_align_y = true
	_sparks.scale_amount_min = 0.55
	_sparks.scale_amount_max = 1.05
	_sparks.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.25), Vector2(0.28, 1.0), Vector2(1.0, 0.0)
	])
	_sparks.color_ramp = _make_gradient([
		[0.0, Color(0.86, 0.56, 1.0, 0.0)],
		[0.25, Color(0.76, 0.42, 1.0, 0.90)],
		[0.65, Color(1.0, 0.56, 0.16, 0.85)],
		[1.0, Color(0.72, 0.30, 0.96, 0.0)],
	])
	_sparks.position.y = 0.12
	_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sparks)


func _on_play(_duration_val: float, radius_val: float) -> void:
	_scale_factor = clampf(radius_val / 1.1, 0.65, 2.2)
	_sparks.emitting = true
	_update_visuals(0.0, 1.0)


func _on_fade_begin() -> void:
	_sparks.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_update_visuals(time, alpha)


func _update_visuals(time: float, alpha: float) -> void:
	var t := clampf(time / maxf(_duration, 0.01), 0.0, 1.0)
	var intro := 1.0 - pow(1.0 - clampf(time / 0.14, 0.0, 1.0), 3.0)

	# Rotating ground violet sigil; spins faster as lock completes.
	var sigil_r := 1.15 * _scale_factor * intro
	_sigil.scale = Vector3(sigil_r, 1.0, sigil_r)
	_sigil_mat.set_shader_parameter("spin_angle", time * (1.8 + t * 1.4))
	_sigil_mat.set_shader_parameter("progress", t)
	_sigil_mat.set_shader_parameter("alpha_mul", alpha * intro)

	# Chest-height ring closes steadily from wide (1.35*R) right onto torso (0.44*R) at t = 1.0!
	var close_ease := pow(t, 1.25)
	var ring_r := lerpf(1.38, 0.44, close_ease) * _scale_factor
	var ring_thick := lerpf(0.95, 1.35, close_ease) * alpha
	_closing_ring.position.y = CHEST_HEIGHT
	_closing_ring.rotation.y = -time * (2.6 + t * 3.8)
	_closing_ring.rotation.x = sin(time * 4.0) * 0.08 * (1.0 - t)
	_closing_ring.scale = Vector3(ring_r, maxf(ring_thick, 0.01), ring_r)
	_closing_ring.visible = alpha > 0.02
