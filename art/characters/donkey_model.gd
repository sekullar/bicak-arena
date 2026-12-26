class_name DonkeyModel
extends CharacterModel
## What cheaters are turned into. Walks on four legs and answers every attack with a bray.

const FUR := Color(0.55, 0.52, 0.54)
const PALE := Color(0.93, 0.89, 0.82)
const DARK := Color(0.23, 0.20, 0.23)
const BRAY_SECONDS := 1.35

var _neck: Node3D
var _jaw: Node3D
var _tail: Node3D
var _ears: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _smooth_speed := 0.0


## Ears and top of the head, also used by the picture of the donkey in first person.
static func ear_mesh(size := 1.0) -> ArrayMesh:
	return ToonMesh.curved_tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.12, 0.01) * size, Vector3(0, 0.27, 0.0) * size, Vector3(0, 0.40, -0.03) * size]),
			PackedFloat32Array([0.035 * size, 0.062 * size, 0.055 * size, 0.008 * size]), 10, Vector2(1.0, 0.5))


static func inner_ear_mesh(size := 1.0) -> ArrayMesh:
	return ToonMesh.curved_tube(PackedVector3Array([Vector3(0, 0.06, -0.022) * size, Vector3(0, 0.14, -0.026) * size, Vector3(0, 0.26, -0.024) * size, Vector3(0, 0.35, -0.034) * size]),
			PackedFloat32Array([0.012 * size, 0.038 * size, 0.034 * size, 0.005 * size]), 8, Vector2(1.0, 0.35))


static func fur_material(outline := 0.015) -> ShaderMaterial:
	return ToonMaterial.dress(ToonMaterial.create(FUR, outline), ToonMaterial.Kind.FUR, 0.02)


static func dark_material(outline := 0.012) -> ShaderMaterial:
	return ToonMaterial.create(DARK, outline)


func _get_attack_duration(_heavy: bool) -> float:
	return BRAY_SECONDS


func _get_confetti_colors() -> PackedColorArray:
	return PackedColorArray([FUR, PALE, Color(1.0, 0.55, 0.15), Color(0.45, 0.75, 0.3)])


func _node(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node


func _ball(parent: Node3D, material: Material, node_name: String, at: Vector3, size: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 10
	mesh.radius = 0.5
	mesh.height = 1.0
	_add_part(parent, mesh, material, node_name, at).scale = size


func _build_character(root: Node3D) -> void:
	var fur := _register_material(fur_material())
	var pale := _register_material(ToonMaterial.create(PALE, 0.012))
	var dark := _register_material(dark_material())
	var pink := _register_material(ToonMaterial.create(Color(0.92, 0.62, 0.62), 0.0))
	var white := _register_material(ToonMaterial.create(Color(0.98, 0.97, 0.94), 0.007))
	var black := _register_material(ToonMaterial.create(Color(0.05, 0.04, 0.06), 0.0))

	_hips = _node(root, Vector3(0, 0.93, 0))
	_torso = _hips
	_add_part(_hips, ToonMesh.curved_tube(PackedVector3Array([Vector3(0, 0.02, 0.62), Vector3(0, 0.05, 0.50), Vector3(0, 0.02, 0.28), Vector3(0, -0.02, 0.0),
			Vector3(0, 0.02, -0.26), Vector3(0, 0.07, -0.46), Vector3(0, 0.08, -0.55)]),
			PackedFloat32Array([0.09, 0.21, 0.27, 0.285, 0.26, 0.20, 0.10]), 18), fur, "Trunk")
	_ball(_hips, pale, "Belly", Vector3(0, -0.13, 0.04), Vector3(0.40, 0.32, 0.72))
	# The dark cross of a donkey.
	_add_part(_hips, ToonMesh.curved_tube(PackedVector3Array([Vector3(0, 0.245, 0.50), Vector3(0, 0.275, 0.26), Vector3(0, 0.255, 0.0), Vector3(0, 0.27, -0.28), Vector3(0, 0.26, -0.42)]),
			PackedFloat32Array([0.018, 0.026, 0.026, 0.03, 0.03]), 8), dark, "Stripe")

	for i in 4:
		var leg := _node(root, Vector3(-0.155 if i % 2 == 0 else 0.155, 0.86, -0.36 if i < 2 else 0.42))
		_legs.append(leg)
		_add_part(leg, ToonMesh.curved_tube(PackedVector3Array([Vector3(0, 0.05, 0), Vector3(0, -0.18, 0), Vector3(0, -0.42, 0.01), Vector3(0, -0.72, 0.0)]),
				PackedFloat32Array([0.115, 0.10, 0.062, 0.056]), 12), fur, "Leg%d" % i)
		_add_part(leg, ToonMesh.curved_tube(PackedVector3Array([Vector3(0, -0.70, 0), Vector3(0, -0.78, -0.01), Vector3(0, -0.855, -0.02)]),
				PackedFloat32Array([0.060, 0.072, 0.088]), 12), dark, "Hoof%d" % i)

	_tail = _node(_hips, Vector3(0, 0.08, 0.60))
	_add_part(_tail, ToonMesh.curved_tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -0.10, 0.10), Vector3(0, -0.34, 0.13)]), PackedFloat32Array([0.035, 0.028, 0.022]), 8), fur, "Tail")
	_add_part(_tail, ToonMesh.curved_tube(PackedVector3Array([Vector3(0, -0.31, 0.13), Vector3(0, -0.42, 0.14), Vector3(0, -0.56, 0.13)]), PackedFloat32Array([0.025, 0.06, 0.008]), 8), dark, "Tuft")

	_neck = _node(_hips, Vector3(0, 0.08, -0.42))
	_add_part(_neck, ToonMesh.curved_tube(PackedVector3Array([Vector3(0, -0.08, 0.06), Vector3(0, 0.12, -0.08), Vector3(0, 0.32, -0.18), Vector3(0, 0.46, -0.22)]),
			PackedFloat32Array([0.20, 0.165, 0.125, 0.11]), 14), fur, "Neck")
	for i in 6:
		var share := i / 5.0
		_ball(_neck, dark, "Mane%d" % i, Vector3(0, lerpf(0.14, 0.60, share), lerpf(0.09, -0.10, share)), Vector3(0.05, 0.15, 0.13))

	_head = _node(_neck, Vector3(0, 0.50, -0.24))
	_add_part(_head, ToonMesh.curved_tube(PackedVector3Array([Vector3(0, 0.01, 0.10), Vector3(0, 0.03, 0.0), Vector3(0, -0.02, -0.16), Vector3(0, -0.09, -0.32)]),
			PackedFloat32Array([0.07, 0.145, 0.125, 0.095]), 16), fur, "Skull")
	_ball(_head, pale, "Muzzle", Vector3(0, -0.10, -0.38), Vector3(0.225, 0.19, 0.24))
	_ball(_head, dark, "Forelock", Vector3(0, 0.165, -0.04), Vector3(0.11, 0.12, 0.15))
	_jaw = _node(_head, Vector3(0, -0.13, -0.18))
	_ball(_jaw, pale, "Jaw", Vector3(0, -0.055, -0.15), Vector3(0.17, 0.09, 0.27))
	_ball(_jaw, pink, "Tongue", Vector3(0, -0.018, -0.15), Vector3(0.10, 0.05, 0.22))
	for side: float in [-1.0, 1.0]:
		_ball(_head, black, "Nostril", Vector3(side * 0.05, -0.075, -0.485), Vector3(0.028, 0.036, 0.03))
		_add_part(_head, ToonMesh.beveled_box(Vector3(0.042, 0.075, 0.022), 0.008), white, "Tooth", Vector3(side * 0.023, -0.195, -0.455))
		_ball(_head, white, "Eye", Vector3(side * 0.105, 0.055, -0.115), Vector3(0.085, 0.105, 0.085))
		# Looks a little past everything.
		_ball(_head, black, "Pupil", Vector3(side * 0.128, 0.045, -0.15), Vector3(0.036, 0.048, 0.036))
		_ball(_head, fur, "Lid", Vector3(side * 0.108, 0.092, -0.112), Vector3(0.105, 0.068, 0.105))
		var ear := _node(_head, Vector3(side * 0.085, 0.12, 0.02))
		_ears.append(ear)
		_add_part(ear, ear_mesh(), fur, "Ear")
		_add_part(ear, inner_ear_mesh(), pink, "InnerEar")


func _apply_pose(delta: float) -> void:
	_smooth_speed = lerpf(_smooth_speed, _speed, 1.0 - exp(-12.0 * delta))
	var pace := clampf(_smooth_speed / 9.0, 0.0, 1.4)
	_walk_phase = wrapf(_walk_phase + delta * lerpf(5.0, 15.0, minf(pace, 1.0)), 0.0, TAU)
	var gallop := clampf((_smooth_speed - 8.0) / 5.0, 0.0, 1.0)
	for i in 4:
		# Trot: crossed legs together. Gallop: front and back pairs.
		var phase := _walk_phase + lerpf(PI if i in [1, 2] else 0.0, (0.3 if i % 2 else 0.0) + (PI if i > 1 else 0.0), gallop)
		var swing := sin(phase) * lerpf(0.55, 0.85, gallop) * minf(pace, 1.0)
		if not _on_floor:
			swing = 0.75 if i < 2 else -0.75
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, swing, 1.0 - exp(-18.0 * delta)) if delta > 0.0 else swing
	var bounce := absf(sin(_walk_phase)) * 0.05 * minf(pace, 1.0)
	_hips.position.y = 0.93 + bounce + sin(_idle_time * 2.0) * 0.006
	_hips.rotation = Vector3(sin(_walk_phase) * 0.09 * gallop, 0.0, sin(_idle_time * 9.0) * 0.3 * _struggle)

	# The bray: head up and back, the mouth opens for every hee and haw.
	var cry := 0.0
	var mouth := 0.04
	if _attack_active:
		var share := _attack_time / BRAY_SECONDS
		cry = smoothstep(0.0, 0.12, share) * (1.0 - smoothstep(0.82, 1.0, share))
		mouth += cry * (0.30 + 0.24 * sin(_attack_time * 17.0))
	_neck.rotation.x = sin(_walk_phase * 2.0) * 0.06 * pace + cry * 0.42 + sin(_idle_time * 1.1) * 0.03
	_head.rotation = Vector3(_look_pitch * 0.7 + cry * 0.45, sin(_idle_time * 0.7) * 0.10 * (1.0 - cry), sin(_attack_time * 40.0) * 0.05 * cry)
	_jaw.rotation.x = -mouth
	_tail.rotation = Vector3(0.25 * pace, 0.0, sin(_idle_time * 3.1) * 0.35)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		# Now and then one ear shakes off a fly.
		var twitch := maxf(sin(_idle_time * 1.3 + i * 2.4) - 0.9, 0.0) * 10.0 * sin(_idle_time * 32.0) * 0.25
		_ears[i].rotation = Vector3(-0.35 * pace - 0.5 * cry, 0.0, -side * (0.32 + 0.15 * sin(_walk_phase * 2.0) * pace) + twitch)
	if _struggle > 0.0:
		for i in 4:
			_legs[i].rotation.x = lerpf(_legs[i].rotation.x, sin(_idle_time * 17.0 + i * 1.7) * 0.9, _struggle)
