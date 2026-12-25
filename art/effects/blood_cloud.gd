extends AbilityEffect
## Rolling cloud of blood that travels with the vampire and hides his outline.

var _core: CPUParticles3D
var _edge: CPUParticles3D
var _drops: Array[MeshInstance3D] = []
var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial


func _get_default_radius() -> float:
	return 2.6


func _get_natural_duration() -> float:
	return 5.0


func _get_fade_duration() -> float:
	return 0.5


func _build_effect(radius_val: float) -> void:
	_core = BloodFx.puffs(self, 34, 0.9)
	_core.emission_sphere_radius = radius_val * 0.38
	_core.scale_amount_min = 2.0
	_core.scale_amount_max = 3.6
	_core.position.y = 1.0
	_core.initial_velocity_min = 0.3
	_core.initial_velocity_max = 1.0
	_edge = BloodFx.puffs(self, 30, 1.1)
	_edge.local_coords = false
	_edge.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_edge.emission_ring_axis = Vector3.UP
	_edge.emission_ring_radius = radius_val * 0.72
	_edge.emission_ring_inner_radius = radius_val * 0.4
	_edge.emission_ring_height = 0.9
	_edge.scale_amount_min = 1.2
	_edge.scale_amount_max = 2.6
	_edge.position.y = 0.6
	# Heavy drops circle inside the cloud.
	for i in 7:
		_drops.append(BloodFx.part(self, BloodFx.drop_mesh(), BloodFx.blood_material(), "Drop%d" % i))
	_ring_mat = BloodFx.ring_material()
	_ring_mat.set_shader_parameter("ring_thickness", 0.10)
	_ring_mat.set_shader_parameter("streak_amp", 0.3)
	_ring_mat.set_shader_parameter("spin_speed", 3.0)
	_ring = BloodFx.part(self, EffectCache.get_unit_floor_quad(), _ring_mat, "Ring")
	_ring.position.y = 0.05


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_core.emitting = true
	_edge.emitting = true
	_update_effect(0.0, 0.0, 1.0)


func _on_fade_begin() -> void:
	_core.emitting = false
	_edge.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	var grow := smoothstep(0.0, 0.25, time) * alpha
	for i in _drops.size():
		var angle := time * 4.2 + TAU * i / _drops.size()
		var drop := _drops[i]
		var reach := _radius * (0.55 + 0.12 * sin(time * 2.0 + i * 1.9))
		drop.position = Vector3(cos(angle) * reach, 0.5 + 0.35 * sin(time * 3.0 + i * 2.4) + 0.12 * i, sin(angle) * reach)
		# The tail points back along the circle.
		drop.basis = Basis(Vector3.UP, -angle) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3.ONE * maxf(grow, 0.01))
	_ring.scale = Vector3(_radius * grow, 1.0, _radius * grow)
	_ring_mat.set_shader_parameter("alpha_mul", grow * 0.8)
