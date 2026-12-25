extends AbilityEffect
## Ball of lightning in flight.

var _ball: MeshInstance3D
var _arcs: SparkLines
var _sparks: CPUParticles3D


func _get_default_radius() -> float:
	return 0.34


func _build_effect(_radius_val: float) -> void:
	_ball = SparkFx.part(self, SparkFx.ball_mesh(), SparkFx.glow_material(), "Ball")
	_arcs = SparkLines.add_to(self, 0.04)
	_sparks = SparkFx.sparks(self, 18, 0.35, 2.0)
	_sparks.one_shot = false
	_sparks.explosiveness = 0.0
	_sparks.local_coords = false


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_sparks.emitting = true


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_ball.scale = Vector3.ONE * _radius * (0.72 + 0.08 * sin(time * 50.0)) * maxf(alpha, 0.01)
	_arcs.lines.clear()
	for i in 6:
		var way := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
		_arcs.lines.append([way * _radius * 0.6, way.rotated(Vector3.UP, 0.7) * _radius * randf_range(1.5, 2.3), 0.055, 0.10])
