extends AbilityEffect
## Lightning from where the dash began to the body, which itself turns into sparks.

var _start := Vector3.ZERO
var _way: SparkLines
var _body: SparkLines
var _sparks: CPUParticles3D


func _get_fade_duration() -> float:
	return 0.28


func _build_effect(_radius_val: float) -> void:
	_way = SparkLines.add_to(self, 0.035)
	_way.top_level = true
	_body = SparkLines.add_to(self, 0.035)
	_sparks = SparkFx.sparks(self, 30, 0.4, 3.5)
	_sparks.one_shot = false
	_sparks.explosiveness = 0.0
	_sparks.local_coords = false
	_sparks.position.y = 0.9


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_start = global_position
	_way.global_transform = Transform3D.IDENTITY
	_sparks.emitting = true


func _on_fade_begin() -> void:
	_sparks.emitting = false


func _update_effect(_delta: float, _time: float, alpha: float) -> void:
	_way.amount = alpha
	_body.amount = alpha
	_way.lines.clear()
	var end := global_position if alpha >= 1.0 else _way.get_meta("end", global_position) as Vector3
	_way.set_meta("end", end)
	for height: float in [0.45, 0.95, 1.4]:
		_way.lines.append([end + Vector3.UP * height, _start + Vector3.UP * (0.95 + (height - 0.95) * 0.5), 0.08, 0.24])
	_body.lines.clear()
	for i in 5:
		var angle := randf() * TAU
		var at := Vector3(cos(angle) * 0.45, randf_range(0.2, 1.7), sin(angle) * 0.45)
		_body.lines.append([at, at + Vector3(randf_range(-0.5, 0.5), randf_range(-0.6, 0.6), randf_range(-0.5, 0.5)), 0.07, 0.12])
