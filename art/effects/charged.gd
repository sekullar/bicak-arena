extends AbilityEffect
## A charged fighter: arcs crawl over the body and a lightning sign turns above the head.

var _sign: MeshInstance3D
var _arcs: SparkLines


func _get_fade_duration() -> float:
	return 0.15


func _build_effect(_radius_val: float) -> void:
	_sign = SparkFx.part(self, SparkFx.sign_mesh(), SparkFx.glow_material(), "Sign")
	_arcs = SparkLines.add_to(self, 0.06)


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_update_effect(0.0, 0.0, 1.0)


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	# Higher than the name tag.
	_sign.position = Vector3(0.0, 2.95 + 0.06 * sin(time * 6.0), 0.0)
	_sign.rotation.y = time * 4.0
	_sign.scale = Vector3.ONE * maxf(0.62 * minf(time * 8.0, 1.0) * alpha, 0.01)
	_arcs.amount = alpha
	_arcs.lines.clear()
	for i in 4:
		var angle := randf() * TAU
		var at := Vector3(cos(angle) * 0.42, randf_range(0.2, 1.6), sin(angle) * 0.42)
		var next := angle + randf_range(0.7, 1.6)
		_arcs.lines.append([at, Vector3(cos(next) * 0.46, at.y + randf_range(-0.4, 0.4), sin(next) * 0.46), 0.055, 0.10])
