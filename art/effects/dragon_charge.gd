extends AbilityEffect
## Water-blue light gathers around the samurai and winds up his body.

var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial
var _coils: Node3D
var _bits: CPUParticles3D


func _build_effect(_radius_val: float) -> void:
	_ring_mat = DuelFx.ring(true)
	_ring_mat.set_shader_parameter("spin_speed", 14.0)
	_ring = BloodFx.part(self, EffectCache.get_unit_floor_quad(), _ring_mat, "Ring")
	_ring.position.y = 0.05
	_coils = Node3D.new()
	add_child(_coils)
	for i in 2:
		BloodFx.part(_coils, EffectCache.mesh("dragon_coil_%d" % i, func() -> Mesh:
			return EffectCache.build_spiral_ribbon(1.0, 0.55, 0.05, 2.1, 1.3, PI * i, 0.07)), DuelFx.glow(true), "Coil%d" % i)
	_bits = DuelFx.sparks(self, true, 30, 0.5, 4.0)
	_bits.gravity = Vector3.UP * 7.0
	_bits.emission_sphere_radius = 0.9


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_emit_burst(_bits)
	_update_effect(0.0, 0.0, 1.0)


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	var t := clampf(time / maxf(_duration, 0.01), 0.0, 1.0)
	_ring.scale = Vector3.ONE * lerpf(2.4, 0.8, t)
	_ring_mat.set_shader_parameter("alpha_mul", alpha * t)
	_coils.visible = not has_meta("spare")
	_coils.rotation.y = time * 15.0
	_coils.scale = Vector3(1.0, maxf(t * alpha, 0.01), 1.0)
