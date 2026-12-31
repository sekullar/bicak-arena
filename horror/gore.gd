class_name HorrorGore
extends RefCounted
## What the wolf leaves of somebody: parts torn off and thrown, raw stumps, and a pool that
## creeps out under the body. Everything hangs under the map, so a new hunt starts clean.

## The bone that goes with each part.
const BONE := {"head": "neck", "arm_L": "upper_arm_L", "arm_R": "upper_arm_R", "leg_L": "thigh_L", "leg_R": "thigh_R"}
## The size of the survivor model in the world.
const SIZE := 1.75
## Parts collide with the map only, never with players.
const PART_LAYER := 1 << 6

var _parts: Dictionary = {}
var _flesh: StandardMaterial3D
var _pool: ImageTexture


func tear(under: Node3D, blood: HorrorBlood, body: HorrorCreature, at: Vector3, from: Vector3, id: int) -> void:
	if body == null or not body.has_skeleton():
		return
	_prepare()
	var random := RandomNumberGenerator.new()
	random.seed = hash([id, roundi(at.x), roundi(at.z)])
	# One arm or the head for certain, and one or two more.
	var taken: Array[String] = [["head", "arm_L", "arm_R"][random.randi() % 3]]
	var others: Array = BONE.keys().filter(func(part: String) -> bool: return part != taken[0])
	for i in 1 + random.randi() % 2:
		taken.append(others.pop_at(random.randi() % others.size()))
	var away := at - from
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
	for part in taken:
		var place := body.joint(BONE[part])
		body.torn.append(BONE[part])
		var thrown := away.rotated(Vector3.UP, random.randf_range(-1.3, 1.3)) * random.randf_range(1.6, 4.0) \
				+ Vector3.UP * random.randf_range(1.8, 3.6)
		_throw(under, part, place, thrown, Vector3(random.randf_range(-9, 9), random.randf_range(-9, 9), random.randf_range(-9, 9)))
		blood.spurt(place.origin, thrown.normalized())
	var floor_ := Vector3(at.x, at.y + 0.012, at.z)
	_stain(under, floor_, 1.9, 5.0, random)
	blood.hit(at + Vector3.UP * 0.5, away + Vector3.UP * 0.5, 2.4)
	for i in 5:
		blood.drip(at + Vector3(random.randf_range(-1.5, 1.5), 0.3, random.randf_range(-1.5, 1.5)), random.randf_range(0.4, 0.9))


func _prepare() -> void:
	if not _parts.is_empty():
		return
	var model: Node = (load("res://horror/models/kacan_parca.glb") as PackedScene).instantiate()
	for part: String in BONE:
		var mesh := model.find_child(part, true, false) as MeshInstance3D
		_parts[part] = mesh.mesh
	model.free()
	_flesh = StandardMaterial3D.new()
	_flesh.albedo_color = Color(0.13, 0.004, 0.004)
	_flesh.roughness = 0.18
	# A ragged blot, wet, with satellites at the rim.
	var noise := FastNoiseLite.new()
	noise.frequency = 0.045
	var image := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var off := Vector2(x - 64, y - 64) / 64.0
			var edge := off.length() + noise.get_noise_2d(x, y) * 0.45
			var alpha := 1.0 - smoothstep(0.62, 0.72, edge)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	_pool = ImageTexture.create_from_image(image)


## A part flies off with its own weight and comes to rest where it falls.
func _throw(under: Node3D, part: String, place: Transform3D, velocity: Vector3, spin: Vector3) -> void:
	var mesh: Mesh = _parts[part]
	var box := mesh.get_aabb()
	var body := RigidBody3D.new()
	body.collision_layer = PART_LAYER
	body.collision_mask = 1
	body.mass = 3.0
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.bounce = 0.12
	body.physics_material_override.friction = 0.9
	body.angular_damp = 1.2
	var seen := MeshInstance3D.new()
	seen.mesh = mesh
	seen.scale = Vector3.ONE * SIZE
	body.add_child(seen)
	var shape := CollisionShape3D.new()
	var solid := BoxShape3D.new()
	solid.size = (box.size * SIZE * 0.8).max(Vector3.ONE * 0.08)
	shape.shape = solid
	shape.position = box.get_center() * SIZE
	body.add_child(shape)
	under.add_child(body)
	body.global_transform = place
	body.linear_velocity = velocity
	body.angular_velocity = spin


## A wet stain on the floor, creeping out over `seconds`.
func _stain(under: Node3D, at: Vector3, width: float, seconds: float, random: RandomNumberGenerator) -> void:
	var stain := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * width
	var looks := StandardMaterial3D.new()
	looks.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	looks.albedo_texture = _pool
	looks.albedo_color = Color(0.1, 0.0, 0.0, 0.94)
	looks.roughness = 0.08
	looks.metallic_specular = 0.7
	plane.material = looks
	stain.mesh = plane
	stain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(stain)
	stain.global_position = at
	stain.rotation.y = random.randf() * TAU
	stain.scale = Vector3(0.25, 1.0, 0.25)
	stain.create_tween().tween_property(stain, "scale", Vector3.ONE, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
