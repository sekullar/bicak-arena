extends AbilityEffect
## Two sets of dark blades with green edges race once around the body.

var _spinner: Node3D
var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial
var _drops: CPUParticles3D


func _get_default_radius() -> float:
	return 3.0


func _get_natural_duration() -> float:
	return 0.45


func _get_fade_duration() -> float:
	return 0.18


func _build_effect(_radius_val: float) -> void:
	_spinner = Node3D.new()
	_spinner.name = "Spinner"
	add_child(_spinner)
	for i in 4:
		# Unit radius, thin at the start and thick at the leading end.
		var mark: Mesh = EffectCache.mesh("shade_mark_%d" % i, func() -> Mesh:
			var points := PackedVector3Array()
			var radii := PackedFloat32Array()
			var shades := PackedFloat32Array()
			for k in 17:
				var t := k / 16.0
				var angle := lerpf(0.0, 2.1 - 0.12 * i, t)
				var out := 1.0 - 0.05 * absf(i - 1.5)
				points.append(Vector3(cos(angle) * out, 0.10 * sin(t * PI), sin(angle) * out))
				radii.append(maxf(0.032 * sin(pow(t, 1.7) * PI * 0.94), 0.001))
				shades.append(lerpf(0.8, 1.15, t))
			return ToonSculpt.curved_tube_shaded(points, radii, shades, 6, Vector2(1.0, 0.7))
		)
		for half in 2:
			var node := BloodFx.part(_spinner, mark, DuelFx.glow(false) if i % 2 == 0 else DuelFx.dark(), "Mark%d%d" % [i, half])
			node.position.y = 0.72 + i * 0.17
			node.rotation.y = PI * half + 0.07 * i
	_ring_mat = DuelFx.ring(false)
	_ring_mat.set_shader_parameter("ring_radius", 0.86)
	_ring_mat.set_shader_parameter("ring_thickness", 0.12)
	_ring_mat.set_shader_parameter("streak_amp", 0.25)
	_ring_mat.set_shader_parameter("spin_speed", -12.0)
	_ring = BloodFx.part(self, EffectCache.get_unit_floor_quad(), _ring_mat, "Ring")
	_ring.position.y = 0.05
	_drops = DuelFx.sparks(self, false, 26, 0.5, 6.5)
	_drops.position.y = 0.9


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_emit_burst(_drops)
	_update_effect(0.0, 0.0, 1.0)


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	var t := clampf(time / _duration, 0.0, 1.0)
	var size := _radius * lerpf(0.55, 0.97, 1.0 - pow(1.0 - minf(t * 2.5, 1.0), 2.0))
	_spinner.rotation.y = -t * TAU * 1.15
	_spinner.scale = Vector3(size, maxf(alpha, 0.01), size)
	_ring.scale = Vector3(size * 1.1, 1.0, size * 1.1)
	_ring_mat.set_shader_parameter("alpha_mul", alpha * 0.9)
