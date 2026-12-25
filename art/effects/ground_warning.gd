extends AbilityEffect
## Flat ground warning telegraph of exact radius, filling smoothly over duration, readable on any floor.

var _disc: MeshInstance3D
var _mat: ShaderMaterial


func _get_default_radius() -> float:
	return 3.5


func _get_natural_duration() -> float:
	return 1.2


func _get_fade_duration() -> float:
	return 0.16


func _build_effect(radius_val: float) -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = EffectCache.GROUND_WARNING_SHADER
	_mat.set_shader_parameter("progress", 0.0)
	_mat.set_shader_parameter("alpha_mul", 1.0)
	_mat.set_shader_parameter("pulse_time", 0.0)

	_disc = MeshInstance3D.new()
	_disc.name = "WarningDisc"
	_disc.mesh = EffectCache.get_unit_floor_quad()
	_disc.material_override = _mat
	_disc.position.y = 0.035
	_disc.scale = Vector3(radius_val, 1.0, radius_val)
	_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_disc)


func _on_play(_duration_val: float, radius_val: float) -> void:
	# Exact outer radius = radius_val (unit_floor_quad spans [-1, 1], shader clips at r = 1.0).
	_disc.scale = Vector3(radius_val, 1.0, radius_val)
	_mat.set_shader_parameter("progress", 0.0)
	_mat.set_shader_parameter("alpha_mul", 1.0)
	_mat.set_shader_parameter("pulse_time", 0.0)


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	var prog := clampf(time / maxf(_duration, 0.01), 0.0, 1.0)
	_mat.set_shader_parameter("progress", prog)
	_mat.set_shader_parameter("alpha_mul", alpha)
	_mat.set_shader_parameter("pulse_time", time)
