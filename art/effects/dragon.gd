extends AbilityEffect
## The blue dragon: breaks out of the floor where the effect stands, leaps onto its prey, coils around it while
## it is thrown into the air and dives back into the floor. Every link follows the way the head has taken.

signal dived(at: Vector3)

const LINKS := 32
const GAP := 0.38
const DEPTH := 2.6
const DIVE := 0.5
const LEGS: Array[int] = [5, 15]

## A fighter; without its type, because fighters depend on the abilities.
var _prey: Node3D
var _last := Vector3(0.0, 1.0, -4.0)
var _leap := 0.5
var _carry := 0.6
var _trail: Array[Vector3] = [Vector3.ZERO]
var _lengths: Array[float] = [0.0]
var _heading := Vector3.UP
var _dive_from := Vector3.INF
var _dive_way := Vector3.UP
var _landing := Vector3.ZERO
var _landed := false
var _head: Node3D
var _jaw: Node3D
var _links: Array[MeshInstance3D] = []
var _bits: CPUParticles3D


## Whom it leaps at, and how long leap and climb take. Call before `play`.
func hunt(prey: Node3D, leap: float, carry: float) -> void:
	_prey = prey
	_leap = leap
	_carry = carry


func _get_default_radius() -> float:
	return 2.0


func _get_fade_duration() -> float:
	return 0.25


func _build_effect(_radius_val: float) -> void:
	for i in LINKS:
		var link := BloodFx.part(self, _link_mesh(), DuelFx.scales(), "Link%d" % i)
		if i % 2 == 0:
			BloodFx.part(link, _fin_mesh(), DuelFx.glow(true), "Fin")
		if i in LEGS:
			for side: float in [-1.0, 1.0]:
				BloodFx.part(link, _leg_mesh(side), DuelFx.scales(), "Leg%d" % side)
				BloodFx.part(link.get_node("Leg%d" % side), _claw_mesh(side), DuelFx.core(true), "Claws")
		_links.append(link)
	_head = Node3D.new()
	_head.name = "Head"
	add_child(_head)
	BloodFx.part(_head, _head_mesh(), DuelFx.scales(), "Skull")
	BloodFx.part(_head, _bright_mesh(), DuelFx.core(true), "Horns")
	_jaw = Node3D.new()
	_jaw.position = Vector3(0.0, -0.10, 0.10)
	_head.add_child(_jaw)
	BloodFx.part(_jaw, EffectCache.mesh("dragon_jaw", func() -> Mesh:
		return ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(0.0, 0.0, 0.05), Vector3(0.0, -0.05, -0.25), Vector3(0.0, -0.03, -0.62)]),
				PackedFloat32Array([0.17, 0.15, 0.06]), PackedFloat32Array([0.8, 0.95, 1.05]), 9, Vector2(1.1, 0.45))), DuelFx.scales(), "Jaw")
	_bits = DuelFx.sparks(self, true, 60, 0.8, 7.0)
	_bits.one_shot = false
	_bits.explosiveness = 0.0
	_bits.local_coords = false


static func _link_mesh() -> Mesh:
	return EffectCache.mesh("dragon_link", func() -> Mesh:
		# Overlapping cone, so that the chain looks scaled. The head is towards -Z.
		return ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(0.0, 0.0, -0.20), Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.0, 0.17)]),
				PackedFloat32Array([0.17, 0.25, 0.30]), PackedFloat32Array([0.72, 0.98, 1.14]), 10, Vector2(1.0, 0.92)))


static func _fin_mesh() -> Mesh:
	return EffectCache.mesh("dragon_fin", func() -> Mesh:
		return ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(0.0, 0.20, -0.08), Vector3(0.0, 0.36, 0.06), Vector3(0.0, 0.50, 0.26)]),
				PackedFloat32Array([0.10, 0.07, 0.004]), PackedFloat32Array([0.9, 1.0, 1.1]), 6, Vector2(0.35, 1.2)))


static func _leg_mesh(side: float) -> Mesh:
	return EffectCache.mesh("dragon_leg_%d" % side, func() -> Mesh:
		return ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(side * 0.14, -0.05, 0.0), Vector3(side * 0.46, -0.10, 0.16), Vector3(side * 0.56, -0.38, 0.02), Vector3(side * 0.60, -0.50, -0.16)]),
				PackedFloat32Array([0.13, 0.11, 0.065, 0.075]), PackedFloat32Array([0.85, 1.0, 1.0, 1.05]), 8))


static func _claw_mesh(side: float) -> Mesh:
	return EffectCache.mesh("dragon_claw_%d" % side, func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 3:
			var x := side * 0.60 + (i - 1) * 0.075
			st.append_from(ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(x, -0.50, -0.18), Vector3(x + (i - 1) * 0.04, -0.50, -0.32), Vector3(x + (i - 1) * 0.05, -0.62, -0.42)]),
					PackedFloat32Array([0.035, 0.030, 0.002]), PackedFloat32Array([1.0, 1.0, 1.1]), 5), 0, Transform3D.IDENTITY)
		return st.commit())


static func _head_mesh() -> Mesh:
	return EffectCache.mesh("dragon_head", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(0.0, 0.0, 0.30), Vector3(0.0, 0.08, 0.02), Vector3(0.0, 0.03, -0.34), Vector3(0.0, 0.0, -0.74)]),
				PackedFloat32Array([0.26, 0.32, 0.20, 0.12]), PackedFloat32Array([0.8, 1.0, 1.05, 1.1]), 11, Vector2(1.05, 0.72)), 0, Transform3D.IDENTITY)
		for side: float in [-1.0, 1.0]:
			# Brow, nostril and the mane.
			st.append_from(ToonSculpt.chamfered_block(Vector3(0.13, 0.08, 0.26), 0.03), 0, MorviWeapon.xf(Vector3(side * 0.19, 0.24, -0.12), Vector3(-14.0, side * 14.0, side * 20.0)))
			st.append_from(ToonSculpt.chamfered_block(Vector3(0.08, 0.07, 0.10), 0.02), 0, MorviWeapon.xf(Vector3(side * 0.07, 0.10, -0.70)))
			for i in 3:
				st.append_from(ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(side * 0.22, 0.02 - 0.10 * i, 0.10), Vector3(side * (0.44 - 0.04 * i), 0.06 - 0.16 * i, 0.36), Vector3(side * (0.50 - 0.05 * i), 0.14 - 0.22 * i, 0.72)]),
						PackedFloat32Array([0.09, 0.07, 0.004]), PackedFloat32Array([0.85, 1.0, 1.12]), 7, Vector2(0.6, 1.0)), 0, Transform3D.IDENTITY)
		st.index()
		return st.commit())


static func _bright_mesh() -> Mesh:
	return EffectCache.mesh("dragon_bright", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side: float in [-1.0, 1.0]:
			st.append_from(ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(side * 0.12, 0.24, 0.10), Vector3(side * 0.24, 0.50, 0.34), Vector3(side * 0.26, 0.60, 0.70), Vector3(side * 0.34, 0.82, 0.90)]),
					PackedFloat32Array([0.055, 0.045, 0.032, 0.003]), PackedFloat32Array([0.9, 1.0, 1.05, 1.1]), 7), 0, Transform3D.IDENTITY)
			st.append_from(ToonSculpt.chamfered_block(Vector3(0.05, 0.055, 0.13), 0.015), 0, MorviWeapon.xf(Vector3(side * 0.225, 0.15, -0.20), Vector3(0.0, side * 14.0, side * 16.0)))
			st.append_from(ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(side * 0.10, 0.02, -0.68), Vector3(side * 0.42, 0.10, -0.62), Vector3(side * 0.62, -0.02, -0.20), Vector3(side * 0.72, 0.12, 0.30)]),
					PackedFloat32Array([0.020, 0.018, 0.014, 0.002]), PackedFloat32Array([1.0, 1.0, 1.0, 1.0]), 6), 0, Transform3D.IDENTITY)
			for i in 3:
				st.append_from(ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(side * (0.10 + 0.035 * i), -0.02, -0.64 + 0.15 * i), Vector3(side * (0.10 + 0.035 * i), -0.13, -0.66 + 0.15 * i)]),
						PackedFloat32Array([0.028, 0.002]), PackedFloat32Array([1.0, 1.1]), 5), 0, Transform3D.IDENTITY)
		st.index()
		return st.commit())


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_bits.emitting = true
	_trail = [Vector3.DOWN * DEPTH]
	_lengths = [0.0]
	_update_effect(0.0, 0.0, 1.0)


func _on_fade_begin() -> void:
	_bits.emitting = false


## Chest of the prey in the space of this effect.
func _prey_at() -> Vector3:
	if is_instance_valid(_prey) and _prey.is_inside_tree() and _prey.alive:
		var node: Node3D = _prey.visual if _prey.visual != null else _prey
		_last = node.global_position - global_position + Vector3.UP * 1.0
	return _last


static func _bend(a: Vector3, b: Vector3, c: Vector3, d: Vector3, t: float) -> Vector3:
	return a.bezier_interpolate(b, c, d, t)


## Where the head is: out of the floor and onto the prey in one leap, coiled around it while it is carried up,
## then over and down into the floor again.
func _head_at(time: float) -> Vector3:
	var prey := _prey_at()
	if time < _leap:
		var t := time / _leap
		# Fast out of the floor, a breath at the top, fast onto the prey.
		t = t + 0.09 * sin(t * TAU)
		var flat := Vector3(prey.x, 0.0, prey.z)
		return _bend(Vector3.DOWN * DEPTH, Vector3.UP * 6.5 - flat * 0.10, prey - flat * 0.25 + Vector3.UP * 4.2, prey, t)
	if time < _leap + _carry:
		var gone := time - _leap
		var turn := gone / _carry * TAU * 1.35
		var wide := _radius * smoothstep(0.0, 0.16, gone)
		var way := Vector3(prey.x, 0.0, prey.z).normalized()
		return prey + way.rotated(Vector3.UP, turn) * wide + Vector3.UP * (-0.7 * smoothstep(0.0, 0.14, gone) + 3.4 * gone / _carry)
	if _dive_from == Vector3.INF:
		_dive_from = _head.position
		_dive_way = _heading
		# Away from the gate and so from the samurai.
		var out := Vector3(_last.x, 0.0, _last.z)
		out = out.normalized() if out.length() > 0.1 else Vector3.FORWARD
		var landing := _dive_from + out * 4.5
		var ray := PhysicsRayQueryParameters3D.create(global_position + _dive_from, global_position + landing + Vector3.DOWN * 25.0, Melee.WORLD_MASK)
		var floor_ := get_world_3d().direct_space_state.intersect_ray(ray)
		_landing = floor_.position - global_position if not floor_.is_empty() else landing + Vector3.DOWN * 25.0
	var t := (time - _leap - _carry) / DIVE
	if t >= 1.0 and not _landed:
		_landed = true
		dived.emit(global_position + _landing)
	if t < 1.0:
		return _bend(_dive_from, _dive_from + _dive_way * 2.6 + Vector3.UP * 2.0, _landing + Vector3.UP * 4.5, _landing, t)
	return _landing + Vector3.DOWN * (t - 1.0) * DIVE * 24.0


func _follow(s: float) -> Vector3:
	# The youngest point is the last one.
	for i in range(_lengths.size() - 1, 0, -1):
		if s >= _lengths[i - 1]:
			return _trail[i - 1].lerp(_trail[i], clampf((s - _lengths[i - 1]) / maxf(_lengths[i] - _lengths[i - 1], 0.0001), 0.0, 1.0))
	return _trail[0] + Vector3.DOWN * -minf(s, 0.0)


func _place(node: Node3D, s: float, size: Vector3) -> void:
	var at := _follow(s)
	var ahead := _follow(s + 0.25) - _follow(s - 0.25)
	node.position = at
	if ahead.length() > 0.001:
		var way := ahead.normalized()
		node.basis = Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.96 else Vector3.RIGHT) * Basis.from_scale(size)


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	# Small steps, so that a slow frame does not cut the corners.
	var from := maxf(time - _delta, 0.0)
	var steps := maxi(ceili((time - from) / 0.012), 1)
	for i in range(1, steps + 1):
		var at := _head_at(lerpf(from, time, float(i) / steps))
		var gone := at.distance_to(_trail[-1])
		if gone > 0.02:
			_heading = (at - _trail[-1]) / gone
			_trail.append(at)
			_lengths.append(_lengths[-1] + gone)
		_head.position = at
	var long := _lengths[-1]
	_place(_head, long - 0.02, Vector3.ONE * 1.75 * maxf(alpha, 0.01))
	if _heading.length() > 0.1:
		_head.basis = Basis.looking_at(_heading, Vector3.UP if absf(_heading.y) < 0.96 else Vector3.RIGHT).scaled(Vector3.ONE * 1.75 * maxf(alpha, 0.01))
	# Wide open in the leap, shut on the prey, open again for the roar.
	var bite := smoothstep(_leap - 0.05, _leap, time)
	_jaw.rotation.x = lerpf(-0.95 * smoothstep(0.05, 0.25, time), -0.12, bite) - 0.40 * smoothstep(_leap + 0.15, _leap + 0.35, time)
	for i in LINKS:
		var s := long - 0.45 - GAP * i
		var link := _links[i]
		var t := i / float(LINKS - 1)
		var size := 1.45 * (0.80 + 0.35 * sin(clampf(t * 2.2, 0.0, 1.0) * PI * 0.5)) * (1.0 - 0.88 * pow(t, 1.6))
		_place(link, s, Vector3(size, size, 1.4) * maxf(alpha, 0.01))
		link.position += link.basis.x.normalized() * sin(time * 9.0 - i * 0.55) * 0.10
		link.visible = s > -1.0 and (not _landed or link.position.y > _landing.y - 1.2)
		if i in LEGS:
			for leg in link.find_children("Leg*", "", false, false):
				leg.rotation.x = sin(time * 11.0 + i) * 0.35
	_bits.position = _head.position
	for child in get_children():
		if child is HighFx:
			child.position = _head.position
