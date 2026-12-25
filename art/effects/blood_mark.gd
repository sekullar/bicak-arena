extends AbilityEffect
## The victim of the feast: a jaw with fangs closes around it.

var _upper: Node3D
var _lower: Node3D
var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial


func _get_default_radius() -> float:
	return 1.2


func _get_natural_duration() -> float:
	return 0.5


func _get_fade_duration() -> float:
	return 0.16


func _build_effect(_radius_val: float) -> void:
	var fang: Mesh = EffectCache.mesh("feast_fang", func() -> Mesh:
		return ToonSculpt.curved_tube_shaded(
			PackedVector3Array([Vector3.ZERO, Vector3(0.0, -0.22, -0.02), Vector3(0.0, -0.42, 0.05)]),
			PackedFloat32Array([0.10, 0.07, 0.005]), PackedFloat32Array([0.85, 1.0, 1.15]), 8)
	)
	_upper = Node3D.new()
	_lower = Node3D.new()
	add_child(_upper)
	add_child(_lower)
	for i in 8:
		var angle := TAU * i / 8.0
		for jaw: Node3D in [_upper, _lower]:
			var tooth := BloodFx.part(jaw, fang, BloodFx.claw_material(), "Fang%d" % i)
			tooth.position = Vector3(cos(angle), 0.0, sin(angle)) * 0.62
			tooth.rotation.y = -angle + PI * 0.5
			tooth.scale = Vector3.ONE * (1.35 if i % 4 == 2 else 0.85)
	_lower.rotation.x = PI
	_ring_mat = BloodFx.ring_material()
	_ring_mat.set_shader_parameter("spin_speed", 8.0)
	_ring_mat.set_shader_parameter("streak_amp", 0.3)
	_ring = BloodFx.part(self, EffectCache.get_unit_floor_quad(), _ring_mat, "Ring")
	_ring.position.y = 0.05


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_update_effect(0.0, 0.0, 1.0)


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	var t := clampf(time / _duration, 0.0, 1.0)
	var shut := t * t * t
	_upper.position.y = lerpf(2.75, 1.45, shut)
	_lower.position.y = lerpf(0.05, 0.75, shut)
	_upper.rotation.y = time * 2.0
	_lower.rotation.y = -time * 2.0
	var size := smoothstep(0.0, 0.12, time) * alpha
	_upper.scale = Vector3.ONE * maxf(size, 0.01)
	_lower.scale = Vector3.ONE * maxf(size, 0.01)
	_ring.scale = Vector3.ONE * lerpf(_radius * 1.8, _radius * 0.7, t)
	_ring_mat.set_shader_parameter("alpha_mul", size)
