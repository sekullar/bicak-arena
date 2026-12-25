extends AbilityEffect
## A barely visible shell while the guard is held; shines up where a blade was turned away.

var _shell: MeshInstance3D
var _mat: ShaderMaterial
var _hit_age := 9.0


func _get_fade_duration() -> float:
	return 0.25


## `way` points from the samurai to the attacker.
func flash(way: Vector3) -> void:
	_hit_age = 0.0
	_mat.set_shader_parameter("hit_way", global_basis.inverse() * way)


func _build_effect(_radius_val: float) -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://art/effects/guard_shield.gdshader")
	_mat.set_shader_parameter("drawn", 0.0 if Graphics.high else 1.0)
	_shell = BloodFx.part(self, EffectCache.mesh("guard_shell", func() -> Mesh:
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = 48
		ball.rings = 24
		return ball), _mat, "Shell")
	_shell.position.y = 1.0


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_update_effect(0.0, 0.0, 1.0)


func _update_effect(delta: float, time: float, alpha: float) -> void:
	_hit_age += delta
	var open := 1.0 - pow(1.0 - clampf(time / 0.28, 0.0, 1.0), 3.0)
	_shell.scale = Vector3(1.12, 1.22, 1.12) * lerpf(0.55, 1.0, open)
	_mat.set_shader_parameter("inside", 1.0 if has_meta("spare") else 0.0)
	_mat.set_shader_parameter("hit_age", _hit_age)
	# Flares up once when it closes around him.
	_mat.set_shader_parameter("strength", alpha * (1.0 + 1.6 * exp(-time * 6.0)))
