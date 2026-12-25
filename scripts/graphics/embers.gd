class_name Embers
extends GPUParticles3D
## Glowing bits that fly off a blade. They are thrown one by one, so that even a fast cut leaves an even line.

const AMOUNT := 320

var _owed := 0.0


## `close`: also visible right in front of the eyes.
static func create(close := false) -> Embers:
	var node := Embers.new()
	var move := ParticleProcessMaterial.new()
	move.gravity = Vector3.DOWN * 5.0
	move.damping_min = 1.5
	move.damping_max = 4.0
	move.turbulence_enabled = true
	move.turbulence_noise_strength = 1.4
	move.turbulence_noise_scale = 2.5
	move.turbulence_influence_min = 0.04
	move.turbulence_influence_max = 0.12
	move.particle_flag_align_y = true
	move.lifetime_randomness = 0.6
	move.scale_curve = HighFx._curve([Vector2(0.0, 1.0), Vector2(0.4, 0.8), Vector2(1.0, 0.0)])
	var streak := QuadMesh.new()
	streak.size = Vector2(0.0045, 0.030) if close else Vector2(0.014, 0.11)
	streak.material = EffectCache.material("high_ember_%s" % close, func() -> Material:
		var material := ShaderMaterial.new()
		material.shader = HighFx.SPARK
		material.set_shader_parameter("near_from", 0.05 if close else 0.6)
		material.set_shader_parameter("white", 0.12)
		return material)
	node.amount = AMOUNT
	node.lifetime = 0.8
	node.process_material = move
	node.draw_pass_1 = streak
	node.local_coords = false
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	node.emitting = false
	return node


## Embers along the way of a blade's point from `before` to `now`; `per_metre` of them.
func along(before: Vector3, now: Vector3, delta: float, color: Color, per_metre: float) -> void:
	var way := now - before
	if delta <= 0.0 or way.length() > 6.0:
		return
	_owed = minf(_owed + way.length() * per_metre, 40.0)
	var pace := (way / delta).limit_length(30.0)
	while _owed >= 1.0:
		_owed -= 1.0
		var aside := Vector3(randf_range(-1.0, 1.0), randf_range(-0.4, 1.4), randf_range(-1.0, 1.0))
		var flight := pace * randf_range(0.05, 0.32) + aside * randf_range(0.3, 1.7)
		# The shader multiplies this by far, so it stays dark and full here.
		var hue := color / maxf(maxf(color.r, color.g), maxf(color.b, 0.01))
		var hot := Color(pow(hue.r, 2.0), pow(hue.g, 2.0), pow(hue.b, 2.0)) * randf_range(0.12, 0.75)
		hot.a = 1.0
		var size := randf_range(0.4, 1.5)
		emit_particle(Transform3D(Basis.from_scale(Vector3.ONE * size), before + way * randf()), flight, hot, hot,
				EMIT_FLAG_POSITION | EMIT_FLAG_ROTATION_SCALE | EMIT_FLAG_VELOCITY | EMIT_FLAG_COLOR)
