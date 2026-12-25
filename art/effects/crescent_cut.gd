extends AbilityEffect
## Crossing crescents that flash through a body, with sparks. `azure` for Hanz, otherwise the shade of Shad.

@export var azure := true
@export var count := 1

var _blades: Array[MeshInstance3D] = []
var _materials: Array[ShaderMaterial] = []
var _bits: CPUParticles3D
var _mist: CPUParticles3D


func _get_natural_duration() -> float:
	return 0.34


func _build_effect(_radius_val: float) -> void:
	for i in count:
		var mat := DuelFx.crescent_material(azure)
		var blade := BloodFx.part(self, EffectCache.get_curved_crescent_quad(), mat, "Crescent%d" % i)
		blade.position.y = 1.1
		blade.rotation_degrees = Vector3(randf_range(-10.0, 10.0), 0.0, [-7.0, 48.0, -46.0][i % 3] + randf_range(-9.0, 9.0))
		_blades.append(blade)
		_materials.append(mat)
	_bits = DuelFx.sparks(self, azure, 26, 0.45, 9.0)
	_bits.position.y = 1.1
	if not azure:
		_mist = DuelFx.smoke(self, 9, 0.5)
		_mist.one_shot = true
		_mist.explosiveness = 0.9
		_mist.position.y = 1.0


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_emit_burst(_bits)
	if _mist != null:
		_emit_burst(_mist)
	_update_effect(0.0, 0.0, 1.0)


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	for i in _blades.size():
		var t := clampf((time - 0.05 * i) / 0.28, 0.0, 1.0)
		_blades[i].visible = t > 0.0 and t < 1.0
		_blades[i].scale = Vector3.ONE * _radius * lerpf(0.9, 1.3, t)
		_materials[i].set_shader_parameter("sweep", lerpf(0.2, 1.55, 1.0 - pow(1.0 - t, 2.0)))
		_materials[i].set_shader_parameter("alpha_mul", clampf(1.3 * sin(t * PI), 0.0, 1.0) * alpha)
