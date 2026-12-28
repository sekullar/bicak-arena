extends Node3D
## Windy's blows at three paces with something to hit, 60 pictures a second. After `--`: folder, `a` (the game as it
## is), `b` or `c`, step between pictures. Prints every sound with its moment.

## Seconds between quick cuts and heavy ones, blows until 100 health are gone, weight of a hit (quick, heavy).
const RULES := {"a": [0.32, 0.9, 5, 0.15, 0.31], "b": [0.60, 1.3, 3, 0.30, 0.5], "c": [1.0, 1.6, 2, 0.42, 0.6],
	"ab": [0.32, 0.9, 5, 0.15, 0.31], "d": [0.42, 1.0, 4, 0.2, 0.35], "e": [0.55, 1.2, 3, 0.28, 0.45],
	"f": [0.45, 1.1, 4, 0.22, 0.4]}
const LENGTH := 10.2

var _kick := Vector3.ZERO
var _kick_speed := Vector3.ZERO
var _shake := 0.0
var _zoom := 0.0
var _enemy: CharacterModel


func _ready() -> void:
	Engine.max_fps = 18
	seed(4)
	var arguments := OS.get_cmdline_user_args()
	var kind: String = arguments[1]
	var rule: Array = RULES[kind]
	get_window().size = Vector2i(1280, 720)
	add_child(ArenaMap.new())
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(300, 300)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.34, 0.36, 0.38)
	ground.material_override = paint
	ground.position.y = 30.0
	add_child(ground)
	var camera := Camera3D.new()
	camera.fov = 95.0
	camera.near = 0.015
	camera.position = Vector3(0, 31.6, 12)
	add_child(camera)
	var weapon: ViewmodelBase
	if kind in ["ab", "d", "e", "f"]:
		var blur: CompositorEffect = load("res://art/preview/pace/hand_blur.gd").new()
		blur.fixed_delta = 1.0 / 60.0
		if OS.has_environment("SHUTTER"):
			blur.shutter = float(OS.get_environment("SHUTTER"))
		camera.compositor = Compositor.new()
		camera.compositor.compositor_effects = [blur]
	if kind.begins_with("a"):
		weapon = load("res://art/weapons/windy_viewmodel.tscn").instantiate()
	else:
		weapon = load("res://art/preview/pace/%s_windy.gd" % ({"d": "eased", "e": "eased", "f": "driven"}.get(kind, "paced"))).new()
		weapon.pace = kind
	weapon.scale = Vector3.ONE * 0.3
	camera.add_child(weapon)
	weapon.set_process(false)
	for i in 60:
		weapon._process(1.0 / 60.0)
	# Blows: moment, heavy, lands on somebody, kills.
	var blows: Array = []
	for i in 3:
		blows.append([0.4 + rule[0] * i, false, false, false])
	for i in rule[2]:
		blows.append([3.9 + rule[0] * i, false, true, i == rule[2] - 1])
	blows.append([6.5, true, false, false])
	blows.append([8.3, true, true, false])
	var hits: Array = []
	for i in 10:
		await get_tree().process_frame
	var length := float(arguments[3]) if arguments.size() > 3 else LENGTH
	for frame in roundi(length * 60.0):
		var now := frame / 60.0
		if frame == 204 or frame == 486:
			_place_enemy()
		if frame == 370 and _enemy != null:
			_enemy.queue_free()
			_enemy = null
		for blow: Array in blows:
			if frame != roundi(blow[0] * 60.0):
				continue
			weapon.play_attack(blow[1])
			var after: float = weapon._get_impact_time(blow[1]) if kind.begins_with("a") else weapon.hit_after(blow[1])
			hits.append([roundi((blow[0] + after) * 60.0), blow])
			if kind in ["a", "ab", "d", "e", "f"] and (not blow[1] or kind.begins_with("a")):
				print("SOUND swing_light_%d %.3f 1.0" % [randi_range(1, 3), maxf(now + after - 0.05, now)])
			elif blow[1]:
				print("SOUND swing_heavy_%d %.3f 0.9" % [randi_range(1, 3), maxf(now + after - 0.36, 0.0)])
			else:
				print("SOUND swing_medium_%d %.3f 1.0" % [randi_range(1, 3), now + after - 0.13])
		for hit: Array in hits:
			if frame != hit[0] or not hit[1][2]:
				continue
			var weight: float = rule[4] if hit[1][1] else rule[3]
			_shake = lerpf(0.55, 1.0, weight)
			_kick_speed += Vector3(-1.0, 0.1, [-0.7, 0.7].pick_random()) * lerpf(0.6, 2.6, weight)
			_zoom = lerpf(2.5, 9.0, weight)
			weapon.play_impact(lerpf(0.045, 0.13, weight))
			print("SOUND hit_%s_%d %.3f 1.0" % ["heavy" if hit[1][1] or (kind == "c") else "light", randi_range(1, 4), now])
			if hit[1][3]:
				_enemy.play_death()
			else:
				_enemy.play_hit(weight + 0.3)
		weapon._process(1.0 / 60.0)
		if _enemy != null:
			_enemy._process(1.0 / 60.0)
		_advance_view(camera, weapon)
		await RenderingServer.frame_post_draw
		if frame % int(arguments[2]) == 0:
			get_viewport().get_texture().get_image().save_jpg("%s/pace_%s_%04d.jpg" % [arguments[0], kind, frame], 0.92)
	get_tree().quit()


func _place_enemy() -> void:
	_enemy = load("res://art/characters/fismo_model.tscn").instantiate()
	var stand := Node3D.new()
	add_child(stand)
	stand.position = Vector3(0, 30, 10.25)
	stand.rotation.y = PI
	stand.add_child(_enemy)
	_enemy.set_process(false)
	for i in 30:
		_enemy._process(1.0 / 60.0)


func _advance_view(camera: Camera3D, weapon: ViewmodelBase) -> void:
	for i in 2:
		_kick_speed -= (_kick * 260.0 + _kick_speed * 13.0) / 120.0
		_kick += _kick_speed / 120.0
	_shake = maxf(_shake - 3.0 / 60.0, 0.0)
	_zoom = lerpf(_zoom, 0.0, 1.0 - exp(-11.0 / 60.0))
	var tremble := _shake * _shake * deg_to_rad(2.2)
	camera.rotation = weapon.get_camera_motion() + _kick + Vector3(randf_range(-tremble, tremble), randf_range(-tremble, tremble), randf_range(-tremble, tremble))
	camera.fov = 95.0 - _zoom
