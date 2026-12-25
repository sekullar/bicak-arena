extends AbilityEffect
## Two blades meet: a star of light, a ring and a shower of sparks.

var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial
var _bits: CPUParticles3D


func _get_natural_duration() -> float:
	return 0.18


func _get_fade_duration() -> float:
	return 0.1


func _build_effect(_radius_val: float) -> void:
	_ring_mat = DuelFx.ring(true)
	_ring = BloodFx.part(self, EffectCache.get_unit_floor_quad(), _ring_mat, "Ring")
	_ring.rotation.x = PI * 0.5
	for i in 6:
		var ray := BloodFx.part(self, EffectCache.mesh("parry_ray", func() -> Mesh:
			return ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(-1.0, 0.0, 0.0), Vector3.ZERO, Vector3(1.0, 0.0, 0.0)]),
					PackedFloat32Array([0.001, 0.05, 0.001]), PackedFloat32Array([1.0, 1.1, 1.0]), 6)), DuelFx.core(true), "Ray%d" % i)
		ray.rotation.z = PI * i / 6.0 + 0.2
		ray.scale = Vector3.ONE * (0.75 if i % 2 == 0 else 0.42)
	_bits = DuelFx.sparks(self, true, 34, 0.45, 9.0)


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_emit_burst(_bits)
	_update_effect(0.0, 0.0, 1.0)


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	var t := clampf(time / 0.2, 0.0, 1.0)
	_ring.scale = Vector3.ONE * _radius * lerpf(0.25, 1.1, 1.0 - pow(1.0 - t, 2.0))
	_ring_mat.set_shader_parameter("alpha_mul", alpha * (1.0 - t * 0.6))
	for ray in find_children("Ray*", "", false, false):
		ray.visible = t < 0.95
		ray.scale.y = maxf(1.0 - t, 0.01)
		ray.scale.z = maxf(1.0 - t, 0.01)
