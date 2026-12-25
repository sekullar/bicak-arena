extends AbilityEffect
## Streaks of light that stay behind the dashing samurai. Attached to the body, the dash goes to -Z.

var _bits: CPUParticles3D
var _lines: Node3D


func _get_fade_duration() -> float:
	return 0.2


func _build_effect(_radius_val: float) -> void:
	_lines = Node3D.new()
	add_child(_lines)
	for i in 7:
		var line := BloodFx.part(_lines, EffectCache.mesh("iai_line", func() -> Mesh:
			return ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3.ZERO, Vector3(0.0, 0.0, 0.3), Vector3(0.0, 0.0, 1.0)]),
					PackedFloat32Array([0.004, 0.034, 0.001]), PackedFloat32Array([1.1, 1.0, 0.9]), 6)), DuelFx.core(true) if i % 3 == 0 else DuelFx.glow(true), "Line%d" % i)
		var angle := TAU * i / 7.0
		line.position = Vector3(cos(angle) * 0.42, 1.0 + sin(angle) * 0.72, 0.3 + 0.25 * (i % 3))
		line.scale.z = 2.4 + 0.9 * (i % 3)
	_bits = DuelFx.sparks(self, true, 40, 0.5, 2.5)
	_bits.one_shot = false
	_bits.explosiveness = 0.0
	_bits.local_coords = false
	_bits.emission_sphere_radius = 0.6
	_bits.position.y = 1.0


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_bits.emitting = true


func _on_fade_begin() -> void:
	_bits.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_lines.scale = Vector3(1.0, 1.0, maxf(smoothstep(0.0, 0.08, time) * alpha, 0.01))
	_lines.visible = not has_meta("spare") and alpha > 0.05
