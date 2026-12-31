class_name HorrorBlood
extends Node3D
## Liquid blood: a sheet that bursts from the wound, heavy drops that shine, and stains where they land,
## which run down walls and gather on the floor. It hangs under the map, so a new hunt starts clean.
## All textures are computed by tools/make_blood.py.

const MOST_STAINS := 64
## Beyond this from the eye only the stains are made.
const SEEN := 24.0
const DROP_SPEED := 6.5

static var _splats: Array = []
static var _drip: Array = []
static var _sheet: Texture2D
static var _drop: Mesh
static var _blots: Array = []
static var _burst_shader: Shader = preload("res://horror/blood_burst.gdshader")
static var _skin_shader: Shader = preload("res://horror/skin.gdshader")
static var _rift_shader: Shader = preload("res://horror/rift.gdshader")

var _stains: Array[Decal] = []


static func warm_up() -> void:
	if not _splats.is_empty():
		return
	for i in 4:
		_splats.append(_set_of("splat_%d" % i))
	_drip = _set_of("drip")
	_sheet = load("res://horror/blood/burst.png")
	var looks := StandardMaterial3D.new()
	looks.albedo_color = Color(0.16, 0.003, 0.003)
	looks.roughness = 0.06
	looks.metallic_specular = 0.8
	var ball := SphereMesh.new()
	ball.radius = 0.013
	ball.height = 0.04
	ball.radial_segments = 8
	ball.rings = 4
	ball.material = looks
	_drop = ball
	for normal: bool in [false, true]:
		var noise := FastNoiseLite.new()
		noise.seed = 5
		noise.frequency = 0.022
		noise.fractal_octaves = 4
		var made := NoiseTexture2D.new()
		made.noise = noise
		made.seamless = true
		made.width = 256
		made.height = 256
		made.as_normal_map = normal
		made.bump_strength = 5.0
		_blots.append(made)


static func _set_of(name: String) -> Array:
	return ["", "_normal", "_orm"].map(func(part: String) -> Texture2D: return load("res://horror/blood/%s%s.png" % [name, part]))


## What is laid over a body to bloody it.
static func skin(painted: bool) -> ShaderMaterial:
	warm_up()
	var made := ShaderMaterial.new()
	made.shader = _skin_shader
	made.set_shader_parameter("painted", painted)
	made.set_shader_parameter("blot", _blots[0])
	made.set_shader_parameter("blot_normal", _blots[1])
	return made


## Flesh is struck at `at`, and what flies goes towards `way`. `strength` 1 is a claw strike.
func hit(at: Vector3, way: Vector3, strength := 1.0) -> void:
	warm_up()
	way = way.normalized() if way.length() > 0.01 else Vector3.UP
	var eye := get_viewport().get_camera_3d()
	if eye != null and eye.global_position.distance_to(at) < SEEN:
		for i in 1 + int(strength >= 0.8) + int(strength > 1.4):
			var aside := way.rotated(Vector3.UP, randf_range(-0.7, 0.7) * float(i > 0)) + Vector3.UP * 0.35
			_burst(at, aside.normalized(), randf_range(0.75, 1.05) * (0.6 + 0.4 * strength))
		_drops(at, way, int(26 * strength))
	var space := get_world_3d().direct_space_state
	for i in 3 + int(5 * strength):
		# Most of it onwards, some of it straight down.
		var course := (way + Vector3(randf_range(-0.7, 0.7), randf_range(-0.75, 0.35), randf_range(-0.7, 0.7))).normalized()
		if i == 0:
			course = (Vector3.DOWN + way * 0.35).normalized()
		var found := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + course * 4.2, 1))
		if found.is_empty():
			continue
		var far: float = at.distance_to(found.position)
		var wide := randf_range(0.35, 0.8) * (0.7 + 0.3 * strength) * (1.15 - far * 0.13)
		_later(far / DROP_SPEED, _land.bind(found.position, found.normal, wide))


## A few drops lost on the way, straight to the floor.
func drip(at: Vector3, wide := 0.3) -> void:
	warm_up()
	var found := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.4, at + Vector3.DOWN * 2.5, 1))
	if not found.is_empty():
		_land(found.position, found.normal, wide)


## Blood from an open vein, in beats that grow weaker.
func spurt(at: Vector3, way: Vector3) -> void:
	for beat in 4:
		_later(beat * 0.42 + 0.01, hit.bind(at, way + Vector3.UP * 0.4, 0.85 - beat * 0.2))


## The floor opens at a place and closes again. Returns the hole.
func rift(at: Vector3, opening: float, stays: float) -> MeshInstance3D:
	warm_up()
	var hole := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 2.6
	hole.mesh = plane
	hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var looks := ShaderMaterial.new()
	looks.shader = _rift_shader
	looks.set_shader_parameter("blot", _blots[0])
	looks.set_shader_parameter("open", 0.0)
	hole.material_override = looks
	add_child(hole)
	hole.global_position = Vector3(at.x, 0.02, at.z)
	hole.rotation.y = randf() * TAU
	var course := hole.create_tween()
	course.tween_property(looks, "shader_parameter/open", 1.0, opening).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	course.tween_interval(stays)
	course.tween_property(looks, "shader_parameter/open", 0.0, 0.6)
	course.tween_callback(hole.queue_free)
	return hole


func _later(seconds: float, what: Callable) -> void:
	# Bound to this node: nothing is left hanging when the hunt ends first.
	var wait := create_tween()
	wait.tween_interval(maxf(seconds, 0.01))
	wait.tween_callback(what)


func _burst(at: Vector3, way: Vector3, size: float) -> void:
	var sheet := MeshInstance3D.new()
	sheet.mesh = QuadMesh.new()
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.extra_cull_margin = 2.0
	var looks := ShaderMaterial.new()
	looks.shader = _burst_shader
	looks.set_shader_parameter("sheet", _sheet)
	looks.set_shader_parameter("axis", way)
	looks.set_shader_parameter("size", size)
	looks.set_shader_parameter("age", 0.0)
	sheet.material_override = looks
	add_child(sheet)
	sheet.global_position = at
	var course := sheet.create_tween()
	course.tween_property(looks, "shader_parameter/age", 1.0, 0.42)
	course.parallel().tween_property(sheet, "global_position", at + way * 0.3 + Vector3.DOWN * 0.2, 0.42)
	course.tween_callback(sheet.queue_free)


func _drops(at: Vector3, way: Vector3, amount: int) -> void:
	var drops := CPUParticles3D.new()
	drops.mesh = _drop
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops.one_shot = true
	drops.emitting = false
	drops.explosiveness = 0.92
	drops.amount = maxi(amount, 4)
	drops.lifetime = 0.75
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	drops.emission_sphere_radius = 0.07
	drops.direction = way + Vector3.UP * 0.45
	drops.spread = 42.0
	drops.initial_velocity_min = 1.4
	drops.initial_velocity_max = 5.6
	drops.gravity = Vector3.DOWN * 9.8
	drops.particle_flag_align_y = true
	drops.scale_amount_min = 0.35
	drops.scale_amount_max = 1.5
	add_child(drops)
	drops.global_position = at
	drops.emitting = true
	_later(1.0, drops.queue_free)


## A stain where drops hit. On a wall it runs, on the floor it spreads.
func _land(at: Vector3, out: Vector3, wide: float) -> void:
	var stain := _decal(_splats.pick_random(), at, Basis(Quaternion(Vector3.UP, out) if out.dot(Vector3.UP) > -0.99
			else Quaternion(Vector3.RIGHT, PI)).rotated(out, randf() * TAU))
	stain.size = Vector3(wide * 0.45, 0.3, wide * 0.45)
	var full := Vector3(wide, 0.3, wide)
	var grow := stain.create_tween()
	grow.tween_property(stain, "size", full, 0.07).set_ease(Tween.EASE_OUT)
	if out.y > 0.7:
		grow.tween_property(stain, "size", full * Vector3(1.25, 1.0, 1.25), 5.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	elif absf(out.y) < 0.3 and wide > 0.4:
		for i in 1 + randi() % 3:
			_run(at + out.cross(Vector3.UP) * randf_range(-0.16, 0.16) * wide, out, randf_range(0.25, 1.1) * wide)


func _run(top: Vector3, out: Vector3, long: float) -> void:
	long = minf(long, maxf(top.y - 0.03, 0.05))
	var line := _decal(_drip, top, Basis(out.cross(Vector3.DOWN), out, Vector3.DOWN))
	var thick := randf_range(0.035, 0.06)
	line.size = Vector3(thick, 0.3, 0.05)
	# Fast at first, then slower and slower as it thins out.
	line.create_tween().tween_method(func(far: float) -> void:
		line.size = Vector3(thick, 0.3, far)
		line.global_position = top + Vector3.DOWN * far / 2, 0.05, long, randf_range(2.5, 6.0)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _decal(set_: Array, at: Vector3, lie: Basis) -> Decal:
	var stain := Decal.new()
	stain.texture_albedo = set_[0]
	stain.texture_normal = set_[1]
	stain.texture_orm = set_[2]
	stain.upper_fade = 0.02
	stain.lower_fade = 0.02
	stain.normal_fade = 0.4
	stain.distance_fade_enabled = true
	stain.distance_fade_begin = 22.0
	stain.distance_fade_length = 6.0
	add_child(stain)
	stain.global_transform = Transform3D(lie.orthonormalized(), at)
	_stains.append(stain)
	if _stains.size() > MOST_STAINS:
		var oldest: Decal = _stains.pop_front()
		var fade := oldest.create_tween()
		fade.tween_property(oldest, "modulate:a", 0.0, 0.8)
		fade.tween_callback(oldest.queue_free)
	return stain
