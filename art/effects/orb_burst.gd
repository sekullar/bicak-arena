extends AbilityEffect
## Lightning runs outwards from one point in all directions.

const RAYS := 9

var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial
var _ball: MeshInstance3D
var _arcs: SparkLines
var _sparks: CPUParticles3D


func _get_default_radius() -> float:
	return 3.5


func _get_natural_duration() -> float:
	return 0.34


func _get_fade_duration() -> float:
	return 0.2


func _build_effect(_radius_val: float) -> void:
	_ring_mat = SparkFx.ring_material()
	_ring = SparkFx.part(self, EffectCache.get_unit_floor_quad(), _ring_mat, "Ring")
	_ball = SparkFx.part(self, SparkFx.ball_mesh(), SparkFx.glow_material(), "Flash")
	_arcs = SparkLines.add_to(self, 0.045)
	_sparks = SparkFx.sparks(self, 34, 0.6, 9.0)


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_emit_burst(_sparks)
	_update_effect(0.0, 0.0, 1.0)


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	var out := 1.0 - pow(1.0 - clampf(time / 0.18, 0.0, 1.0), 2.5)
	_ring.scale = Vector3(_radius * out, 1.0, _radius * out).max(Vector3.ONE * 0.01)
	_ring_mat.set_shader_parameter("alpha_mul", alpha)
	var flash := 1.0 - smoothstep(0.03, 0.16, time)
	_ball.visible = flash > 0.01
	_ball.scale = Vector3.ONE * maxf(_radius * 0.30 * flash, 0.01)
	_arcs.amount = alpha
	_arcs.lines.clear()
	for i in RAYS:
		var angle := TAU * i / RAYS + 0.3
		var way := Vector3(cos(angle), 0.10 + 0.32 * (i % 3), sin(angle)).normalized()
		_arcs.lines.append([way * _radius * 0.12, way * _radius * out, 0.13 * _radius / 3.5, 0.26])
