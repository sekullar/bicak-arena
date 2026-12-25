extends AbilityEffect
## Green embers rise from the sharpened blades as long as they last.

var _bits: CPUParticles3D


func _build_effect(_radius_val: float) -> void:
	_bits = DuelFx.sparks(self, false, 22, 0.6, 1.4)
	_bits.one_shot = false
	_bits.explosiveness = 0.0
	_bits.local_coords = false
	_bits.gravity = Vector3.UP * 3.0
	_bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_bits.emission_box_extents = Vector3(0.5, 0.35, 0.4)
	_bits.position = Vector3(0.0, 0.95, -0.25)


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_bits.emitting = true


func _on_fade_begin() -> void:
	_bits.emitting = false
