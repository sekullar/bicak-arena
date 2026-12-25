extends AbilityEffect
## Cracked crater that stays on the ground for a while and fades.

var _material: ShaderMaterial


func _get_natural_duration() -> float:
	return 4.0


func _get_fade_duration() -> float:
	return 0.8


func _build_effect(radius_val: float) -> void:
	_material = ShaderMaterial.new()
	_material.shader = EffectCache.GROUND_CRACKS_SHADER
	_material.set_shader_parameter("seed", randf() * TAU)
	var decal := MeshInstance3D.new()
	decal.mesh = EffectCache.get_unit_floor_quad()
	decal.material_override = _material
	decal.position.y = 0.025
	decal.scale = Vector3(radius_val, 1.0, radius_val)
	decal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(decal)


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_material.set_shader_parameter("spread", 1.0 - pow(1.0 - clampf(time / 0.22, 0.0, 1.0), 2.5))
	_material.set_shader_parameter("glow_strength", lerpf(1.3, 0.25, clampf(time / 1.5, 0.0, 1.0)))
	_material.set_shader_parameter("alpha_mul", alpha)
