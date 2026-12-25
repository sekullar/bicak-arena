extends AbilityEffect
## Place where lightning is about to strike: a closing ring and growing sparks.

var _edge: MeshInstance3D
var _edge_mat: ShaderMaterial
var _closing: MeshInstance3D
var _closing_mat: ShaderMaterial
var _arcs: SparkLines


func _get_default_radius() -> float:
	return 2.4


func _get_natural_duration() -> float:
	return 0.5


func _get_fade_duration() -> float:
	return 0.05


func _build_effect(_radius_val: float) -> void:
	_edge_mat = SparkFx.ring_material()
	_edge_mat.set_shader_parameter("ring_radius", 0.93)
	_edge_mat.set_shader_parameter("ring_thickness", 0.10)
	_edge = SparkFx.part(self, EffectCache.get_unit_floor_quad(), _edge_mat, "Edge")
	_closing_mat = SparkFx.ring_material()
	_closing_mat.set_shader_parameter("ring_thickness", 0.14)
	_closing = SparkFx.part(self, EffectCache.get_unit_floor_quad(), _closing_mat, "Closing")
	_closing.position.y = 0.02
	_arcs = SparkLines.add_to(self, 0.05)


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_update_effect(0.0, 0.0, 1.0)


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	var t := clampf(time / _duration, 0.0, 1.0)
	_edge.scale = Vector3(_radius, 1.0, _radius)
	_edge_mat.set_shader_parameter("alpha_mul", alpha)
	_closing.scale = Vector3(_radius, 1.0, _radius) * maxf(1.0 - t, 0.02)
	_closing_mat.set_shader_parameter("alpha_mul", alpha)
	_arcs.lines.clear()
	for i in 5:
		var angle := TAU * i / 5.0 + time * 3.0
		var at := Vector3(cos(angle), 0.0, sin(angle)) * _radius * 0.9
		_arcs.lines.append([at, at + Vector3.UP * (0.3 + 1.3 * t), 0.07, 0.12])
