class_name Petals
extends GPUParticles3D
## Bits that a blade tears loose: petals, leaves, chips, feathers, depending on the BlowTheme.

const AMOUNT := 90
const BURST_SECONDS := 1.5

var _theme := {}
var _owed := 0.0
var _close := false


## `close`: right in front of the own eyes, where they have to stay small and few.
static func create(theme: Dictionary, close := false, most := AMOUNT) -> Petals:
	var node := Petals.new()
	node._theme = theme
	node._close = close
	var move := ParticleProcessMaterial.new()
	move.gravity = Vector3.DOWN * (theme.fall as float)
	move.damping_min = 1.6
	move.damping_max = 3.4
	move.turbulence_enabled = true
	move.turbulence_noise_strength = 1.8
	move.turbulence_noise_scale = 3.0
	move.turbulence_influence_min = 0.03
	move.turbulence_influence_max = 0.10
	move.lifetime_randomness = 0.45
	move.scale_curve = HighFx._curve([Vector2(0.0, 0.5), Vector2(0.12, 1.0), Vector2(0.75, 0.9), Vector2(1.0, 0.2)])
	var plate := QuadMesh.new()
	plate.size = Vector2.ONE * (theme.size as float) * (0.30 if close else 1.5)
	plate.subdivide_width = 2
	plate.material = _material_of(theme, close)
	node.amount = most
	node.lifetime = 1.1
	node.process_material = move
	node.draw_pass_1 = plate
	node.local_coords = false
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	node.emitting = false
	return node


static func _material_of(theme: Dictionary, close: bool) -> Material:
	return EffectCache.material("petal_%d_%s_%s" % [theme.shape, (theme.bit as Color).to_html(), close], func() -> Material:
		var material := ShaderMaterial.new()
		material.shader = preload("res://art/effects/petal.gdshader")
		material.set_shader_parameter("shape", theme.shape)
		material.set_shader_parameter("young", theme.bit)
		material.set_shader_parameter("old", theme.bit_end)
		material.set_shader_parameter("glow", theme.glow)
		material.set_shader_parameter("near_from", 0.12 if close else 0.5)
		return material)


## Bits along the way of the blade from `before` to `now`.
func along(before: Vector3, now: Vector3, delta: float, strength := 1.0) -> void:
	var way := now - before
	if delta <= 0.0 or way.length() > 6.0:
		return
	_owed = minf(_owed + way.length() * (theme_rate()) * strength, 8.0)
	var pace := (way / delta).limit_length(22.0)
	while _owed >= 1.0:
		_owed -= 1.0
		var aside := Vector3(randf_range(-1.0, 1.0), randf_range(-0.3, 1.2), randf_range(-1.0, 1.0))
		_throw(before + way * randf(), pace * randf_range(0.08, 0.30) + aside * randf_range(0.2, 1.2))


func theme_rate() -> float:
	return (_theme.petals as float) * (1.6 if _close else 1.0)


func _throw(at: Vector3, flight: Vector3) -> void:
	emit_particle(Transform3D(Basis.from_scale(Vector3.ONE * randf_range(0.55, 1.35)), at), flight, Color.WHITE, Color.WHITE,
			EMIT_FLAG_POSITION | EMIT_FLAG_ROTATION_SCALE | EMIT_FLAG_VELOCITY)


## A handful of bits from one point, mostly in the direction `away`.
static func burst(stage: Node, at: Vector3, away: Vector3, theme: Dictionary, count: int, speed: float, wide := 0.0) -> void:
	var node := create(theme, false, count)
	stage.add_child(node)
	node.global_transform = Transform3D.IDENTITY
	for i in count:
		var aside := Vector3(randf_range(-1.0, 1.0), randf_range(-0.2, 1.3), randf_range(-1.0, 1.0))
		var ring := Vector3(aside.x, 0.0, aside.z).normalized() * wide * sqrt(randf())
		node._throw(at + ring, (away * randf_range(0.3, 1.0) + aside * 0.8) * speed * randf_range(0.35, 1.0))
	node.get_tree().create_timer(BURST_SECONDS).timeout.connect(node.queue_free)
