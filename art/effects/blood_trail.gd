extends AbilityEffect
## Red mist and drops that stay behind the pouncing vampire.

var _mist: CPUParticles3D
var _drops: CPUParticles3D


func _build_effect(_radius_val: float) -> void:
	_mist = BloodFx.puffs(self, 34, 0.5)
	_mist.local_coords = false
	_mist.emission_sphere_radius = 0.45
	_mist.scale_amount_min = 0.7
	_mist.scale_amount_max = 1.5
	_mist.position.y = 1.0
	_drops = BloodFx.droplets(self, 22, 0.55, 3.0)
	_drops.one_shot = false
	_drops.explosiveness = 0.0
	_drops.local_coords = false
	_drops.position.y = 1.0


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_mist.emitting = true
	_drops.emitting = true


func _get_fade_duration() -> float:
	return 0.6


func _on_fade_begin() -> void:
	_mist.emitting = false
	_drops.emitting = false
