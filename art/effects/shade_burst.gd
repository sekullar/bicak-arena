extends AbilityEffect
## A shadow appears or dissolves: dark smoke, a ring on the floor and green embers.

var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial
var _mist: CPUParticles3D
var _bits: CPUParticles3D


func _get_natural_duration() -> float:
	return 0.6


func _build_effect(_radius_val: float) -> void:
	_ring_mat = DuelFx.ring(false)
	_ring = BloodFx.part(self, EffectCache.get_unit_floor_quad(), _ring_mat, "Ring")
	_ring.position.y = 0.05
	_mist = DuelFx.smoke(self, 14, 0.6)
	_mist.one_shot = true
	_mist.explosiveness = 0.85
	_mist.emission_sphere_radius = 0.4
	_mist.initial_velocity_min = 0.8
	_mist.initial_velocity_max = 2.2
	_mist.position.y = 0.8
	_bits = DuelFx.sparks(self, false, 20, 0.5, 5.0)
	_bits.gravity = Vector3.UP * 5.0
	_bits.position.y = 0.8


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_emit_burst(_mist)
	_emit_burst(_bits)
	_update_effect(0.0, 0.0, 1.0)


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	var t := clampf(time / 0.35, 0.0, 1.0)
	_ring.scale = Vector3.ONE * _radius * lerpf(0.3, 1.5, 1.0 - pow(1.0 - t, 2.0))
	_ring_mat.set_shader_parameter("alpha_mul", (1.0 - t) * alpha)
