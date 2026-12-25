extends AbilityEffect
## The floor bursts where the dragon breaks through it: glowing cracks, a ring, slabs and a fountain of light.

const SLABS := 11

var _cracks_mat: ShaderMaterial
var _ring_mat: ShaderMaterial
var _ring: MeshInstance3D
var _slabs: Array[MeshInstance3D] = []
var _column: Node3D
var _bits: CPUParticles3D


func _get_natural_duration() -> float:
	return 1.5


func _get_fade_duration() -> float:
	return 0.5


func _build_effect(_radius_val: float) -> void:
	_cracks_mat = ShaderMaterial.new()
	_cracks_mat.shader = EffectCache.GROUND_CRACKS_SHADER
	_cracks_mat.set_shader_parameter("crack_color", DuelFx.AZURE_CORE)
	_cracks_mat.set_shader_parameter("lava_color", DuelFx.AZURE)
	_cracks_mat.set_shader_parameter("scorch_color", DuelFx.AZURE_INK)
	_cracks_mat.set_shader_parameter("seed", randf() * TAU)
	var cracks := BloodFx.part(self, EffectCache.get_unit_floor_quad(), _cracks_mat, "Cracks")
	cracks.position.y = 0.04
	cracks.scale = Vector3(1.5, 1.0, 1.5)
	_ring_mat = DuelFx.ring(true)
	_ring = BloodFx.part(self, EffectCache.get_unit_floor_quad(), _ring_mat, "Ring")
	_ring.position.y = 0.08
	var stone := EffectCache.material("dragon_slab", func() -> Material: return ToonMaterial.create(Color(0.34, 0.37, 0.44), 0.015, 0.0, 0.8))
	for i in SLABS:
		var slab := BloodFx.part(self, EffectCache.mesh("dragon_slab_%d" % (i % 3), func() -> Mesh:
			return ToonSculpt.chamfered_block(Vector3(0.55 + 0.14 * (i % 3), 0.17, 0.42), 0.05, 0.75, 0.9)), stone, "Slab%d" % i)
		_slabs.append(slab)
	_column = Node3D.new()
	add_child(_column)
	for i in 2:
		BloodFx.part(_column, EffectCache.mesh("dragon_gate_coil_%d" % i, func() -> Mesh:
			return EffectCache.build_spiral_ribbon(0.95, 1.25, 0.0, 3.2, 1.2, PI * i, 0.10)), DuelFx.glow(true), "Coil%d" % i)
	_bits = DuelFx.sparks(self, true, 70, 0.8, 11.0)
	_bits.direction = Vector3.UP
	_bits.spread = 38.0


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_emit_burst(_bits)
	_update_effect(0.0, 0.0, 1.0)


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_cracks_mat.set_shader_parameter("spread", clampf(time / 0.12, 0.0, 1.0))
	_cracks_mat.set_shader_parameter("glow_strength", 0.4 + 2.4 * exp(-time * 2.0))
	_cracks_mat.set_shader_parameter("alpha_mul", alpha)
	var wave := clampf(time / 0.45, 0.0, 1.0)
	_ring.scale = Vector3.ONE * _radius * lerpf(0.4, 2.3, 1.0 - pow(1.0 - wave, 2.0))
	_ring_mat.set_shader_parameter("alpha_mul", (1.0 - wave) * alpha)
	# Slabs are thrown aside and stay leaning around the hole.
	var lift := clampf(time / 0.42, 0.0, 1.0)
	for i in SLABS:
		var angle := TAU * i / SLABS + 0.35 * sin(i * 2.7)
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var far := _radius * lerpf(0.55, 1.05 + 0.28 * (i % 3), 1.0 - pow(1.0 - lift, 2.0))
		var high := sin(lift * PI) * (0.8 + 0.5 * (i % 4)) + 0.08 - (1.0 - alpha) * 0.4
		var tilt := lerpf(0.0, 0.55 + 0.25 * (i % 3), lift) + (1.0 - lift) * 5.0 * lift * (1.0 if i % 2 == 0 else -1.0)
		_slabs[i].transform = Transform3D(Basis(Vector3.UP, -angle + PI * 0.5) * Basis(Vector3.RIGHT, tilt), out * far + Vector3.UP * high)
	var blast := clampf(time / 0.5, 0.0, 1.0)
	_column.visible = blast < 1.0
	_column.rotation.y = time * 13.0
	_column.scale = Vector3(_radius * lerpf(0.5, 1.0, blast), maxf(sin(blast * PI), 0.01) * 1.1, _radius * lerpf(0.5, 1.0, blast))
