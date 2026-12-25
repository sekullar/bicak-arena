extends AbilityEffect
## Lightning from the sky.

const HEIGHT := 18.0

var _column: SparkLines
var _forks: SparkLines
var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial
var _ball: MeshInstance3D
var _sparks: CPUParticles3D


func _get_default_radius() -> float:
	return 2.4


func _get_natural_duration() -> float:
	return 0.20


func _get_fade_duration() -> float:
	return 0.22


func _build_effect(_radius_val: float) -> void:
	_column = SparkLines.add_to(self, 0.055)
	_forks = SparkLines.add_to(self, 0.045)
	_ring_mat = SparkFx.ring_material()
	_ring = SparkFx.part(self, EffectCache.get_unit_floor_quad(), _ring_mat, "Ring")
	_ball = SparkFx.part(self, SparkFx.ball_mesh(), SparkFx.glow_material(), "Flash")
	_sparks = SparkFx.sparks(self, 40, 0.65, 10.0)


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_emit_burst(_sparks)
	_update_effect(0.0, 0.0, 1.0)
	_column.redraw()


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_column.amount = alpha
	_column.lines = [[Vector3.UP * HEIGHT + Vector3(1.0, 0.0, 0.6), Vector3.ZERO, 0.95, 0.75]]
	_forks.amount = alpha
	_forks.lines.clear()
	for i in 6:
		var angle := TAU * i / 6.0 + 0.5
		var way := Vector3(cos(angle), 0.12 + 0.2 * (i % 2), sin(angle))
		_forks.lines.append([Vector3.UP * 0.15, way * _radius * 1.05, 0.14, 0.24])
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_forks.lines.append([Vector3(0.3 * side, 5.0 + 3.0 * i, 0.0), Vector3(2.0 * side, 2.8 + 3.0 * i, 0.5), 0.20, 0.35])
	var out := 1.0 - pow(1.0 - clampf(time / 0.16, 0.0, 1.0), 2.0)
	_ring.scale = Vector3(_radius * 1.15 * out, 1.0, _radius * 1.15 * out).max(Vector3.ONE * 0.01)
	_ring_mat.set_shader_parameter("alpha_mul", alpha)
	var flash := 1.0 - smoothstep(0.04, 0.18, time)
	_ball.visible = flash > 0.01
	_ball.scale = Vector3(0.85, 0.6, 0.85) * maxf(flash, 0.01)
